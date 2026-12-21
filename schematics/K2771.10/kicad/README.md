# ZVE K2771.10 – KiCad schematic (reconstructed from the scans)

**Status: netlist-style schematic, all pins read, no open items.** The connections come from the scans, were compared
pin by pin with an independent reconstruction (see "Second source") and tested in a logic simulation of the whole board
([`sim/`](../../../sim/README.md)). They have not been checked by continuity measurement, so the schematic is not verified
for manufacturing.

## Layout

| File | Content |
|---|---|
| `K2771.10.kicad_pro` / `.kicad_sch` | project and root sheet with 3 hierarchical sub-sheets |
| `sheet1.kicad_sch` | sheet 1 – CPU, clock/reset/ready, bus controllers, arbiter, address latches/drivers |
| `sheet2.kicad_sch` | sheet 2 – EPROMs, PROM decoder, I/O decoder, PIT, USART, PPI/Centronics, bus clock, IFSS |
| `sheet3.kicad_sch` | sheet 3 – PIC, interrupt matrix, data bus drivers, time-out, power, connectors X1–X5 |
| `zve.kicad_sym` | symbol library of the Robotron types (pinout = TTL/Intel equivalent) |
| `K2771.10.pdf` | PDF export for viewing |
| `netlist/sheet*.net.txt` | **source**: netlists transcribed from the scans (edit these) |
| `netlist/open-items.txt` | generated: single-pin nets and uncertain pins |

The `.kicad_sch` files are generated from the netlists:

```
cd schematics/K2771.10/kicad
python3 ../../../tools/gen_kicad.py
```

So make corrections in `netlist/*.net.txt` and regenerate (KiCad 7 or newer).

## Conventions

- Every IC is **one package with all pins**; connections use net labels (the original
  drawing is not redrawn). Gates are not split into units.
- References: ICs `D1…`, resistor networks `RN1…`; discrete parts and pins keep their designator from
  the drawing (`R15`, `C601`, `V101`, `X724`). The **Robotron position code** (e.g. `FNCW`) is shown
  in italics above each symbol (field `Position`), the equivalent type in field `Equivalent`.
- Net names: signal name from the drawing (e.g. `/SB-AEN`), else `N<no>` = handwritten net number
  from the scan, else `n_<…>` = local helper net. `+5V` = A, `GND` = B, `+12V` = D.
- A **red "?"** at a pin = connection read with uncertainty (list in `open-items.txt`).
- Connectors X1–X5 per the manual, appendix 2; wire-wrap/solder pins X7xx–X9xx are single-pin parts.
  Jumpers (manual table 7-21) are **not** inserted.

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

## Remarks and known gaps

- The PROM CWCL (74S571) pin 13 is driven by gate ENBO pin 11, as drawn. The handwritten net number 577 at this pin is
  wrong; the track is visible on the K2771.50 photos.

- Handwritten net numbers and notes were added to the scans by hand later; the drawing has priority over them.
- R14 (LED series resistor of V102): the designator is partly cut by a fold in the scan.
- Values of discrete parts are not given in the drawing.
- The analogue part of the current loop interface (optocouplers, SN75450 transistors) was only checked by hand.
