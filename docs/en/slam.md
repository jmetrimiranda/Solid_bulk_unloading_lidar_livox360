# FAST-LIO2 and SLAM

The driver alone delivers loose frames in the sensor frame. **FAST-LIO2** fuses the IMU with the cloud, estimates pose per frame and stacks everything into a single map — turning "a 3D photo from where the sensor stands" into "a map of the whole environment".

!!! success "Already included"
    The Docker image in this repository builds FAST-LIO2 (branch `ROS2`) alongside the
    driver. Nothing to install separately.

## The detail that breaks everything if missed

FAST-LIO2 with `lidar_type: 1` subscribes to **`livox_ros_driver2/msg/CustomMsg`**, not `PointCloud2`. That means the driver must run with **`xfer_format: 1`**.

The `rviz_MID360s_launch.py` launch you've used so far publishes `xfer_format: 0` (PointCloud2) — great for RViz, useless for FAST-LIO2. Hence a dedicated launch:

```bash
ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py
```

It brings up the driver (already in CustomMsg) and FAST-LIO2. The `rviz:=false`
argument is the normal way to use it: RViz2 runs on the host, not in here — see
[Docker + ROS 2 + RViz2](software.md#rviz2-on-the-host-with-the-nvidia-gpu).

## Running live

The short path is the [field runbook](runbook.md), which wraps everything in four
scripts. What they do underneath:

```bash
sudo nmcli con up livox          # on the host
docker compose up -d

# SLAM in the container, NO RViz -- the RMW is mandatory, see the warning below
docker exec -d livox bash -lc \
  "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp && \
   source /root/ws_livox/install/setup.bash && \
   ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py rviz:=false"

# visualization on the HOST, not in the container
./scripts/02_rviz.sh
```

!!! danger "CycloneDDS is mandatory on both sides"
    With the default `rmw_fastrtps_cpp`, **discovery** works — `ros2 topic list` shows
    everything and `ros2 topic info` reports `Publisher count: 1` — but **no data
    flows**, and RViz stays stuck on `Frame [camera_init] does not exist`.

    It is not a version mismatch: host and container run the same Fast-DDS 2.6.11. It
    is the shared-memory transport, which relies on locks under `/tmp` — and `/tmp` is
    not shared with the container, not even with `network_mode: host` and `ipc: host`.

What changes on screen: a **`camera_init`** frame (the world) now exists alongside `livox_frame`. The cloud stops swimming when you move the sensor — the sensor moves, the map stays put. That's your proof the SLAM is converging.

Useful arguments:

| Argument | Purpose |
|---|---|
| `rviz:=false` | **the normal mode** — RViz2 runs on the host, not in the container |
| `driver:=false use_sim_time:=true` | run against a recorded bag, no hardware |

## Recommended workflow: record first, process later

Debugging the mount and the SLAM at once adds two unknowns together. Record the bag with the plain driver (in CustomMsg) and process it as many times as you like:

```bash
# terminal 1 — driver only, CustomMsg
ros2 launch livox_ros_driver2 msg_MID360s_launch.py

# terminal 2 — record
cd /root/mapas
ros2 bag record /livox/lidar /livox/imu -o room_01
```

Later, with no sensor attached:

```bash
# terminal 1
ros2 launch /root/projeto/ros2/fastlio_mid360s.launch.py driver:=false use_sim_time:=true

# terminal 2
ros2 bag play /root/mapas/room_01 --clock
```

Now you can tune `filter_size_surf`, `point_filter_num` and friends and see the effect on the same run.

## How to walk for a good map

1. **Start still** for 2–3 seconds: the filter needs to initialise IMU bias with the sensor motionless.
2. **Walk slowly**, at a relaxed pace.
3. **Avoid sharp turns** — fast rotation is what degrades the estimate most.
4. **Pass doorways, corners and furniture**: geometric variation is what anchors pose.
5. **Close the loop**: return to the start along the same path. The misalignment on return is your drift measurement.

!!! warning "Environments that fool SLAM"
    Straight smooth corridors, empty warehouses, tunnels: little geometric variation along
    the direction of travel makes the estimate slide and the map "stretch". Plain FAST-LIO2
    has **no loop closure** — for large maps consider FAST-LIO-SAM or Point-LIO.

## Saving the map

!!! danger "++ctrl+c++ does NOT save the map"
    Despite `pcd_save_en: true` in the YAML, the block that accumulates
    `pcl_wait_save` is **commented out in the FAST-LIO source** (ROS2 branch). Stopping
    the launch discards the map: it only ever lived in the node's memory.

The only path that actually writes is the **`/map_save`** ROS service, called while
the launch is **still running**:

```bash
docker exec livox bash -lc \
  "export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp && \
   source /root/ws_livox/install/setup.bash && \
   ros2 service call /map_save std_srvs/srv/Trigger"
```

Expected reply:

```
response:
std_srvs.srv.Trigger_Response(success=True, message='Map saved.')
```

It writes to `map_file_path` — `/root/mapas/mapa.pcd` in the container,
`./mapas/mapa.pcd` on the host. Each call **overwrites** the previous file.

In practice, use the script, which also converts and archives each capture into a
timestamped folder:

```bash
./scripts/03_save_map.sh
```

### Converting to .ply

!!! failure "The apt build of CloudCompare cannot open `.pcd`"
    It replies `unhandled file extension 'pcd'`. Convert first.

The conversion runs **on the host**, not in the container: `pcl-tools` is not part of
the Docker image, and anything installed with `docker exec apt install` is lost on the
next `compose down`. The micromamba `ros_humble` environment already ships
`pcl_pcd2ply` alongside PCL 1.15:

```bash
micromamba run -n ros_humble pcl_pcd2ply -format 1 -use_camera 0 \
    mapas/mapa.pcd mapas/mapa.ply
```

!!! tip "`-use_camera 0` saves you an annoyance"
    Without it the `.ply` carries `camera - scalex` and `camera - scaley` fields, which
    show up as useless Scalar fields on CloudCompare import and raise two warnings. For
    older files, delete both fields in the import dialog.

## Published topics

| Topic | Contents |
|---|---|
| `/Odometry` | estimated sensor pose (`nav_msgs/Odometry`) |
| `/path` | accumulated trajectory |
| `/cloud_registered` | current frame's cloud, already in world frame |
| `/cloud_registered_body` | the same cloud in body frame |
| `/Laser_map` | accumulated global map |

## Tuning worth knowing

In `config/mid360s_fastlio.yaml` (mounted from the host, editable without a rebuild):

| Parameter | Effect |
|---|---|
| `point_filter_num` | 3 → 1 uses every point: denser map, far more CPU |
| `filter_size_surf` | 0.5 → 0.2 gives a finer map indoors |
| `dense_publish_en` | `true` publishes the dense global cloud — prettier, heavier |
| `blind` | ignores nearby points; raise it if the mount shows up in the cloud |
| `extrinsic_T` / `extrinsic_R` | IMU→lidar extrinsics; estimated online with `extrinsic_est_en: true` |
