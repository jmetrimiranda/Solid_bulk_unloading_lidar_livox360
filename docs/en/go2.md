# Unitree Go2 EDU integration

The Mid-360 is probably the most widely used lidar on research quadrupeds — Unitree itself sells the Go2 EDU Plus with one integrated. Installing it on your unit has three fronts.

## 1. Power — the critical point

| Source | Voltage | Usable? |
|---|---|---|
| Go2 battery | 28.8 V nominal · **33.6 V charged** | :material-close: above the 27 V ceiling |
| Expansion dock (XT30) | battery voltage | :material-close: same thing |
| Buck DC-DC 24–36 V → 12 V | 12 V | :material-check: **this one** |

!!! danger "Never wire the sensor straight to the XT30"
    The expansion output carries battery voltage. On a full charge that's ~33.6 V against
    the sensor's 27 V maximum. The damage is immediate.

The buck converter sits between the XT30 and the splitter cable. Spec: 24–36 V in, regulated 12 V out, **≥2 A**, ideally with a display or a lockable trimmer.

Before connecting the sensor, measure the buck output on V⎓: it must read a **stable +12.0x V**, with the robot on and at different battery charge levels.

## 2. Network

The sensor must move from the factory range (192.168.1.x) to the robot's internal network (**192.168.123.x**).

1. Connect the sensor to the PC as in the bench test
2. Open **Livox Viewer 2** and change the sensor IP to, say, `192.168.123.120`
3. Update `config/MID360s_config.json`:

```json
"host_ip" : "192.168.123.18",   // onboard computer (Orin) IP
"ip"      : "192.168.123.120"   // the sensor's new IP
```

The splitter's RJ45 goes into the expansion dock's Ethernet port.

## 3. Distributed ROS 2

With robot and laptop on the same network, DDS discovers topics on its own — no master to configure, unlike ROS 1.

**On the Orin (expansion dock):**

```bash
docker compose up -d
docker exec -it livox bash
ros2 launch livox_ros_driver2 msg_MID360s_launch.py   # no RViz
```

**On your laptop:**

```bash
export ROS_DOMAIN_ID=0        # same value on both machines
ros2 topic list               # /livox/lidar should appear
rviz2
```

!!! tip "If topics don't show up"
    Check: matching `ROS_DOMAIN_ID`; same subnet; `ROS_LOCALHOST_ONLY=0`; firewall open.
    On congested Wi-Fi a 200,000 pts/s cloud saturates easily — for remote debugging,
    decimate the cloud or record a bag instead.

The same Docker image builds on the Orin (arm64), since the `osrf/ros:humble-desktop` base is multi-arch.

## 4. Physical mounting

- Mount and cage: see [3D-printed mount](mount.md)
- 265 g is negligible against the Go2's payload
- Tilting the sensor slightly forward compensates the FOV asymmetry (−7° down)
- Zip-tie the cable along the robot's body: a loose cable on a quadruped becomes a snare
