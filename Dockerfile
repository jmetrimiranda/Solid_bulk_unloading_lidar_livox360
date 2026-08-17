# =============================================================
# Livox Mid-360S + ROS 2 Humble + RViz2
# Base: Ubuntu 22.04 com ROS 2 Humble Desktop (já inclui RViz2)
# =============================================================
FROM osrf/ros:humble-desktop

ENV DEBIAN_FRONTEND=noninteractive

# Ferramentas de build, dependências do driver (PCL) e utilitários de rede
RUN apt-get update && apt-get install -y --no-install-recommends \
    git cmake build-essential \
    python3-colcon-common-extensions \
    libpcl-dev \
    ros-humble-pcl-conversions \
    ros-humble-rosbag2 \
    ros-humble-rmw-cyclonedds-cpp \
    iputils-ping iproute2 net-tools tcpdump nano \
    && rm -rf /var/lib/apt/lists/*

# ---------- Livox SDK2 (biblioteca base, exigida pelo driver) ----------
WORKDIR /opt
RUN git clone --depth 1 https://github.com/Livox-SDK/Livox-SDK2.git \
 && cmake -S Livox-SDK2 -B Livox-SDK2/build -DCMAKE_BUILD_TYPE=Release \
 && cmake --build Livox-SDK2/build -j"$(nproc)" \
 && cmake --install Livox-SDK2/build \
 && ldconfig

# ---------- livox_ros_driver2 (workspace ws_livox) ----------
RUN mkdir -p /root/ws_livox/src
WORKDIR /root/ws_livox/src
RUN git clone --depth 1 https://github.com/Livox-SDK/livox_ros_driver2.git

WORKDIR /root/ws_livox/src/livox_ros_driver2
# O build.sh do driver exige o nome da distro: "humble"
RUN bash -c "source /opt/ros/humble/setup.bash && ./build.sh humble"

# Sourcing automático em todo shell interativo
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc \
 && echo "source /root/ws_livox/install/setup.bash" >> /root/.bashrc

WORKDIR /root/ws_livox
CMD ["bash"]
