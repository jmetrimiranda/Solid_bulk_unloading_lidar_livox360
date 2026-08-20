#!/usr/bin/env bash
#
# 03_save_map.sh — salva o mapa acumulado, converte para .ply e arquiva a captura.
#
# IMPORTANTE: rode com o SLAM AINDA RODANDO. O mapa nao e salvo no Ctrl+C -- o
# bloco que acumula o pcl_wait_save esta comentado no fonte do FAST-LIO (branch
# ROS2), entao 'pcd_save_en: true' no YAML nao basta. O unico caminho que grava
# de verdade e o servico ROS /map_save, que escreve em map_file_path.
#
# Cada execucao cria um diretorio novo em capturas/<data-hora>/, entao nada e
# sobrescrito. O arquivo em mapas/mapa.pcd, esse sim, e sobrescrito a cada save --
# por isso a copia arquivada.
#
# Sem 'set -u' de proposito: o activate.d do ros-humble-ros-workspace le
# $CONDA_BUILD indefinido e mataria o script com nounset.
set -eo pipefail

# O script mora em <repo>/scripts/, entao o repositorio e o diretorio acima.
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$AQUI")"
CONTAINER="livox"
CAPTURAS="${LIDAR_CAPTURAS:-$REPO/capturas}"

# RMW_IMPLEMENTATION: a chamada de servico precisa falar o MESMO middleware do no
# que esta rodando. Com o rmw_fastrtps_cpp padrao o /map_save nem aparece na lista.
RMW="rmw_cyclonedds_cpp"

# A conversao .pcd -> .ply roda NO HOST, nao no container. Motivo: o pcl-tools nao
# faz parte da imagem Docker -- quem instalou por 'docker exec apt install' perde
# tudo no proximo 'compose down'. O ambiente ros_humble do micromamba ja traz o
# pcl_pcd2ply junto do PCL 1.15, dependencia do ros-humble-desktop, e isso e
# duravel. Fallback para o container, caso alguem o tenha instalado la.
ENV_ROS="ros_humble"
MAMBA="${MAMBA_EXE:-$HOME/.local/bin/micromamba}"
MAMBA_RAIZ="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
PCD2PLY_HOST="$MAMBA_RAIZ/envs/$ENV_ROS/bin/pcl_pcd2ply"

falha() { echo "ERRO: $*" >&2; exit 1; }

echo "== 1/6  verificando o SLAM =="
docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$" \
    || falha "o container '$CONTAINER' nao esta de pe. Sem SLAM nao ha mapa para salvar."
# Colchetes no padrao para o grep nao casar com a propria linha de comando.
VIVOS=$(docker exec "$CONTAINER" bash -lc 'ps -eo pid,cmd | grep -c "[f]astlio_mapping"' 2>/dev/null || echo 0)
[ "${VIVOS:-0}" -ge 1 ] || falha "o FAST-LIO2 nao esta rodando. O mapa so existe na memoria do no --
       se voce ja deu Ctrl+C, o mapa se perdeu. Recomece com ./01_start.sh."
echo "ok: FAST-LIO2 rodando"

echo
echo "== 2/6  descobrindo onde o mapa e gravado =="
# Le o map_file_path do YAML em vez de assumir, para o script continuar certo se
# o caminho mudar. O valor e um caminho DENTRO do container.
YAML="$REPO/config/mid360s_fastlio.yaml"
CAMINHO_CONTAINER=$(grep -E '^\s*map_file_path:' "$YAML" 2>/dev/null | head -1 | sed -E 's/.*"(.*)".*/\1/')
[ -n "$CAMINHO_CONTAINER" ] || CAMINHO_CONTAINER="/root/mapas/mapa.pcd"
NOME_PCD="$(basename "$CAMINHO_CONTAINER")"
NOME_PLY="${NOME_PCD%.pcd}.ply"
# /root/mapas dentro do container e ./mapas no host (bind mount do compose).
CAMINHO_HOST="$REPO/mapas/$NOME_PCD"
echo "ok: $CAMINHO_CONTAINER  ->  $CAMINHO_HOST"

# Marca o estado anterior para confirmar depois que o arquivo foi REESCRITO agora,
# e nao apenas sobrou de uma captura antiga.
ANTES=0
[ -f "$CAMINHO_HOST" ] && ANTES=$(stat -c %Y "$CAMINHO_HOST" 2>/dev/null || echo 0)

echo
echo "== 3/6  chamando o servico /map_save =="
SAIDA=$(docker exec "$CONTAINER" bash -lc \
    "export RMW_IMPLEMENTATION=$RMW ROS_DOMAIN_ID=0 ROS_LOCALHOST_ONLY=0 && \
     source /root/ws_livox/install/setup.bash && \
     timeout 120 ros2 service call /map_save std_srvs/srv/Trigger" 2>&1) \
    || falha "a chamada ao /map_save falhou:
$SAIDA"
echo "$SAIDA" | tail -3

echo
echo "== 4/6  conferindo o arquivo gravado =="
sleep 2
[ -f "$CAMINHO_HOST" ] || falha "o servico respondeu mas $CAMINHO_HOST nao existe"
DEPOIS=$(stat -c %Y "$CAMINHO_HOST")
if [ "$DEPOIS" -le "$ANTES" ]; then
    falha "o arquivo $CAMINHO_HOST nao foi reescrito agora (data inalterada).
       O mapa pode estar vazio -- confira o log:  docker exec $CONTAINER tail -20 /tmp/slam.log"
fi
PONTOS=$(head -c 2000 "$CAMINHO_HOST" | grep -a -m1 '^POINTS' | awk '{print $2}')
echo "ok: $(du -h "$CAMINHO_HOST" | cut -f1)  |  ${PONTOS:-?} pontos"

echo
echo "== 5/6  criando a pasta da captura =="
CARIMBO="$(date +%Y-%m-%d_%H-%M-%S)"
DESTINO="$CAPTURAS/$CARIMBO"
# Guarda-chuva contra duas execucoes no mesmo segundo: nunca sobrescreve.
SUFIXO=1
while [ -e "$DESTINO" ]; do
    DESTINO="$CAPTURAS/${CARIMBO}_$SUFIXO"
    SUFIXO=$((SUFIXO + 1))
done
mkdir -p "$DESTINO"
cp "$CAMINHO_HOST" "$DESTINO/"
echo "ok: $DESTINO"

echo
echo "== 6/6  convertendo para .ply =="
# O CloudCompare do apt nao abre .pcd ('unhandled file extension'). O .ply e o
# formato de troca. A flag -use_camera 0 evita os campos 'camera - scalex/scaley',
# que sem ela aparecem como Scalar fields inuteis na importacao do CloudCompare.
if [ -x "$PCD2PLY_HOST" ]; then
    "$MAMBA" run -n "$ENV_ROS" pcl_pcd2ply -format 1 -use_camera 0 \
        "$DESTINO/$NOME_PCD" "$DESTINO/$NOME_PLY" > /dev/null 2>&1 \
        || falha "pcl_pcd2ply falhou. Tente a mao para ver o erro:
       $MAMBA run -n $ENV_ROS pcl_pcd2ply '$DESTINO/$NOME_PCD' '$DESTINO/$NOME_PLY'"
    echo "convertido no host (ambiente '$ENV_ROS')"
elif docker exec "$CONTAINER" bash -lc 'command -v pcl_pcd2ply' > /dev/null 2>&1; then
    docker exec "$CONTAINER" bash -lc \
        "pcl_pcd2ply -format 1 -use_camera 0 '$CAMINHO_CONTAINER' '$(dirname "$CAMINHO_CONTAINER")/$NOME_PLY'" \
        > /dev/null 2>&1 || falha "pcl_pcd2ply falhou dentro do container"
    cp "$REPO/mapas/$NOME_PLY" "$DESTINO/"
    echo "convertido no container (o host nao tinha o binario)"
else
    falha "nao encontrei o pcl_pcd2ply em lugar nenhum.
       Esperado no host em: $PCD2PLY_HOST
       O .pcd esta salvo em $DESTINO -- so a conversao ficou pendente.
       O ambiente '$ENV_ROS' traz o binario junto do PCL; recrie-o com:
         micromamba create -n $ENV_ROS -c conda-forge -c robostack-staging ros-humble-desktop -y"
fi

[ -f "$DESTINO/$NOME_PLY" ] || falha "a conversao rodou mas $DESTINO/$NOME_PLY nao apareceu"
echo "ok: $(du -h "$DESTINO/$NOME_PLY" | cut -f1)"

cat > "$DESTINO/info.txt" << FIM
captura: $CARIMBO
data:    $(date '+%d/%m/%Y %H:%M:%S')
pontos:  ${PONTOS:-?}
origem:  $CAMINHO_HOST (map_file_path = $CAMINHO_CONTAINER)

Para abrir no CloudCompare, use o .ply -- a versao do apt nao le .pcd:

    CloudCompare $DESTINO/$NOME_PLY

O .ply foi gerado com -use_camera 0, entao nao aparecem os Scalar fields
"camera - scalex" / "camera - scaley" na importacao.
FIM

echo
ls -la "$DESTINO"
echo
echo "================================================================"
echo " Captura arquivada em:"
echo "   $DESTINO"
echo
echo " Para conferir agora:"
echo "   CloudCompare $DESTINO/$NOME_PLY"
echo
echo " O SLAM continua rodando. Pode seguir capturando e chamar este"
echo " script de novo -- cada execucao cria uma pasta nova."
echo "================================================================"
