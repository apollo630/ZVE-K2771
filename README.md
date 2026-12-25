# ZVE K2771 – CPU card of the Robotron A7100

| Folder | Content |
|---|---|
| [`original/`](original/README.md) | the unmodified card: manual, scans, reconstructed KiCad schematic, simulation, ROM sources |
| [`A7100_V30IDE/`](A7100_V30IDE/README.md) | the modified card: NEC V30 at 15 MHz, IDE interface, 1 MiB SRAM, patched ROM, new ROM (V2.3 in the EPROMs since 2026-12-25, V2.6 ready for the test) |
| [`docs/project-notes.md`](docs/project-notes.md) | findings, decisions and open questions of all parts. Read it first |
| [`docs/verification.md`](docs/verification.md) | origin and checks of the statements in the reference documents, connections with weaker evidence |

A third folder for a clean reimplementation is planned, with three possibilities: [docs/reimplementation.md](docs/reimplementation.md).

Rule: `original/` describes only the card as Robotron built it. Everything that belongs to a modification goes into the folder of
the modification.
