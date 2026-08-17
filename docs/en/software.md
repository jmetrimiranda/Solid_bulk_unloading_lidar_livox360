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
