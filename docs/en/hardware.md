# Hardware and power

## What's in the box

The sensor ships with the **1-to-3 splitter cable**:

| End | Goes to |
|---|---|
| **M12 female** (knurled ring) | the sensor |
| **Shielded RJ45** | Ethernet port on the PC or robot |
| **Two wires, red and black** | the 12 V supply |

!!! note "Splitter cable"
    Livox is explicit: the splitter cable is for **testing and debugging**. For a
    permanent onboard install, use a custom cable with an IP67 M12 connector.

## Power rules

The label on the sensor reads **DC 9V–27V**. That's the specification, not a warning.

=== "Do"

    - Set **12 V** (Livox's recommended voltage)
    - Current limit at **2–3 A** — headroom over the ~0.55 A typical draw
    - Set the voltage **before** connecting any wire
    - Verify polarity with a multimeter before energising

=== "Don't"

    - **5 V will not start the sensor** — below the 9 V minimum
    - **Don't run 27 V** just because it fits — that's the absolute ceiling, no margin
    - **Don't wire straight to the Go2 battery** (28.8 V nominal, 33.6 V charged)
    - Don't energise without knowing which wire is positive

## Setting the current limit

A bench supply's display shows **measured** current, not the configured limit. That's why the value "drops back to zero" with no load — correct behaviour.

To check and set the limit:

1. Touch the + and − leads together (deliberate short: that's what C.C mode is for)
2. The display now shows the limit and **C.C** lights up
3. Turn the CURRENT knob to **2.5 A**
4. Separate the leads — back to 12 V / 0.000 A / **C.V**

## Finding the sensor's IP

Every Mid-360S ships with static IP **192.168.1.1XX**, where **XX are the last two digits of the serial number** — printed next to the QR code on the sensor body.

```
Serial ARMCP8H0052495  →  IP 192.168.1.195
```

## Physical care

- **Don't touch the blue dome.** It's the optical window; fingerprints scatter the beam.
- Cleaning: compressed air, isopropyl alcohol or a lens cloth.
- The sensor **cannot carry external payload** — nothing rests on top of it.
- Leave **at least 10 mm of air** around it so heat dissipation isn't choked.
- The manual recommends a flat **metal base ≥3 mm thick** with ≥10,000 mm² exposed to air.
