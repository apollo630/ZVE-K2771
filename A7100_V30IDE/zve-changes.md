# Changes on the ZVE K2771

**Status (2026-12-22): seen in the photos, not confirmed by Jens yet.** Compared: the unmodified card (`pics/ZVE-K2771.10 - IDE.JPG`) with the photos
of 2023-12-31 and 2024-07-28. Position codes as in the original schematic.

| Position | Original | Now | Remark |
|---|---|---|---|
| AHDS | 8086 | NEC D70116HCZ-16 (V30H, 16 MHz) | |
| DLBG | 8284 | removed, plug of the piggyback board | |
| GNCW | 74S08 | SN74F08N in a socket, two white wires from CN1 at the end with pins 7 and 8 | pin 8 drives `/LB-ADR` |
| FNCG | 74LS74 (INTA flip-flop) | SN74LS04N, solder bridge or wire at the lower pins | an inverter instead of a flip-flop, so the wiring must have changed |
| GJDI | 8288 SAB8288AP (system bus) | SAB 8288-AP (1989), in a socket | changed between `DSC02700` and `IMG_20240728_114432_119` |
| GVEK | 74125 (cascade address of the PIC to AD8–ADA) | SN74LS05N, resistor (brown, green, red = 1.5 kΩ), two white wires | "soft reset", between 2023-12-31 and 2024-07-28. The function of the 74125 is gone |
| EDDS | D8255AC-5 | NEC 8255AC-2 | faster type |
| CGCL, BOCL, AWCL, AHCL | 2764 | other EPROMs with date code 1909 | patched ROM |

Not visible in the photos: the parts under the piggyback board, the solder side, cut tracks.
