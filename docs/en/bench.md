# Bench test

This page has one goal: **never energise the sensor without knowing which wire is positive**.

![Bench test diagram](../assets/img/diagrama_teste_bancada.svg){ width="100%" }

## Glossary

| Name | What it is |
|---|---|
| **Supply** | bench power supply, set to 12 V with a 2.5 A limit |
| **Clips** | alligator leads: red on the **+** terminal, black on **−** (green/earth stays empty) |
| **Splitter** | the sensor's splitter cable (M12 + RJ45 + two wires) |

## Step by step

!!! danger "Golden rule"
    The supply stays **off** in every step except where stated otherwise.

### 1. Prepare the wire ends

The splitter's wires need **exposed copper** — a clip biting insulation makes no contact.
Strip **~10 mm** and twist the strands. Silver-coloured copper is factory tinned: fine.

### 2. Short test (supply off, splitter disconnected)

Multimeter on **2000 Ω** or continuity, one probe on each wire.

- **"1" / OL, no beep** → good, continue
- **~0 Ω or beeping** → strands touching between red and black; fix before anything else

### 3. Attach the clips

Red to red, black to black, biting the **copper**, with the jaws kept apart from each other.

### 4. Polarity test (supply ON, sensor still disconnected)

Multimeter on **V⎓, range 20**. Red probe on the red side, black on the black side.

| Reading | Meaning |
|---|---|
| **+12.0x V** | whole chain correct — proceed |
| **−12.0x V** | clips swapped: power down, swap, measure again |
| **0 V or jumping** | clip on insulation, or poor contact |

!!! danger "Never measure the supply with the meter in an A (amps) position"
    An ammeter goes in series with the load. Straight across the terminals it's a short —
    and the 20 A jack on most cheap meters is **unfused**.

### 5. Connect the sensor

Power down. Mate the **M12** and tighten the ring until there's no play.
Plug the **RJ45** into the PC (push until it clicks).

### 6. Power up and watch

| Signal | Meaning | Action |
|---|---|---|
| 12.09 V · **0.5–0.6 A** · C.V · humming | all good | move on to `ping` |
| **C.C** on · stuck at 2.5 A · voltage collapsing | short or reversed polarity | **power down immediately** |
| 12.09 V · **0.000 A** · silence | poor contact | no rush: measure 12 V at the clips |
| smell or hot part | something already damaged | power down, **do not restart** |

!!! tip "What normal feels like"
    At ~6.5 W the aluminium body gets **warm** after a few minutes — the metal is the
    heatsink. Too hot to touch comfortably is not normal; warm wires aren't either.
