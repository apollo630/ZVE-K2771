# ZVE K2771 – CPU card of the Robotron A7100

| Folder | Content |
|---|---|
| [`original/`](original/README.md) | the unmodified card: manual, scans, reconstructed KiCad schematic, simulation, ROM sources |
| [`A7100_V30IDE/`](A7100_V30IDE/README.md) | the modified card as it is in the machine today: NEC V30 at 15 MHz, piggyback board with IDE interface, 1 MiB SRAM, new ROM (V2.6 in the EPROMs since 2026-12-26), [schematic](A7100_V30IDE/schematic/A7100_V30IDE.pdf) |
| [`A7100_RASPI/`](A7100_RASPI/README.md) | planned reimplementation with a Raspberry Pi in the 8086 socket (plan accepted on 2026-12-30, nothing built yet) |
| [`floppy-images/`](floppy-images/README.md) | images of all own floppies, ready for a Gotek, with their sources: hardware test, CF test, measuring, timer test, start floppies |
| [`front-board/`](front-board/README.md) | front board (FBG) of the A7100: draft schematic, findings |
| [`docs/project-notes.md`](docs/project-notes.md) | findings, decisions and open questions of all parts. Read it first |
| [`docs/verification.md`](docs/verification.md) | origin and checks of the statements in the reference documents, connections with weaker evidence |

Rule: `original/` describes only the card as Robotron built it. Everything that belongs to a modification goes into the folder of
the modification. `python3 docs/check_links.py` checks all links between the documents.
