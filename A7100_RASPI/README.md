# A7100_RASPI: Raspberry Pi in the 8086 socket

Planned reimplementation of the CPU side of the A7100: a card with a Raspberry Pi 4B and an FPGA takes over the CPU, the memory and the IDE devices. It works with an unmodified ZVE, a K2771.50. The present hardware with the piggyback board is in [`../A7100_V30IDE/`](../A7100_V30IDE/README.md).

**Status (2027-01-02): plan accepted by Jens and critically reviewed. Decided on 2027-01-01: the card gets a ZVE of its own, a [K2771.50](plan.md#the-zve-for-the-card-k277150); the V30IDE card stays complete as fallback. Phase A is complete, its documents A1, A2 and A4 are approved. Done on 2027-01-01: the [FPGA](fpga/README.md), which runs in the simulation of the ZVE (C1 to C5), and the [emulator](emulator/README.md) as software on a PC (B1). The two are not yet connected (B6). The [trial layout](trial-layout/README.md) (C6) shows that the card is feasible. Decided on 2027-01-02: the card gets a [full right side behind the CPU socket](plan.md#full-right-side-behind-the-cpu-socket). The [CPU socket of the K2771.50](cpu-socket.md) is fitted and tested since 2027-01-02. Next: the [measurement on a real Raspberry Pi 4B](emulator/bench/README.md) (B2), released on 2027-01-02, the programs are ready. Default ROMs: V1.1 in the EPROMs of the ZVE at the end, our V30IDE ROM (V2.7) as a file in the Raspberry Pi. Nothing of the card is ordered or built yet.**

| Path | Content |
|---|---|
| [`plan.md`](plan.md) | requirements, design, tasks and their order, measurements, open questions |
| [`requirements.md`](requirements.md) | all requirements, each with its test (A1) |
| [`interfaces.md`](interfaces.md) | ports, memory, interrupts and minimum distances (A4) |
| [`bus-cycles.md`](bus-cycles.md) | the 40 contacts of the 8086 socket, all bus cycles with times and limits, rules for the FPGA (A2) |
| [`docs/Bus-Access.md`](docs/Bus-Access.md), [PDF](docs/Bus-Access-V1.0.pdf) | reference document: every kind of bus access step by step, original and Raspberry Pi card side by side, with two overview pictures. **Update it with every change of the design** |
| [`protocol.md`](protocol.md) | protocol between Raspberry Pi and FPGA (C1) |
| [`fpga/`](fpga/README.md) | FPGA: design, [pin list](fpga/pins.md), tests and results (C1 to C5) |
| [`trial-layout/`](trial-layout/README.md) | trial layout of the card in KiCad 10: placement, routing, findings, files for a price (C6) |
| [`cpu-socket.md`](cpu-socket.md) | fitting the CPU socket of the K2771.50: steps, continuity of all 40 contacts, measurements |
| [`profiling.md`](profiling.md) | concept of tools to tune MUTOS: memory map, `perf`, flame graphs; the hooks they need in the emulator. Built only after F5 |
| [`review.md`](review.md) | critical review of the plan (phase R), 11 findings, all worked into the plan |
| [`comparison.md`](comparison.md) | the three possibilities for a reimplementation. Jens decided for B, the Raspberry Pi in the CPU socket |
| `pics/` | drawings of the plan (SVG), made by the `gen_*.py` scripts in `tools/` |
| [`emulator/`](emulator/README.md) | the emulated CPU with ports, brake, keys and debugger (B1): written and tested on a PC on 2027-01-01 |
| [`sim/`](sim/README.md) | the card in the simulation of the ZVE: all tests of the board, times against the data sheets, diagrams of the bus cycles |
| `tools/` | generators of the drawings; calculations for the [CPU cable](tools/cable-noise.py) and the [leads of the logic analyser](tools/probe-noise.py); [`status-shares.py`](tools/status-shares.py) evaluates captures of the CPU status lines |

Findings and decisions: [project notes](../docs/project-notes.md). Schematics, final layout and software get their own folders here when they are started.
