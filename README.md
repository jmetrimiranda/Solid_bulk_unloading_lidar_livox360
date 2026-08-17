# Solid bulk unloading — Livox Mid-360S

Livox Mid-360S + ROS 2 Humble + RViz2 in Docker, plus a 3D-printed mount for the Unitree Go2 EDU.
Full bilingual documentation (PT/EN) in `docs/`.

## Quick start

```bash
# 1. Static IP on the PC (adjust the interface name)
sudo nmcli con add type ethernet ifname YOUR_IFACE con-name livox \
     ipv4.method manual ipv4.addresses 192.168.1.5/24
sudo nmcli con up livox

# 2. Sensor IP = 192.168.1.1XX, XX = last two digits of the serial number
ping -c 4 192.168.1.195
sed -i 's/"192.168.1.100"/"192.168.1.195"/' config/MID360s_config.json

# 3. Build and run
docker compose build
xhost +local:root
docker compose up -d
docker exec -it livox bash
ros2 launch livox_ros_driver2 rviz_MID360s_launch.py
```

Expected: `/livox/lidar` at 10 Hz, `/livox/imu` at 200 Hz.

## Documentation site

```bash
pip install -r requirements.txt
mkdocs serve          # http://127.0.0.1:8000
mkdocs gh-deploy      # publish to GitHub Pages
```

Pushing to `main` publishes automatically via `.github/workflows/docs.yml`.

## Layout

```text
.
├── Dockerfile                   # ROS 2 Humble + Livox SDK2 + livox_ros_driver2
├── docker-compose.yml           # host network, X11, mounted config
├── .devcontainer/               # VS Code "Reopen in Container"
├── config/MID360s_config.json   # sensor and host IPs
├── hardware/                    # 3D-printable mount (.scad + .stl)
├── docs/                        # MkDocs Material site (PT + EN)
└── mkdocs.yml
```

## Safety notes

- Sensor accepts **9–27 V DC**; use **12 V**. 5 V won't start it.
- **Never** wire it straight to the Go2 battery (28.8 V nominal, 33.6 V charged) — use a buck converter.
- Verify polarity with a multimeter before energising. See `docs/en/bench.md`.

## License

Documentation and 3D models: MIT. `livox_ros_driver2` and Livox SDK2 keep their own licences.
