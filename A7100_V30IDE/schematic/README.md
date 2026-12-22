# Schematic of the A7100_V30IDE

The complete modified CPU card: ZVE K2771 with NEC V30, piggyback board A7100_V30IDE V1.1 and all changes on the ZVE.
**[Schematic as PDF](A7100_V30IDE.pdf)** (19 pages A3), KiCad 7 project `A7100_V30IDE.kicad_pro`.

- Pages 2–16 are the pages of the [original](../../original/schematics/K2771.10/kicad/README.md), with the same numbers, places and designators.
- **Red frames** are changed or added parts, **red wires** changed or added connections, red text explains the change.
- Page 17 lists all changes and shows the plugs of the piggyback board. Pages 18 and 19 show the piggyback board itself.
- Designators with a `B` in front belong to the piggyback board: `BU5` = U5 in its [KiCad project](../ide-board/README.md).
- `FNCG/P` and `GVEK/P` are the ICs soldered on top of FNCG and GVEK.

## Sources and tools

Do not edit the `.kicad_sch` files, they are generated.

| File | Content |
|---|---|
| `../../original/schematics/K2771.10/kicad/netlist/` | netlists of the original, used unchanged |
| `netlist/zve-changes.txt` | the changes on the ZVE: replaced types, moved pins, added parts. The generator stops if the original does not have the expected state |
| `netlist/ide-board.net.txt` | netlist of the piggyback board, taken from its layout |
| `../tools/gen_v30ide.py` | generator; uses the one of the original (`original/tools`) |
| `../tools/v30ide_pages.py` | changes on the pages, new pages |
| `../tools/check_v30ide.py` | check, see below |

```
python3 A7100_V30IDE/tools/gen_v30ide.py      # writes the pages and the PDF, needs kicad-cli 7
python3 A7100_V30IDE/tools/check_v30ide.py
```

## Check (2026-12-22)

`check_v30ide.py` reads the netlist that KiCad exports from the schematic:

| Comparison | Result |
|---|---|
| schematic with the three sources | 447 nets, 1790 pins, 0 differences |
| piggyback board with its layout (`.kicad_pcb`) | 78 nets, 243 pins, 0 differences |
| ZVE with the original | 406 nets as in the original, only the 6 pins of the change list differ |

This shows that the drawing agrees with the sources. The changes themselves come from the text, sketches and photos of Jens, nothing was measured.

## Limits

- The jumpers (dashed orange) are the factory setting of the A7100. The modified card has the same setting (Jens, 2026-12-22).
- The four SMD capacitors added by hand on the piggyback board are only mentioned as text, their values are not known.
- The contents of the EPROMs differ ([patched ROM](../rom/README.md)), the circuit does not.
