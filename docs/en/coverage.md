# Coverage and scanning

## What you can't change

The field of view is hardware: **360° horizontal × 59° vertical (−7° to +52°)**. No parameter widens it.

Note the asymmetry: **52° up, only 7° down**. Sitting flat on a table, the sensor wastes half its FOV on the ceiling and leaves a blind cone right below. That asymmetry is the single most important mounting decision.

## Non-repetitive scanning

Unlike a spinning lidar, each Livox frame paints a **different** trace. Coverage grows with integration time: one frame looks sparse, ten stacked frames form a dense surface.

Practical consequence: **when the sensor is still, time becomes density**. When it moves, SLAM is what builds the scene.

## RViz2 settings

| Parameter | Default | Suggested | Effect |
|---|---|---|---|
| **Decay Time** | 0.2 | 1–10 | accumulates frames; the biggest perceptual change |
| **Size (m)** | 0.01 | 0.02–0.03 | bigger points, readable scene |
| **Color Transformer** | Intensity | AxisColor | colours by height: separates floor, wall, object |
| **Style** | Flat Squares | Points | faster when FPS drops |

!!! warning "High Decay Time only works with a stationary sensor"
    Without SLAM everything is published in the sensor frame. Move it and the whole
    room "swims" — accumulation turns to smear.

## Driver parameters

In the launch file (`launch_ROS2/*.py`):

| Parameter | Default | Why change it |
|---|---|---|
| `publish_freq` | 10.0 | At 2.0 each message carries ~5× more points. Much richer frames, less responsive. Good for static inspection, bad for SLAM. |
| `xfer_format` | 0 | 0 = PointCloud2 (default, universally compatible). 1 = Livox custom format, required by some SLAM packages. |
| `multi_topic` | 0 | 1 publishes one topic per sensor when you have several. |

In `config/MID360s_config.json`:

| Field | Effect |
|---|---|
| `pattern_mode` | 0 = non-repetitive scanning (default, best accumulated coverage) |
| `pcl_data_type` | 1 = 32-bit cartesian (default) |
| `extrinsic_parameter` | roll/pitch/yaw and x/y/z applied by the driver — handy to compensate mounting tilt in software |

## Scanning corridors

For a corridor, warehouse or ship hold, three decisions matter more than any parameter:

**1. Mounting tilt.** Flat, the upper 52° go to the ceiling. Tilt the sensor **30–45° forward** and the fan drops onto the floor ahead — where the obstacles and the surface you want to measure actually are. Put the real mounting `pitch` into `extrinsic_parameter` so the driver returns the cloud already in the right frame.

**2. Height.** The higher the mount, the further the lower blind cone sits from your feet. On top of the robot already solves most of it.

**3. Motion + SLAM.** A corridor is a classic mapping problem: coverage comes from walking, not from waiting. Without SLAM you have loose frames; with FAST-LIO2 they become one map. See [FAST-LIO2 and SLAM](slam.md).

!!! tip "Corridors are hostile to SLAM"
    A straight, smooth corridor offers little geometric variation along the direction of
    travel — the estimate slides longitudinally. Doorways, corners, fire extinguishers and
    beams are what anchor it. Walk slowly and avoid sharp turns.

## What degrades the cloud

| Situation | Symptom |
|---|---|
| Mirrors and glass | ghost points behind the surface |
| Matte black surfaces | sparse or empty region |
| Dust and fog | false points near the sensor |
| Object closer than 10 cm | below minimum range, doesn't appear |
| Dirty dome | noisy cloud in all directions |
