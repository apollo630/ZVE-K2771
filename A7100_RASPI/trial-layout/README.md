# Trial layout of the Raspberry Pi card (C6)

Status (2027-01-02): done, **outline changed afterwards:** the final card gets a [full right side behind the CPU socket](../plan.md#full-right-side-behind-the-cpu-socket), so the CPU header moves there. The files here show the former outline. **The card is feasible: all parts fit on 154 × 160 mm with four layers, and every line can be routed.** Released by Jens on 2027-01-01, as a trial only. This is not the card that will be ordered: schematic (E1 to E3), mechanics (E5) and final layout (E6) come later, and nothing here was checked against data sheets pin by pin.

![Card from above, placement](pics/placement.png)

| File | Content |
|---|---|
| [`gen_board.py`](gen_board.py) | outline, parts with their nets, placement, planes and their holes. The circuit of the trial is only here, there is no schematic |
| [`dsn.py`](dsn.py), [`route.sh`](route.sh) | routing with Freerouting, filling the planes, rule check |
| [`finish.py`](finish.py) | closes the few connections that Freerouting leaves open |
| [`report.py`](report.py) | lengths, holes, borders between supplies |
| `card-trial.kicad_pcb` | the routed board (KiCad 10), generated, do not edit by hand |
| [`fab.sh`](fab.sh), [`fab.py`](fab.py) | files for a price at JLCPCB |
| [`jlcpcb/`](jlcpcb) | Gerber and drill files, parts list, positions: **for a price only, not for production** |
| [`pics/`](pics), [`pics.sh`](pics.sh) | placement, upper and lower signal layer |

## Result

- **Space:** 313 parts on the upper side, nothing overlaps (the three LEDs stand one above the other on purpose). Free areas remain between FPGA and measuring header, beside X1 and below the Raspberry Pi.
- **Routing:** all 614 connections of the signals lie on the two outer layers, none is open. GND has an unbroken inner layer, the supplies share the other one. Tracks and distances 0.15 mm, holes 0.3 mm, so no extra price for fine structures is expected.
- **Rule check of KiCad:** no electrical error. The remaining 406 messages are about the silkscreen (names over pads and at the edge) and 9 about the LEDs above each other.
- **FPGA:** the pins had to be exchanged inside the banks; [clock as before](../fpga/README.md#size-and-speed).

| Lines | Number | Length in mm, typical / longest |
|---|---|---|
| oscillator to FPGA (100 MHz) | 2 pieces | 9 |
| FPGA to the level shifters of the CPU cable | 32 | 19 / 126 (`/BHEN`, comes from X1) |
| level shifters to the CPU cable, with the branch to the measuring header | 30 | 107 / 157 |
| shared lines `XB` | 20 | 121 / 149 |
| commands from X1 to the FPGA, with the branch to the measuring header | 16 | 155 / 262 |
| X1 side, from the series resistor to the level shifter | 63 | 10 / 77 |
| link from the Raspberry Pi to its resistor | 21 | 81 / 99 |
| link from the resistor to the FPGA | 22 | 12 / 33 |

![Upper signal layer](pics/upper.png)

![Lower signal layer, seen through the card](pics/lower.png)

## What the trial changed in the plan

- **The cut-out is 54.4 × 22.5 mm**, not 58 × 28 mm: the deeper one would have reached the two fixing holes of the Raspberry Pi beside the sockets.
- **The rear edge of the card is 5.5 mm behind the outer side of the panel.** This distance was measured. The sockets of the Raspberry Pi are 5.5 mm behind it, too, so they end in one line with the edge of the card. The bent edge of the ZVE panel (5.0 mm) ends just before the card.
- **LEDs and left bracket were in the same place.** Between USB sockets and the flat cable of the front board only about 12 mm of the panel are visible. The bracket moves behind the flat cable, to about 120 mm from the left end of the panel; its screw must be a flat one (countersunk), because the cable lies in front of it. The three LEDs stand one above the other in one column of 1.8 mm LEDs, READY at the top. To be settled in E5.
- **The FPGA is turned by 180°** and its pins are exchanged inside the banks; the new [pin list](../fpga/pins.md) is in the FPGA design and reaches the same clock.
- **`NMI` gets its own small buffer beside U2.** In U4, as planned, its line would be 26 cm long.
- **The measuring header shows `/BUSY`, `/XACK`, `/MRDC`, `/MWTC`, `/IORC` and `/IOWC` behind the level shifter**, about 4 ns later than at X1. Taken directly from X1, each would put more than 20 cm of track on the system bus.

## For the final layout (E6)

- **The narrowest place is the left side of the FPGA.** 21 lines of the link, the 3.3 V of the Raspberry Pi and the commands of X1 on their way to the lower side of the FPGA cross there. The resistor arrays had to move about 3 mm further away from the chip before every line found its way. Second is the gap between FPGA and U1. Both places get more space than in a first draft.
- **The 3.3 V of the Raspberry Pi need their own area in the supply layer,** from pin 1 of its header to bank 1. As a track they found no way.
- **Borders in the supply layer:** the tracks on the lower side have this layer next to them, and 88 lines cross a border between two supplies there. Their return current has to find another way. Remedy: capacitors across the borders (100 nF, a few beside every group of lines), and clock, strobes and the lines of the CPU cable on the upper side over the unbroken GND layer. A question for the review by the colleague with RF experience.
- **The shared lines (`XB`) are about 12, at most 15 cm long** and connect up to five chips each. That is no problem for the time (0.7 ns per 100 mm), but the edges should be slow; `SLEWRATE=SLOW` is set for the pure outputs in the constraints so far, it is missing for the lines in both directions (`XB`, `AD`, `PI_D`).
- **Slow lines may be long:** `/TEST`, I²C, LEDs and the commands on their way to the measuring header have up to 27 cm.
- **The area below the Raspberry Pi stays nearly free** (temperature sensor and some tracks), so openings for air near its processor are possible.
- **Check again:** the supply pins of the FPGA, all pin numbers of the small chips, the position of the boot button and the LEDs against the real panel, the type of the brackets.

## A price at JLCPCB

The files are made for the calculator: nothing is ordered with them. Jens uploads them himself.

1. Upload `jlcpcb/gerber-jlcpcb.zip`. Settings: 4 layers, 233.35 × 160 mm, 5 boards, 1.6 mm, green, ENIG, outer copper 1 oz, holes at least 0.3 mm, no impedance control.
2. Assembly ("PCB Assembly"): Economic, upper side, 2 boards.
3. Upload `jlcpcb/bom-jlcpcb.csv` and `jlcpcb/cpl-jlcpcb.csv`. 265 parts of 33 types, all with the number of LCSC. They were looked up on 2027-01-01, for some of them only the number, not the stock.
4. The FPGA (`U13`) is probably shown as a shortfall. Then set it to "do not place" and take its price from "Global Sourcing" ([prices known so far](../plan.md#delivery-of-the-fpga)).
5. The preview may show single chips turned by 90° or 180°: KiCad and JLCPCB count the angle from different positions. It does not change the price, but it must be corrected before a real order.

**Result, looked up by Jens on 2027-01-01:** 241.88 EUR without shipping. Nothing was ordered.

| Item | EUR |
|---|---|
| 5 boards (engineering 23.69, ENIG 19.80, boards 21.89) | 65.38 |
| Set-up 7.81, stencil 1.47, soldering 4.18, nitrogen 0.81 | 14.27 |
| Parts for two cards, 32 of the 33 types | 115.39 |
| Fee for extended parts | 46.84 |
| **Sum** | **241.88** |

- Build time: 3 days for the boards and 3 to 4 days for the assembly.
- Shipping is not included: 28.61 EUR were shown for the bare boards (0.77 kg), the fitted order has 2.11 kg. The page does not say whether VAT is included. With 30 to 50 EUR for shipping and a third FPGA the total is about 300 EUR (VAT included) to 380 EUR (VAT on top) [C].
- **The FPGA was in stock at JLCPCB:** 55.71 EUR for two, 27.86 EUR each, instead of 35.87 EUR over "Global Sourcing" on 2026-12-28.
- **Short in stock:** `U7` (74LVC273PW,112, C548525, none) and `U8`, `U9` (74LVC06APW,118, C131311, only 2). One of these two types is the one missing in the price. Candidates: SN74LVC273APWR and [SN74LVC06APWR](https://www.lcsc.com/product-detail/C7807.html) (C7807) of Texas Instruments; stock to be checked before the real parts list (E4).

Leaded parts (X1, headers, sockets, LEDs, button, battery holder, GND loops) are not in the list, they are soldered by hand.

## Use

KiCad 10.0.9 from the container `kicad/kicad:10.0.9` (Docker Hub), [Freerouting](https://github.com/freerouting/freerouting) 2.2.4 (Maven Central, needs Java 25). `K10` is a small script that runs its arguments in the container:

```
docker run --rm --network none -u 0 -v "$HOME:$HOME" -w "$PWD" --entrypoint "$1" kicad/kicad:10.0.9 "${@:2}"
```

```
K10=/path/to/k10 FR="java -jar freerouting-2.2.4-executable.jar" ./route.sh     # about 15 min
K10=/path/to/k10 ./fab.sh
```

- **The planes are connected before routing:** `gen_board.py` gives every pad of a supply its own hole, and the router sees these nets only as obstacles. With the planes in its file Freerouting searched ways for them in vain and needed several times as long.
- The result is different in every version of the placement: 0, 1 or 6 connections stayed open in four runs. `finish.py` closed the last one here.
- Version 1.9.0 of Freerouting was not faster. It writes no file before it has finished, so it must not be stopped.
- **The supply pins of the FPGA are from memory.** The list of pins at the manufacturer was not reachable; pin 129 is left open. They are checked with the original file in E2.
