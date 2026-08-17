# How the sensor sees

## Firing the laser

The Mid-360S doesn't have a single laser pointing in a fixed direction. A set of emitters fires **905 nm** infrared pulses at a moving mirror, and the mirror throws each pulse in a different direction. What comes back is measured by time of flight: distance falls out of the delay between pulse and echo.

That's **200,000 points per second**. Each point carries range, direction and intensity (surface reflectivity).

## Field of view

![Vertical field of view](../assets/img/fov_vertical.svg){ width="100%" }

Worth clearing up a common confusion: **the vertical aperture is 59°, but it does not run from 0° to 59°**. It runs from **−7° to +52°** relative to the sensor's horizon. The 59° is the sum, not the interval.

| Axis | Coverage |
|---|---|
| Horizontal (azimuth) | full **360°** |
| Vertical (elevation) | **59°**, spanning **−7° to +52°** |

That asymmetry is the most important design fact about this sensor:

- **52° up** — plenty of sky and ceiling
- **7° down** — almost no nearby floor
- **83° blind** in a cone directly beneath it

Flat on a table, half the FOV goes to the ceiling and you can't see your own feet. Tilt the sensor **30–45° forward** and the fan drops onto the obstacles and the surface you actually care about.

!!! note "Minimum range"
    Objects closer than **10 cm** to the dome don't appear — they fall inside the
    time-of-flight dead zone.

## Non-repetitive scanning

![Scan accumulation](../assets/img/varredura_acumulo.svg){ width="100%" }

A traditional spinning lidar has "lines": it repeats exactly the same rings every revolution, and whatever falls between two rings is never seen. Livox does the opposite — **each frame paints a different trace**, and successive traces fill each other's gaps.

Two practical consequences:

**With the sensor still, time becomes density.** A single frame (0.1 s) looks sparse and disappointing. Twenty stacked frames (2 s) form a continuous surface. That's exactly what RViz2's **Decay Time** does — which is why raising it from 0.2 to 1–10 changes the scene so dramatically.

**With the sensor moving, SLAM is what builds the scene.** Stacking frames from a moving sensor without estimating pose only produces smear.

## Reference frame

![Reference frames](../assets/img/referenciais.svg){ width="100%" }

The driver publishes everything in **`livox_frame`**, with the origin at the sensor's optical centre and the standard ROS convention: **X forward, Y left, Z up**.

### Yes, you can change it — in three different ways

These are distinct mechanisms, and picking the wrong one is a common source of confusion.

=== "1. extrinsic_parameter"

    In `config/MID360s_config.json`. The driver applies rotation and translation **before** publishing: the points come out with modified coordinates.

    ```json
    "extrinsic_parameter" : {
      "roll":  0.0,
      "pitch": 35.0,
      "yaw":   0.0,
      "x": 0, "y": 0, "z": 0
    }
    ```

    Use it to compensate the mount's tilt so the cloud comes out level with the world.

=== "2. frame_id"

    In the launch file. This **only changes the label** on the message — no point moves.

    ```python
    {"frame_id": "lidar_link"}
    ```

    Useful for matching a URDF that already exists on your robot.

=== "3. TF (the ROS way)"

    The cloud stays in `livox_frame`, and you tell ROS where that frame sits relative to the robot. ROS converts on demand, for any consumer.

    ```bash
    # x y z yaw pitch roll  parent_frame  child_frame   (metres and radians)
    ros2 run tf2_ros static_transform_publisher \
        0.12 0 0.28 0 0.61 0 base_link livox_frame
    ```

    Or better, a fixed `<joint>` in the robot's URDF.

!!! tip "Which one to use"
    On a real robot, **TF**. It keeps a single source of truth about geometry, and every
    SLAM, navigation and visualisation package already knows how to query it.
    `extrinsic_parameter` is a handy bench shortcut; `frame_id` is just naming.

## Mapping everything around you

The sensor already covers 360° horizontally — what's missing to "map the whole area" isn't field of view, it's **pose**. Without knowing where the sensor is at each instant, there's no way to add two frames taken from different places.

Three strategies, simplest to most complete:

### A. Stationary sensor, accumulating

Good for a small room where the sensor can see everything from where it stands.

- Raise **Decay Time** to 5–10 s in RViz2
- Leave it still for a few seconds
- Limitation: anything behind furniture stays invisible, and the lower blind cone never resolves

### B. Sensor rotating on an axis

A servo or a slow turntable sweeps the blind cone across the environment. You gain coverage without SLAM, as long as you know the angle — publish it as a rotating TF and ROS accumulates correctly.

### C. Walking with SLAM — the real answer

This is how you map a corridor, a warehouse or a ship hold. **FAST-LIO2** fuses the IMU with the cloud, estimates pose per frame and stacks everything into one map. See [FAST-LIO2 and SLAM](slam.md).

A workflow that works well:

1. Record a bag first: `ros2 bag record /livox/lidar /livox/imu -o loop_01`
2. Walk slowly, no sharp turns, passing through doorways and corners
3. Close the loop: return to the start along the same path
4. Run SLAM against the bag, tuning parameters without depending on the hardware

!!! warning "Environments that fool SLAM"
    Straight smooth corridors, empty warehouses, tunnels: little geometric variation
    along the direction of travel makes the estimate slide longitudinally. Doorways,
    beams, corners and equipment are what anchor it. If the map "stretches", that's why.
