# Front board (FBG), KES, KGS and AFS: findings from the photos

Working document, status 2026-12-31. Source: photos of Jens of 2026-12-28 and 2026-12-31 and the [photo of his front board before the change](pics/A7100-front-board.jpg). There is no original circuit diagram of the front board, only our [draft](README.md) (83 of 374 pins still open, measurements of Jens to follow). For the AFS also its manual (see [below](#afs-k517120)).

**The photos, the EPROM contents of the KES and the AFS manual must not go into the repository** (Jens, 2026-12-28). They are in the project files, folder `A7100_KES_KGS_FBG/` (the manual is `AFS-K5171.20.pdf` in the root), together with the other versions of the KGS ROM.

Marks: **[P]** read from a photo, **[H]** operating manual ([summary](../original/docs/a7100-system.md#power-supply-and-front-panel-191-192-p-8387)), **[J]** said by Jens, **[C]** conclusion. Measured connections are listed in [measured.txt](tracks/measured.txt).

## Front board: the two boards

| | Board in the machine | Original spare board |
|---|---|---|
| Marking on the component side | `0311200/117212/07` | `0311200/137162/06` |
| Marking on the solder side | `031-1200 L2` | `031-1200 L2`, `X4`, pins `01` and `13`, stamp `1987` |
| State | changed for the [HDD LED](../docs/verification.md#ide-led) | not changed |
| Wires of enamelled copper on the solder side | one from pin 3 (clock) of the 74S74 to the bottom edge | three others, at the 74LS74A, E355D and R29 ([ends](README.md#findings)), none at the 74S74 |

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
- **RESET key:** four pins are at the GND ring, only one pin carries a signal. This track goes to a via at the LED block; the rest is hidden below key, LED block and loudspeaker. **Measured (Jens, spare board, 2026-12-28): it ends at a 100 Ω resistor beside the screw of the fixing bracket at the loudspeaker, probably R19 of the draft schematic (PR 50), whose other end is `/AUX-RESET` (X4:B02).** So the key pulls `/AUX-RESET` to GND over 100 Ω, without any logic in between. A continuity tester stays silent at 100 Ω, so the first test "no contact to X4" was misleading.
- **The key is a contact, not a Hall key.** Measured by Jens on the spare board on 2026-12-28, without supply, signal pin to GND: infinite when released, **2.8 kΩ when pressed**. A Hall IC would not change without supply. The manual says the same: a plain contact in the block diagram (p. 84), "RESET-Kontakt" in the text (p. 87).
  **Type:** three lines, `RFT | eb`, `TSE` and `V 3` with a small sign between V and 3 (read by Jens on the spare board and on his photo). `eb` probably stands for "Elektronische Bauelemente". `V 3` is probably the date March 1987, not a version: year as a letter, month as a digit, as in the [date code of Frolyt](https://frolyt.de/wp-content/uploads/Erlaeuterungen_Datecode.pdf), where V is 2007 and the letters repeat every 20 years [C]. TSE means "Tastenschalter mit Elastomerschaltsystem", so the contact is **conductive rubber**; standard TGL 36812 of 1979, prepared for an LED in the middle, with a removable bracket whose extra pins hold the key on the board ([telcontar.net](https://telcontar.net/KBK/RFT/TSE)).
  So the two pins in the middle are for the LED, and the other pins at the GND ring belong to the bracket [C].

## RESET key of the machine

**Behaviour [J], 2026-12-28:** in normal operation two or three short presses or one long press are needed. After a remote switch-on (`SET-DC-ON`) the key does nothing. The block diagram shows it directly at `/AUX-RESET`, which is true except for a resistor of 100 Ω in series, and `SET-DC-ON` clears both flip-flops, so it should work after every kind of start.

The key was already unreliable before the change for the HDD LED [J]. So this change is not the cause.

**Tested by Jens on 2026-12-28 after a remote switch-on:** key held for 5 s: nothing. V.24 plug pulled, then key pressed: nothing. **Soft reset of the ZVE** ([no. 5](../A7100_V30IDE/docs/zve-changes.md#soft-reset-no-5)), which pulls the same line `/AUX-RESET`: **works always.** It pulls the line hard to GND, so ZVE and line are good in this state. Between line and GND only the key contact, 100 Ω and the tracks are left as the cause.

| Possible cause | State |
|---|---|
| **Worn contact of the key** | **proven for the key of the spare board** (1.5 to 10 kΩ instead of a few ohms), very probable for the key of the machine, which is the same type and has the same symptoms. The key works against the pull-up at the line (see below), so the level does not get low enough or only slowly [C]. This fits the several presses and the bad curve that Jens once saw at the output of the front board |
| `SET-DC-ON` stays active and holds the flip-flops | excluded by the test with the pulled V.24 plug, provided that the open input of the ASP counts as inactive [C] |
| The key acts over a circuit whose state is different after a remote switch-on | **excluded:** only 100 Ω are between key and `/AUX-RESET` (measured on the spare board) |
| The line is pulled up more strongly after a remote switch-on, so that a weak contact fails completely | possible, not measured; step 5 shows it [C] |
| Joint of the blue wire (HDD LED) | not the original cause. On the photo the GND track looks interrupted at this joint, or covered by flux; on the spare board it is whole. Worth a check when the board is out |

Next steps. The points A and B are marked in the picture `messpunkte-reset-taster.png` in the project files:

| Step | What | Result |
|---|---|---|
| 1 | Board out, ohmmeter: from the joint of the blue wire to pin 7 of the 74LS04 | must be 0 Ω |
| 2 | Spare board, key pressed (Jens, 2026-12-28): 2.8 kΩ, after 20 presses 1.5 kΩ, **after isopropyl alcohol 10 kΩ**. **So do not clean the key of the machine.** Next: open the key of the spare board and renew the contact surface | below about 100 Ω: do the same on the board of the machine. Else replace the key |
| 3 | Board of the machine, when it is out: resistance from A to GND with the key pressed, several times | above about 1 kΩ: the contact is the cause |
| 4 | Board of the machine: an ordinary push button with two wires in parallel to the key (A and GND) as a test | RESET works after every kind of start: the old key is proven as the cause |
| 5 | Oscilloscope at `/AUX-RESET` (plus pole of C3, or 8284 pin 11), press the key, after mains on and after a remote switch-on | good: below 0.5 V within a few ms. Slow fall or 1–3 V: weak contact or output |
| 6 | Spare board into the machine. **First take off the line of the HDD LED (X1:C11):** on an original board contact A8 is still connected to B9 | RESET works: fault on the changed board |

**Measurements on the way to this result (Jens, 2026-12-28, spare board without supply, key released), signal pin to:** left end of R1 (100 kΩ) 106 kΩ, left end of R25 (5.1 kΩ) 11.4 kΩ, upper end of R20 7.5 kΩ, right leg of C5 250 kΩ. No contact to P1 to P19 below the LED block, to the 74S74 (D3) and to R12. Part numbers of the draft schematic, pictures in `schaltplan/` in the project files. R1 and R25 go to the standby supply, so about 6.3 kΩ are between signal pin and standby supply, 100 Ω of them in series with the key. So `/AUX-RESET` has a pull-up of about 6.2 kΩ on the front board, or an IC with this internal resistance [C], and in addition R15 on the ZVE.

**Level at `/AUX-RESET` with the key pressed [C]**, with the 6.2 kΩ alone; R15 of the ZVE makes it still higher:

| Contact | Level |
|---|---|
| 1 kΩ | 0.75 V |
| 1.5 kΩ | 1.0 V |
| 2.8 kΩ | 1.6 V |
| 10 kΩ | 3.1 V |

The 8284 needs less than 0.8 V for a safe Low, so the contact should have well below 1 kΩ.

**Repair of a key with conductive rubber**

- **Typical fault:** the resistance rises with age. Silicone oil from the rubber is one suspected cause, and cleaning often makes it worse ([forum](https://www.mikrocontroller.net/topic/560769)). The type TSE has the reputation of being unreliable ([forum](https://www.mikrocontroller.net/topic/455614)). So the flux that Jens smelled after the alcohol may not be the cause of the 10 kΩ.
- **Way 1:** glue a piece of aluminium foil (about 0.1 mm) on the rubber contact. One user reports decades without a fault (same forum).
- **Way 2:** new conductive pads with glue, sold for remote controls ([example](https://www.remote-control-world.eu/repair-sets-for-rc-c-1408_170_670/remote-control-repair-kit-conductive-rubber-buttons-and-adhesive-p-1294?language=de), about 100 pads of 4 mm, 0.4 mm thick, in stock on 2026-12-28). Nothing suitable was found at voelkner and Conrad.
- **Way 3:** a key from old stock. Its rubber is as old, so measure it before soldering. eBay had TSE keys, base 14.5 × 14.5 mm, height 22 mm; compare the shape and the pins before buying, the date does not matter.
- **Opening [P]:** the metal bracket is locked by a round pin of the grey housing. How the base is held is not visible, so unsolder the whole key first and take off the bracket.
- **Beside the key** of the spare board, towards the LED block, stands a small black part, probably an electrolytic capacitor. Its sleeve is frayed at the top and touches the key; to be checked if it has leaked.

**What a good curve looks like at `/AUX-RESET` [C]:** C3 (10 µF) is at the line, so the slow rise after the release is normal. When the key is pressed, a good contact pulls the line to 0 V at once. Bad: a slow fall, a level that stops at 1 to 3 V, or jumps during one press.

**Found on the photos of 2026-12-31 [P], [C]:** the node between key and R19 also goes to the open collector output of the threshold switch D16 (A302D at the standby supply), which the AND gate D6 drives; measured on the same day [J]. So the front board itself resets the computer over the same 100 Ω as the key. This does not weaken the key: an open collector output can only pull down. But it is the second thing at this line, and with the board without supply a path to 5PH through D16 may explain the 6.2 kΩ.

The new Raspberry Pi card does not depend on the key: the reset of its web interface pulls `/INIT` ([plan](../A7100_RASPI/plan.md#switching-on-off-and-reset)).

## How to draw the schematic

1. Both sides of the spare board were photographed on 2026-12-28. The solder side can be laid over the component side with a perspective transformation; the edge screws and board corners give a deviation of about one millimetre, IC pins as reference points make it better.
2. Parts of the component side are hidden below the key, the ICs and the connector. For these places an ohmmeter is needed. The places below the loudspeaker, the LED block and many resistors and capacitors were photographed on 2026-12-31 with these parts taken off or bent aside, also the enamelled wires.
3. The block diagram and the text of the operating manual (p. 83–87) give the function of every part, so each net can be checked against them.
4. The enamelled wires of the level 06 are in the draft. The differences of the level 07 have not been traced.

## KES K5170.10

Card of the machine, component side [P]. Crystal 22.1184 MHz at an 8284B; divided by 6 this is 3.6864 MHz for the UA 880 [C]; the AFS manual names a KES system clock of 3.6 MHz (p. 6).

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

## AFS K5171.20

Floppy controller, a slave on the secondary bus of the KES. Sources: operating manual "AFS K 5171.20", issue June 1986, 21 pages, scan from Jens **[M]**, and his photo of a card from 2013 [P].

**Which version is it?** The file name of the photo says K5171.10, but the stamp at the board edge reads `…1 0390 20` [P]. According to the manual (p. 4) the last two digits of the stamp `031039020` are the only mark of the version .20; both versions have the same number K5171 on the front panel.
So the photographed card is a **.20** [C]. The [card table](../original/docs/a7100-system.md#cards-of-the-a7100-and-the-a7150) of the book gives .20 only for the A7150. Not known: whether the photo shows the card that is in the machine now.

| Function | Parts [P], from the manual |
|---|---|
| Serial/parallel conversion, CRC | `80A-SIO/0` (UA 856), clock from the KES |
| EPROMs | 4 × M2716: P864, P865, P866, P867, soldered in without sockets as far as the photo shows. Two of them are the firmware, 2 × 2 KByte (p. 9); the others belong to the mark recognition and the mark generator (p. 13) [C]. Which is which is not known |
| Shift registers, write clock | 74LS295, crystal 10 MHz |
| Data separator | PLL with a trimmer at the panel |
| Bus | 8282, КР580ИР83, 8287 |
| Connectors | X2 bus, X3 floppy interface with 26 pins, X4 test connector with 10 pins |

**What the manual says** [M]:

- **No interrupts, no priority** (p. 6): the card may be in any slot that has the secondary bus. So slot 9 with slot 10 empty is right.
- **Addresses:** firmware PROM 1 at 4000, PROM 2 at 4800 (p. 5, the same as in the KES manual). Ports 90–9F: 90–93 SIO, 94–97 status CPT3, 98–9B control register CPT1, 9C–9F control register CPT2.
- **The firmware runs on the UA 880 of the KES** and only controls the AFS. It takes its orders from the parameter block in the SRAM of the KES and puts data and messages into buffers there (p. 10). The bytes go from the SIO by DMA into the buffer of the KES (p. 14).
- **CPT3, read:** bit 0 `/T0` track 0, 1 `/IX` index, 2 `/WP` write protection, 3 `ESE` drive selection enabled, 4 `/KLE` door signal enabled, 5 `/TS` two-sided, 6 `/RDY` drive ready (door closed), 7 `/ME` mark found (p. 12).
- **CPT1, written:** bit 0 `/WEP` write, 1 `/SW` switch over, 2 `/CE` set the counter, 3 `ST` step, 4 `/MR` reset the mark, 5 `/MK`, 6 `/MK1`, 7 `/HF` high frequency. **CPT2:** bits 0–3 `SE1`–`SE4` drives, 4 `MO` motor, 5 `LCK` lock, 6 `SD` direction, 7 `SS` side or head load (p. 11).
- **Bit clock** (p. 16): 1 MHz for 8 inch MFM, 500 kHz for 8 inch FM and 5.25 inch MFM, 250 kHz for 5.25 inch FM. Write precompensation 200 or 400 ns, can be switched off.
- **Change of a floppy** (p. 4, 21): with the bridge X1022–X1023 the card expects the state of the drive door on `/RDY` (the only mode of the older K5171) and the system can recognize a changed floppy. Without the bridge the drive must deliver a complete ready signal, and a change is not recognized.
  Cards without these pins need a solder bridge at the second 8282 beside the pins X8, pin 5 to pin 10. On the photo no pins are visible at this place.
- **Standard wires** (p. 21): X701–X702, X801–X806, X901–X906, X1001–X1002, X1004–X1005, X1008–X1009, X1012–X1013, X1016–X1017, X1018–X1019, X1020–X1021.
- **Supply:** +5 V 1 A, +12 V and −12 V 70 mA each (p. 6).

**X3, floppy interface** (p. 7; F = signal from the drive, A = signal from the AFS):

| Pin | A | B |
|---|---|---|
| 01 | `/TS` two-sided (F) | `/LCK` lock (A) |
| 02 | `/SE4` drive 4 (A) | GND |
| 03 | `/IX` index (F) | GND |
| 04 | `/SE1` drive 1 (A) | GND |
| 05 | `/SE3` drive 3 (A) | `/SE2` drive 2 (A) |
| 06 | GND | `/MO` motor (A) |
| 07 | `/ST` step (A) | `/SD` direction (A) |
| 08 | `/WD` write data (A) | GND |
| 09 | `/WE` write enable (A) | GND |
| 10 | GND | `/T0` track 0 (F) |
| 11 | GND | `/WP` write protection (F) |
| 12 | GND | `/RD` read data (F) |
| 13 | `/RDY` ready (F) | `/SS` side, head load for 8 inch (A) |

Termination on the AFS: `/RD` 220 Ω to +5 V and 330 Ω to GND, status signals 150 Ω to +5 V. The cable may be up to 2 m long (p. 6).

**[check]** The manual names `DTRA` twice (p. 11), for `/ESE` and for `LF`. The [notes on the ports](../docs/project-notes.md#4-hardware-facts) found DTR of channel B for bit 3 of port 94 = `ESE`, so one of the two is probably `DTRB`.
