# ZVE K2771.10 – KiCad schematic (reconstructed from the scans)

**Status: complete schematic on 15 pages, all pins read, no open items.** The connections come from the scans, were compared
pin by pin with an independent reconstruction (see "Second source") and tested in a logic simulation of the whole board
([`sim/`](../../../sim/README.md)). They have not been checked by continuity measurement, so the schematic is not verified
for manufacturing. What is less certain than the rest is listed under
[Candidates for a continuity check](#candidates-for-a-continuity-check).

To view it, open [K2771.10.pdf](K2771.10.pdf) (text can be searched) or `K2771.10.kicad_pro` in KiCad 7 or newer.

## Pages

| Page | File | Content | Original drawing |
|---|---|---|---|
| 1 | `K2771.10.kicad_sch` | block diagram, contents, how to read the pages | |
| 2 | `clock` | clock generator 8284, reset, ready logic | sheet 1 |
| 3 | `cpu` | 8086, both bus controllers 8288, bus arbiter 8289 | sheet 1 |
| 4 | `address` | address latches, address drivers | sheet 1 |
| 5 | `databus` | data bus drivers | sheet 3 |
| 6 | `control` | enable and direction of the drivers, `/BHEN` | sheet 1 |
| 7 | `cycle` | wait states, ALE, interrupt cycle, bus lock, NMI | sheet 1 |
| 8 | `decoder` | decoder for EPROM, ZPS and I/O | sheet 2 |
| 9 | `eprom` | 4 EPROMs | sheet 2 |
| 10 | `timer` | bus clock, divider, 8253 | sheet 2 |
| 11 | `serial` | 8251, current loop (X3) | sheet 2 |
| 12 | `parallel` | 8255, printer (X5), port C | sheet 2 |
| 13 | `interrupt` | interrupt inputs, wire-wrap field, 8259 | sheet 3 |
| 14 | `inta` | interrupt acknowledge, cascade address, bus time-out | sheet 3 |
| 15 | `connectors` | X1, X2, X4 | sheets 1-3 |
| 16 | `supply` | constant levels, decoupling, supply pins, unused gates | sheet 3 |

Other files: `zve.kicad_sym` (symbols of the Robotron types, pinout of the TTL or Intel equivalent), `netlist/sheet*.net.txt`
(the **source** of all connections, one file per sheet of the original drawing), `netlist/open-items.txt` (generated: single-pin nets
and uncertain pins).

## Changing the schematic

| What | Where |
|---|---|
| connections | `netlist/sheet*.net.txt` |
| position of a part, label or bus | `tools/pages.py`, one function per page |
| symbols | `tools/symbols.py` |

```
python3 tools/gen_kicad.py            # all pages and the PDF, about 20 s; gen_kicad.py cpu = only this page
python3 tools/check_kicad.py          # compares KiCad's netlist export with netlist/*.net.txt
cd sim && make -B -j4 test            # after a change of the connections
```

The wires are drawn by a small router (`tools/router.py`), so a part can be moved without drawing its wires again. The generator
**overwrites** the `.kicad_sch` files, so changes made in KiCad get lost with the next run. `check_kicad.py` also works for a schematic
that was changed by hand: it shows whether the connections are still the same.

## Conventions

- Signals run from left to right. A label in a frame continues on other pages; their numbers follow in brackets, then the
  contact of the connector: `/XACK [15] X1:B10`. A label without a frame is only used on its page.
- Heavy lines are buses: `{AD}`, `{AB}`, `{DB}`, `{ADR}` = `/ADR0`..., `{DAT}` = `/DAT0`.... The digits are hexadecimal, as in the original
  (`ABA` = address 10, `AB13` = address 19).
- Gates are drawn one by one (`D6A`, `D6B`, ...), with the type and below it the **Robotron position code** (e.g. `FNCW`), which
  is also the position on the board. `?` = not legible. LSI and MSI circuits show the equivalent type below the symbol.
- References: ICs `D1...`, resistor networks `RN1...`; discrete parts and pins keep the designator of the drawing (`R15`, `C601`, `V101`,
  `X724`).
- `H1`, `H2`, `H3` are constant High levels, made by three inverters (page 16).
- Net names: signal name from the drawing (e.g. `/SB-AEN`), else `N<no>` = handwritten net number from the scan. In the
  netlists `n_<...>` = local helper net without a name. `+5V` = A, `GND` = B, `+12V` = D in the original.
- **Dashed orange lines** show the jumpers that the factory sets for the A7100 (manual table 7-21, solder link W103, DIP switch S1). They are drawn
  only, the pins are not connected in the netlist.
- Connectors X1-X5 per the manual, appendix 2; wire-wrap and solder pins X7xx-X9xx are single-pin parts.

## Robotron type codes

Verified with the cross-reference table in the Robotron 1715 service manual:
`T1xx` = 74xx, `T2xx` = 74Hxx, `T3xx` = 74Sxx, `T5xx` = 74LSxx (DDR DL0xx), `K` = 74LS MSI
(`K175` = 74LS175), `M` = 74 standard MSI (`M125` = 74125), `N` = 74S MSI (`N140` = 74S140),
`P450` = SN75450 / K155LP7, `U2xx` = Intel 82xx, `Q3xx` = LSI peripherals. `T123` is a 7423
(dual 4-input NOR with strobe), not a 74123.

The board photo `pics/ZVE-K2771.10.JPG` confirms these mappings: SN7438N (T138), SN7423N (T123),
SN74S140N (N140), DS75450N / MC75450P (P450), HD74S02P / HD74S04P (T302/T304), DM74S30N (T330),
74LS51/74LS74A/74LS123/74LS175/74LS193, SN74125N (M125), K155ID4 = 74155 (M155), M5L8226P (U226),
DP8303N used for the inverting transceivers (U287 = 8287 function), 4 x M2764 EPROMs.

## Sources used for verification

- Sheet 1: the K2771.30 sheet 1 scan (`../../K2771.30/scan/stitched/ZVE30_1.TIF`) is almost identical
  and far more legible than the K2771.10 scan; differences in revision are possible.
- Manual `ZVEK2771.pdf`: connector pinouts, jumper tables (7-9/7-10 EPROM, 7-21 default jumpers).
- Intel/TI data sheets for 8086, 8284, 8288, 8289, 8282/8286/8287, 8226, 8251, 8253, 8255, 8259, 74xx.

- Photos of a K2771.50 board (`pics/ZVE-K2771.50_front.jpg`, `_back.jpg`), whose hardware is identical.

## Second source: the schematic and layout by Stefan311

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

## Consistency checks

- No net with a single pin, no pin marked as uncertain (`netlist/open-items.txt`).
- All 47 single-signal sheet crossings (`Qnn(xx)`) carry the same signal on every sheet they name.
- No two push-pull outputs are connected together, and every logic net has a possible source (output,
  bidirectional pin, pull-up, jumper pin or connector contact).
- Pins missing from the netlists belong to gates that are not drawn (assumed unused), or are not drawn at all
  (8284 pin 15 `/ASYNC`, SN75450 pin 8 substrate).

## Candidates for a continuity check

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
| 6 | 13 | X801 - D2 pin 4; X809 - X928, and no IC pin there (remove the jumpers X928-X929 and X809-X825 first) | the A7150 material mentions a third input of the interrupt OR gate, see [project notes](../../../../docs/project-notes.md), section 9 |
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

## Remarks and known gaps

- The PROM CWCL (74S571) pin 13 is driven by gate ENBO pin 11, as drawn. The handwritten net number 577 at this pin is
  wrong; the track is visible on the K2771.50 photos.

- Handwritten net numbers and notes were added to the scans by hand later; the drawing has priority over them.
- R14 (LED series resistor of V102): the designator is partly cut by a fold in the scan.
- Values of discrete parts are not given in the drawing.
- `H1`-`H3` are drawn as power symbols. The electrical rules check of KiCad may therefore report them as not driven; that is not an error of the board.
- The analogue part of the current loop interface (optocouplers, SN75450 transistors) was only checked by hand.
