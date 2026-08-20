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

??? danger "Black viewport in the container, even with `Global Status: Ok`"
    **Don't try to fix it — RViz2 does not render inside this container.**

    Exact symptom: RViz starts, reports `OpenGl version: 4.6`, the Displays panel shows
    `Global Status: Ok`, data is arriving, and the 3D viewport is completely black. No
    Grid, no TF, no cloud.

    OpenGL is not broken: `glxgears` runs at 33,000 FPS in that same container. It is
    specific to OGRE, RViz's engine, and the likely cause is a missing compatible
    `libglvnd` in the `osrf/ros:humble-desktop` base.

    **Fix:** run RViz on the host — `./scripts/02_rviz.sh`. See
    [Docker + ROS 2 + RViz2](software.md#rviz2-on-the-host-with-the-nvidia-gpu).

??? failure "RViz at 1–4 FPS"
    It is rendering in software (llvmpipe). Confirm on the terminal line:
    `OpenGl version: 4.5` is software, `4.6` is the NVIDIA.

    In the container that is what `LIBGL_ALWAYS_SOFTWARE=1` gets you — the only way to
    see anything in there, and useless for walking around mapping. On the host, if it
    drops to 4.5, check `__GLX_VENDOR_LIBRARY_NAME=nvidia` and the card's driver.

??? failure "RViz opens but only shows the Grid"
    The SLAM is not publishing, or is on a different middleware. Check, in this order:

    ```bash
    docker exec livox tail -20 /tmp/slam.log
    docker exec livox bash -lc 'ps -eo pid,cmd | grep "[f]astlio_mapping"'
    ```

    If the SLAM is up, the problem is almost certainly the RMW — see the next section.

??? tip "Orange `No tf data` warning with the bare driver"
    Expected when running **only the driver**, without FAST-LIO2. There is no TF tree,
    but the cloud arrives with `frame_id: livox_frame`, which is the Fixed Frame itself.
    With FAST-LIO2 running, the Fixed Frame becomes `camera_init`.

## SLAM and DDS

??? danger "`ros2 topic list` shows everything, but no data arrives"
    The full symptom: the topic list appears complete, `ros2 topic info
    /cloud_registered` reports `Publisher count: 1`, and yet `ros2 topic hz` prints
    nothing and RViz stays stuck on `Frame [camera_init] does not exist`.

    **Cause:** mismatched DDS middleware between host and container. With the default
    `rmw_fastrtps_cpp`, **discovery** works (it uses UDP multicast), but **data
    delivery** does not: Fast-DDS prefers the shared-memory transport, which depends on
    locks under `/tmp` — and `/tmp` is **not** shared with the container, not even with
    `network_mode: host` and `ipc: host`.

    It is not a version mismatch: both sides run the same Fast-DDS 2.6.11.

    **Fix:** CycloneDDS on both sides, always.

    ```bash
    export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
    ```

    The scripts under `scripts/` already do this. If you started something by hand,
    export it first.

??? failure "`ros2 topic hz /cloud_registered` reports ~20 Hz instead of 10"
    **Two SLAM instances** are running — two drivers fighting over the same sensor,
    publishing everything twice.

    This usually follows a `pkill -f` that killed the launcher and left the nodes
    orphaned. And there is a trap in there: `pkill -f fastlio_mapping` also matches the
    command line of the **shell running the pkill**, so it kills itself before finishing
    the list. Use the bracket pattern:

    ```bash
    docker exec livox bash -lc 'ps -eo pid,cmd | grep "[f]astlio_mapping"'
    ```

    **Fix:** `./scripts/04_stop.sh`, then `./scripts/01_start.sh`. The `01` refuses to
    start if an instance is already running.

??? warning "`docker compose up -d` killed the SLAM session that was running"
    Compose **recreates** the container whenever `docker-compose.yml` changed since it
    came up — and recreating kills the SLAM along with the accumulated map, which only
    exists in memory until someone calls `/map_save`.

    That is exactly why `01_start.sh` checks for a live session **before** any
    `compose up`. If you bring it up by hand, check first.

## Saving the map

??? danger "I pressed ++ctrl+c++ and there's no `.pcd`"
    ++ctrl+c++ **does not save**. Despite `pcd_save_en: true` in the YAML, the block
    that accumulates `pcl_wait_save` is commented out in the FAST-LIO source (ROS2
    branch).

    The only path is the `/map_save` service, called while the launch is **still
    running**. A map not saved before ++ctrl+c++ is gone — there is no recovery.

    Use `./scripts/03_save_map.sh`.

??? failure "CloudCompare: `unhandled file extension 'pcd'`"
    The apt build cannot read `.pcd`. Convert to `.ply`:

    ```bash
    micromamba run -n ros_humble pcl_pcd2ply -format 1 -use_camera 0 \
        mapas/mapa.pcd mapas/mapa.ply
    ```

    `03_save_map.sh` does this automatically.

??? tip "Two `camera - scalex` / `camera - scaley` warnings on import"
    Scalar fields `pcl_pcd2ply` writes by default. Harmless. To avoid them, convert with
    `-use_camera 0`; on already-converted files, delete both fields in CloudCompare's
    import dialog.

??? failure "`pcl_pcd2ply: command not found` inside the container"
    `pcl-tools` is **not part of the image**. If it ever worked, someone installed it
    with `docker exec ... apt install` — and that is lost on the next `compose down`.

    Convert on the host: the `ros_humble` environment ships the binary alongside PCL
    1.15.

## Container

??? warning "I edited a file under `config/` and the container doesn't see the change"
    `sed -i` does **not** edit in place: it writes a new file and renames it over the
    old one. The bind mount keeps pointing at the **old inode**, so the container goes
    on reading the stale contents.

    **Fix:**

    ```bash
    docker compose down && docker compose up -d
    ```

    Then confirm the change landed:

    ```bash
    docker exec livox grep <field> <path-inside-the-container>
    ```

??? warning "I installed a package in the container and it vanished"
    Expected. The container is ephemeral: `docker exec ... apt install` survives only
    until the next `compose down` or recreate. To make it permanent, the package has to
    go into the `Dockerfile` and the image must be rebuilt.
