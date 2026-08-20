# Overview

This guide follows a Livox Mid-360S from "just out of the box" to a live point cloud in RViz2 and the sensor mounted on the back of a Unitree Go2 EDU.

## Validation ladder

Each rung confirms one layer. When something fails, you know exactly where to look.

| # | Rung | How I know it passed |
|---|------|----------------------|
| 1 | Electrical | supply reads ~0.55 A at 12 V, mirror hums |
| 2 | Link | Ethernet port LEDs blinking |
| 3 | Network | `ping` replies under 2 ms |
| 4 | Driver | launch starts clean, topics appear |
| 5 | Data | `/livox/lidar` at 10 Hz, `/livox/imu` at 200 Hz |
| 6 | Visual | cloud painting the room in RViz2 |

## The sensor in numbers

| Item | Value |
|---|---|
| Field of view | 360° × 59° (−7° to +52°) |
| Point rate | 200,000 pts/s |
| Voltage | 9–27 V DC (recommended: 12 V) |
| Typical draw | ~6.5 W |
| Mass | ~265 g |
| Connector | M12 A-code, 12-pin, male |
| Mounting | 4× M3 holes, 5 mm deep |
| Factory IP | `192.168.1.1XX` (XX = last two digits of the serial number) |

## Already assembled? Go straight to the runbook

If the hardware is validated and you just want to capture a map today, skip ahead to
the **[Field runbook](runbook.md)**: checklist, power-up sequence, the four scripts
under `scripts/` and the troubleshooting table.

## Reading order

1. [Hardware and power](hardware.md) — what's in the box and how to energise it safely
2. [Bench test](bench.md) — multimeter, polarity, first power-up
3. [Docker + ROS 2 + RViz2](software.md) — image, network, driver, visualisation
4. [Coverage and scanning](coverage.md) — getting the most out of the sensor
5. [3D-printed mount](mount.md) — files and printing
6. [Go2 integration](go2.md) — power, network and distributed ROS
7. [FAST-LIO2 and SLAM](slam.md) — the next step
