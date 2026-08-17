# 3D-printed mount

Three parts, one parametric file. Tuned for printing on a **Bambu Lab A1** (0.4 mm nozzle).

![Assembled](../assets/img/montado.png){ width="520" }

## Files

| File | What it is |
|---|---|
| [`gabarito.stl`](../assets/stl/gabarito.stl) | 2 mm test plate — **print this one first** |
| [`base.stl`](../assets/stl/base.stl) | plate: sensor on top, Go2 back underneath |
| [`gaiola.stl`](../assets/stl/gaiola.stl) | bumper ring on three posts |
| [`suporte_livox_go2.scad`](../assets/stl/suporte_livox_go2.scad) | parametric source (OpenSCAD) |

## Why start with the test plate

The STLs ship with **estimated** dimensions. The test plate (*gabarito*) is 2 mm thick, prints in ~5 minutes and costs almost no filament: hold it against the sensor's base and check that the four M3 holes line up without forcing.

Doesn't fit? Measure with calipers, correct the `.scad` and reprint only the test plate. Repeat until it matches — then print the base and cage.

```scad
furo_dx = 44;   // sensor M3 holes: centre to centre, X
furo_dy = 44;   // same, Y
corpo_d = 66;   // body diameter
altura_sensor = 62;
```

To export STL after editing: open in OpenSCAD, change `PECA` at the top, ++f6++ to render, ++f7++ to export.

## How the base matches the Go2

![Base, top view](../assets/img/base_topo.png){ width="480" }

The official Go2 back-load hole map shows hole rows at **58.00 and 74.00 mm** transverse spacing. The base uses **longitudinal slots** on those four lines (y = ±29 and y = ±37 mm): transverse position is locked by the drawing, longitudinal position stays free, so measurement error along the robot's body doesn't block assembly.

## Constraints the design respects

**Thermal.** The manual asks for ≥10 mm of air around it and recommends a flat metal base ≥3 mm thick with ≥10,000 mm² exposed. Plastic is an insulator: put a **3 mm aluminium plate (~100×100 mm)** between sensor and printed base. The base already has vent slots.

**No load on the sensor.** The cage transfers everything to the base; nothing rests on the sensor body.

**Optics.** The posts cross the field of view. Three 7 mm posts at 45 mm radius each block ~8° — about **7% of the 360°**. There is no way to protect the dome without that cost. What you can do:

- `poste_giro` — align one post with a direction that's already blind (rearward, over the robot body)
- `poste_d` — thin down to 5 mm (practical minimum in PETG)
- Print the base only, no cage

**Cable.** A 17 mm hole for the M12 exit and two 4.2 mm holes for a zip-tie strain relief.

## Printing on the Bambu Lab A1

| Setting | Value |
|---|---|
| Material | **PETG** (or ASA). Not PLA. |
| Nozzle / layer | 0.4 mm / 0.2 mm |
| Walls | 4 perimeters |
| Infill | 40% base, 60% cage |
| Supports | none |
| Brim | recommended on the cage (thin tall posts, moving bed) |
| Orientation | base and test plate flat; cage upright, as modelled |

!!! danger "Why not PLA"
    The sensor runs warm and the robot sits in the sun. PLA softens around 60 °C and the
    part creeps under load — precisely where it has to hold 265 g of sensor.

Estimated time on the A1: test plate ~6 min, base ~1 h 40, cage ~1 h 10.

## Fasteners

| Where | Spec |
|---|---|
| Sensor → base | 4× **M3×8** (threads are 5 mm deep; don't exceed 8 mm of useful length) |
| Base → Go2 back | 4× **M4** (length depends on your dock) |
| Posts → base | press fit, 0.25 mm clearance. Cyanoacrylate if loose. |
