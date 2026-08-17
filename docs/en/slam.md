# FAST-LIO2 and SLAM

!!! warning "What this project does **not** do yet"
    The Docker image in this repository ships only the **Livox SDK2** and
    **`livox_ros_driver2`** — the driver that publishes `/livox/lidar` and `/livox/imu`.
    **FAST-LIO2 is not included.** Without it, every frame is published in the sensor
    frame and nothing accumulates into a map.

## Why the room "swims" when you move the sensor

Without SLAM, the only frame that exists is `livox_frame`, attached to the sensor itself. Move it and everything around appears to rotate while it sits still at the centre. Not a bug — it's the absence of a pose estimate.

Fixing that is exactly the job of a LIO (*Lidar-Inertial Odometry*) algorithm: fuse the IMU with the cloud to work out where the sensor is, and only then stack frames into a single map.

## What to install

| Package | Purpose |
|---|---|
| **FAST-LIO2** | the de facto standard for Livox; lightweight, runs on Jetson |
| **Point-LIO** | better under aggressive motion and fast rotation |
| **FAST-LIO-SAM** | FAST-LIO2 plus loop closure (large maps) |

All of them consume exactly the two topics you already have: `/livox/lidar` and `/livox/imu`.

## Integration sketch

In the `Dockerfile`, after the driver:

```dockerfile
# FAST-LIO2 dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    libeigen3-dev ros-humble-pcl-ros && rm -rf /var/lib/apt/lists/*

WORKDIR /root/ws_livox/src
RUN git clone --recursive https://github.com/hku-mars/FAST_LIO.git
WORKDIR /root/ws_livox
RUN bash -c "source /opt/ros/humble/setup.bash && \
             source install/setup.bash && \
             colcon build --symlink-install --packages-select fast_lio"
```

!!! note "Check compatibility first"
    FAST-LIO2 started on ROS 1 and was ported to ROS 2 later; package name, correct
    branch and expected topic format (`xfer_format`) vary between forks. Check the
    current repository before freezing your `Dockerfile` — some forks require
    `xfer_format: 1` (Livox custom format) rather than PointCloud2.

## Typical configuration

The FAST-LIO2 config needs to know:

| Field | Value for the Mid-360S |
|---|---|
| `lid_topic` | `/livox/lidar` |
| `imu_topic` | `/livox/imu` |
| `lidar_type` | Livox (AVIA/MID-360, depending on the fork) |
| `scan_line` | 4 |
| `blind` | 0.5 (drops points too close in) |
| `extrinsic_T` / `extrinsic_R` | IMU → lidar transform, from the sensor manual |

## Recommended workflow

1. **Record a bag first.** Running SLAM live while still debugging the mount adds two unknowns together.

    ```bash
    ros2 bag record /livox/lidar /livox/imu -o corridor_01
    ```

2. Run FAST-LIO2 against the bag, tuning parameters without the hardware
3. Only then take it live on the robot

!!! tip "Environments that break SLAM"
    Straight smooth corridors, empty warehouses and tunnels give little geometric
    anchoring along the direction of travel — the estimate slides. Doorways, corners,
    beams and equipment are what save it. Walk slowly, avoid sharp turns.
