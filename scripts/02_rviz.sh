#!/usr/bin/env bash
#
# 02_rviz.sh — abre o RViz2 NATIVO no host, contra o SLAM que roda no container.
#
# Por que no host: o RViz2 dentro do container nao desenha nada com a GPU NVIDIA
# exposta (viewport preta, mesmo com Global Status: Ok) e cai para 1-4 FPS com
# LIBGL_ALWAYS_SOFTWARE=1. No host, com o driver NVIDIA nativo, roda a ~31 FPS.
#
# O trabalho pesado esta no ros2/rviz_host.sh do repositorio, que ja exporta o
# RMW, o dominio e as variaveis de GPU. Aqui so conferimos as pre-condicoes e
# delegamos, para nao manter duas copias das mesmas variaveis.
#
# Sem 'set -u' de proposito: o activate.d do ros-humble-ros-workspace le
# $CONDA_BUILD indefinido e mataria o script com nounset.
set -eo pipefail

# O script mora em <repo>/scripts/, entao o repositorio e o diretorio acima.
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(dirname "$AQUI")"
CONTAINER="livox"
RVIZ_HOST="$REPO/ros2/rviz_host.sh"
ENV_ROS="ros_humble"
MAMBA="${MAMBA_EXE:-$HOME/.local/bin/micromamba}"
MAMBA_RAIZ="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"

falha() { echo "ERRO: $*" >&2; exit 1; }

echo "== 1/3  verificando o ambiente ROS do host =="
[ -x "$MAMBA" ] || falha "micromamba nao encontrado em $MAMBA (instale-o ou exporte MAMBA_EXE)"
[ -d "$MAMBA_RAIZ/envs/$ENV_ROS" ] \
    || falha "ambiente '$ENV_ROS' nao encontrado em $MAMBA_RAIZ/envs. Recrie com:
    micromamba create -n $ENV_ROS -c conda-forge -c robostack-staging ros-humble-desktop -y"
[ -x "$MAMBA_RAIZ/envs/$ENV_ROS/bin/rviz2" ] || falha "rviz2 nao encontrado dentro do ambiente '$ENV_ROS'"
echo "ok: $MAMBA_RAIZ/envs/$ENV_ROS"

echo
echo "== 2/3  verificando o script do repositorio =="
[ -x "$RVIZ_HOST" ] || falha "nao encontrei (ou nao esta executavel) $RVIZ_HOST"
echo "ok: $RVIZ_HOST"

echo
echo "== 3/3  verificando se ha SLAM publicando =="
if ! docker ps --filter "name=^${CONTAINER}$" --format '{{.Names}}' 2>/dev/null | grep -q "^${CONTAINER}$"; then
    echo "AVISO: o container '$CONTAINER' nao esta de pe. O RViz vai abrir vazio."
    echo "       rode ./01_start.sh primeiro."
else
    # Colchetes no padrao para o grep nao casar com a propria linha de comando.
    VIVOS=$(docker exec "$CONTAINER" bash -lc \
        'ps -eo pid,cmd | grep -c "[f]astlio_mapping"' 2>/dev/null || echo 0)
    if [ "${VIVOS:-0}" -lt 1 ]; then
        echo "AVISO: o container esta de pe mas o FAST-LIO2 nao esta rodando."
        echo "       o RViz vai abrir com o Grid e nada mais. Rode ./01_start.sh."
    else
        echo "ok: FAST-LIO2 publicando"
    fi
fi

echo
echo "abrindo o RViz2 (feche a janela para encerrar)..."
echo "se a viewport ficar preta, confira no terminal a linha 'OpenGl version:'"
echo "-- 4.6 e a NVIDIA; 4.5 e o llvmpipe por software."
echo
exec "$RVIZ_HOST"
