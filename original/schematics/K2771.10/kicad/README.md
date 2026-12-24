# ZVE K2771.10 - KiCad schematic

Complete schematic of the CPU card on 16 pages, drawn by function. The connections are taken from the original drawing 1.31.035010.1/104 and tested in a
[logic simulation](../../../sim/README.md) of the whole board. They have not been verified by continuity measurement, so the schematic is not released
for manufacturing. Sources, checks and connections with weaker evidence: [verification record](../../../../docs/verification.md#3-schematic-and-placement-of-the-original-card).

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

`T1xx` = 74xx, `T2xx` = 74Hxx, `T3xx` = 74Sxx, `T5xx` = 74LSxx (DDR DL0xx), `K` = 74LS MSI
(`K175` = 74LS175), `M` = 74 standard MSI (`M125` = 74125), `N` = 74S MSI (`N140` = 74S140),
`P450` = SN75450 / K155LP7, `U2xx` = Intel 82xx, `Q3xx` = LSI peripherals. `T123` is a 7423
(dual 4-input NOR with strobe), not a 74123.

## Remarks

- Values of discrete parts are not given in the drawing.
- `H1`-`H3` are drawn as power symbols. The electrical rules check of KiCad may therefore report them as not driven; that is not an error of the board.
- R1–R4 at the crystals are fitted on the card, but missing in the original drawing.
- X716 (pin 26 of the EPROM sockets) is open in the factory setting. X718 beside it carries +12 V.
