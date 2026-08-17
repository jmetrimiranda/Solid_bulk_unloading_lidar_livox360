# Troubleshooting

## Electrical

??? failure "0.000 A and no hum"
    Open circuit — nothing is flowing. No rush, this isn't dangerous.

    Look in this order: clip biting insulation instead of copper; loose jaw; M12 ring not
    fully tightened; wire broken inside the insulation.

    **Quick diagnosis:** measure voltage at the clip jaws. 12 V there → the problem is
    downstream (clip → sensor). 0 V there → upstream (supply terminals).

??? danger "C.C on, stuck at 2.5 A, voltage collapsing"
    Short or reversed polarity. **Power down within seconds.**

    Then redo the continuity and polarity tests. If both pass and C.C returns, stop —
    suspicion shifts to internal damage.

??? danger "Burning smell or a hot part"
    Power down and **do not restart**. A smell means something is already damaged;
    restarting only makes it worse.

    Normal: a warm aluminium body. Abnormal: too hot to touch comfortably, or warm wires
    and clips.

## Network

??? failure "`ping` doesn't reply"
    ```bash
    ip addr show YOUR_IFACE      # does the PC actually have 192.168.1.5?
    ```

    If the IP isn't there, the profile never came up — the ping leaves via the default
    route and gets lost. Typical symptom: `Time to live exceeded` from an IP that isn't
    the sensor's.

    Also check: cable straight into the PC, no router in between; sensor powered; correct
    last two digits of the serial number.

??? failure "`Destination Host Unreachable`"
    The network is configured but nobody answers at that address. Most likely the sensor
    IP isn't what you calculated — re-read the label.

## Driver

??? failure "Driver starts but RViz stays empty"
    - Fixed Frame must be `livox_frame`
    - Confirm you edited the config **mounted by compose** and restarted the launch
    - `ros2 topic hz /livox/lidar` — no rate means the problem is upstream of RViz

??? failure "Connection or handshake errors"
    - `host_ip` must be **exactly** the PC interface IP
    - Firewall blocking UDP 56100–56501
    - Livox Viewer 2 open at the same time, competing for the sensor
    - Two driver instances running: only one at a time

## RViz2

??? failure "RViz won't open, or black screen"
    - Did you run `xhost +local:root` this session?
    - Uncomment `LIBGL_ALWAYS_SOFTWARE=1` in `docker-compose.yml`
    - With NVIDIA: install `nvidia-container-toolkit` and uncomment `gpus: all`

??? tip "`libGL error: failed to load driver: nouveau` messages"
    Common on hybrid-GPU machines and harmless if RViz still opens — it fell back to
    software rendering.

??? tip "Orange `No tf data` warning"
    Expected. No TF tree is published, but the cloud arrives with `frame_id: livox_frame`,
    which is the Fixed Frame itself. That's why PointCloud2 shows `Status: Ok`.

??? failure "FPS collapsed"
    Rendering, not the sensor — the cloud is still at 10 Hz. Reduce **Size (m)**, lower
    **Decay Time**, or switch **Style** to `Points`.
