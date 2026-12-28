# Original ZVE K2771

The card as Robotron built it (K2771.10, .30 and .50 have identical hardware), and the A7100 around it.

| Path | Content |
|---|---|
| `ZVEK2771.pdf` | manual of the card (German scan); [summary](docs/ZVEK2771_manual_summary.md) |
| `docs/` | [placement plan with coordinates](docs/K2771_placement_plan.pdf) (all chips, wire-wrap pins, pin signals); also: [A7100 system](docs/a7100-system.md), [self test and monitor](docs/a7100-act-monitor.md) |
| `schematics/` | scans and the [KiCad schematic](schematics/K2771.10/kicad/README.md) of the K2771.10 |
| `front-board/` | [draft schematic of the front board](front-board/README.md) (LEDs, RESET key, fan monitoring), traced from photos |
| `sim/` | [logic simulation](sim/README.md) of the card and of a complete A7100 |
| `roms/` | ROM images of the ZVE and the KGS; [commented sources](roms/ROM_A7100/src/README.md) of the A7100 ROM |
| `tools/` | generator and checker of the schematic, generator of the placement plan, stitching of the scans |
| `pics/` | photos of the cards, of the [backplane from the rear](pics/A7100-backplane-rear.jpg) and [front](pics/A7100-backplane-front.jpg), and of the original [front board](pics/A7100-front-board.jpg) |

Origin and checks of the statements in the reference documents: [verification record](../docs/verification.md).

Paths in the documents of this folder are relative to `original/`.
