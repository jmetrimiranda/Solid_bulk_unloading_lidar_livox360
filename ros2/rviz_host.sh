#!/usr/bin/env bash
#
# Abre o RViz2 NATIVO no host (GPU NVIDIA) contra o FAST-LIO2 que roda no container.
#
# Porque existe: o RViz2 dentro do container nao desenha nada com a GPU exposta
# (viewport preta) e cai para 1-4 FPS com LIBGL_ALWAYS_SOFTWARE=1. O SLAM continua
# no container; so a visualizacao sai para o host, onde o driver NVIDIA funciona.
# A ponte entre os dois e o proprio DDS -- o container usa network_mode: host.
#
# Uso:
#   ./ros2/rviz_host.sh              # abre com a config host_fastlio.rviz
#   ./ros2/rviz_host.sh outra.rviz   # abre com outra config
#
set -eo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${1:-$AQUI/host_fastlio.rviz}"

# --- ambiente conda com ROS 2 Humble (RoboStack) ---
# Sem 'set -u' de proposito: o activate.d do ros-humble-ros-workspace le
# $CONDA_BUILD sem definir, e com nounset o script morreria na ativacao.
export MAMBA_ROOT_PREFIX="${MAMBA_ROOT_PREFIX:-$HOME/micromamba}"
MICROMAMBA="${MAMBA_EXE:-$HOME/.local/bin/micromamba}"
eval "$("$MICROMAMBA" shell hook -s bash)"
micromamba activate ros_humble

# --- DDS: precisa bater com o container ---
export ROS_DOMAIN_ID=0
export ROS_LOCALHOST_ONLY=0
# CycloneDDS e OBRIGATORIO nos dois lados. Com o rmw_fastrtps_cpp padrao a
# descoberta ate funciona (ros2 topic list lista tudo), mas nenhum dado trafega:
# host e container tem o mesmo Fast-DDS 2.6.11, porem o transporte de memoria
# compartilhada depende de locks em /tmp, que NAO e compartilhado com o container.
# O container precisa subir com este mesmo RMW exportado.
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp

# --- GPU: forca a NVIDIA mesmo em setups hibridos ---
export __NV_PRIME_RENDER_OFFLOAD=1
export __GLX_VENDOR_LIBRARY_NAME=nvidia
# Qt sob XWayland: o RViz/OGRE renderiza via GLX, nao via Wayland nativo.
export QT_QPA_PLATFORM=xcb

echo "ROS_DISTRO=$ROS_DISTRO  ROS_DOMAIN_ID=$ROS_DOMAIN_ID  config=$CONFIG"
exec rviz2 -d "$CONFIG"
