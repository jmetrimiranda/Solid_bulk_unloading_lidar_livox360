# Docker + ROS 2 + RViz2

Everything runs inside a container: ROS 2 Humble, Livox SDK2 and `livox_ros_driver2`, all pre-built. Nothing is installed on the host except Docker.

## 1. Static IP on the PC

The sensor talks UDP to a host with a fixed IP. The driver's default is **192.168.1.5**.

```bash
nmcli device status          # find your ethernet interface name
sudo nmcli con add type ethernet ifname YOUR_IFACE con-name livox \
     ipv4.method manual ipv4.addresses 192.168.1.5/24
sudo nmcli con up livox
ip addr show YOUR_IFACE | grep inet
```

!!! tip "Coexisting with the Go2"
    If that interface already has a robot profile (`go2`, on 192.168.123.x), create the
    `livox` profile the same way. Only one is active at a time:
    `sudo nmcli con up livox` or `sudo nmcli con up go2`.

Confirm the network:

```bash
ping -c 4 192.168.1.195      # replace with your sensor's IP
```

## 2. Project layout

```text
Solid_bulk_unloading_lidar_livox360/
├── Dockerfile                     # Humble desktop + SDK2 + driver
├── docker-compose.yml             # host network, X11, mounted config
├── .devcontainer/devcontainer.json
├── config/MID360s_config.json     # sensor and host IPs
└── docs/                          # this site
```

## 3. Sensor configuration

In `config/MID360s_config.json`, two fields must match reality:

```json
"host_ip" : "192.168.1.5",     // (1)!
...
"ip" : "192.168.1.195",        // (2)!
```

1. The PC interface IP — exactly what you set in step 1
2. The sensor IP — from the last two digits of the serial number

The file is mounted over the one inside the image, so you edit on the host with no rebuild.

## 4. Build and start

```bash
docker compose build       # 5–15 min the first time
xhost +local:root          # allow the container to use your display
docker compose up -d
docker compose ps
```

!!! info "Why `network_mode: host`"
    The sensor sends UDP straight to the host IP on ports 56100–56501. With Docker's
    default isolated network the driver receives nothing at all.

## 5. Run

```bash
docker exec -it livox bash
ros2 launch livox_ros_driver2 rviz_MID360s_launch.py
```

This starts the driver **and** a pre-configured RViz2 (Fixed Frame `livox_frame`, cloud on `/livox/lidar`).

Driver only, headless (Raspberry Pi, Jetson):

```bash
ros2 launch livox_ros_driver2 msg_MID360s_launch.py
```

## 6. Verify the data

In a second terminal (`docker exec -it livox bash`):

```bash
ros2 topic list                  # /livox/lidar and /livox/imu
ros2 topic hz /livox/lidar       # ~10 Hz
ros2 topic hz /livox/imu         # ~200 Hz
ros2 topic echo /livox/imu --once
```

With the sensor still and level, the IMU should read `linear_acceleration.z ≈ 0.99` (gravity) with angular velocities near zero. It's the most direct proof the IMU is alive.

## 7. VS Code inside the container

Open the folder in VS Code with the **Dev Containers** extension → ++f1++ → *Dev Containers: Reopen in Container*. The integrated terminal is the container's shell, with C++, Python and the ROS extension configured.

## 8. Shutting down

```bash
# Ctrl+C in the launch terminal
docker compose down
```

Only then switch the supply off and unplug the M12. **Never unplug a powered sensor.**

---

## RViz2 on the host, with the NVIDIA GPU

!!! failure "RViz2 will not render inside this container — and pushing harder won't help"
    This was the most expensive discovery of the project. With the NVIDIA GPU exposed
    to the container (`nvidia-container-toolkit` installed, `capabilities: [gpu,
    graphics]`), RViz2 starts, reports `OpenGl version: 4.6` and shows
    `Global Status: Ok` — but the 3D viewport stays **completely black**. No Grid, no
    TF, no cloud.

    With `LIBGL_ALWAYS_SOFTWARE=1` it does draw, through llvmpipe
    (`OpenGl version: 4.5`), but at **1–4 FPS** — useless for walking around mapping.

    It is not OpenGL in general: `glxgears` runs at 33,000 FPS in that same container.
    It is specific to OGRE, RViz's rendering engine, and the likely cause is a missing
    compatible `libglvnd` in the `osrf/ros:humble-desktop` base image.

The fix is simple: **SLAM stays in the container, only RViz2 moves to the host**,
where the NVIDIA driver works with nothing in between. Measured result: ~31 FPS, with
the cloud at 10 Hz.

### 1. ROS 2 Humble on the host, via RoboStack

Ubuntu 26.04 (resolute) has no apt packages for Humble. Conda is the way:

```bash
# micromamba, if you don't have it yet
cd ~ && curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest \
  | tar -xvj bin/micromamba
mv bin/micromamba ~/.local/bin/ && micromamba shell init -s bash -r ~/micromamba

# full ROS 2 Humble environment (~2 GB)
micromamba create -n ros_humble -c conda-forge -c robostack-staging ros-humble-desktop -y
```

As a bonus, that environment ships `pcl_pcd2ply`, used to convert the maps.

### 2. Confirm the GPU really is the NVIDIA

```bash
glxinfo | grep -i "opengl renderer"
# OpenGL renderer string: NVIDIA GeForce RTX 5070 Laptop GPU/PCIe/SSE2
```

### 3. Open it

```bash
./scripts/02_rviz.sh
```

The script checks preconditions and delegates to `ros2/rviz_host.sh`, which exports
the RMW, the domain and the GPU variables, and opens RViz with the
`ros2/host_fastlio.rviz` config (Fixed Frame `camera_init`, cloud coloured by height,
30 s decay time).

The line that matters in the terminal:

```
[INFO] [rviz2]: OpenGl version: 4.6 (GLSL 4.6)
```

!!! success "4.6 is the card; 4.5 is software"
    If you see 4.5, something knocked out acceleration and you will feel it in the FPS.
    To confirm independently that the process is on the NVIDIA:

    ```bash
    grep -o "libGLX_nvidia[^ ]*" /proc/$(pgrep rviz2)/maps | sort -u
    ```

!!! danger "CycloneDDS on both sides, always"
    Host and container need the **same** middleware, or the cloud never arrives:

    ```bash
    export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
    ```

    The cruel part is that discovery works even with mismatched middlewares —
    `ros2 topic list` shows everything and `ros2 topic info` reports
    `Publisher count: 1` — yet not a single byte of data flows. See
    [FAST-LIO2 and SLAM](slam.md#running-live).

### What if I really want the GPU in the container?

`docker-compose.yml` carries the GPU reservation block commented out, along with the
variables the NVIDIA driver needs for **graphics** (not just compute):

```yaml
environment:
  - NVIDIA_VISIBLE_DEVICES=all
  - NVIDIA_DRIVER_CAPABILITIES=all      # 'all' includes graphics
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: all
          capabilities: [gpu, graphics, compute, utility]
```

`NVIDIA_DRIVER_CAPABILITIES` must include `graphics` — the default is only
`compute,utility`, and without it the container gets CUDA but still no OpenGL. Even so,
**in this project that did not fix the black viewport**. The block stays documented
because the approach does work on other base images.

!!! note "FAST-LIO2 does not need a GPU"
    It runs on CPU — it was designed for Jetson boards and drones. The GPU only
    accelerates RViz *rendering*.
