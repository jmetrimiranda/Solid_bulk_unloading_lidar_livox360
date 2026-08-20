#!/usr/bin/env bash
#
# 01_start.sh — sobe a captura: rede, container e SLAM.
#
# Sequencia: confere o perfil de rede do sensor -> pinga o sensor -> sobe o
# container -> dispara o FAST-LIO2 + driver Livox dentro dele.
#
# Sem 'set -u' de proposito: o activate.d do ros-humble-ros-workspace le
# $CONDA_BUILD indefinido e mataria o script com nounset.
set -eo pipefail

# O script mora em <repo>/scripts/, entao o repositorio e o diretorio acima.
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$AQUI")"
CONTAINER="livox"
SENSOR_IP="192.168.1.195"
PERFIL_REDE="livox"
LAUNCH="/root/projeto/ros2/fastlio_mid360s.launch.py"

# RMW_IMPLEMENTATION: CycloneDDS e OBRIGATORIO e precisa ser o MESMO no host e no
# container. Com o rmw_fastrtps_cpp padrao a descoberta funciona (ros2 topic list
# lista tudo) mas nenhum dado trafega -- o transporte de memoria compartilhada do
# Fast-DDS usa locks em /tmp, que nao e compartilhado com o container.
# ROS_DOMAIN_ID / ROS_LOCALHOST_ONLY: dominio 0 explicito nos dois lados, e
# localhost_only desligado para o trafego sair pela interface de rede.
RMW="rmw_cyclonedds_cpp"

falha() { echo "ERRO: $*" >&2; exit 1; }

echo "== 1/5  verificando o repositorio =="
[ -d "$REPO" ] || falha "repositorio nao encontrado em $REPO"
[ -f "$REPO/docker-compose.yml" ] || falha "docker-compose.yml nao encontrado em $REPO"
echo "ok: $REPO"

echo
echo "== 2/5  verificando a rede do sensor =="
if ! ping -c 1 -W 2 "$SENSOR_IP" > /dev/null 2>&1; then
    echo "sensor $SENSOR_IP nao respondeu ao ping."
    if nmcli -t con show --active 2>/dev/null | grep -q "^${PERFIL_REDE}:"; then
        echo "o perfil de rede '$PERFIL_REDE' JA esta ativo, entao o problema nao e o perfil."
        echo
        echo "verifique, nesta ordem:"
        echo "  - a fonte esta ligada e o LED do sensor aceso?"
        echo "  - o cabo RJ45 esta firme nas duas pontas?"
        echo "  - o M12 esta firme no sensor?"
        falha "sensor inacessivel em $SENSOR_IP"
    fi
    echo
    echo "o perfil de rede '$PERFIL_REDE' NAO esta ativo. Ative-o manualmente:"
    echo
    echo "    sudo nmcli con up $PERFIL_REDE"
    echo
    echo "(este script nao usa sudo de proposito). Depois rode o 01_start.sh de novo."
    exit 1
fi
IP_LOCAL=$(ip -4 -brief addr 2>/dev/null | awk '/192\.168\.1\./ {print $3; exit}')
echo "ok: sensor $SENSOR_IP responde  (host em ${IP_LOCAL:-?})"

echo
echo "== 3/5  verificando se ja existe sessao em andamento =="
command -v docker > /dev/null 2>&1 || falha "docker nao encontrado no PATH"
# Esta checagem vem ANTES do 'docker compose up -d' de proposito. O compose pode
# decidir RECRIAR o container (basta o docker-compose.yml ter mudado desde que ele
# subiu), e recriar mata o SLAM que estava rodando sem avisar -- junto com o mapa
# acumulado, que so existe na memoria do no ate alguem chamar o /map_save.
if docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$"; then
    # Colchetes no padrao para o grep nao casar com a propria linha de comando.
    JA_RODANDO=$(docker exec "$CONTAINER" bash -lc \
        'ps -eo pid,cmd | grep -E "[f]astlio_mapping|[l]ivox_ros_driver2_node" | wc -l' 2>/dev/null || echo 0)
    if [ "${JA_RODANDO:-0}" -gt 0 ]; then
        echo "ja existem $JA_RODANDO processo(s) do SLAM rodando no container."
        echo
        echo "subir uma segunda instancia faz DOIS drivers disputarem o mesmo sensor e"
        echo "publica tudo em dobro (o /cloud_registered vai para 20 Hz em vez de 10)."
        echo
        echo "se havia mapa em andamento, salve antes:  ./03_save_map.sh"
        echo "para comecar limpo:                       ./04_stop.sh && ./01_start.sh"
        falha "SLAM ja em execucao"
    fi
    echo "ok: container de pe, sem SLAM rodando"
else
    echo "ok: nenhum container em execucao"
fi

echo
echo "== 4/5  subindo o container =="
cd "$REPO"
docker compose up -d
docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' | grep -q "^${CONTAINER}$" \
    || falha "o container '$CONTAINER' nao subiu. Veja: docker compose logs"
echo "ok: container '$CONTAINER' de pe"

echo
echo "== 5/5  disparando o SLAM (driver Livox + FAST-LIO2) =="
docker exec -d "$CONTAINER" bash -lc \
    "export RMW_IMPLEMENTATION=$RMW ROS_DOMAIN_ID=0 ROS_LOCALHOST_ONLY=0 && \
     source /root/ws_livox/install/setup.bash && \
     ros2 launch $LAUNCH rviz:=false > /tmp/slam.log 2>&1"

echo "aguardando a inicializacao (o vies da IMU leva alguns segundos)..."
sleep 15

VIVOS=$(docker exec "$CONTAINER" bash -lc \
    'ps -eo pid,cmd | grep -E "[f]astlio_mapping|[l]ivox_ros_driver2_node" | wc -l' 2>/dev/null || echo 0)
if [ "${VIVOS:-0}" -lt 2 ]; then
    echo
    echo "--- ultimas linhas do log do SLAM ---"
    docker exec "$CONTAINER" bash -lc 'tail -20 /tmp/slam.log' 2>&1 || true
    falha "o SLAM nao subiu (esperava 2 processos, encontrei ${VIVOS:-0})"
fi

echo
echo "--- log do SLAM ---"
docker exec "$CONTAINER" bash -lc 'tail -6 /tmp/slam.log' 2>&1 || true

echo
echo "================================================================"
echo " SLAM no ar. Proximo passo:"
echo
echo "     ./02_rviz.sh        abre o RViz2 no host (GPU NVIDIA)"
echo
echo " Fique parado 2-3 s antes de comecar a andar, para a IMU"
echo " terminar de estimar o vies."
echo "================================================================"
