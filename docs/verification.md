# Verification record of the reference documents

Origin of the statements, checks and their results, corrections and open points behind the reference documents. The reference documents themselves contain only
the valid state, without persons, dates of checks and history. Findings of the whole project are in [project-notes.md](project-notes.md).

Last update: 2026-12-24. Nothing has been measured on an original card. On the modified card only `AB1` has been measured, and the timing at the bus ([memory-timing.md](../A7100_V30IDE/docs/memory-timing.md)).

## 1. Review of the reference documents (2026-12-24)

Requested by Jens: reference documents read like official ones. Checked against the netlists and the scan of the manual (table 7-21, p. 81).

| Document | Error or gap found | Correction |
|---|---|---|
| Placement plan, page 7 | the five factory jumpers of the current loop were missing (table 7-21, no. 13–17: X703–X704, X706–X707, X709–X710, X712–X713, X701–X702) | added |
| Placement plan, both schematics, jumper file of the simulation | X716–X719 shown as a factory jumper; it is not in table 7-21 and not wired on the photographed card | removed. All 279 checks of the simulation still pass, the comparison of both schematics with the netlists shows 0 differences |
| Manual summary, X1:A05 | shown as empty, although the text names `/PFIN` | `/PFIN` entered, agrees with the netlist. The other contacts named in the text (B01, B04, A04, C26, C05, C10) agree with the table |
| Manual summary, X2:B29 | `GND(?)` | GND, agrees with the netlist |
| Manual summary, X4:A03 | `/S2L` in the manual, `/ADV-IO-ADR` in the drawing | the same signal, both names given |

All other contacts of X1, X2 and X4 in the summary agree with the netlist, and so do the other 33 jumpers of table 7-21 with the jumper file.

## 2. Manuals

- `ZVEK2771.pdf`: 200 dpi scan without a text layer. Read with OCR (tesseract, German), table pages checked by eye.
- Operating manual of the A7100, p. 24–37, 67–73, 84, 99–111: photos of the pages, provided by Jens on 2026-12-22, in the shared project folder as `handbuch/a7100-betriebsdokumentation-bd1/pageNNN.jpg`.
- edv-aspekte 1/1987, p. 2–38: `handbuch/edv-aspekte-1987-1/pageNNN.jpg`. An early description; where it differs, the operating manual has priority (Jens, 2026-12-22).
- Training material of the A7150: `A7150-Unterrichtsmaterial-Techniker.pdf` (418 pages, printed page = PDF page − 3 in the first chapters). Used for the A7100 only where the ROM, the drawing or another source supports it.
- Book "Die Arbeitsplatzcomputer A 7100 und A 7150", p. 15: photo and title from Jens, 2026-12-24.
- More RAM than the ACT allows: from the ROM sources, confirmed with `cosim.py --ops 4` on 2026-12-22. The time-out step was checked by setting the end of the RAM to F800 before it. The need for a parity error register per 256K was not simulated.
- AFS in slot 9 with slot 10 empty works in the machine of Jens and agrees with the AFS manual (K5171.20, issue June 1986, p. 6): any slot with the secondary bus, no interrupt request. The recommendation of slot 10 is in the operating manual: [machine-configuration.md](../A7100_V30IDE/docs/machine-configuration.md).
- A real machine has the narrow panel in P2, which confirms the operating manual against edv-aspekte.

### Limits of the manual summary

- Appendix 1 (8086 instruction list, p. 89–118) only skimmed; not relevant for the schematic.
- Appendix 4 (74S571 PROM contents) is poorly legible in the scan; better taken from a PROM dump if available.
- Some bit diagrams in chapter 7.6 and tables with handwriting/noise are uncertain.

### Use for the schematic

1. The full logic parts list (section 2) and connector pinouts X1–X5 (section 10) are reliable.
2. The wire-wrap pin numbers X7xx/X8xx/X9xx and DIL switch S1 are parts in the schematic; Tab. 7-21 gives the default jumpers.
3. The signal names in Appendix 3 (p. 128–131) are the same ones used in the scanned schematic (e.g. /LB-ADR, /PROM-IO-EN, /SB-RAM-MODE, LBC-DT/R, /CSC-DB, /CSC-SW, /DIR-SB-DA).
4. Not in the manual: reference designators (D numbers) and exact gate-level wiring; these must come from the scans `schematics/K2771.10/scan/ZVE10_*.TIF`.

### Check of the simulation against the operating manual

| Statement | Simulation |
|---|---|
| Interrupt wire field, X1 pinout | same as the netlist, see above |
| Slave PIC on the system bus with cascade address on `/ADR8`–`/ADRA` | `tests.v`, all levels 1–7 |
| Local ZPS access has priority, a running access is finished first | `backplane.v` after the ZPS manual, tests with overlapping accesses |
| Lower 128 KB on the system bus without a ZPS | `tests.v`; `cosim.py --no-zps` |
| The ZVE gets the bus between the cycles of the KES | `tests.v`: at most 2 cycles of the KES during one cycle of the CPU |
| Reading the KES port 0100 leads to a time-out | `backplane.v` answers writes only |
| High byte of a word input from an 8 bit port: 00 (system bus), FF (local bus) | `tests.v` |
| Protocol of the KES: order of the end messages, status byte, status semaphore | `peripherals.py`, same as **[A7150]** p. 109–117 |
| Dialogue with both keyboards | `peripherals.py`, `cosim.py --keyboard k7637` or `k7672` |

## 3. Schematic and placement of the original card

The connections come from the scans, were compared pin by pin with an independent reconstruction and tested in a logic simulation of the whole board. They have not been checked by continuity measurement.

### Sources

- Sheet 1: the K2771.30 sheet 1 scan (`original/schematics/K2771.30/scan/stitched/ZVE30_1.TIF`) is almost identical
  and far more legible than the K2771.10 scan; differences in revision are possible.
- Manual `ZVEK2771.pdf`: connector pinouts, jumper tables (7-9/7-10 EPROM, 7-21 default jumpers).
- Intel/TI data sheets for 8086, 8284, 8288, 8289, 8282/8286/8287, 8226, 8251, 8253, 8255, 8259, 74xx.
- Photos of a K2771.50 board (`original/pics/ZVE-K2771.50_front.jpg`, `_back.jpg`), whose hardware is identical.

The type codes were verified with the cross-reference table in the Robotron 1715 service manual. The board photo `original/pics/ZVE-K2771.10.JPG` confirms them: SN7438N (T138), SN7423N (T123),
SN74S140N (N140), DS75450N / MC75450P (P450), HD74S02P / HD74S04P (T302/T304), DM74S30N (T330), 74LS51/74LS74A/74LS123/74LS175/74LS193, SN74125N (M125), K155ID4 = 74155 (M155), M5L8226P (U226),
DP8303N used for the inverting transceivers (U287 = 8287 function), 4 x M2764 EPROMs.

### Second source: the schematic and layout by Stefan311

[Stefan311/MMS16-KiCad-Umsetzung](https://github.com/Stefan311/MMS16-KiCad-Umsetzung), folder `ZVE_K2771`, is an
independent KiCad reconstruction of this board from the original drawings, with a routed layout ("function not verified").
Its solder side matches the photo of the K2771.50 trace for trace, so the layout was taken from a real board.
Compared at commit `a8dd3cf`: 1,555 pins. Every difference was checked against the scans and the circuit function.

Errors found on our side (corrected in the netlists):

- DLAW (bus clock 8284) pin 14 `EFI` is tied to H1, not to GND.
- X917 and X918 were swapped: X917 = input of the `/STROBE` inverter, X918 = PC3.
- The solder link W103 has three pads; the third one goes to DNCW pin 3 (4.92 MHz), so the bus clock can be halved.
- R1–R4 are missing in the drawing but fitted next to the crystals V5 and V6 (visible on both board photos).
  Their connections are taken from the second source.

Differences where the scans and the circuit function confirm our reading (state of that commit):

- FNCO (74LS10): supply pins 7 and 14 are swapped there.
- GLAW pin 4: pull-up of the open collector signal `/ALES` is missing there.
- FLDI (8289) pin 13 `/AEN` is not connected to `/SB-AEN` there; it is the only source of this signal.
- FLBO (wait generator) pins 1 and 3 and the CPU supply pins have no net there.
- X2:A09 is not connected to `ZPS-INTR` there.
- FNCO pins 3 and 4 are swapped there; both are inputs of the same gate, so the function is the same.

The files of the second source are not copied into this repository.

### Consistency checks

- No net with a single pin, no pin marked as uncertain (`netlist/open-items.txt`).
- All 47 single-signal sheet crossings (`Qnn(xx)`) carry the same signal on every sheet they name.
- No two push-pull outputs are connected together, and every logic net has a possible source (output,
  bidirectional pin, pull-up, jumper pin or connector contact).
- Pins missing from the netlists belong to gates that are not drawn (assumed unused), or are not drawn at all
  (8284 pin 15 `/ASYNC`, SN75450 pin 8 substrate).

### Candidates for a continuity check

Nothing has been measured on a board yet. The evidence for the connections is strong in general: 831 of 876 IC inputs are confirmed by the
simulation (their interruption makes a test fail), X1, X3, X5 and all 124 wire-wrap pins by two manuals, and all pins were compared
with the second source. The list contains what rests on less, the most useful checks first. Measure with the card removed from the
machine and without power.

| No. | Page | Expected connection | Why |
|---|---|---|---|
| 1 | 2 | D1 pin 16 - V5 - R1; other end of V5 - C601 - **R2**; other end of C601 - D1 pin 17; R1, R2 to GND | R1-R4 are missing in the drawing and come from the second source only. In the usual 8284 circuit R2 is at pin 17, not between crystal and capacitor |
| 2 | 10 | the same for D36, V6, C602, R3, R4 | as no. 1 |
| 3 | 10 | W103 pad 3 - D37 pin 3; pad 2 - D32 pins 1 and 2 | pad 3 is not visible in the scan (second source) |
| 4 | 10 | D36 pin 14 - D53 pin 6 (H1) | first read as GND, corrected after the second source; no effect on the function |
| 5 | 12 | X917 - D14 pin 5; X918 - D46 pin 17 | first read the other way round; both are joined by a jumper, so a mistake has no effect |
| 6 | 13 | X801 - D2 pin 4; X809 - X928, and no IC pin there (remove the jumpers X928-X929 and X809-X825 first) | the A7150 material mentions a third input of the interrupt OR gate, see [project notes](project-notes.md), section 9 |
| 7 | 11 | V102 pin 1 - R14 - +5 V; pin 2 - D40 pins 3 and 12 | designator R14 is cut by a fold |
| 8 | 11 | V101, V102, V2, V301, V302 and the resistors of the current loop as drawn | checked by hand only, not simulated |
| 9 | 14 | D56 pin 6 - C4; pin 7 - cathode of V402; C4, anode of V402 and R17 together; R17 to +5 V | timing parts, not simulated |
| 10 | 9 | pin 26 of D42-D45 - X716 | not used by the EPROM 2764 |
| 11 | 7, 8 | D12 pin 4 - D4 pin 8; D48 pin 12 - D6 pin 11 | another input of the same gate already gives the right result, so the simulation sees no difference |
| 12 | 3, 4 | D27 pin 34 - D23 pin 8 | input of a latch with an unused output |
| 13 | 15 | X4: A12 - D27 pin 31, A09 - pin 24, B10 - pin 25, B09 - pin 23; A04 - D23 pin 15, B03 - D23 pin 14 | signals that only lead to the test connector |
| 14 | 16 | which inputs are at H1 (D53 pin 6), H2 (D4 pin 12) or H3 (D53 pin 4) | a wrong one of the three has no effect |

The analogue circuits were compared with the usual ones on 2026-12-22, and nothing contradicts them: both current sources (second transistor senses the
current over R1001 or R1002), optocoupler with Schmitt trigger (R402, R11), Darlington stage V102/V2, protection diodes V301 and V302 against
reverse current, time-out with diode V402 as in the 74123 data sheet, reset with C3, R15 and V401. With the factory jumpers the loop current
leaves the card at SD+ and ED+ and returns at SD- and ED-.

### Remarks on the scans

- The PROM CWCL (74S571) pin 13 is driven by gate ENBO pin 11, as drawn. The handwritten net number 577 at this pin is wrong; the track is visible on the K2771.50 photos.
- Handwritten net numbers and notes were added to the scans by hand later; the drawing has priority over them.
- R14 (LED series resistor of V102): the designator is partly cut by a fold in the scan.
- The analogue part of the current loop interface (optocouplers, SN75450 transistors) was only checked by hand.

### Placement: sources

Board photos `original/pics/ZVE-K2771.50_front.jpg` (K2771.50, 1988 parts, mostly DDR/USSR) and `original/pics/ZVE-K2771.10.JPG` (K2771.10, mostly western parts), the scanned schematics and the Robotron 1715 service manual cross-reference table.
The geometry of the position codes predicts the location of every chip in the photo, which is how the table was verified. The pin pitch of 2.5 mm of the LSI chips was measured on the photo.
Wire-wrap pins: manual figure 7-1, A7150 training material p. 205, and the pads on the solder side photo of the K2771.50. The jumpers visible on the photo of the K2771.10 fit.

### Placement: corrections made to the netlists

- `SNBG` → `GNBG`: RDYFF1 and RDYFF2 are the two halves of one 74LS74 (pins 1–6 and 8–13).
- `SNBN`, `SNBW` → `GNBW`: with these, all six inverters of GNBW are used exactly once.
- `BGBG` → `BGBO` (U287 in row BO), `ENOG` → `FNCG` (74LS74 in column FN, row CG).
- `CO1O` → `COBO` (one 74125 package), `GNAO_2` → `GNAO` (one 74LS04 package).
- PPI position read as `EDDS`: the location on the board shows that it must be `EODS` (ED = 99 lies inside the PIT). The netlist and
  the schematic still use `EDDS`.
- PIT and USART have no position code in the scan. `DLDS` and `CFDS` are measured on the solder side photo (uncertainty 1 unit).
  The netlist names are `DxDS_PIT` and `CxDS_USART`.

All chip **types** are unambiguous.

### Placement: limits of the photos

- The solder side (`original/pics/ZVE-K2771.50_back.jpg`) shows only one copper layer; the board is
  multilayer (the manual says 6 layers), so most connections run on inner layers and cannot be
  traced from photos. Visible bottom traces can still confirm individual nets near the connectors.

## 4. Modified CPU card (ZVE)

**Status (2026-12-24): described by Jens (text and sketches), compared with the netlist of the original and with the 34 photos of 2026-12-24. No contradiction found.** Only `AB1` was measured (Jens).

Source marks: **[J]** Jens, **[P]** photo, **[N]** netlist of the original, **[C]** conclusion.

| Change | Source |
|---|---|
| 1 AHDS, 2 DLBG, 3 GNCW, 6 CN1 and CN3, 7 X1:C11, 8 CGCL | [J] [P] |
| 4 FNCG, 5 GVEK | [J], sketch, [P] |
| Pins of the added inverters; GJDI (socketed, date code 1989), EDDS and EPROMs replaced | [P] |

### Check with the photos of 2026-12-24

34 photos of the card without the piggyback board, taken by Jens; a few of them show the front of the machine with the slots, the IDE cable and the CF adapter. They were compared with the photos of the original card, the netlist and the placement plan.
The full-size photos are in the shared project folder, not here. "Seen" means that both ends or the soldered pin can be recognised; it is no continuity check.

| Connection | Result |
|---|---|
| GNCW.8 / `/LB-ADR` | seen: the track to the via beside pin 8 is interrupted, one wire on pin 8 of the socket, one on the via ([photo](../A7100_V30IDE/pics/zve-2026-12-24-gncw-pin8.jpg)). Which of them is CN1.7 and which CN1.8 cannot be followed through the bundle |
| INTA fix, FNCG/P 74LS04 | seen: pin 3 on the LS74 below, pins 4 and 5 bridged, pin 6 with a wire to ENCO.12 ([photo](../A7100_V30IDE/pics/zve-2026-12-24-inta-fix.jpg)) |
| Soft reset, GVEK/P 74LS05 | seen: pin 9 with a wire and the resistor (brown, green, red = 1.5 kΩ) to GND, pin 8 with the wire to X4:B02, soldered to the lead of the connector ([photo](../A7100_V30IDE/pics/zve-2026-12-24-soft-reset.jpg)) |
| PPI pin 39 (`SOFT-RESET`), pin 40 (`SELCLK`) | seen: two wires at the last two pins of the row |
| EODI.12 `/AIOWC`, EODI.13 `/IO-RD` | seen |
| X1:C11, IDE LED | seen: light blue wire on the 11th lead of row C |
| CN3 DB0–DB7 | BGAW pins 1–8, partly hidden by the plug |
| CN3 DB8–DBF | seen: AEBG pins 1–8 |
| CN3 ABC–ABF | seen: AEBO pins 15, 14, 13, 12 |
| CN3 AB4, AB5 | two wires at BGBW pins 15 and 14, the ends are partly hidden |
| CN3 AB1–AB3 | **not visible**, hidden by plug and wires. BGBW pins 18, 17, 16, marked by Jens on 2026-12-25 [J], agrees with the netlist [N] |
| CN3 GND (pins 1–3) | seen: three blue wires at BGAO.10, BGAW.10 and BMBG.7, all of them GND |
| CN1 GND, +5 V | seen: three blue wires, one at EODI.10 (GND), two at the pads of a ceramic capacitor left of DNDI (`EHDM`, `EHDO`). Which of the two is +5 V cannot be seen |

Also seen, all without effect on the netlist:

- **Five capacitors replaced by SMD parts:** column `FF`, at rows `AU`, `BE`, `BM`, `BU`, `CE`, soldered on the pads of the old ones. The wired ones were too high, the piggyback board would not have fitted (Jens, 2026-12-24).
- **The ceramic capacitor left of DNDI is missing** on purpose, the blue supply wires of CN1 use its pads.
- The ceramic capacitor beside DLBG was replaced or turned, so that it lies flat beside the socket.
- **All nine electrolytic capacitors replaced**, see [below](../A7100_V30IDE/docs/zve-changes.md#replaced-capacitors).
- **DIP switch S1 (DJCI) replaced** by a red one: 1 = ON (contacts 03–04), 2 = OFF. This is the factory setting.
- Sockets: CPU, GNCW, GJDI, DLBG, PPI and the four EPROMs.
- The wire-wrap jumpers that can be seen are the same as on the photo of the original card.
- **EEPROMs:** date code 1909 (2019). Under the label the lower edge of a line is visible that looks like `15P`. It is an AT28C64-15PC with 150 ns, not 120 ns as assumed before ([answer 3](#answers-of-jens-2026-12-24)).

### Answers of Jens (2026-12-24)

1. CGCL.10 has continuity to pin 10 of the other three EPROM sockets and to BGBW.18 (all `AB1`). The repair is complete.
2. The ceramic capacitor left of DNDI was left out on purpose. Its pads feed the piggyback board and above all the IDE drives. The piggyback board has many electrolytic capacitors in this area instead.
3. EEPROMs: AT28C64, `15PC`, date code 1909, read from chips with the same date code in his parts box. The labels were not removed. So 150 ns.
4. The values of the capacitors, see the next section.

### Replaced capacitors

All nine electrolytic capacitors of the original card were replaced. Values [J], places [P] (position code of the old body, about ±2 steps). The drawing names exactly nine: C101–C105 at +5 V, C201 and C202 at +12 V, C3 and C4.
**The function follows from the value, the voltage and the place [C]**; the drawing shows no places, so the numbers inside the two groups stay open.

| Place | New part | Part of the drawing, function |
|---|---|---|
| above GNAO, below X1 (`GSAK`) | black, 47 µF 16 V | C101–C105, buffer of +5 V |
| above ENAO, right end of X1 (`EPAI`) | black, 47 µF 16 V | C101–C105 |
| above CIAO, left end of X2 (`DBAL`) | black, 47 µF 16 V | C101–C105 |
| right above AEAO (`AKAK`) | black, 47 µF 16 V | C101–C105 |
| between the PROM CWCL and the USART (`DCDT`) | black, 47 µF 16 V | C101–C105 |
| left above AEAO (`BAAS`) | slim, dark blue, 47 µF 25 V | C201/C202, buffer of +12 V |
| left of X4 (`ENEV`), the old one marked `?7/25` | slim, dark blue, 47 µF 25 V | C201/C202 |
| above X4, beside ECEK (`EEEI`), the old one marked `10/40` | slim, blue, 10 µF 50 V | C3, from `/AUX-RESET` to GND, with R15 and V401 |
| at GNBW (`HCCA`) | yellow, 1 µF 50 V | C4, bus time-out of the 74LS123 GLBO, with R17 and V402 |
| `FFAU`, `FFBE`, `FFBM`, `FFBU`, `FFCE` | SMD, 100 nF 50 V | ceramic decoupling capacitors |

- Jens counted four black ones, the photos show five.
- **The values fit:** 16 V at +5 V and 25 V at +12 V leave enough reserve, and the two old markings that can be read name the same capacities.
- **C4 cannot be checked completely.** The marking of its predecessor and that of R17 cannot be read on the photos. 1 µF gives the usual time-out of about 10 ms if R17 has roughly 30 kΩ. Not measured on this card.

### Repair of the board

The pad or the via of an EPROM pin was damaged when the soldered EPROMs were replaced by sockets [J]. A short wire on the solder side repairs it ([photo](../A7100_V30IDE/pics/zve-2026-12-24-repair-ab1.jpg)):

- From **CGCL pin 10** (`CSDF`) to the **via at `DCDH`**, beside the wire-wrap pin X723 [P].
- CGCL.10 is `AB1` [N]. Jens measured continuity to the other three sockets and to BGBW.18 (2026-12-24) [J]. On the solder side photo of a K2771.50 the shadow of an inner track runs from this pin to the same via [P]. So the wire replaces exactly this track, and the circuit is that of the original [C].

### INTA glitch fix

Sketches of 2023-05-29 and 2023-05-31: [circuit](../A7100_V30IDE/pics/sketch-inta-glitch-fix.jpg), [timing](../A7100_V30IDE/pics/sketch-inta-glitch-timing.jpg).

An interrupt acknowledge has two cycles. INTA-FF (FNCG) toggles with every `LB-INTA`, and the NAND ENCO makes `/F-INTA-ACK` = NOT (`LB-INTA` AND `INTA-FF`), which
ends the first cycle. In the second cycle `LB-INTA` rises 8–12 ns before INTA-FF falls. In this time `/F-INTA-ACK` goes Low. If CLK rises in this moment, RDYFF1
(GNBG) stores it, and the second cycle ends too early. This happened with the ASP at 15 MHz. The delay of two 74LS04 hides the race.

- The circuit in the sketch agrees with the netlist pin by pin [N].
- The race also exists in the original [N]. At 4.9 MHz the clock edge apparently does not hit it.
- The fix depends on the delays of single parts. A new design should take `/F-INTA-ACK` from a clocked register [C].

### Soft reset

[Sketch](../A7100_V30IDE/pics/sketch-soft-reset.jpg) of 2024-07-27. MUTOS can restart the computer: write 84H to CE (port A = output), then 20H to C8 (PA5 = 1). A reset of the CPU alone is not enough,
because ABS or KGS/ABG would not be reset and the ACT would stop with a fatal error; `/AUX-RESET` also creates `/INIT` on the bus.

- The text of Jens names "X4 pin 32"; the sketch, the manual and the netlist say **X4:B02**.
- The reset ends by itself: it sets the PPI to input, and the resistor switches the inverter off [C]. C3 (10 µF) at the same line stretches the pulse [C].
- While port A is an output, it also drives PA0–PA3 (printer status) and PA6, PA7 (`/HIGH`, `/LOW` of the ZPS) against the printer or the ZPS, if one is connected [N]. The same is true when `SELCLK` (PA4)
  is changed. Short, but a new design should use a separate register [C].
  In the machine of Jens (ZVE in slot 3, no secondary bus) `/HIGH` and `/LOW` reach no other card.

### IDE LED

X1:C11 → front panel board A8 (its connection to B9 was cut) → driver transistor → HDD LED. The red HALT LED was replaced by a two-colour LED: red = HALT, orange = disk access. Both never light at the same time,
because the CPU runs during a disk access. [J] The [original front board](../front-board/pics/A7100-front-board.jpg) before the change has a red LED only for HALT (Jens, 2026-12-24).

**X1:C11 is free** (checked 2026-12-22): the operating manual p. 72 lists it as "keine Busverbindung", and the netlist has no connection there. The neighbours are
C10 = `/INIT` and C12 = +12 V. The contacts of the front panel board cannot be checked against an original circuit diagram, we have only a [draft](../front-board/README.md) of our own.

### Divide error (solved)

**Cause, explained by Jens on 2026-12-23: the IDE decoder of an earlier version of the piggyback board.** The present board does not have the error any more.

| | Earlier version | Present version ([`decode.pld`](../A7100_V30IDE/ide-board/gal/decode.pld)) |
|---|---|---|
| IDE address valid | `Exxx` and `/ADV-IO-ADR` | `Exxx` and one of the strobes `/IORC`, `/AIOWC` |
| Interrupt acknowledge (INTA cycle) | taken for an IDE access if the floating address lines happen to show `Exxx` | never, both strobes stay High |
| Remedy | 1.5 kΩ from AD14 to GND: bit 14 is 0, so `Exxx` (1110) cannot appear | none needed. The photos show no such resistor on the card [P] |

**Checked [N]:** the explanation fits the netlist.

- `/ADV-IO-ADR` is only the CPU status `/S2`, stored with the address in AEBW. `/S2` is Low for I/O read, I/O write, HALT **and** interrupt acknowledge.
- The CPU does not drive an address in an INTA cycle. The latch stores what is left on AD11–AD15 from the last transfer, so the error depends on the program and looks random. AD8–ADA carry the cascade address.
- The original card knows the problem: its own I/O decoder DPBW gets `/INTA-CYCLE` in addition to `ADV-IO-ADR`.
- **Why the vector is 0 and not random:** the false `/IDEVALID` pulls `/LB-ADR` Low. This disables the bus controller GJDI, and its `/INTA` is the source of `LB-INTA`. So the PIC misses one of the two pulses and never sends its vector.

| False IDE access in | What the CPU reads |
|---|---|
| the first INTA cycle | the PIC takes the second pulse for the first one. Nobody drives the inverted system bus: 00 = interrupt type 0 = divide error |
| the second INTA cycle | the idle data lines of the IDE cable. 00 if they are Low |

As long as the vector of type 0 points to the monitor, the ROM prints `*Division by 0 attempted*`.

**Simulated** (case C in [sim/](../A7100_V30IDE/sim/README.md#interrupt-acknowledge-run_intapy)): earlier decoder with `E` on AD12–AD15 gives vector 00 at 3.69 and at 15 MHz. With the resistor, or with the present decoder, the vector is correct.
The error does not depend on the clock, so it also explains a divide error in the ACT, which runs with the slow clock. The other wiring of the earlier board is assumed to be the same as today.

**For a new design [C]:** `/ADV-IO-ADR` is valid earlier than the strobes, which is useful for READY and `/LB-ADR`. It can be used if INTA cycles are excluded, for example with `/INTA-CYCLE` like on the original card.

#### Two other ways to a divide error at 15 MHz

Found on 2026-12-22 with the simulation, before the cause was known. They have nothing to do with the IDE decoder. A was seen by Jens on the hardware with the ASP and is fixed. B was never seen.
Jens first remembered a pull-up resistor on an address line; it was the pull-down at AD14.

| | A: the glitch of no. 4 | B: cascade address too late |
|---|---|---|
| What happens | `/F-INTA-ACK` ends the second INTA cycle before the PIC drives its vector | the address of the slave PIC (`CAS0`–`CAS2` → GVEK → AD8–ADA) reaches the address latch AEBO after the end of `ALE`; no slave answers, the time-out ends the cycle after 10 ms |
| Affects | every interrupt | only slave PICs on the system bus, so the ASP at IR3. Not the ACT, it uses the PIC alone |
| Clock | typical delays: vector 00 from 15.6 to 16.7 MHz, correct from 3.7 to 15.4 MHz | typical delays: correct up to 16 MHz. With GVEK, FNCW and the 8288 near the slow end of their data (74125 ≥ 22 ns): vector 00 at 15 MHz |
| Cure | the two inverters of no. 4: correct up to 17 MHz | pull-ups on AD8 and AD9 (address 3 = `011`), or faster parts |

- The limits in MHz depend on the delays of the single parts, so 15 MHz can be good on one card and bad on another. With the slow clock (3.69 MHz) neither of them can happen.
- Case B is a weak point at 15 MHz even if the machine runs now: 8288, 74LS04 and 74125 together may need 60 ns, `ALE` can end 37 ns after the start of T1 (data sheet limits from memory). A 74F125 for GVEK
  and a 74F04 for FNCW would be the clean solution [C]. If a divide error comes back at 15 MHz, start here.

### Schematic of the modified card

Check of 2026-12-22, repeated on 2026-12-24 after the correction of X716:

| Comparison | Result |
|---|---|
| schematic with the three sources | 447 nets, 1790 pins, 0 differences |
| piggyback board with its layout (`.kicad_pcb`) | 78 nets, 243 pins, 0 differences |
| ZVE with the original | 406 nets as in the original, only the 6 pins of the change list differ |

This shows that the drawing agrees with the sources. The changes themselves come from the text, sketches and photos of Jens, nothing was measured.
The jumpers of the modified card have the factory setting (Jens, 2026-12-22). The values of the four SMD capacitors added by hand on the piggyback board are not known.


## 5. Piggyback board

- Design by Jens. Received on 2026-12-22 as `A7100_V30IDE_V1.1.zip`, described as the current state. Drawing dated 2023-11-26. Left out of the repository: KiCad backup files, the footprint cache and the zipped copy of the Gerber files.
- **Two statements in the GAL sources and in the drawing were wrong** (Jens, 2026-12-22; corrected on 2026-12-25 together with the reason for the slow clock, only comments and the text note, no equations; new PDF of the drawing by Jens on the same day): the I/O range `Exxx` does not collide with the AMX P516, these are not I/O addresses of that card. And an IDE access does not finish in 4 clocks.
  Probable reason: `/IDEVALID` waits for `/IORC` or `/AIOWC` and passes two GALs, so READY comes too late for the end of T2 at 15 MHz (not simulated).
- **Built board compared with the files**, from the photos of 2024-07-28: revision 1.1, with four SMD capacitors added on the solder side at the two GALs, the D71011 and the 8284 plug (item 2 of the wish list). The debug connector J1 (item 3) is fitted. The GAL fuse files were not checked against their sources.
- **Clock switching:** Jens (2026-12-22) and his comments in [`clkctrl.pld`](../A7100_V30IDE/ide-board/gal/clkctrl.pld); the calculations are from this project. The limit of 3.75 MHz was found by Jens by trying and explained on 2026-12-23 with [`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc), which uses measured times of the V30.
  `LOOP` with 16.0 clocks per turn was measured in the RAM on 2026-12-23. The KES needs 1.10 ms after a reset: [measured](../floppy-images/src/measure/README.md#results-on-the-machine) on 2026-12-23.
- **Switching by hand:** `Clock_Speed_Switch.txt` of Jens (2026-12-23), values seen on the machine, compared with the GAL source, the netlist and the ROM. The text calls the step `O C8,0` the switch to 15 MHz; it is not needed.
  `No device ready` after switching: Jens, 2026-12-23. BASIC under SCP 1700: Jens, 2026-12-23. The 1.3 kΩ for R3 in the text are wrong, it has 1.5 kΩ as in the schematic (Jens, 2026-12-23).
- **Earlier version of the decoder:** it used `/ADV-IO-ADR` and answered some INTA cycles, which gave a divide error (Jens, 2026-12-23), see section 4.
- **Connection to the ZVE:** the solder points of CN3 come from the [photos of 2026-12-24](#check-with-the-photos-of-2026-12-24) and agree with the netlist of the original. The points of AB1–AB3 are not visible there; Jens marked them on 2026-12-25: BGBW pins 18, 17, 16, also in agreement with the netlist. An older marked photo was partly wrong and is not used as a source any more (Jens, 2026-12-25).
  CN1 confirmed by Jens on 2026-12-22.
- The IDE registers are derived from the GAL equations.


## 6. SRAM card

- Design by Jens. Received on 2026-12-22 as `A7100_SRAM_V1.1.zip`, filed for information. Left out of the repository, still in the zip file in the shared project folder: KiCad backup files and footprint cache, zipped copy of the Gerber files,
  the IDA database of the ROM (may contain licence data), the ROM files (the patched ROM V1.1, removed from the repository on 2026-12-27), duplicate photos and photos of the room. The date in the file of `DSC02661` is wrong.
- Checked on 2026-12-22: the nets of the PCB file agree with the schematic drawing for address, data and control lines, and the fuse map `ctrl.jed` agrees with the equations in `ctrl.pld` (both read by hand). Not measured on hardware.
- **SCP 1700 and CP/K:** the guess of Jens that the systems look for the end of the RAM without a limit is right (solved 2026-12-22). Examined on images of his disks "SCP 1700 V2.2" and "CP/K 86 V 2.2" (not in the repository, third-party software).
- Switch between 896K and 1 MiB: the logic was checked for all input combinations; not built, not compiled.

### Check of the patched disks

In the simulation of the complete A7100 (`original/sim`, original ZVE with 8086, patched ROM, KGS terminal, 1 MiB of RAM), with a few changes that are not in the repository
(1 MiB, more functions of the disk controller, a long self test routine skipped):

| Disk | Result |
|---|---|
| SCP, unchanged | prints `SCP-Version 2.2`, then the loop tests 2000, 4000 … E000, 0000, 2000 … and does not end (stopped after 3000 tests) |
| SCP, patched | prints `MEMORY SIZE :896 K BYTES`, asks for the memory disk, `A>`, `DIR` lists the files |
| CP/K, unchanged | stops after `Drucker: Centronics`, same endless loop |
| CP/K, patched | prints `Hauptspeicher 896 kByte`, asks for the RAM disk, `A>`, `DIR` lists the files |

Counter-check with 896K (ZPS and three OPS, original ROM, unchanged SCP disk): each of the two loops of SCP ends after 7 tests at E000, and the boot goes on.

The loop alone, old and new, was also run for every size from 128K to 896K and for 992K: both find the same size and leave the RAM intact, only the old one never ends with 992K.

**On the real machine** (Jens, 2026-12-23, V30 at the slow clock, 1 MiB, images on a Gotek as drive F3): the unchanged SCP disk hangs after `SCP-Version 2.2`, as in the simulation. The patched one
leaves the loop, but then stops with `The File SCP.SYS Not Found On This Disk` and `*Break* at 0600:00F7`. The reason is the drive number, see the next section. With both changes on the disk SCP boots on the real machine.
CP/K could not be tested, the Gotek rejects both images (error 31).

### SCP 1700 V2.2 boots only from F0 and F1

Proof: the monitor dump of the real machine shows drive 3, track 3 at 0600:197E and in the buffer 0600:19ED the text that is on cylinder 3, head 0 of the image. Without the change the simulation gives the same message as the real machine.

**Confirmed on the real machine** (Jens, 2026-12-23, photo): with the patched loop and the patched F3 block the disk boots from the Gotek as F3 with the 1 MiB card, shows
`MEMORY SIZE :896 K BYTES`, and `DIR` at `D>` lists all files, the same as in the simulation. The clock of this test is not noted; the tests before it ran at the slow clock.
