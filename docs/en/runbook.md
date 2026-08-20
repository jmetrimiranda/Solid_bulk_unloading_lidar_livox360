# Field runbook

Operating procedure for capturing a 3D map with the Mid-360S, from cable to point
cloud open in CloudCompare. Written to be followed under pressure, without rereading
the rest of the guide.

Every command runs from `scripts/`, in numerical order:

| Script | What it does |
|---|---|
| `01_start.sh` | network, container and SLAM |
| `02_rviz.sh` | RViz2 on the host, native GPU |
| `03_save_map.sh` | saves the map, converts it and archives the capture |
| `04_stop.sh` | stops the SLAM and takes the container down |

!!! danger "The two rules that cost the most"
    **The map is not saved on ++ctrl+c++.** Only the `/map_save` service writes it,
    and it must be called while the SLAM is still running. See
    [Saving the map](#4-save-and-convert-the-map).

    **RViz2 does not run inside the container.** With the GPU exposed the viewport
    stays black; in software mode it drops to 1–4 FPS. Visualization goes on the host.

## How the system is wired

| Component | Where it runs | Publishes |
|---|---|---|
| `livox_ros_driver2` | container `livox` | `/livox/lidar` (CustomMsg), `/livox/imu` |
| FAST-LIO2 | container `livox` | `/cloud_registered`, `/Odometry`, `/path`, `/Laser_map`, TF `camera_init`→`body` |
| RViz2 | **host**, micromamba `ros_humble` | — |

SLAM runs in the container; only visualization moves to the host, where the NVIDIA
driver works. The two talk over DDS, because the container uses `network_mode: host`.

Fixed addresses: sensor at `192.168.1.195`, host at `192.168.1.5`, interface
`enx0c3796dc8be5`, NetworkManager profile `livox`.

---

## 1. Field checklist

Before leaving:

- [ ] Livox Mid-360S sensor
- [ ] 12 V bench supply (or 12 V battery with regulator)
- [ ] Sensor M12 cable
- [ ] RJ45 cable
- [ ] Laptop with the Docker image built and the `ros_humble` environment installed
- [ ] Laptop charger
- [ ] Multimeter
- [ ] Metal plate — doubles as base and heat spreader
- [ ] Tape or zip tie to secure the sensor
- [ ] Tape measure, to check map scale afterwards

Before powering up:

- [ ] No foam, cloth or plastic touching the sensor body
- [ ] At least 10 mm of clearance all around
- [ ] M12 polarity verified with the multimeter

---

## 2. Power up

Order matters: connectors first, power second.

1. Secure the sensor to the metal plate, aluminium body exposed to air.
2. Connect the **M12** to the sensor.
3. Connect the **RJ45** to sensor and laptop.
4. Set the supply **before enabling the output**: 12 V, current limit 2.5 A.
5. Verify polarity with the multimeter.
6. Only now enable the output.

### Supply readings

| Reading | Meaning | Action |
|---|---|---|
| 0.45–0.60 A, **C.V** lit | Normal operation | Proceed |
| Brief spike above 0.60 A at startup | Normal (inrush) | Proceed |
| **C.C** lit, stuck at 2.5 A, voltage collapsing | Short or reversed polarity | **Power off immediately**, check the M12 |
| 0.00 A with the output on | Open circuit — loose or broken cable | Power off, check connectors |

With `C.C` lit the supply is in constant-current mode: it gave up on 12 V to stay
under 2.5 A. That is never normal here.

!!! warning "The sensor needs air"
    The aluminium body **is** the heatsink. It gets warm, and that is expected. Never
    rest it on foam, cloth or any insulating surface while powered, and keep 10 mm of
    clearance around it. Too hot to touch: power down and improve ventilation first.

---

## 3. Capture

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./01_start.sh
```

The script checks the network profile, pings the sensor, brings the container up and
launches the SLAM. It ends with `SLAM no ar.` If the ping fails it tells you exactly
what to do — including the `sudo` command you have to run yourself.

In the log, `No point, skip this scan!` on the first lines is normal: those are the
frames arriving before the IMU finishes initializing. `IMU Initial Done` and
`Initialize the map kdtree` mean it locked on.

In another terminal:

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./02_rviz.sh
```

Wait for this line in the terminal:

```
[INFO] [rviz2]: OpenGl version: 4.6 (GLSL 4.6)
```

!!! success "4.6 is the NVIDIA GPU"
    If it says **4.5**, it is rendering in software and will crawl at 1–4 FPS. In the
    window, expect `Global Status: Ok`, a cloud coloured by height and ~31 FPS in the
    bottom-right corner.

To check the publishing rate at any time:

```bash
micromamba activate ros_humble
export ROS_DOMAIN_ID=0 RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
ros2 topic hz /cloud_registered
```

Expect `average rate: 10.0`. If you get ~20, two SLAM instances are running — stop
everything with `./04_stop.sh` and start over.

---

## 4. Save and convert the map

!!! danger "Run this while the SLAM is still up"
    The map only exists in the node's memory. After ++ctrl+c++ there is nothing left
    to save.

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./03_save_map.sh
```

The script calls the `/map_save` service, verifies the file was actually rewritten
just now, converts it to `.ply` and archives both under:

```
capturas/<date-time>/
├── mapa.pcd
├── mapa.ply
└── info.txt
```

Every run creates a new folder — nothing is overwritten. Call it as many times as you
like during a session; each call saves the map accumulated so far.

To open it:

```bash
CloudCompare capturas/<date-time>/mapa.ply
```

Always use the `.ply`: the apt build of CloudCompare cannot read `.pcd`.

---

## 5. Shut down

```bash
cd ~/Desktop/git_repositories/Solid_bulk_unloading_lidar_livox360/scripts
./04_stop.sh
```

If no capture has been archived since the SLAM started, the script warns you and asks
for confirmation — because stopping discards the map.

Then, reversing the physical assembly:

1. Turn off the **supply output**
2. Disconnect the **M12**
3. Disconnect the **RJ45**

Never disconnect anything with the supply on. Let the sensor cool in open air before
packing it.

---

## 6. How to walk for a good map

Plain FAST-LIO2 has **no loop closure**: it does not correct drift retroactively.
What goes in crooked, stays crooked.

- **Start still, 2–3 seconds.** The IMU needs to estimate its bias before you move.
  Walking off immediately ruins the initialization.
- **Walk slowly**, at an unhurried pace.
- **Avoid sharp turns.** Fast rotation is the biggest source of drift.
- **Keep the sensor steady**, at a constant height, without swinging.
- **Go through doorways and corners slowly.** Well-defined geometry is what anchors
  the estimate; a smooth corridor or an empty room is the worst case.
- **Close the loop**: walk back to the starting point the same way. Even without
  automatic correction, how far the end misses the start is your drift measurement.
- **Prefer several short captures over one long one.** Call `03_save_map.sh` at
  intermediate points; if the end drifts, the partials are still good.

Glass, water and polished metal degrade the estimate, as do open areas with nothing
nearby. Given the choice, start in an enclosed space with walls and corners.

---

## 7. Quick diagnosis

See [Troubleshooting](troubleshooting.md) for the full symptom → cause → action table,
including the DDS, GPU and map-saving failures that were expensive to track down.
