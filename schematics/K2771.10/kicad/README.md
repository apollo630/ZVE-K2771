# ZVE K2771.10 – KiCad schematic (reconstructed from the scans)

**Status: netlist-style schematic, first pass plus a verification pass.** Not verified for manufacturing.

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

## Known gaps

See `netlist/open-items.txt` (currently about 90 uncertain pins and 90 single-pin nets).
Main remaining areas: IFSS interface (P450, optocouplers), clock dividers K193, USART DSR,
chip-select/direction of the system-bus data drivers (U287), EPROM chip-select assignment,
some interrupt-matrix pins on sheet 3.
