# =============================================================
# Livox Mid-360S + ROS 2 Humble + RViz2 + FAST-LIO2
# Base: Ubuntu 22.04 com ROS 2 Humble Desktop (já inclui RViz2)
# =============================================================
FROM osrf/ros:humble-desktop

ENV DEBIAN_FRONTEND=noninteractive

# Ferramentas de build, dependências do driver e do FAST-LIO2, utilitários de rede
RUN apt-get update && apt-get install -y --no-install-recommends \
    git cmake build-essential \
    python3-colcon-common-extensions python3-dev \
    libpcl-dev libeigen3-dev \
    ros-humble-pcl-conversions \
    ros-humble-pcl-ros \
    ros-humble-rosbag2 \
    ros-humble-rosbag2-storage-mcap \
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
RUN bash -c "source /opt/ros/humble/setup.bash && ./build.sh humble"

# ---------- FAST-LIO2 (branch ROS2) ----------
# Depende do livox_ros_driver2 já compilado acima: consome livox_ros_driver2/msg/CustomMsg.
WORKDIR /root/ws_livox/src
RUN git clone --depth 1 --recursive -b ROS2 https://github.com/hku-mars/FAST_LIO.git

WORKDIR /root/ws_livox
RUN bash -c "source /opt/ros/humble/setup.bash \
          && source /root/ws_livox/install/setup.bash \
          && colcon build --symlink-install --packages-select fast_lio \
             --cmake-args -DCMAKE_BUILD_TYPE=Release"

# Sourcing automático em todo shell interativo
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc \
 && echo "source /root/ws_livox/install/setup.bash" >> /root/.bashrc \
 && echo "export RCUTILS_COLORIZED_OUTPUT=1" >> /root/.bashrc

# Pasta onde os mapas .pcd e os bags ficam (montada do host pelo compose)
RUN mkdir -p /root/mapas

WORKDIR /root/ws_livox
CMD ["bash"]
