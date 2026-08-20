# Solid bulk unloading — Livox Mid-360S

Livox Mid-360S + ROS 2 Humble + FAST-LIO2 in Docker, RViz2 on the host, plus a
3D-printed mount for the Unitree Go2 EDU. Full bilingual documentation (PT/EN) in `docs/`.

## Capturing a map (day-to-day)

Four scripts, in order. The full procedure — checklist, power-up sequence,
troubleshooting — is in the [field runbook](docs/en/runbook.md)
([português](docs/pt/runbook.md)).

```bash
cd scripts
./01_start.sh        # network, container, SLAM
./02_rviz.sh         # RViz2 on the host, NVIDIA GPU
./03_save_map.sh     # /map_save + .ply, archived under capturas/<timestamp>/
./04_stop.sh         # stop SLAM, take the container down
```

Two things that are not obvious and cost real debugging time:

- **RViz2 does not render inside the container** — the viewport stays black with the
  GPU exposed, and crawls at 1–4 FPS in software. It runs on the host instead.
- **`Ctrl+C` does not save the map.** Only the `/map_save` service does, and only
  while the launch is still running.

## First-time setup

```bash
# 1. Static IP on the PC (adjust the interface name)
sudo nmcli con add type ethernet ifname YOUR_IFACE con-name livox \
     ipv4.method manual ipv4.addresses 192.168.1.5/24
sudo nmcli con up livox

# 2. Sensor IP = 192.168.1.1XX, XX = last two digits of the serial number
ping -c 4 192.168.1.195
sed -i 's/"192.168.1.100"/"192.168.1.195"/' config/MID360s_config.json

# 3. Build the image
docker compose build

# 4. ROS 2 Humble on the host, for RViz2 and the .pcd -> .ply conversion.
#    Ubuntu 26.04 has no apt packages for Humble, so RoboStack via conda it is (~2 GB).
micromamba create -n ros_humble -c conda-forge -c robostack-staging ros-humble-desktop -y
```

Bench check with the bare driver, before bringing SLAM into it:

```bash
docker compose up -d
docker exec -it livox bash -lc \
  "source /root/ws_livox/install/setup.bash && \
   ros2 launch livox_ros_driver2 msg_MID360s_launch.py"
```

> **Editing `config/` later?** `sed -i` writes a new file and renames it, so the bind
> mount keeps pointing at the old inode and the container never sees the change. Run
> `docker compose down && docker compose up -d`, then confirm with
> `docker exec livox grep <field> <path-inside-the-container>`.

Expected: `/livox/lidar` at 10 Hz, `/livox/imu` at 200 Hz. From then on, use the
scripts above — they set `RMW_IMPLEMENTATION=rmw_cyclonedds_cpp`, which is
**mandatory on both sides**: with the default Fast-DDS, discovery works but no data
crosses the container boundary.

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
├── ros2/                        # FAST-LIO2 launch, host RViz config + launcher
├── scripts/                     # 01_start / 02_rviz / 03_save_map / 04_stop
├── capturas/                    # saved maps, one folder per capture (gitignored)
├── docs/                        # MkDocs Material site (PT + EN)
└── mkdocs.yml
```

## Safety notes

- Sensor accepts **9–27 V DC**; use **12 V**. 5 V won't start it.
- **Never** wire it straight to the Go2 battery (28.8 V nominal, 33.6 V charged) — use a buck converter.
- Verify polarity with a multimeter before energising. See `docs/en/bench.md`.

## License

Documentation and 3D models: MIT. `livox_ros_driver2` and Livox SDK2 keep their own licences.
