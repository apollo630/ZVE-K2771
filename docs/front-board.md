# Front board (FBG), KES and KGS: findings from the photos

Working document, status 2026-12-28. Source: photos of Jens of 2026-12-28 and the [photo of his front board before the change](../original/pics/A7100-front-board.jpg). There is no circuit diagram of the front board; a schematic is wanted (Jens, 2026-12-28).

**The photos of 2026-12-28 and the EPROM contents of the KES must not go into the repository** (Jens). They are in the project files, folder `A7100_KES_KGS_FBG/`, together with the other versions of the KGS ROM.

Marks: **[P]** read from a photo, **[H]** operating manual ([summary](../original/docs/a7100-system.md#power-supply-and-front-panel-191-192-p-8387)), **[J]** said by Jens, **[C]** conclusion. Nothing here has been measured with an ohmmeter yet.

## Front board: the two boards

| | Board in the machine | Original spare board |
|---|---|---|
| Marking on the component side | `0311200/117212/07` | `0311200/137162/06` |
| Marking on the solder side | `031-1200 L2` | `031-1200 L2`, `X4`, pins `01` and `13`, stamp `1987` |
| State | changed for the [HDD LED](verification.md#ide-led) | not changed |
| Wires of enamelled copper on the solder side | one from pin 3 (clock) of the 74S74 to the bottom edge | three others, near the 74LS74A, E355D and 74LS08, none at the 74S74 |

- So the last number of the marking seems to be a change level, and both boards may behave differently [C].
- The key, the LED block and the connector are the same type [P].

## Front board: parts

Component side with the key at the left, the connector at the top [P]:

| Part | Number | Note |
|---|---|---|
| 74S10 | 1 | beside the LED block |
| 74S74 | 1 | beside the RESET key; pin 14 is connected to pin 10 (`/PRE` of the second flip-flop at +5 V) |
| 74LS04 (or DL004D), 74LS00, 74LS08, 74LS74A | 1 each | lower row, from the left |
| E355D | 1 | 16 pins, timer IC of HFO, data sheet not found yet; probably the delay of 7 s of the fan monitoring [C] |
| 555 | 2 | one beside the LED block, one at the lower right |
| 74LS123 | 1 | upper right, probably the tone of 30 ms [C] |
| A302D | 6 | threshold switches, a column of four and two single ones |
| Transistors in a plastic case | about 7 | types not readable |
| Film capacitors | 4 | 2 × 1.5 µF 100 V, 0.33 µF and 0.22 µF |
| RESET key, LED block, piezo loudspeaker | 1 each | LEDs: RUN green, HALT red, PWR ON/REMOTE two colours |
| Connector X4 | 1 | 26 pins, 2 × 13, with levers |

## Front board: connections found so far

From both sides of the spare board, laid on top of each other [P]:

- **GND** is the wide track along the lower and left edge of the component side. It goes to pin 7 of the 74LS04 and of the 74LS08 and forms a ring around the pins of the RESET key.
- **RESET key:** four pins are at the GND ring, only one pin carries a signal. This track goes to a via at the LED block; the rest is hidden below key and LED block. Probably it reaches the 100 kΩ resistor beside the key, which goes to +5 V [C].
- **Contact or Hall IC?** Jens knows the key as a Hall key. A Hall IC needs a supply, and none can be seen at its pins on the solder side. In the block diagram of the operating manual (p. 84) the key is a plain contact to 0 V. So it may be a mechanical key, or the supply is on the hidden part of the component side. Not decided.

## RESET key of the machine

**Behaviour [J], 2026-12-28:** in normal operation two or three short presses or one long press are needed. After a remote switch-on (`SET-DC-ON`) the key does nothing. According to the block diagram it pulls `/AUX-RESET` directly, and `SET-DC-ON` clears both flip-flops, so it should work after every kind of start.

The key was already unreliable before the change for the HDD LED [J]. So this change is not the cause.

| Possible cause | Why |
|---|---|
| **Worn contact, or aged Hall IC** (most probable) | "Several presses or a long one" is typical of a contact with a high resistance. C3 on the ZVE (10 µF, see [capacitors](verification.md#replaced-capacitors)) holds `/AUX-RESET` and must be discharged below the threshold of the 8284; the manual calls it "Kondensator-Entladung" (p. 86). A good output needs a few milliseconds |
| `SET-DC-ON` stays active | Only for the case after a remote switch-on: if the V.24 signal is held after the start, it holds both flip-flops. If the key acts over one of them, it is blocked for this time |
| Joint of the blue wire (HDD LED): not the original cause | The wire is soldered to the GND ring where the track to one GND pin of the key turns the corner. On the photo the track looks interrupted there, or covered by flux; on the spare board it is whole. Worth a check with the ohmmeter when the board is out, because a break would make the key worse |

Tests, the simple ones first:

| Step | What | Result |
|---|---|---|
| 1 | After a remote switch-on hold the key for 5 s | works: weak contact or output |
| 2 | After a remote switch-on pull the V.24 plug, then press the key | works: the signal that stays active blocks the key |
| 3 | Board out, ohmmeter: from the joint of the blue wire to pin 7 of the 74LS04 | must be 0 Ω |
| 4 | Board out, ohmmeter from the signal pin of the key to GND, key pressed; the same on the spare board | a few ohms: mechanical key, contact good. High or changing value: worn contact. No change on both boards: Hall key |
| 5 | Spare board into the machine. **First take off the line of the HDD LED (X1:C11):** on an original board contact A8 is still connected to B9 | RESET works: fault on the changed board |
| 6 | Oscilloscope at `/AUX-RESET` (plus pole of C3, or 8284 pin 11), press the key | good: below 0.5 V within a few ms. Slow fall or 1–3 V: weak contact or output |

The new Raspberry Pi card does not depend on the key: the reset of its web interface pulls `/INIT` ([plan](raspi-adapter-plan.md#switching-on-off-and-reset)).

## How to draw the schematic

1. Both sides of the spare board were photographed on 2026-12-28. The solder side can be laid over the component side with a perspective transformation; the edge screws and board corners give a deviation of about one millimetre, IC pins as reference points make it better.
2. Parts of the component side are hidden below the key, the LED block, the loudspeaker and the connector. For these places an ohmmeter is needed.
3. The block diagram and the text of the operating manual (p. 83–87) give the function of every part, so each net can be checked against them.
4. The differences between the change levels 06 and 07 (enamelled wires) have to be shown.

## KES K5170.10

Card of the machine, component side [P]. Crystal 22.1184 MHz at an 8284B; divided by 6 this would be 3.6864 MHz for the UA 880 [C].

| Function | Parts |
|---|---|
| Processor | UA 880 A (marked `80A-CPU`), `80A-DMA`, `80A-CTC` |
| Program | 2 × M2716 in ceramic (P855, P854), without sockets; two more places are empty (PROM 3 and 4 for channel 2) |
| Memory | 16 × MM2114N-L = 8 KByte |
| System bus | 8289 (bus arbiter), 9 × DP8303 bus drivers, 3 × 8286, 1 × 8282, 2 × Am25LS2521 (address comparison), 74S405 |
| Settings | wire-wrap pins with wires at the 8289 and at the address comparison |

**EPROM contents:** P854 = firmware PROM 1 (identification 21, address 0000), P855 = PROM 2 (identification 22, address 0800), both version 1.0. The CRC described in the KES manual (3.4.2; polynomial 1021, start value FFFF, over the whole file) gives 0 for both, so they are read without an error. The programs are 1244 and 1324 bytes long, the rest is FF.

## KGS K7070.10

Card of the machine, component side [P]. Crystal 16 MHz at a D71084C (clock generator like the 8284).

| Function | Parts |
|---|---|
| Processor | `80A-CPU`, `80A-CTC`, `80A-SIO/0` |
| Program | 1 × M2764A, label `Q152`, without a socket |
| Memory | 8 × MB8264A-15 = 64 KByte |
| System bus | 3 × 8282, 8286, 2 × 8287, 2 × DP8303, Am25LS2521, 74S405 |
| Serial interfaces | 2 optocouplers MB104, 2 transformers (current loop), К170АП2 and К170УП2 (V.24) |
| Settings | two blocks of DIL switches, two single switches, wire-wrap pins |

**EPROM contents:** version 152 is in the card and is the [file in the repository](../original/roms/ROM_KGS_K7070/KGS-K7070-152.rom). Jens also has the versions 153 and 154. They differ from 152 almost completely and from each other in 1198 bytes; not examined.
