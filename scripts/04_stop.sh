#!/usr/bin/env bash
#
# 04_stop.sh — encerra o SLAM e derruba o container.
#
# ATENCAO: nao salva mapa. O Ctrl+C (e este script) NAO gravam o .pcd -- o bloco
# que faria isso esta comentado no fonte do FAST-LIO. Se voce ainda nao rodou o
# 03_save_map.sh, o mapa acumulado se perde aqui. O script avisa antes.
#
# Sem 'set -u' de proposito: o activate.d do ros-humble-ros-workspace le
# $CONDA_BUILD indefinido e mataria o script com nounset.
set -eo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$AQUI")"
CONTAINER="livox"
CAPTURAS="${LIDAR_CAPTURAS:-$REPO/capturas}"

# -s / --sim pula a confirmacao de mapa nao salvo (para uso em automacao).
# Escrito como 'if' e nao como 'A || B && C': sob set -e, aquela forma sai do
# script quando nenhum argumento e passado, porque o encadeamento todo da != 0.
SEM_PERGUNTAR=0
if [ "${1:-}" = "-s" ] || [ "${1:-}" = "--sim" ]; then
    SEM_PERGUNTAR=1
fi

falha() { echo "ERRO: $*" >&2; exit 1; }

# Avisa se o SLAM esta rodando ha mais tempo do que a captura mais recente, ou
# seja: rodou uma sessao inteira e ninguem chamou o 03_save_map.sh. Encerrar aqui
# joga o mapa fora, porque o Ctrl+C nao grava nada.
alerta_mapa_nao_salvo() {
    local etimes captura_mais_nova agora inicio_slam
    etimes=$(docker exec "$CONTAINER" bash -lc \
        'ps -eo etimes,cmd | grep "[f]astlio_mapping" | awk "{print \$1}" | head -1' 2>/dev/null || echo "")
    [ -n "$etimes" ] || return 0          # SLAM nao esta rodando, nada a perder

    agora=$(date +%s)
    inicio_slam=$((agora - etimes))
    captura_mais_nova=0
    if [ -d "$CAPTURAS" ]; then
        for d in "$CAPTURAS"/*/; do
            [ -d "$d" ] || continue
            local m; m=$(stat -c %Y "$d" 2>/dev/null || echo 0)
            [ "$m" -gt "$captura_mais_nova" ] && captura_mais_nova=$m
        done
    fi

    [ "$captura_mais_nova" -gt "$inicio_slam" ] && return 0   # ja salvou nesta sessao

    echo
    echo "################################################################"
    echo " ATENCAO: o SLAM roda ha $((etimes / 60)) min e NENHUMA captura foi"
    echo " arquivada nesta sessao."
    echo
    echo " Encerrar agora DESCARTA o mapa. O Ctrl+C nao salva nada --"
    echo " o unico caminho e o ./03_save_map.sh, com o SLAM ainda no ar."
    echo "################################################################"
    echo
    [ "$SEM_PERGUNTAR" -eq 1 ] && { echo "(-s informado, seguindo mesmo assim)"; return 0; }
    if [ ! -t 0 ]; then
        echo "(sem terminal interativo, seguindo mesmo assim)"
        return 0
    fi
    read -r -p "Encerrar assim mesmo e perder o mapa? [s/N] " RESP
    case "$RESP" in
        s|S|sim|SIM) echo "ok, encerrando." ;;
        *) echo "abortado. Rode ./03_save_map.sh antes."; exit 1 ;;
    esac
}

if ! docker ps -a --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$"; then
    echo "o container '$CONTAINER' nem existe -- nada a encerrar."
    echo
    echo "Lembre assim mesmo: desligue a fonte ANTES de desconectar M12 e RJ45."
    exit 0
fi

if docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$"; then
    alerta_mapa_nao_salvo
fi

echo "== 1/3  encerrando o SLAM =="
if docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$"; then
    # Os colchetes no padrao sao essenciais: 'pkill -f fastlio_mapping' casaria
    # tambem com a linha de comando do proprio shell que roda o pkill, e ele se
    # mataria antes de terminar -- deixando nos orfaos publicando em dobro.
    # Coleta os PIDs primeiro e mata por numero, que e imune a isso.
    PIDS=$(docker exec "$CONTAINER" bash -lc \
        'ps -eo pid,cmd | grep -E "[f]astlio_mapping|[l]ivox_ros_driver2_node|[r]os2 launch" | awk "{print \$1}"' \
        2>/dev/null | tr '\n' ' ' || true)

    if [ -n "${PIDS// /}" ]; then
        echo "processos do SLAM: $PIDS"
        # SIGINT primeiro, para os nos fecharem sockets e arquivos com calma.
        docker exec "$CONTAINER" bash -lc "kill -INT $PIDS 2>/dev/null || true" || true
        sleep 5
        RESTOU=$(docker exec "$CONTAINER" bash -lc \
            'ps -eo pid,cmd | grep -E "[f]astlio_mapping|[l]ivox_ros_driver2_node" | awk "{print \$1}"' \
            2>/dev/null | tr '\n' ' ' || true)
        if [ -n "${RESTOU// /}" ]; then
            echo "insistindo com SIGKILL em: $RESTOU"
            docker exec "$CONTAINER" bash -lc "kill -9 $RESTOU 2>/dev/null || true" || true
            sleep 2
        fi
        echo "ok: SLAM encerrado"
    else
        echo "ok: nenhum processo do SLAM rodando"
    fi
else
    echo "container parado, nada a encerrar dentro dele"
fi

echo
echo "== 2/3  derrubando o container =="
[ -d "$REPO" ] || falha "repositorio nao encontrado em $REPO"
cd "$REPO"
docker compose down
echo "ok: container derrubado"

echo
echo "== 3/3  RViz2 no host =="
# O RViz roda fora do container e sobrevive ao compose down. Nao matamos a janela
# a forca: se ela ainda estiver aberta, o operador fecha no X.
if pgrep -f "[r]viz2 -d" > /dev/null 2>&1; then
    echo "o RViz2 ainda esta aberto no host. Feche a janela quando quiser --"
    echo "sem o SLAM publicando ele so mostra a ultima nuvem acumulada."
else
    echo "ok: nenhum RViz2 aberto"
fi

echo
echo "================================================================"
echo " DESLIGAMENTO FISICO -- nesta ordem:"
echo
echo "   1. desligue a saida da fonte (12 V)"
echo "   2. so entao desconecte o M12 do sensor"
echo "   3. por ultimo o RJ45"
echo
echo " Nunca desconecte com a fonte ligada."
echo " O sensor sai quente: o corpo de aluminio e o dissipador. Deixe"
echo " esfriar ao ar antes de guardar na maleta."
echo "================================================================"
