# Original ZVE K2771

The card as Robotron built it (K2771.10, .30 and .50 have identical hardware), and the A7100 around it.

| Path | Content |
|---|---|
| `docs/` | [manual of the card](docs/ZVEK2771.pdf) (German scan) and its [summary](docs/ZVEK2771_manual_summary.md); [placement plan with coordinates](docs/K2771_placement_plan.pdf) (all chips, wire-wrap pins, pin signals); also: [A7100 system](docs/a7100-system.md), [self test and monitor](docs/a7100-act-monitor.md) |
| `schematics/` | scans and the [KiCad schematic](schematics/K2771.10/kicad/README.md) of the K2771.10 |
| `sim/` | [logic simulation](sim/README.md) of the card and of a complete A7100 |
| `roms/` | ROM images of the ZVE and the KGS; [commented sources](roms/ROM_A7100/src/README.md) of the A7100 ROM |
| `tools/` | generator and checker of the schematic, generator of the placement plan, stitching of the scans |
| `pics/` | photos of the cards, and of the [backplane from the rear](pics/A7100-backplane-rear.jpg) and [front](pics/A7100-backplane-front.jpg) |

The front board has its own folder: [`../front-board/`](../front-board/README.md).

Origin and checks of the statements in the reference documents: [verification record](../docs/verification.md).

Paths in the documents of this folder are relative to `original/`.

License: ROM images, manual and scans in this folder are historical Robotron material and not under the MIT License, see part 2 of [LICENSE](../LICENSE).
