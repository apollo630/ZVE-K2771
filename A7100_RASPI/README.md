# A7100_RASPI: Raspberry Pi in the 8086 socket

Planned reimplementation of the CPU side of the A7100: a card with a Raspberry Pi 4B and an FPGA takes over the CPU, the memory and the IDE devices. The ZVE K2771 goes back to its original state. The present hardware with the piggyback board is in [`../A7100_V30IDE/`](../A7100_V30IDE/README.md).

**Status (2026-12-30): plan accepted by Jens and critically reviewed. Phase A is running: reference values (A6), access of the KES to the memory (A3) and the measurements (A5) are done; requirements (A1) and interfaces (A4) are written and wait for the approval of Jens; A2 is open. Nothing is ordered or built yet.**

| Path | Content |
|---|---|
| [`plan.md`](plan.md) | requirements, design, tasks and their order, measurements, open questions |
| [`requirements.md`](requirements.md) | all requirements, each with its test (A1) |
| [`interfaces.md`](interfaces.md) | ports, memory, interrupts and minimum distances (A4) |
| [`review.md`](review.md) | critical review of the plan (phase R), 11 findings, all worked into the plan |
| [`comparison.md`](comparison.md) | the three possibilities for a reimplementation. Jens decided for B, the Raspberry Pi in the CPU socket |
| `pics/` | drawings of the plan (SVG), made by the `gen_*.py` scripts in `tools/` |
| `tools/` | generators of the drawings; calculations for the [CPU cable](tools/cable-noise.py) and the [leads of the logic analyser](tools/probe-noise.py); [`status-shares.py`](tools/status-shares.py) evaluates captures of the CPU status lines |

Findings and decisions: [project notes](../docs/project-notes.md). Schematics, layout, FPGA design and software get their own folders here when they are started.
