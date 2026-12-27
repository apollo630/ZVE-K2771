# A7100_V30IDE - Schematic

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
| `../tools/check_v30ide.py` | compares the netlist exported by KiCad with the sources, the layout of the piggyback board and the original. Results: [verification record](../../docs/verification.md#schematic-of-the-modified-card) |

```
python3 A7100_V30IDE/tools/gen_v30ide.py      # writes the pages and the PDF, needs kicad-cli 7
python3 A7100_V30IDE/tools/check_v30ide.py
```

## Remarks

- The jumpers (dashed orange) show the factory setting of the A7100, which the modified card keeps.
- Four additional SMD capacitors on the piggyback board are only mentioned as text, without a value.
- The contents of the EPROMs differ ([new ROM](../rom/v30ide/README.md)), the circuit does not.
