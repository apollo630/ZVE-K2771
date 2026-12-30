# Project notes: findings, decisions, open questions

The durable record of what this project has found out. **Read it before starting work. Update it with every pull request**,
and as soon as a finding is established. Rules for this file:

- Record hardware facts, decisions, documentation errors, open questions, workflows and dead ends.
- Link to a detailed document if there is one; do not copy it.
- Give source and date. Mark what is assumed or not yet merged. Correct or remove entries that turn out to be wrong.
- English only, no personal details.
- **Dates and status in all Markdown files must always be up to date** (Jens, 2026-12-24). With every pull request check the status lines, tables, "next" and "open" points that the change makes outdated, also in other files.
- Paths without a leading folder name (`sim/`, `tools/`, `schematics/`, `roms/`, `pics/`) are inside `original/`.

Last update: 2026-12-30 (Raspberry Pi board: phase A released, A6 in work, copy of the DOM exists, MUTOS starts from it in the simulation; critical review finished, its 11 findings worked into the plan, among them the level at PA4 without the piggyback board, no MUTOS in A7, D3 and F2, `/BHE` to the end of the cycle; ROM V2.6 needs a V30, so the tests at 4.9 MHz use the V30 and not the 8086, V30 with the 8284 to be tried first, block diagrams, cost table; before that: draft schematic of the front board, second critical review of the expensive card, FPGA pins counted again, counter board decided as a sample of the card, MachXO2 confirmed as FPGA after a comparison with the Gowin GW1N-9; reset over `/INIT` without a wire, RUN LED as bright as today, measuring header at the panel, panel, updates, more ports, tables of all ports and settings, counter board, GND in the sockets, list of measurements completed, RESET key after a remote switch-on, EPROMs of the KES; parts of front board, KES and KGS from photos; manual of the AFS read: no interrupts, slot 9 is allowed, its EPROMs are not needed for the Raspberry Pi board; the schematic PDF of the piggyback board has the corrected note, exported by Jens on 2026-12-25). Before: 2026-12-27 (decision for the Raspberry Pi in the CPU socket, draft plan with drawing of the card in slot 4, CF cable with 44 pins at its present place, socket board, test set-up, cost and list of measurements, variant with the Raspberry Pi 4B on the final card, measuring header arranged for the logic analyser, socket board without bracket, first measurements at the ZVE, proposal for the CF card over USB instead of IDE, speed and origin of the CPU emulation, crosstalk of the CPU cable, USB card reader behind the housing cover, change of the CF card under MUTOS, CF over USB decided, one card without a test card, all lines of X1 checked; cold start with ROM V2.6 without an error; patched ROM V1.1 removed). Before: 2026-12-26 (hardware test floppy V1.2 passes on the machine; test picture of the KGS explained; V2.6 of the new ROM is in the EPROMs, all tests GO; cause of the timer error proven on the machine with timer test 1.2; IDE failure after the change of the EPROMs: broken +5 V wire at CN4). Before: 2026-12-25 (first run of the hardware test floppy V1.1 on the machine: hang in 1D and 21 and errors in 14 were errors of the program, V1.2; the KGS answers only after INT was cleared; the simulation can run the real firmware of the KGS; cause of the timer error after a cold start found: the PIT holds only one latched value at a time, new ROM V2.6 and timer test floppy 1.2; hardware test floppy with all tests of the A7100 documentation, reference manual and simulation output; details of KES, AFS, SIO and terminal cards; search for the LACS floppy of the A7100, its documentation read; V2.3 is in the EPROMs, timer error at three cold starts; ACT manual reworded completely to make it easier to understand; comments of the three GAL sources and the text note in the KiCad schematic of the piggyback board corrected; Jens removed 16 photos from `A7100_V30IDE/pics/` and `A7100_V30IDE/sram/pics/`, links adapted; one of them had partly wrong marks for the solder points of CN3, so older pictures with such marks are no source; solder points of AB1–AB3 confirmed by Jens: BGBW pins 18, 17, 16). Before: 2026-12-24 (reference documents reworked in a neutral style, their evidence moved to [verification.md](verification.md), two errors in the factory jumpers corrected; ACT document is now a reference manual; changes on the ZVE of Jens checked with 34 photos, ROM chips have 150 ns, all capacitors assigned; slots of the machine; status lines of all documents checked; results of the test floppy for CF cards; ROM V2.3; third possibility for the reimplementation). Before: 2026-12-23 (new ROM for the A7100_V30IDE written and tested in the simulation; measuring floppy: cause of the floppy problem at 15 MHz proven on the machine; fast simulation `emu.c`; patched SCP 1700 boots on the real machine with 1 MiB).

## 1. Where to find what

| Folder | Content |
|---|---|
| `original/` | the unmodified ZVE K2771 and the A7100 around it: manual, scans, KiCad schematic, simulation, ROMs, tools, photos |
| `A7100_V30IDE/` | the modified card of Jens with V30, IDE, SRAM board and new ROM, see [README](../A7100_V30IDE/README.md) |
| `docs/` | this file, it covers all parts; plan for the reimplementation |

| Subject | Document |
|---|---|
| Manual of the CPU card (`ZVEK2771.pdf`): parts, addresses, interrupts, connectors, jumpers | [ZVEK2771_manual_summary.md](../original/docs/ZVEK2771_manual_summary.md) |
| A7100 self test ACT, memory layout, monitor interrupts (operating manual p. 99–111) | [a7100-act-monitor.md](../original/docs/a7100-act-monitor.md) |
| A7100 system bus, interrupt wiring, I/O addresses, slots, connector X1, front panel (operating manual p. 24–37, 67–73, 84) | [a7100-system.md](../original/docs/a7100-system.md) |
| Scans, title block, sheet structure, Robotron drawing conventions | [scan-analysis.md](../original/schematics/K2771.10/analysis/scan-analysis.md) |
| Every chip with position, type and marking | [chip-placement.md](../original/schematics/K2771.10/analysis/chip-placement.md) |
| **Placement plan** (PDF, 1:1): coordinates and how to use them, both sides with the scale, chips, wire-wrap pins, signal at every chip pin. Use its notation (`GNCW.8`, `X740`, `X2:A03`) to describe changes | [K2771_placement_plan.pdf](../original/docs/K2771_placement_plan.pdf), made by `tools/gen_placement_plan.py`; run it again after a change of the netlists |
| KiCad schematic: pages, conventions, type codes | [kicad/README.md](../original/schematics/K2771.10/kicad/README.md) |
| **Evidence behind the reference documents:** origin of the statements, checks, second source, photos, answers of Jens, **candidates for a continuity check** | [verification.md](verification.md) |
| **Front board (FBG):** draft schematic traced from photos, findings, what is still open | [front-board/README.md](../original/front-board/README.md) |
| Logic simulation: use, results, limits, circuit findings | [sim/README.md](../original/sim/README.md), [coverage.txt](../original/sim/coverage.txt) |
| Commented as86 sources of the A7100 ROM | [src/README.md](../original/roms/ROM_A7100/src/README.md) |
| **Cards and slots of the machine of Jens**, checked against the manuals | [machine-configuration.md](../A7100_V30IDE/machine-configuration.md) |
| Memory timing at 15 MHz: measurements of Jens, origin of the wait states | [memory-timing.md](../A7100_V30IDE/memory-timing.md) |
| **New ROM for the A7100_V30IDE:** use, meaning of the screen, commands, differences from the original, structure, tests | [v30ide/README.md](../A7100_V30IDE/rom/v30ide/README.md) |
| **CF cards that are not recognised:** test floppy, meaning of its results | [cf-test-floppy/README.md](../A7100_V30IDE/cf-test-floppy/README.md), background in [cf-hotplug.md](../A7100_V30IDE/cf-hotplug.md) |
| Clean reimplementation: three possibilities, what each one needs | [reimplementation.md](reimplementation.md) |
| **Front board (FBG), KES and KGS:** parts, connections found, EPROM contents, RESET key; draft schematic of the front board | [front-board.md](front-board.md), [draft](../original/front-board/README.md) |
| **Raspberry Pi in the 8086 socket (chosen 2026-12-27):** requirements, assessment, open questions, draft plan | [raspi-adapter-plan.md](raspi-adapter-plan.md) |
| Findings and decisions behind the new ROM: why the floppy driver fails at 15 MHz, tests that depend on the clock, booting from IDE, **can the machine run at 15 MHz only** | [new-rom-plan.md](../A7100_V30IDE/rom/new-rom-plan.md) |
| Measurements on the machine at both clocks: KES, port chips, EPROMs, RAM, IDE devices; start floppy that boots systems at 15 MHz | [measure-floppy/README.md](../A7100_V30IDE/measure-floppy/README.md) |
| **Hardware tests for a standard A7100 and the A7100_V30IDE** (own floppy like LACS): commands, tests, test plugs | [hardware-test-floppy/README.md](../A7100_V30IDE/hardware-test-floppy/README.md) |
| Fast simulation of the modified machine (V30, clock switch, IDE, KES): runs ROM, SCP 1700, CP/K and the start of MUTOS in less than a second | [sim/README.md](../A7100_V30IDE/sim/README.md#fast-simulation-emuc) |
| 1 MiB SRAM card: design data, function, **why SCP 1700 and CP/K do not boot** | [sram/README.md](../A7100_V30IDE/sram/README.md) |

Kept outside the repository, in the shared project folder:

| File | Content |
|---|---|
| `bestueckung/ZVE-K2771_Bestueckungsplan.pdf` | German version of the placement plan, made by `gen_placement_plan_de.py` in the same folder from the generator in the repository. Run it after every change of the plan |
| `handbuch/ZVEK2771_OCR_roh.txt` | raw OCR text of `ZVEK2771.pdf` (German) |
| `handbuch/a7100-betriebsdokumentation-bd1/pageNNN.jpg` | photos of the A7100 operating manual, p. 24–37, 67–73, 83–87, 99–111 |
| `KES-K5170.pdf`, `ZPS-K2071.pdf`, `OPS-K3571.pdf`, `ABS-K7071.pdf`, `KGS-K7070.pdf`, `ABG-K7072.pdf`, `ASP-K8071.pdf` | manuals of the other A7100 cards, scans without text layer (provided by Jens 2026-12-22). Of the ASP only the technical data at the beginning have been read (2026-12-24), of the ABG also registers, interrupts and settings (2026-12-25) |
| `handbuch/ocr/{kes,zps,ops,abs,kgs}.txt` | raw OCR text of these manuals (German, many errors; good for finding pages) |
| `handbuch/a7100-a7150-buch/page015.jpg` | p. 15 of the book "Die Arbeitsplatzcomputer A 7100 und A 7150": which card versions belong to which computer, V.24 setting of the ASP |
| `A7100_V30IDE/machine-photos/` | uncropped photos of front board, front slots and backplane (2026-12-24) |
| `AFS-K5171.20.pdf` | manual of the floppy controller AFS K5171.20, June 1986, 21 pages, scan without text layer (Jens, 2026-12-28), not for the repository |
| `A7100_KES_KGS_FBG/` | EPROM contents of KES and KGS, photos of KES, KGS, AFS, of the changed front board and of both sides of an original one (2026-12-28), not for the repository |
| `handbuch/edv-aspekte-1987-1/pageNNN.jpg` | photos of edv-aspekte 1/1987 p. 2–38: A7100 hardware (2–17), SCP 1700 (18–24), MUTOS 1700 (25–32), BOS 1810 (33–38). Also at [tiffe.de](https://www.tiffe.de/Robotron/MMS16/Doku/A7100/), files `DSCF0007.JPG` … `DSCF0043.JPG` |
| `handbuch/tastaturen/` | keyboards: manual and circuit diagram of the K7637, manuals of the K7632/34/35/36, circuit diagram of the K7670/71/72, photos of a K7637.91 and a K7672 |
| `A7150-Unterrichtsmaterial-Techniker.pdf` | training material for the A7150, 418 pages, no text layer. Hardware chapters and ACT were compared on 2026-12-22; the parts on printers, operating systems and programming were not read |
| `handbuch/ocr/a7150-training/NNN.txt` | raw OCR text of its hardware chapters, NNN = PDF page |
| `LACS/` | Robotron test floppy LACS for the A7150 (from Jens, third-party software, **not for the repository**): original image, and `LACS-7150-KES0100.img` with the KES port of the A7100. The documentation "Fehlerortung" (four PDFs from Jens) stays out of the repository, too |
| `A7100_SRAM/boot-disks-patched/` | patched SCP 1700 and CP/K disk images for 1 MiB (third-party software, not for the public repository) |
| `A7100_V30IDE/zve-photos-2026-12-24/`, `IMG_20261224_*.jpg` | 34 full-size photos of the modified ZVE without the piggyback board: 16 in the folder, 18 in the root |
| `A7100_SRAM/sim-boot/` | patch for `original/sim` that boots a disk image (more functions of the KES model, INT instructions, keys), experimental, with a README |

## 2. Status

| Goal | Status |
|---|---|
| Read the manual | done; summary in `original/docs/` |
| KiCad schematic of the K2771.10 | complete, no open pins (PR 1, 2, 3), not measured on hardware. Since 2026-12-22 drawn by function on 15 pages with gate symbols, wires and buses; the connections are the same as before (406 nets, 1531 pins compared). The comparison with the operating manual and the A7150 material on 2026-12-22 found no error, so the netlists did not change |
| Simulation of the board | 279 checks pass, 831 of 876 IC connections confirmed |
| Sources of the A7100 ROM | done, `make` rebuilds the ROM byte-identical (PR 4) |
| Schematic of the A7100_V30IDE | done, 19 pages, changes marked in red, see [README](../A7100_V30IDE/schematic/README.md) |
| New ROM for the A7100_V30IDE | **V2.6 is in the EPROMs since 2026-12-26, all tests GO, also after a cold start (2026-12-27)**, after a good run from the test floppy ([results](../A7100_V30IDE/rom/v30ide/README.md#results-with-the-eproms)). 112 cases and 400 starts with random delays pass in the simulation. The timer error of V2.3 (in the EPROMs on 2026-12-25 and 26) is gone. From the test floppy also tried: start from IDE, clock commands, BREAK, `OFF`; SCP and MUTOS started from F3 with V2.0. Open: the remaining [steps](../A7100_V30IDE/rom/v30ide/README.md#first-test-on-the-machine). All details of the self test and the new monitor commands: [ACT-Monitor.md](../A7100_V30IDE/rom/v30ide/doc/ACT-Monitor.md) |
| Simulation of the complete A7100 (ZPS, 2 × OPS, KES with 4 drives, ABS or KGS) | done; the self test ends with GO at the monitor prompt, same screen as in the operating manual. See [sim/README.md](../original/sim/README.md) |
| Hardware test floppy (wish of Jens, 2026-12-25) | version 1.2 (2026-12-25): all 23 tests of the A7100 documentation rebuilt with own code, 33 tests in total, 58 cases pass in the simulation of an original A7100 and of the A7100_V30IDE. Version 1.1 ran on the machine of Jens: hang in 1D and 21, errors in 14, all errors of the program; version 1.2 passes there (2026-12-26): `T` with 47 tests, 0 failed, 3 skipped, `T 1D`, `T 14`, `T 15` (F2, formatted), `T 21` and `T 22` good. **Open:** the tests with plugs (Jens has none), original A7100. See [README](../A7100_V30IDE/hardware-test-floppy/README.md), [manual](../A7100_V30IDE/hardware-test-floppy/doc/Hardware-Test.md) |

## 3. Decisions by Jens

| Date | Decision |
|---|---|
| 2026-12-21 | Everything in the repository is in English. |
| 2026-12-21 | Unclear connections: first use the manual, data sheets, board photos and a thorough web search; ask Jens only if it is still unclear. |
| 2026-12-21 | Identify all chips before working on uncertain nets. |
| 2026-12-22 | The ROMs of the A7150 (ACT 2.1, 2.2, 2.3) and of the K8918 will not be disassembled. |
| 2026-12-22 | The simulation follows the A7100 operating manual (meaning of the ACT tests, memory layout). |
| 2026-12-22 | If sources disagree, the operating manual of the A7100 has priority over edv-aspekte 1/1987 (early description, may contain errors). |
| 2026-12-22 | All documents are checked critically; simulation, schematic and ROM sources are updated where a source proves an error. |
| 2026-12-22 | The schematic must be easy to read for people: parts placed by function, wires instead of a label at every pin. |
| 2026-12-22 | Findings are kept permanently in the repository, in this file, and updated with every pull request. |
| 2026-12-22 | The original design and the modification A7100_V30IDE are kept in separate folders. The first result for A7100_V30IDE is a schematic; the SRAM board is for information only. |
| 2026-12-22 | Long term: a third folder for a clean reimplementation, either a new board with SRAM, IDE and CPLD, or the existing board with a Raspberry Pi as CPU replacement (one core emulates the V30 bare-metal, the others run Linux). A third possibility was added on 2026-12-24, decided on 2026-12-27. |
| 2026-12-22 | The schematic of the A7100_V30IDE shows the complete modified ZVE including the piggyback board, with the changes against the original clearly marked where possible. |
| 2026-12-22 | The repository is public. The KiCad data, the patched ROM and the adapted boot floppy (own as86 code) may be published in it. |
| 2026-12-22 | **The source of the MUTOS IDE driver does not go into the repository** (replaces the earlier permission). The bugs found in it are documented, not fixed. |
| 2026-12-22 | The topic "pull-up resistor on an address line" is closed. Solved on 2026-12-23: it was a pull-down at AD14 against a fault of an earlier IDE decoder. |
| 2026-12-23 | Goal for the future: memory accesses without wait states at 15 MHz. For now only the present state is recorded, no solution. |
| 2026-12-23 | The data sheet of the UM82C88 (bus controller) was provided for reading only, it does not go into the repository. The chip is not used, a Siemens SAB 8288 is fitted. |
| 2026-12-23 | The source of the KES driver of MUTOS 1700 was provided for reading only: no copy and no quotes in the repository, only a description in words. |
| 2026-12-23 | New ROM for the A7100_V30IDE: first a measuring floppy, then the simulation, then the ROM. The ACT always prints what it is doing, also when it switches the clock; the title shows a date; the CPU clock and the IDE devices are shown. Order of the clocks in the ACT: [new-rom-plan.md](../A7100_V30IDE/rom/new-rom-plan.md#answers-and-decisions-of-jens-2026-12-23). |
| 2026-12-23 | The EPROMs shall be changed only once (the piggyback board has to come off for it). So a new ROM is first tested from a floppy in the RAM. |
| 2026-12-23 | The title of the new ROM begins with `A C T` as in the original. Version V2.0 (V1.1 is the original; the unchanged monitor still prints V1.1). Memory without parity is called `RAM`, because the ROM cannot see that it is SRAM. The complete ACT is documented as Markdown and PDF; both are updated with every new version. |
| 2026-12-24 | Third possibility for the reimplementation: a completely new board on which a Raspberry Pi takes over the CPU and most of the components (82xx, 74xx, ROMs, IDE, network). All three are compared in [reimplementation.md](reimplementation.md). Decided on 2026-12-27, see below. |
| 2026-12-24 | **The EPROMs are changed only after the trouble with the CF cards (Cisco, no-name) is understood and, if possible, solved in the ROM.** Fulfilled on the same day: no ROM can solve it, so the way is free. |
| 2026-12-24 | New ROM V2.1: sizes in MiB; the CPU clock is always the measured one, no fixed value; 1 s more for BREAK after the tone (3 s); 5 s instead of 3 s before booting from IDE; the monitor gets an own version number (V1.2), because three parts of it are changed. |
| 2026-12-24 | New ROM V2.2: the monitor command for the clock is `Q` (quartz) instead of `K`: `Q` shows it, `QS` slow, `QF` fast. `C` is taken by the compare command of the original. Monitor version V1.3. |
| 2026-12-24 | New ROM V2.3: monitor command `OFF` switches the computer off, like `O CC,20`. Monitor version V1.4. |
| 2026-12-25 | New ROM V2.4 (Jens): if the timers disagree, the measurement is repeated up to 9 times with a message; extra wait of 0.1 s after the switch to 15 MHz; the misleading text about a clock that is too fast is corrected. Monitor unchanged (V1.4). |
| 2026-12-25 | New ROM V2.5 instead of V2.4, before the EPROMs were changed: the timer error came back at the second cold start. Up to 99 repetitions at 15 MHz, timer 2 is checked after loading the baud rate. |
| 2026-12-25 | New ROM V2.6 instead of V2.5 (Jens agreed after the explanation of the cause): each timer is latched and read before the next one. The repetitions of V2.5 stay as a reserve. Timer test floppy 1.2 proves the new order on the machine before the EPROMs are changed. |
| 2026-12-25 | Hardware test floppy (Jens): all tests of the A7100 documentation of LACS are rebuilt, plus tests for V30 and IDE. The same floppy must run on an original A7100. The simulation output and a PDF reference manual are in the repository. |
| 2026-12-24 | The ACT manual (`ACT-Monitor.md`) and its PDF are an official reference manual: no names of persons, no dates or results of tests. The name of the PDF contains the version of the ROM: `ACT-Monitor-V2.5.pdf` (until 2026-12-25 `ACT-V2.3.pdf`; since then with a chapter about the new monitor commands, wish of Jens). The results on the machine are in the [README of the ROM](../A7100_V30IDE/rom/v30ide/README.md#results-on-the-machine). |
| 2026-12-25 | **Wording of the ACT manual (wish of Jens: clearer and a little more detailed):** a test line consists of numbered *checks* (position from the left), and each check prints one *symbol* (`.`, `?`, `-`); the word "sign" is not used. Every table says what is tested and what `?` means, in full sentences. Terms such as PER, OBF, IBF or time-out are explained where they are used first. Keep this in later versions. |
| 2026-12-27 | The patched ROM V1.1 with its tools is removed from the repository, because the new ROM replaces it (Jens). The tests that used it start with the original V1.1. |
| 2026-12-27 | **Reimplementation: Raspberry Pi in the 8086 socket of the existing ZVE** (possibility B). The ZVE goes back to its original state, the board must be right the first time. For now only planning, no development. Requirements and draft plan: [raspi-adapter-plan.md](raspi-adapter-plan.md). |
| 2026-12-27 | For this board (Jens): own card in slot 4, IDE LED at X1:C11 of slot 4. KES and Gotek stay, the CF card must be changeable during operation, the SRAM card shall go. His idea: the new card answers the memory accesses of the KES on the system bus out of the RAM of the Raspberry Pi. |
| 2026-12-27 | Raspberry Pi board, second round (Jens): MachXO2 instead of a CPLD, because its configuration is in the internal flash; panel with RJ45, USB-A, USB-C, HDMI, antenna and boot button; `OFF` is caught by the emulator to shut down cleanly; narrower card without X2, so that the space above the CPU socket stays free. Measuring must be possible with all cards in place. |
| 2026-12-27 | Raspberry Pi board, proposals from the check: the Pi 4B is too high for a slot (USB about 16 mm, allowed 13.5 mm) and is only for the test set-up. The socket board stays in the final machine, only the test card for slot 4 is extra. Panel in two parts with a removable cover, the CPU cable is plugged in from the rear. A panel of the machine measures 262 × 20 mm, screws about 255 mm apart (Jens, coarse): the standard size 6 U × 4 HP (261.9 mm, holes 255.85 mm apart). Drawing: [raspi-adapter-plan.md](raspi-adapter-plan.md#shape-of-the-card-panel-and-socket-cable). |
| 2026-12-27 | Raspberry Pi board, CF card (Jens): the DOM goes, the CF cable leaves the machine at the same place as today (120–171 mm from the left end of the panel), otherwise it is bent too much and covers TABL of the KGS. The 44-pin connector of the CF adapter can be used; it carries the supply, too. Found with it: the closed housing leaves only about 39–112 mm of slot 4 open, so all outer connectors must be there and only one USB connector fits. The card becomes about 154 × 160 mm. |
| 2026-12-27 | Raspberry Pi board: USB-C is the only USB connector at the panel (Jens). Before anything is built, everything is measured again exactly (Jens); the list is in [raspi-adapter-plan.md](raspi-adapter-plan.md#to-be-measured-before-the-design). Proposals, not yet confirmed: socket board 16.5 mm above the ZVE with a bracket on the panel, because a 50-pin plug may need up to 100 N and the CPU socket holds only about 40 N; test card with the same FPGA as the final card instead of the breakout board, the Raspberry Pi 4B behind the machine. Cost estimate: test set-up about 375–505 EUR, final card about 480–665 EUR. |
| 2026-12-27 | Raspberry Pi board, proposal after Jens' question about the height (he finds the cost high, **not decided yet**): only USB (16.0 mm) and RJ45 (13.5 mm) of the Pi 4B are too high. Upside down with a cut-out in the card it fits by calculation, with gaps of 2.6 mm to the parts of the ZVE, 0.6 mm to its panel and 1.3 mm to the KES (header 11 mm plus a spacer of 0.8 mm, solder pins of the Raspberry Pi shortened to 1 mm; a lower header would push the USB sockets into the ZVE). The panel is open below the USB sockets and needs brackets to the card on both sides of the cut-out. Then one card replaces test card and CM4 card, about 385–565 EUR instead of 845–1160 EUR, and no fast signal pairs have to be laid out. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#raspberry-pi-4b-on-the-final-card). |
| 2026-12-27 | Test connectors are arranged for the logic analyser (Jens): 5 pods with 8 inputs (0–7) and one required GND each. 40 channels at 10 ns, 24 at 4 ns (pods 1, 2, 5), 16 at 2 ns (pods 1, 5). Signals with critical edges go to pods 1 and 5. Proposed assignment: [raspi-adapter-plan.md](raspi-adapter-plan.md#measuring-with-all-cards-in-place). |
| 2026-12-27 | Socket board without bracket (idea of Jens, checked): the board is pulled out of the CPU socket first and the plug after that, so the plug never loads the socket (it needs up to 100 N, the socket holds about 40 N). This works on the table only, because above the board only about 8 mm are free up to the KES. So ZVE and new card are connected on the table and go in and out together, the CPU cable runs to the inside with about 4 cm of slack, and the panel of slot 4 is one piece again. This replaces bracket, removable cover and plugging from the rear in the rows above. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#socket-board). |
| 2026-12-27 | Raspberry Pi board, measurements at the ZVE (Jens, accuracy 0.5 mm): upper edge of the panel 16.0 mm (left) and 16.5 mm (right) above the component side, metal collar of the Centronics connector 4.5 mm and white resistor network 3 mm below this edge (so 13.0–13.5 mm high), solder pins at most 3 mm (KES expected to be the same, not measured yet). Result: the Pi 4B fits. With a panel closed at the bottom and two USB ports 1.8 mm remain to the ZVE and 2.1 mm to the KES; with an open panel and four ports only about 0.5 mm on each side. Proposal now: closed panel, no spacer; the choice stays open for task D6. This replaces the gaps and the spacer in the row about the Pi 4B above. The bent edge of the ZVE panel reaches about 4 mm inwards (roughly measured), so USB and RJ45 stand about 4.5 mm behind the outer side; the openings are larger than the plugs, and the ZVE panel is not filed. To be checked with the real network cable: at least 8 mm of its latch must stick out of a socket. Consequence: the new card goes in first and comes out last. HDMI only inside the machine is accepted (Jens). Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#raspberry-pi-4b-on-the-final-card). |
| 2026-12-27 | Raspberry Pi 4B, programming (question of Jens): USB-C is not needed. SD card written on a PC before fitting, updates over the network, rescue with a USB stick at the panel. Correction of the plan: with USB first in the boot order the Pi 4B waits up to 20 s (at least 5 s) for a stick at every start, so the SD card stays first and a small boot button at the panel selects the stick. |
| 2026-12-27 | Raspberry Pi board, proposal after a question of Jens (**not decided yet**): CF card over a small USB reader behind the present slit instead of an IDE connector on the card. The emulator imitates the IDE controller anyway. About 26 lines, 2–3 level shifters, the 44-pin connector and the switched supply are no longer needed, and the FPGA pins (114) are enough without sharing. Saves only about 30–60 EUR, but the card gets simpler. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#cf-card-over-usb-instead-of-ide). |
| 2026-12-27 | Raspberry Pi board, answers to questions of Jens: the emulated CPU is slower than the present V30 only if the RAM stays on the bus; with the RAM in the Raspberry Pi 4B about the speed of a V30 with 150–300 MHz (estimate, B2 measures it). Own core out of `emu.c`, checked with test data of a real V20; the MAME core (BSD) is the free alternative. |
| 2026-12-27 | CPU cable of the Raspberry Pi board: flat cable 1.27 mm, 50 wires, 20 cm. Reflections are not critical, crosstalk is: in the pin order of the 8086 about 1.4–1.8 V at `NMI`, with groups between 15 GND wires and 47 ohm in series at most about 0.4 V (calculated with [cable-noise.py](cable-noise.py)). Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#cpu-cable-type-reflections-crosstalk). |
| 2026-12-27 | Raspberry Pi board, USB card reader for the CF card (question of Jens, not decided yet): fits behind the housing cover according to the photos, in front of the panels of ABG and KGS, about 20–23 mm of depth. Recommended: ICY BOX IB-CR301-U3 (55 × 44 × 12 mm, CF I), because its fixed cable leaves opposite the CF slot (product pictures from Jens). The Delock 91007 has a Mini-B socket on the short side, where the bent edge of the large opening leaves no space for a plug. At the Raspberry Pi an extension with a plug angled upwards, in front of the panel of the KES. To be measured: slit, free depth, gap for the cable. Drawing and details: [raspi-adapter-plan.md](raspi-adapter-plan.md#reader-behind-the-housing-cover). |
| 2026-12-27 | Raspberry Pi board, change of the CF card in the USB reader during operation (question of Jens): possible with the unchanged MUTOS driver according to the driver review, not tested. `umount` first; old blocks in the buffer cache of MUTOS remain a risk as today. Finding: the time-outs of the driver are counted loops, so the emulator must slow down status reads of a busy device. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#changing-the-card-under-mutos). |
| 2026-12-27 | **Raspberry Pi board: no CF slot on the card, the CF card is used over USB (decided by Jens).** Recommended reader ICY BOX IB-CR301-U3 with an extension with angled plug. Jens is reminded of it at the fitting place of the plan (task B5): measure slit and depth, check that both are still sold, then buy. |
| 2026-12-27 | Raspberry Pi board, one card with the Pi 4B and **no separate test card** (question of Jens, critical check): possible. Conditions: Pi 4B bought and measured before the layout, socket board and cable tested before with the original 8086 at the far end of the cable (small counter board), FPGA design in the simulation, a second production run (about 250–350 EUR) accepted as the risk. The card starts as a memory card for the original CPU. This replaces the way with CM4 and test card; tasks have new numbers. Jens accepts the risk of the second run. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#one-card-without-a-test-card-critical-check). |
| 2026-12-27 | Raspberry Pi board, correction: the FPGA pins were counted too low (95), control lines of the level shifters and `/DAT8`–`/DATF` were missing. Address and data of X1 share pins now, about 104 of 114 with all lines of the next row. Level shifters 74LVC16245A with 3.3 V, not 74LVC16T245 with 5 V (its High level is 3.5 V, the bus guarantees 2.4 V). [Table](raspi-adapter-plan.md#fpga-pins-and-level-shifters). |
| 2026-12-27 | Raspberry Pi board, all 96 contacts of X1 checked (Jens: the card must not fail because of a line). **Missing until then: the bridge `/BPRN`–`/BPRO`, which every slave card needs.** New at the FPGA: `/IORC`, `/IOWC` (then the card can also serve a real V30 as RAM and IDE controller), `/INT0`–`/INT7` in both directions (for a later emulation of timer and PIC), `/BUSY`, `/INTA`. All other lines and the free FPGA pins end at reserve pads. Finding: the priority chain is open at slot 7, because the ABG has no X1, so slot 4 cannot hold a bus master without a change of the backplane; it is not needed. [Table](raspi-adapter-plan.md#lines-of-x1). |
| 2026-12-27 | Raspberry Pi board, answers of Jens: the Pi 4B is bought after the rough planning is finished; a network cable is enough, no WLAN; ROM V2.6 stays in the sockets and V1.1 becomes a file in Linux; two large mains fans in series blow through the machine from left to right. Finding: the 40-pin header stands across this air flow, so heatsink and air openings are planned and the temperature is measured. |
| 2026-12-27 | Raspberry Pi board, manufacturers (question of Jens): one fitted card at AISLER or Eurocircuits, JLCPCB 5 boards with at least 2 fitted. Parts and set-up are the main cost, so 2 of 5 at JLCPCB stays the proposal. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#layers-layout-and-cost). |
| 2026-12-28 | Raspberry Pi board, reset: Jens does not want to solder to the ZVE after it is back in its original state. **Finding: the ZVE makes `RESET` out of the bus line `/INIT` (X1:C10), so the card in slot 4 can reset the whole machine without any wire** (netlist, simulation; not yet tried on the machine). `/AUX-RESET` at X4:B02 is no longer needed. KGS, ABG and ABS are reset by this as after power-on: the KGS has no reset of its own, it uses `/INIT` (manual p. 16) and passes it on to the ABG as `/RESET` on X2:C10 (ABG manual, annex 1); the ABS makes its reset out of `/INIT`, too (manual p. 21, 31). Confirmed by the operating manual p. 83–87 (new photos of Jens): every reset goes over `/AUX-RESET` to the ZVE only, which makes `/INIT`. The CPU reset out of the line `/INIT` was checked again in the scan. |
| 2026-12-28 | Raspberry Pi board, logic analyser: the measuring header (2 × 25 pins) sits at the rear edge of the card behind a slot in the panel, the flat cable and the outer pin strip are dropped. Three buffers and about 330 ohm per line, because the GND leads of a pod, shared by 8 inputs, make the lines ring (calculated with [probe-noise.py](probe-noise.py), 3 pF per input from the data sheet). The leads fit square pins of 0.64 mm (specified by their manufacturer), so the header needs exactly these, about 6 mm long. The sleeves are about 2.3 mm thick; 10 leads as a block of 2 × 5 fit side by side on an IDE header (tried by Jens). |
| 2026-12-28 | Raspberry Pi board, panel: recommended is a new one, ordered at Schaeffer AG (about 60–90 EUR, estimated from their examples), because only 1.5–2 mm of metal remain beside the openings and Jens is not sure about filing. It is ordered last, when the tested card is in the slot. The blank OPS panel of slot 4 stays original, is the pattern for measuring and lends handles and screws; filing it is the reserve. No fitting handles at voelkner or Conrad. Accepted by Jens. [Details](raspi-adapter-plan.md#making-the-panel). |
| 2026-12-28 | Raspberry Pi board, answers to Jens: `OFF` is a convenience, the read-only system survives a hard switch-off; updates with two system areas A and B instead of unlocking; later ports are only software (free: E130–E13F, `/INT1`, `/INT2`, `/INT4`, `/INT6`). A clock chip with battery is now part of the card. |
| 2026-12-28 | Raspberry Pi board, **decided by Jens: security updates run automatically.** Each system area is a complete Linux, images and settings are in a third, shared area. The idle area is updated in the background, tried at the next switch-on and kept only after a self-test with a timing check. |
| 2026-12-28 | Raspberry Pi board, **requirement of Jens: the RUN LED must be as bright as today.** It is lit by `/S0`–`/S2`, and accesses to the RAM in the Raspberry Pi do not reach the socket. Solution: while the emulated CPU runs, the FPGA fills the pauses with fetches from the EPROMs of the ZVE, which are local and have no side effects. Simulation: status active up to 71 % of the time (76 % with fetches from the system RAM), the system bus is never requested, a second master is not slowed down, ports, RAM and interrupts in between are correct. A real access waits 1 µs at most. Not yet tried on the machine. [Details](raspi-adapter-plan.md#run-led-as-bright-as-today). |
| 2026-12-28 | Raspberry Pi board, fastening of the panel (question of Jens): in the original the feet of both handles go through the panel and are screwed to the corners of the card (photos of the ZVE). **Weak point found: the planned card ended at 168 mm, the right handle would have pulled at the panel alone and could have bent it.** The card now has a strip 16 mm deep behind the panel up to the right corner, plus two metal brackets. Extra cost about 10–30 EUR (estimate, concern of Jens); if the calculator of the manufacturer shows more than 40 EUR, an aluminium angle takes its place (accepted by Jens). **Settled the same day: 8.78 EUR for 5 bare boards (JLCPCB, looked up by Jens), the strip stays.** [Details](raspi-adapter-plan.md#shape-of-the-card-panel-and-socket-cable). |
| 2026-12-28 | Raspberry Pi board, **review of the whole plan** (asked by Jens): `/INIT` must not be held while Linux starts, because the KGS begins its 9 s only after the reset; the link between Raspberry Pi and FPGA is tested with a small FPGA board before the card is ordered (B6, proposal); 9 FPGA pins and 4 GPIO pins were missing in the count (port expander and programming over I²C); the brake for the slow clock moves to B1. [Table](raspi-adapter-plan.md#review-of-2026-12-28). |
| 2026-12-28 | Raspberry Pi board, **gaps and ideas** (asked by Jens). Accepted by him: small FPGA board for the link test, supply and temperature monitoring, free I²C connector, console and debugger in the browser, 8087 in the emulator later. Not needed: switching on from the network, he does it with a PC over the V.24 interface. Rejected: a spare concept for a defective Raspberry Pi. Decided: ways of switching on, off and reset, daily states of the disk image at the first start of a day. X1 checked contact by contact; `/CBRQ` and `/BCLK` are now connected to the FPGA to see the arbitration, `/LOCK`, `/INH1`, `/INH2` as solder bridges. FPGA pins then about 111 of 114 (counted again in the second review), total cost then about 535–800 EUR (supply, SD card and stick were missing). Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#gaps-and-ideas) |
| 2026-12-28 | **Rule: Claude never orders anything, Jens places all orders himself.** Claude keeps a list of the actual costs of the Raspberry Pi board (German version of the plan, section "Tatsächliche Kosten"); Jens reports the prices |
| 2026-12-28 | Raspberry Pi board, LEDs of the panel decided by Jens: READY (green, driven by the FPGA), CF (yellow, access), ATTENTION (red, fault or warning). No display on the panel, the I²C connector stays. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#leds-and-display) |
| 2026-12-28 | Raspberry Pi board, measuring header (requirement of Jens): each pod gets a block of 2 × 5 pins, data 0–7 and then GND in the last column, pods 1–5 from left to right. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#measuring-with-all-cards-in-place) |
| 2026-12-28 | Raspberry Pi board, accepted by Jens: **trial layout (C6) directly after C1**, before the socket board is ordered. A colleague of Jens with experience in analog RF design looks at the layout before the card is ordered. GND loops for the oscilloscope (idea of Jens), two of them side by side in the slot of the panel (now about 82 × 7 mm). FPGA tools under Linux: Lattice Diamond (free license) and the free tools; nextpnr tried with a MachXO2-1200, the ready package lacks the MachXO2-7000. Details: [raspi-adapter-plan.md](raspi-adapter-plan.md#development-tools-for-the-fpga) |
| 2026-12-28 | **Sockets of the ZVE** (Jens): the original ZVE K2771.10 has no sockets at all, neither for the CPU nor for the EPROMs; the CPU was soldered in at a pitch of 2.5 mm. The CPU socket on the card of Jens was fitted by him and has 2.54 mm. |
| 2026-12-28 | Raspberry Pi board, 20 points of Jens after reading the plan. **Requirements:** RAM size can be set; daily states of the image can be switched, default off; slow and fast CF cards must both work; all critical dimensions are in the list of measurements before anything is designed (rows 17–21 are new). New in the plan: tables of all [ports](raspi-adapter-plan.md#ports) and all [settings](raspi-adapter-plan.md#settings-in-the-web-interface), signals of the CPU socket checked pin by pin (none is missing), [counter board](raspi-adapter-plan.md#counter-board), `RUN` LED flashes during an update (idea, logic only), netlist from KiCad goes into the simulation (E4, E7). |
| 2026-12-28 | Raspberry Pi board, two faults of the plan found with these questions: the 8086 on the counter board had **no +5 V** (solved at first over the spare wire of the cable; since the counter board is a sample of the card it comes from X1), and **the two GND pins of the CPU socket are the weak point of the stack of sockets** (GND shift about 1.6 V for 2 ns edges, 0.35 V for 10 ns, estimate in `cable-noise.py`). Remedy: slow edges, filter for `CLK` and `NMI` in the FPGA, additional GND wire plugged onto a wire-wrap pin. |
| 2026-12-28 | Remote switch-on (Jens): after `O CC,20` the machine can be started over the V.24 port of the ASP. **After such a start the RESET key does nothing** (tried by Jens), and in normal operation it needs two or three short presses or one long press, already before the change for the HDD LED. Most probable is the key itself; cause open, possible causes and tests: [RESET key](front-board.md#reset-key-of-the-machine). The reset of the web interface of the new card works without the front board. |
| 2026-12-28 | Contents of the **KES EPROMs** uploaded by Jens (P854 = PROM 1, P855 = PROM 2, version 1.0, CRC of both right), with two more versions of the KGS ROM (153, 154; the card has 152, which is the file in the repository). Needed for task A3. In the project files, `A7100_KES_KGS_FBG/`; neither the KES EPROM contents nor the AFS manual nor the photos of KES, KGS, AFS and front board may go into the repository (Jens). |
| 2026-12-28 | Jens wants a **schematic of the front board**. He has a second, unchanged board (`0311200/137162/06`) and has photographed both sides of it. Start: [front-board.md](front-board.md#how-to-draw-the-schematic). |
| 2026-12-28 | Raspberry Pi board, busy state of the CF card: the emulator sets BSY itself with the command and clears it when Linux reports the end of the job. For this it writes past the write buffer of Linux. [Details](raspi-adapter-plan.md#changing-the-card-under-mutos) |
| 2026-12-28 | Raspberry Pi board, **second critical review, above all of the expensive card** (asked by Jens). The way stays: one card, MachXO2, fitted by the manufacturer, 2 of 5; cost confirmed with single prices (about 285 EUR with VAT). Corrected: the FPGA was completely full (106 of 106 usable pins), `/INT0`–`/INT7` now share pins with address and data, 8 pins are free; read data are taken from before the clock edge; only one series resistor per line, about 33 ohm at X1; rules for a card that can be repaired; contact test of every line on the table; Raspberry Pi 4B with 1 GB is enough. **Decided by Jens the same day:** the counter board gets the outline of the card and is a sample of it (35–55 EUR instead of 5–10 EUR), so that mechanics, +5 V and temperature are tried in slot 4 before the card is ordered. [Details](raspi-adapter-plan.md#second-review-of-2026-12-28-the-expensive-card). |
| 2026-12-28 | **MachXO2, facts for the design:** an empty chip pulls its pins weakly to Low (data sheet 2.12.1), so enable inputs active at Low need pull-ups of at most 2.2 kohm; it has JTAG, SPI and I²C (address 40 hex) switched on and reacts to `SN` and `PROGRAMN`, both need a pull-up (FPGA-TN-02155, 5.14). TQFP-144: 115 signal pins, 106 without JTAG, `JTAGENB`, `PROGRAMN`, `SN`, `SDA`, `SCL`; the types 4000 and 7000 have the same pins, functions and banks (compared in the database of Project Trellis). Lead time 40 weeks, in stock only at some distributors (2026-12-28). |
| 2026-12-28 | **FPGA: the MachXO2 LCMXO2-7000HC-4TG144C stays** (decided by Jens after a comparison). Its lead time of 40 weeks (not acceptable for Jens) applies only without stock. In the parts service of JLCPCB, looked up by Jens: MachXO2 35.87 EUR, 923 pieces, 8–18 working days; Gowin GW1N-UV9LQ144C6/I5 66.00 EUR, 47 pieces, 10–20 working days. JLCPCB buys the chips and keeps them until the cards are ordered; three pieces, ordered after phase C. The Gowin chip was chosen for a short time and is the reserve: more free pins (about 15), same type as on the Tang Nano 9K, a trial design with 105 pins runs through the ready free packages (173 MHz estimated), but programming over JTAG on shared lines is not tried, an empty chip pulls to High and the core supply must rise in 0.55–5.5 ms. Altera MAX 10 is no way out (59 weeks). Card now estimated at 280–380 EUR, everything 595–820 EUR with the counter board as a sample of the card. Bare boards at JLCPCB (Jens, same day, 5 pieces, 160 × 234 mm): 2 layers OSP 20.63 EUR, 4 layers ENIG 64.40 EUR, shipping 28.18 EUR; the assembly price needs Gerber data (after C6). [Delivery of the FPGA](raspi-adapter-plan.md#delivery-of-the-fpga). |
| 2026-12-30 | Raspberry Pi board: **ROM V2.6 stops with an 8086** (found by Jens, confirmed with `emu.c`), and V1.1 accepts neither an 8086 with 992K nor a V30 at 4.9 MHz. So D3 and F2 use the V30 of the ZVE. What the self test shows then: see the row about the review below (the first statement of this row, two NOGO lines with `EXPECTED AT LEAST 7.50 MHz`, was wrong). [Details](raspi-adapter-plan.md#cpu-for-the-tests-v30-not-8086) |
| 2026-12-30 | Raspberry Pi board: Jens objects that the V30 does not run with the 8284 (`CLK` High for only 1/3 of the time). By the values found it should run at 4.9 MHz (68 ns High, the 5 MHz version needs 69, the 8 MHz version 44), **not proven**. New task A7: try it in the machine, only by plugging, before anything is ordered. Way out: D71011 with a crystal of 9.8304 MHz on an adapter socket in DLBG (same pins as the 8284). |
| 2026-12-30 | Raspberry Pi board: a **critical review (phase R)** comes before phase A (wish of Jens), in a new thread that has not written the plan. Most important point: every state of the machine during the project is checked as a whole (CPU, clock, ROM, memory, IDE, jumpers). |
| 2026-12-30 | Raspberry Pi board: estimate now about 610–875 EUR (before 595–820). The Raspberry Pi 4B with 1 GB was not available at voelkner and Reichelt for 44 EUR, other offers from 62 EUR; shipping of small orders was missing. Purchases are entered by Jens in a cost table outside of the repository. [Block diagrams](raspi-adapter-plan.md#block-diagrams) of the link test and of the final card. |
| 2026-12-30 | Raspberry Pi board: the FPGA stays the MachXO2, the **Gowin GW1N-UV9LQ144C6/I5 is kept as an option** (Jens). Price on that day 66.44 EUR, stock 47. A change is cheap only until the pin list of C1 is final. |
| 2026-12-30 | **Raspberry Pi board: Jens has accepted the plan.** Next is phase R, the critical review in a thread of its own. Phase A waits for its result and his release. |
| 2026-12-30 | Raspberry Pi board, **critical review finished**: [raspi-adapter-review.md](raspi-adapter-review.md), 11 findings, none overturns the plan, all worked into it. The most important ones: **(1)** without the piggyback board PA4 of the 8255 (`SELCLK`) is an open input, and ROM V2.6 reads the clock switch there. For tests without that board plug 10 kohm from CN1.4 to CN1.3 (+5 V) and bridge CN1.7–CN1.8. Then the ACT shows NOGO only in the second CPU line (`? ? . . . STAYING AT 4.92 MHz`), `IDE ?` and, without a floppy, `NO DEVICE IS READY` (simulated twice). **(2)** MUTOS cannot run without the DOM, so RUN LED, times and voltages are measured on the present machine at 15 MHz before anything is changed (A6). **(3)** `/BHE` must stay Low to the end of T4. **(4)** The 3.3 V of a Raspberry Pi 4 are switched off for a moment at every restart of Linux. **(5, 6)** The counter board gets fuse, suppressor diode and a push button for `/INIT`. **(7)** [Image of the DOM](raspi-adapter-plan.md#image-of-the-dom): proposed is an own copy floppy that writes it to a spare CF card. **(8)** Solder pins under the card could touch the ZVE panel. **(9)** The emulator always counts clocks, at most 400 MHz (ROM V2.6 stops above about 500 MHz or with shifts of constant time). **(10)** ROM V1.1 needs 768K, emulated parity and an 8086 at 4.9 MHz. **(11)** The start time of the ACT comes after the start of Linux. Estimate now about 610–890 EUR. |
| 2026-12-30 | Raspberry Pi board, question of Jens about an **FPGA without internal flash**: possible with an SPI flash beside it. Best candidate ICE40HX4K-TQ144 (107 signals; over JLCPCB Global Sourcing 12.73 EUR, stock 21, 8–16 working days, looked up by Jens on 2026-12-30), proposed as a third option for C1; the MachXO2 stays the proposal. ECP5: too few pins in TQFP, not repairable in BGA. A card only at X1 cannot replace the CPU, because keyboard, timer, PIC and EPROMs are local to the ZVE. Console pins `GPIO0`/`GPIO1` are reserved for the EEPROM of add-on boards; the firmware can leave them alone (`force_eeprom_read=0`, `disable_poe_fan=1`), checked in C1. [Details](raspi-adapter-plan.md#delivery-of-the-fpga) |
| 2026-12-30 | Raspberry Pi board: Jens accepts the 11 findings ("ja, das passt"); the iCE40 is only an option for C1, the MachXO2 stays. **Raspberry Pi 4B with 2 GB** from BerryBase (71.90 EUR plus shipping, in stock), because 1 GB cannot be bought; to be bought after A7. Boards of revision 1.5 (since February 2026) can have a second memory chip on the underside, which points to the KES ([PCN 45](https://pip-assets.raspberrypi.com/categories/560-pcn/documents/RP-009677-PC-1-PCN%2045_%20Raspberry%20Pi%204%20Dual%20RAM%20variant.pdf)); the height is not given, measured in row 11. They need firmware of 2026-05-17 or later. Estimate now about 640–895 EUR. |
| 2026-12-30 | Raspberry Pi board: **phase A released by Jens**, without any purchase. First step A6: reference values of the present machine at 15 MHz (measuring sheet handed to Jens), then A7, then A3. **Jens already has a copy of the DOM**, so the copy floppy and the USB adapter are dropped. It is an image of the whole drive (256,000 sectors, three partitions, made on 2025-12-23, kept outside of the repository). |
| 2026-12-30 | **`emu.c` can write to the IDE devices** (preparation of A3), and MUTOS 1700 V1.1 starts in it from the image of the DOM at 15 MHz, with shell and programs. **RUN LED in the simulation:** at rest HALT for more than 99 % of the time (red), under load bus cycles for 77–79 % (green); the fill cycles planned for the FPGA reach 71 % at 4.9 MHz, to be compared with the measurement of A6. For measurements under MUTOS: the shell of root is `csh`, so type `sh` first; `dd` without `bs=` copies byte by byte and measures only the CPU (8 s for 100 KByte), `if=/dev/rhd bs=16k` reads 16 MB in 12 s; floppies of SCP and MUTOS in F3 can be read with `/dev/dxmf3`. Finding: the KES driver of the MUTOS kernel gives a reset pulse of only 267 ns at 15 MHz. The KES of the machine takes it, so the limit in the simulation went from 800 to 200 ns. A later FPGA must pass on such short pulses, too. |
| 2026-12-24 | **Rule: the newest floppy images are stored in the repository**, in [disk-images](../A7100_V30IDE/disk-images/README.md). Run its `build.sh` after every change of a floppy or of the ROM. Images with SCP, CP/K or MUTOS stay out. |
| 2026-12-24 | **Rule: date and status in the Markdown files are always up to date.** |
| 2026-12-24 | **Rule: reference documents (PDF and Markdown) are written like official documents:** no names of persons, no test dates, no history, no results of single runs. Origin and checks go to [verification.md](verification.md) or to the README of the part. Reference documents are: the documents in `original/docs/`, `chip-placement.md`, the READMEs of both schematics, of the piggyback board and of the SRAM card, `zve-changes.md`, and the ACT manual. Plans, reviews, measurements and this file are working records and keep names and dates. |
| 2026-12-23 | **The new ROM boots at 15 MHz.** The slow clock is only used for a short basic test, to repeat a failed test, and if the parts fail at 15 MHz. |

## 4. Hardware facts

CPU card:

- K2771.10, .30 and .50 have identical hardware. Only the wire-wrap jumpers and the firmware differ (Jens, 2026-12-21).
  The PCB has 6 layers according to the manual, so photos show only part of the tracks.
- Position codes such as `FNCW` are PCB coordinates (base 24, 1.27 mm). This is a good check for misread codes; see
  [chip-placement.md](../original/schematics/K2771.10/analysis/chip-placement.md).
- The coordinate scale is printed on the board edges, and the code names the upper right pin of the chip. The same file has the
  coordinates of all wire-wrap pins. The PPI is at `EODS` (read as `EDDS`), PIT and USART at `DLDS` and `CFDS` (from the photos).
- **Race in the interrupt acknowledge:** `/F-INTA-ACK` (ENCO pin 11) has a glitch of 8–12 ns at the start of the second INTA cycle, because `LB-INTA` rises before INTA-FF falls. Found by Jens on hardware
  at 15 MHz, where it ends the cycle too early; see [zve-changes.md](../A7100_V30IDE/zve-changes.md#inta-glitch-fix-no-4).
- **`/AENC` of the system bus controller GJDI** is not the signal of the arbiter. It is `/SB-AEN` OR the inverted first stage of the wait generator FLBO, and goes High in every CPU cycle (`ALE` resets the wait generator). So every
  system bus access waits for the enable delay TAELCV of the 8288 (measured 152 ns), also while the ZVE keeps the bus. See [memory-timing.md](../A7100_V30IDE/memory-timing.md).
- **OPS K3571, measured by Jens (2026-12-23):** 466 and 490 ns from `/MRDC` to `/XACK`; the manual says at most 562 ns, which the simulation uses. With the measured values the simulation gives 3 instead of 4 wait states at 4.9152 MHz.
- **PPI mode word:** every write of a mode word to CE clears port C, also if the mode stays the same. PC7 = `/NMI-DIS` goes Low, so the parity NMI is off until PC7 is set again. The clock switch of the A7100_V30IDE needs mode words, so a
  program that uses the NMI has to set PC7 again after it.
- **PIC, first command word (17H to C0):** it clears the mask register, so all interrupts are enabled until the new mask is written. Initialise the PIC only with interrupts disabled, otherwise a request in these microseconds gets a wrong vector
  (found in the simulation: the KES requests IR5 only after `BUSY` = 0, so its interrupt can come when the program already goes on).
- **IDE with one device:** the master also answers accesses to the registers of a missing slave, status and stored values look right. Only the command IDENTIFY shows if the slave is there.
- **Printer port:** writing port B does not send a character. /STROBE is PC3 and is set by software (`mon_io.s`), so tests may write any value to port B.
- **No vector on the bus = divide error:** in the second INTA cycle the CPU reads the inverted system bus until `/PIC-DEN` becomes active. If nobody drives it, the CPU reads 00 = type 0. On the
  A7100_V30IDE this came from an earlier IDE decoder (Jens, 2026-12-23), see the next point. At 15 MHz it can also come from the race above or from a cascade address (AD8–ADA) that reaches the latch too late;
  [analysis](verification.md#divide-error-solved).
- **`/ADV-IO-ADR` is not an I/O address strobe:** it is the stored status `/S2` and also Low in interrupt acknowledge cycles, while the address lines float. An I/O decoder that uses it has to exclude these cycles, like DPBW does
  with `/INTA-CYCLE`.
- `/BHE` is used without a latch. The board relies on the CPU keeping the `/BHE` level on pin 34 (status S7) in T2–T4,
  which the data sheet does not define. Details in [sim/README.md](../original/sim/README.md).
- PROM CWCL (74S571) pin 13 is connected to ENBO (74LS00) pin 11, as drawn. Confirmed by the photos of the K2771.50 and
  the second source. The handwritten net number 577 there is wrong. No measurement needed.
- The NMI is masked by PC7 = `/NMI-DIS` of the PPI, not by a `NMI-MASK` jumper.
- Current loop: with the factory jumpers (active on both sides) the current leaves the card at SD+ and ED+ and returns at SD− and ED−.
  The LED of the receiver has its anode on the ED− side, so ED+ is an output, not an input (conclusion from the netlist).
- Jumper X803–X823 connects IRQ0 to the inverted bus line `/INT1`. The manual calls this "IRQ0 = Low", which is true
  as long as nothing drives `/INT1`.

- **EPROM area F8000–FFFFF:** the EPROM hides RAM on the system bus from the CPU, but not from other bus masters (KES, second CPU), which reach
  the RAM there. `/PROM-LOCK` = Low (X2:A03) switches the EPROM off.
- **Do not write to F8000–FFFFF:** the EPROM selects `/PCS0`, `/PCS1` do not depend on read or write, and /CE and /OE of the sockets are joined. During a
  write the EPROM and the CPU drive the local data bus against each other for about 0.8 µs (from the netlist and the simulation, not measured).
  The write does not reach the system bus.
- **Ready of the EPROM (netlist, 2026-12-24):** it depends on the address only, not on read or write, and always gives one wait state. Path: /EN-EPROM (CWCL.12) and
  N567 (FNCO.6 = NAND of /ALE, /PROM-LOCK, AB13) → N568 (DPCO.4), which also enables `/PCS0` and `/PCS1` (ENCO) → N569 (GNCG.2); N569 and /IO-AACK → `/PROM-IO` (GNCW.11) →
  gated with T2 (FNAO, FNBG) → RDY1. The manual lists an early acknowledge for PROM reads (OCR: "PROMSAACK"); that this is N569 is an inference. The net has no name in
  Stefan311's board file either; its connections are the same, only FNCO pins 3 and 4 (inputs of the same gate) are swapped. `/RDY1C` at X4:A07 seems to be an input for more wait states from outside, not worked out.
- **EPROM sockets:** pins 1 and 27 of all four are at +5 V, pin 26 only leads to the wire-wrap pin X716 (netlist). **X716 is not wired** (corrected 2026-12-23): it is not in table 7-21, and bare on `original/pics/ZVE-K2771.10_ROM_section.JPG`, where only X715-X717 is wired. An 8 KByte chip does not use pin 26, but in a 27C128, 27C256 or 27C512 it is A13 and would be open. These need a wire X716-X719 (+5 V). **X718 directly beside X716 is +12 V** and destroys modern chips. Pin positions: [new-rom-plan.md](../A7100_V30IDE/rom/new-rom-plan.md#eproms-at-15-mhz).
  At 15 MHz the EPROMs need an access time of 100 ns or less, one wait state at every clock ([simulation](../A7100_V30IDE/sim/README.md#eprom-and-ports-of-the-board-run_localpy); the number of wait states agrees with a loop timed on the machine).
  The A7100_V30IDE has AT28C64-15PC (EEPROM, 150 ns, date code 1909; Jens, 2026-12-24, from chips with the same date code; "120 ns" in older notes was wrong). At 15 MHz they work without errors (measured 2026-12-23), but outside their data sheet.
- **V30, measured on 2026-12-23:** `LOOP` takes 16 clocks per turn at an even address with one wait state, about 20 at an odd one, 21 in the SRAM card at 15 MHz. A jump first finishes the prefetch that has begun, then the fetch at the new address
  starts six clocks later. Shifts take 7 + n clocks, which makes a delay of the ACT too short above 3.76 MHz: the reason why the ACT fails with the V30 above 3.75 MHz ([ide-board](../A7100_V30IDE/ide-board/README.md#clock-switching-and-the-reason-for-it)).
- `/SB-DA-CS` (data drivers to the system bus) depends on DEN of the 8288 GJDI only. The AEN input of the 8288 keeps the write
  data off the bus until the arbiter owns it. A replacement chip must gate DEN with AEN.
- `/CLK-T4` on X2 is the free-slot signal for the arbiter on the ZPS (ZPS manual, section 3.3); see [sim/README.md](../original/sim/README.md).

System (details in [a7100-system.md](../original/docs/a7100-system.md)):

- The bus pins of X1 (77 contacts) and all pins of the interrupt wire-wrap field in the operating manual agree with the netlist
  (checked 2026-12-22). The A7150 training material confirms independently: all 124 wire-wrap pins, X1, X3, X5, the port bits of the PPI
  and the wiring list of the card. One open point: a third input of the interrupt OR gate, see section 9.
- **KGS without ABG (2026-12-25; manuals and reading of the KGS ROM, neither simulated nor tried on a machine):** the video output is on the ABG, so there is no picture. Switch S3/4 of the KGS decides about the test of the ABG:
  OFF (factory setting) = with test, so a missing ABG must give `?` in the first sign of `ABS or KGS/ABG` and NOGO, not a fatal error; ON = no test, the line gets GO. ROM 0276: bit 2 of port 16 = 0 skips the test.
  The KGS manual contradicts itself: p. 20 and 54 agree with the ROM, the table on p. 52 has it the wrong way round.
  The ABG also makes the NMI of the KGS at the end of each picture (ABG manual, 2.2.5), and the firmware scrolls only in this NMI (0CE4, 0D90). Without an ABG the first line feed in line 25 waits for ever, the KGS soon takes
  no more characters (IBF stays 1): the ACT ends with fatal error 4 (V2.3 after 3 s, original about 1 s), the monitor hangs (original: `put_abs_wait` has no time-out). A good ACT run of V2.3 has 22 lines and fits just before that.
  A usable terminal needs both cards. The ACT manual said "with or without ABG" until 2026-12-25, corrected.
- Slots: the operating manual (tab. 1.7.-3) allows three set-ups. Graphics: 7 ABG, 6 KGS, 5 KES, 3 ZVE, 2 OPS. Characters: 6 ABS,
  5 KES, 3 ZVE, 2 OPS. With ZPS: 7 ZPS, 6 ZVE, 5 KES, 3 ABS, 2 OPS. Slot 4 is for a 2nd OPS. A machine with KGS and ABG **has no
  ZPS**. According to the manual the A7100 preferably works without a ZPS. edv-aspekte 1/1987 (tables 6 and 7) puts the ABS
  into slot 4; the manual has priority.
- The modified machine of Jens (2026-12-24): 7 ABG, 6 KGS, 5 KES, 4 empty, 3 ZVE, 2 the 1 MiB SRAM card, 1 ASP, 10 empty, 9 AFS, 8 empty. This is the graphics set-up of the manual, only the AFS is in slot 9 instead of 10, which works. Earlier it had three OPS and the ABS instead of KGS and ABG:
  [machine-configuration.md](../A7100_V30IDE/machine-configuration.md). Slot 2 is the only rear slot with a pitch of 15.24 mm instead of 20.32 mm.
  Slot 3 is on no secondary bus, so X2 of the ZVE reaches no other card; see [README](../A7100_V30IDE/README.md#findings).
- **ASP, V.24:** set to synchronous at the factory, a switch on the card changes it to asynchronous. Cards of the A7100 and the A7150 compared: [a7100-system.md](../original/docs/a7100-system.md#cards-of-the-a7100-and-the-a7150).
- All jumpers of the modified card are in the original state (Jens, 2026-12-22).
- **Modified ZVE checked with 34 photos (2026-12-24):** all changes agree with netlist and schematic; only the ends of `AB1`–`AB3` are hidden. The wire on the solder side is a repair of `AB1` (CGCL.10 to the via `DCDH`), not a change of the circuit.
  Jens measured `AB1`. All nine electrolytic capacitors, five ceramic ones and S1 were replaced; the values fit. Open: R17, which sets the bus time-out together with C4 (now 1 µF), cannot be read on the photos. [Details](verification.md#check-with-the-photos-of-2026-12-24), [capacitors](verification.md#replaced-capacitors).
- The KES in slot 5 comes before the ZVE, but releases the bus after each cycle on request (ANYRQST).
- **IR6 is wired for the keyboard:** K7637.9x only the receiver interrupt (as in `sim/jumpers_K2771.10.txt`), K7672 receiver OR
  transmitter interrupt (X830–X817, X840–X833, X801–X814). In the simulation ROM V1.1 does not see the operator's key in the PIC test
  with the K7672 wiring, because TxRDY holds IR6 High; everything else works. See [sim/README.md](../original/sim/README.md).

Other cards of the A7100 (from their manuals, confirmed with the ROM in the simulation; not checked on hardware):

- **ZPS** (dual-port memory, 00000–1FFFF): control byte at memory address 00400 (by jumper also 00000), stored in the memory
  cell, too. Bit 0: 0 = odd, 1 = even parity. Bit 1 enables `/HIGH` and `/LOW` (only together with bit 2), bit 2 `ZPS-INTR`,
  bit 3 `/ZPS-NMI`; 0 clears the error flip-flop and holds it. Cleared by `/INIT`. A change of the parity needs two writes.
  The card always reads words, so **every read checks both bytes**. Data 485 ns after `/MEM-RD`, `/LB-ZPS-ACK` 200 ns
  before: 1 wait state. System bus access 690 ns. Refresh can add 650 ns.
- **Parity after power-on:** ZPS and OPS contain wrong parity until every cell has been written (manuals, section 7.1). ROM V1.1
  writes only one byte at the start of each 16K block and reads it back (`ram_probe` in `act_init.s`), with the error latch
  of the ZPS already enabled. Because the ZPS checks both bytes, it records an error there. The simulation shows
  `PARITY-TEST . . . . ?` with NOGO after power-on (`cosim.py --cold`) and GO after a reset. The OPS checks bytes one by one and is
  not affected. Not confirmed on hardware, see section 9.
- **OPS** (memory, 256K): parity error register (PER) at I/O 00, 02, 40 or 42. Write: odd value = normal, even = inverted
  parity; every write clears it. Read: 0F = no error; bit 0 or 1 low = error in the low or high byte; bit 2 low = ADR11
  was 1; bit 3 = 1. An error pulls `/INT0` (NMI) until the PER is read or written; until then the first error is kept.
  Access below 562 ns, PER 293 ns. Address ranges: with ZPS from 20000, 60000, A0000, without from 00000, 40000, 80000.
- **KES** (disk controller): protocol of the Intel iSBC 215A/218. I/O 0100: 02 = reset, 00 = end reset / clear interrupt,
  01 = start; **reading 0100 ends with a time-out**. Wake-up block at 01000, CCB at 006F0, CIB 10H and IOPB 20H bytes after it. Interrupt `/INT5`.
  Transfers are **byte cycles only** (8 bit data path). Status byte: 0 done, 1 seek done, 2 disk changed, 3 floppy, 4–5
  drive, 6 hard error, 7 error. It is written only when the status semaphore is 0; otherwise the KES waits for ever.
  After a reset it initialises itself, checks its EPROMs and asks all drives before it looks at a start command (KES manual, fig. 3.12 and 3.13, no time given).
  **Measured on the machine of Jens (2026-12-23):** `BUSY` = 0 after the first start command 1.08–1.11 ms after a reset, or 0.48 ms if the start comes 100 ms later; a reset pulse of 1 µs is long enough; `BUSY` = 0 follows 15–17 µs after the status
  semaphore; a start command that comes directly after the semaphore is not lost. Details: [measuring floppy](../A7100_V30IDE/measure-floppy/README.md#results-on-the-machine).
  The function "initialise" already reports a drive without a disk; that leads to `NOT READY` in the ACT. Channel 2 (0101) is not
  supported by the firmware. Device codes: 0 Winchester, 1 floppy 8", 3 floppy 5.25" (KES manual, 3.1.3 and 3.2).
- **ABS and KGS** have the same interface: 0200 status (0 OBF, 1 IBF, 2 INT, 7 ERR; writing clears INT and ERR), 0202 data,
  `/INT7`. Start-up dialogue in the KGS manual p. 22: `/INIT` sets OBF and IBF, both sides read once, then AA → 55,
  55 → INT and ERR, clear → error byte. Bits 7 to 0 of the error byte are the 8 dots of the ACT line from left to right.
  The self test of the KGS takes about 9 s; the ACT asks after about 14 s. Before that a program cannot print anything.
  Identification: SCP 1700 and MUTOS 1700 send `ESC [c` or `ESC [0c` at the start and wait for an answer. MUTOS accepts `ESC [?2;` + one digit + `c` (found in its kernel); SCP goes on with that, too (simulation).
- **Keyboard**: the ROM knows two dialogues. `ESC c` → 11, `ESC [5n` → `ESC [0n` is the **K7672**: its commands are documented in the
  A7150 training material (table 1.5.5.1.3.-1), and the ACT of the A7150, which accepts no other keyboard (p. 369), has only this path.
  FF 11 without a request and `R` → FF `ESC [0n` is the **K7637.9x**. This is a conclusion by elimination: the K7637 has no
  serial receiver but counts the High-Low edges of a command, with `R` as one of its few commands.
- **ACT and memory size:** the ACT accepts n × 256K, with a ZPS 128K more, at most 896K. With RAM up to FFFFF it finds 992K and aborts in RAM-TEST with
  `Bad RAM (SIZE,FREQUENCY) …`, although all cells are good. Details in
  [a7100-act-monitor.md](../original/docs/a7100-act-monitor.md#more-ram-than-the-act-allows).
  Confirmed on hardware: the modified machine of Jens also finds 992K ([photo](../A7100_V30IDE/sram/pics/IMG_20231022_174628_436.jpg)).
- **ROM V1.1 with patches (Jens; in use until 2026-12-25, removed from the repository on 2026-12-27, last in commit b24cec2 under `A7100_V30IDE/rom/`).** What was found with it:
  - With 992K the ACT of V1.1 fails in three places: the memory size (no multiple of 128K, so it aborts), GENERAL check 4 (no free memory address is left, the EPROM answers behind the RAM), and port C in check 9 if the parity test is skipped (PC4 stays 1, because only the parity test clears it by accident).
  - The patches skipped these tests, so a defective RAM cell was not reported any more. The new ROM reports it.
  - Weakness of the original V1.1: a bad cell in the bank from E0000 on hangs the ACT for ever without a message (`ram_bank7` starts the same bank again). No original set-up has RAM there.
  - Our test floppies (CF, timer, hardware, ROM in the RAM) also start with the unpatched V1.1 and 1 MiB, but only by hand from the monitor (`B :F3:`), simulated.
- **1 MiB SRAM card of Jens:** answers the complete 1 MiB of the system bus without decoding, has no parity and no PER. Runs MUTOS 1700; unchanged SCP 1700 and CP/K disks do not boot (Jens, 2026-12-22),
  a patched SCP 1700 V2.2 disk does (Jens, 2026-12-23).
- **SCP 1700 V2.2 and CP/K 86 V2.2 need a gap in the memory:** both test one word every 128K until one is missing, without a limit. With RAM at E0000 the segment wraps round to 0000 and the
  loop never ends. At most 896K are possible. Found in the code of the boot disks and reproduced in the simulation; patched disks boot there up to `DIR`, the patched SCP
  also on the real machine (Jens, 2026-12-23). Patch and hardware solution in
  [sram/README.md](../A7100_V30IDE/sram/README.md#operation-with-scp-1700-and-cpk).
- **SCP 1700 V2.2 boots only from F0 and F1:** its BIOS treats F2 and F3 as single-sided drives, so from there it looks for the directory in the wrong place (`SCP.SYS Not Found`). The Gotek of Jens
  is F3. Details and patch in [sram/README.md](../A7100_V30IDE/sram/README.md#scp-1700-v22-boots-only-from-f0-and-f1).
- **Another SCP disk, "SCP1700/MIKROS-86 DL 3.2 (A7100/A7150)", generated 16-MAR-88 (examined 2026-12-25, image not in the repository):** the label is the one of a program file (first byte 01, flags 0F, block size 256), so ROM V2.3
  shows `SCP OR CP/K` and GO. Simulated: with 1 MiB it stops for ever at `Loading SCP.SYS ....`, the same RAM search as in V2.2 (offsets 187E in the loader, 43A79 in `SCP.SYS`). With 512K or 768K on OPS cards it starts from F0 and F1 up to `A>`,
  from F2 and F3 it ends with `SCP.SYS Not Found`.
- **Limit of the fast simulation (`emu.c`), found with this disk:** its PIC interrupts directly behind the `OUT` that clears a mask bit. The loader of the disk needs one more instruction there (0600:15F3; its interrupt routine uses DX), otherwise it writes 00 to the mask
  and the run ends with `*INT on PIC Level 07`. The results above come from a copy with this delay; `emu.c` itself is unchanged. With the slow clock `SCP.SYS` then waits for an answer of the terminal card that the simulation does not give.
- **SCP 1700 V2.2 at 15 MHz** (Jens, 2026-12-23, patched disk, started with the slow clock and switched in BASIC): BASIC runs 3.3 times faster (`FOR I=1 TO 20000:NEXT` 6 s instead of 20 s), reading works, writing works (`PIP TEST.CMD=PIP.CMD[V]`, the
  image was compared: file correct, only its 4 blocks and one directory sector changed). SCP has its own KES driver that works with interrupts; only its loader uses the driver of the ROM. It changes port C only with single-bit commands, so the clock
  switch at PA4 keeps its level.
- **IDE DOM of Jens (PQI, master) without a slave:** it answers the status of device 1 with 00, all other registers are open and show the last value on the bus. ATA-3 allows this for a device 0 that found no device 1 at the
  hardware reset. It gives the same answer when a Cisco or no-name card is present and working. So "status 00" does not prove that there is no card ([results](../A7100_V30IDE/cf-test-floppy/README.md#results-on-the-machine-version-10)).
- **Switching off by program** (Jens, tried on the machine): `O CC,20` sets PC5 = `SET-DC-OFF`. The main power supply and the fans go off, the auxiliary supply stays on, and the lowest of the three LEDs (`REMOTE`) is green: ready to be switched on remotely over the V.24 port of the ASP.
- **A bus time-out is invisible to software** in the A7100: X844 is not wired, the access just returns wrong data after about 10 ms. Memory can only be measured by
  writing and reading back, or by the time.
- **Trigger of FF 11 (conclusion from the simulated netlist):** the USART test switches the test loop on once (command 37H) and so
  interrupts the loop current once. A K7637 counts this as command 00 = reset and reports again, also after a RESET
  with the keyboard still supplied. Details in [a7100-system.md](../original/docs/a7100-system.md#keyboards).
- **Interrupts of the A7100**: IR0 8087, IR1 BREAK, IR2 timer 0, IR3 ASP, IR4 printer, IR5 KES, IR6 keyboard, IR7 ABS/KGS;
  NMI = parity error of ZPS or OPS (operating manual p. 29–33).
- **Word input from an 8 bit port:** high byte 00 over the system bus, FF from a local port (edv-aspekte p. 13; the simulation agrees).
- **A7150:** uses other addresses (KES 004A) and another interrupt wiring (IR4 at `INTOR`). Do not use its tables for the A7100.

**Diagnosis and ASP** (2026-12-25, from the documentation "Fehlerortung" of the A7100, 1986, and the code of the LACS floppy; tried only in the simulation):

- **KES:** a wake-up block whose first byte is not 01 is ignored, `BUSY` keeps its value. Function 0F runs diagnostic programs, selected in the high byte of the modifier: 01 PROM, 04 RAM, 08 CTC, 10 DMA. Function 0E moves data between the system and the buffer of the
  KES (from 2100H; address in bytes 14–15 of the IOPB, byte 16: 00 = from the KES, FF = to the KES). Function 0C starts a UA 880 program in that buffer (address in bytes 26–27), which ends with `RET`.
  Function 00 with the device FF returns the versions of KES, channel 2, AFS and AFP in the transfer counter (bytes 4–7 of the IOPB). Function 03 returns the sector identification as cylinder (word), head, sector. Function 08 (seek) sends two messages, the second one when the head has arrived.
  Bit 2 of the status byte = floppy changed. The Robotron test 1E accepts firmware 1.0, or 2 and higher if the PROM diagnosis returns bits in the counter.
- **AFS, seen from the UA 880:** SIO at the ports 90–93 with **reversed order of the data bits** (bit 0 at bit 7), 94 bit 3 = DTR of channel B, 98 bit 0 = character clock (the AFS manual calls this bit `/WEP`, write). All registers, the floppy connector and the settings: [AFS K5171.20](front-board.md#afs-k517120). The CTC of the KES has the ports 04–07; the window C000–FFFF shows 16 KByte of the system memory.
- **Terminal cards:** the identification `ESC [ c` gives `ESC [?2;1c` from an ABS and `ESC [?2;3c` from a KGS. `ESC [ 5 n` gives the result of the self test (0 good, 3 error). Only the KGS: `ESC ]` returns 15 bytes with the results of its tests and the ROM version, `ESC ^` shows a test picture.
  `ESC c` resets both; everything on the screen is lost, so a test has to print its messages before.
- **KGS, asking for an answer (2026-12-25, KGS manual section on the bits INT and ERR, KGS ROM 063D, hang on the machine):** before the first character of an answer (`ESC [ c`, `ESC [ 5 n`, `ESC [ 6 n`, `ESC ]`, `ESC Z` in VT52 mode) the KGS waits until the CPU has cleared INT with a write to 0200, **also if the CPU does not use INT**.
  Without it the KGS waits for ever, takes no more characters, and a CPU that waits for IBF = 0 without a limit hangs, too. INT comes some time after IBF = 0, so clear it whenever it is active until the answer has arrived. The ABS manual has the same rule. Text output alone does not need it.
- **KGS, test picture `ESC ^` (2026-12-26, KGS manual "Aufruf Testbild", KGS ROM 1453 to 15BE, photos of the machine, simulation with the firmware):** seven short marks at the second vertical line (table at 1561, two strokes of 8 dots in consecutive lines, one character apart) and the erasing from the bottom to the top are right.
  They test the split control: the firmware writes the values from the table before 1561 to RAM 2802, one after the other, and hides the graphics up to the next mark. No fault of card or monitor.
- **KGS, long commands:** `ESC c` (about 11 s) and `ESC ^` (about 15 s in the simulation of the firmware) take their last character at once, IBF = 0 does not tell the end. INT comes at the beginning of `ESC c`, but at the end of `ESC ^`. Sure method: clear INT, send `CAN`, wait for INT.
- **KES, function 03 after a seek with head 1 (2026-12-25, machine, AFS 1.8):** returns the head 0 on all cylinders, so the seek (function 08) does not select the side (conclusion). The Robotron test only uses side 0.
- **Parity tests:** a byte and its inverted value have the same parity bit, so patterns such as A55A and 5AA5 never change the parity bits. Use also bytes with an odd number of ones (test floppy since V1.1: 94, 6B, A5, 5A).
- **V.24 test plug for the ASP** (25 pins, from the signals of the Robotron test 1B): 2–3, 4–5, 8–20, 6–21, 18–25, 15–17–24.
- **ZPS control byte 00400:** bit 0 = even parity (for the test), bits 1 and 2 = errors to PA7 (low byte) and PA6 (high byte), bit 3 = NMI. Bits 1 to 3 = 0 clear the error. A program that writes over 00400 changes the parity mode.
- **ASP:** the PIC needs cascade mode (ICW1 11H, ICW3 08H); the card gives the vector of its chip divided by 4, plus 40H. After an interrupt it needs a write to 0302 (RETI). Clock of the CTC 2.4576 MHz. PIO port A: bit 7 = `S0`
  (0 = on), bit 6 = odd parity of the data, can be tested without a plug. For the serial tests of Robotron the clock switch of S2 is on "synchron".
- **ROM V1.1 and NMI:** its character output sets PC7 = 1 every time, so the NMI is on again after every printed character. A program that does not want it has to clear PC7 after each output (found in the simulation).
  The output also reads the keyboard; a key pressed before is lost for the program unless it reads the USART first.

## 5. Errors found in documents

| Document | Error |
|---|---|
| A7100 operating manual p. 100 | Dots of USART/TIMER are described in the wrong order. ROM V1.1 prints the USART first, then timer 2 (`usart_result` in `act_main.s`). The A7150 material (table 6.3.-3) has the order of the ROM. |
| A7100 operating manual, GENERAL, dot 4 | "Time-out when reading F0000": ROM V1.1 reads the first address behind the RAM it has found (`gen_memory` in `act_gen.s`). |
| A7100 operating manual p. 109, tab. 2.7.-1 | KES wake-up blocks "64 Kbyte": the range 1000–103F is 64 bytes. Boot buffer "6 Kbyte": the range XC800–XFFFF is 14 Kbyte. |
| A7100 operating manual p. 109, tab. 2.7.-1 | "All interrupt pointers point to monitor routines": only types 00–04 and 20–27 do. The others contain the pattern of the memory test. |
| A7100 operating manual p. 30, tab. 1.4.5.-1 | IR4 is printed with pin X829, which is IR2. It is X825 (netlist, CPU card manual tab. 7-21). |
| edv-aspekte 1/1987 p. 14, table 10 | KES at 0080, ABS or KGS at 0100. ROM, card manuals and operating manual: KES 0100, ABS or KGS 0200. |
| A7100 operating manual p. 70 | Secondary bus 1 is called "P2 + P1"; according to tab. 1.7.-2 and 1.7.-3 it is P7 and P6. |
| edv-aspekte 1/1987 | Table 5 lists the ZVE as K2772 and calls the AFS a hard disk controller; figure 4, the text and the operating manual say K2771 and floppy disk. Figure 10 labels the terminal cards K7071/K7072; the KGS is the K7070. |
| edv-aspekte 1/1987 p. 10, table 6 | Narrow pitch (15.24 mm) at slot 6. It is slot 2 (operating manual tab. 1.7.-2, OPS manual, machine of Jens). |
| edv-aspekte 1/1987, table 5 | ABG with connector X1. It has only X2 (ABG manual p. 6, operating manual tab. 1.7.-1). |
| A7100 operating manual p. 67 | "Cards for the A7100 have no type suffix". The versions for the A7100 are K2771.10, K5170.10, K5171.10 and K7070.10 (book "Die Arbeitsplatzcomputer A 7100 und A 7150", p. 15; KGS manual, section 2.3). |
| K2771.10 drawing | R1–R4 next to the crystals V5 and V6 are missing, but fitted on the boards. |
| K2771.10 drawing | Handwritten net numbers were added later and are partly wrong. The drawing has priority. |
| ROM V1.1 | `svc_uservec` returns with a wrong stack for AL > 2. More observations in the [ROM README](../original/roms/ROM_A7100/src/README.md). |
| Early analysis of this project (superseded) | X715/X717 swapped, two 8259 on sheet 3 (there is one), T123 taken as a 74123 (it is a 7423). Corrected in the netlists. |

**Second source.** [Stefan311/MMS16-KiCad-Umsetzung](https://github.com/Stefan311/MMS16-KiCad-Umsetzung) was compared at commit `a8dd3cf`
(1,555 pins). It has no licence file, so do not copy its files. Four errors on our side were corrected. The differences on
the other side are listed in the [verification record](verification.md#second-source-the-schematic-and-layout-by-stefan311). A later check of its files added:

- AHDS (8086): the library symbol has UCC on pin 11 instead of 40 and GND on 29 instead of 1 and 20, so the CPU has no supply
  in the layout.
- FLBO (74LS175): the sheet still uses an old symbol; the one in the library is already right.
- The wire-wrap pins X719, X724 and X725 are missing. X719 (+5 V) is only needed for 2 or 4 KByte EPROMs (table 7-10), not in the A7100 wiring (corrected 2026-12-23, table 7-21).
- Pin `X912a1` is really X902. C201 belongs to +12 V, not +5 V.

A [German error list](https://claude.ai/artifact/FfJC6qAxEbLabDhjY7fCV4) for the author was written on 2026-12-22. Jens sends it himself.

## 6. Workflows

- **Schematic:** connections are in `schematics/K2771.10/kicad/netlist/sheet*.net.txt`, the placement is in `tools/pages.py`. Never edit
  the `.kicad_sch` files, they are overwritten. Then run `tools/gen_kicad.py` (also writes the PDF), `tools/check_kicad.py` (must report
  0 differences) and `make -B -j4 test` in `sim/`. Look at the changed pages (`pdftoppm -r 110 -png`): the router
  always finds a way, but not always a nice one. Moving a label to the height of its pin usually helps.
- **Schematic of the A7100_V30IDE:** connections are the netlists of the original plus `A7100_V30IDE/schematic/netlist/zve-changes.txt` and
  `ide-board.net.txt`, placement in `A7100_V30IDE/tools/v30ide_pages.py`. Run `gen_v30ide.py`, then `check_v30ide.py`. It uses the
  generator in `original/tools`: after a change there, generate and check both. For the original only the PDF may differ (time stamp).
- KiCad references must end in a number, therefore ICs are `D1`… and the position code is a field. `kicad-cli` 7 has no ERC;
  the consistency checks in the KiCad README replace it.
- **Reading sheet 1:** use the K2771.30 scan (`schematics/K2771.30/scan/stitched/ZVE30_1.TIF`). It is almost identical and
  legible everywhere. Sheets 2 and 3 exist only as noisy K2771.10 scans.
- **Check pins that look certain, too.** The first pass had errors in pins that were never marked as uncertain.
- **Manual:** `ZVEK2771.pdf` has no text layer. OCR with tesseract (German, `--psm 6`); rotated tables fail, so look at
  the page images (`pdftoppm -r 200`).
- **Simulation:** Icarus Verilog 12 or newer. `make -j4 test` takes about 10 s, `make coverage` 5 to 10 min, the ROM run
  `cosim.py --progress` 5 to 10 min. `cosim.py` needs the Python package unicorn; use a virtual environment.
- **ROM sources:** `make` with bin86. as86 cannot produce the ASM86 form of register-to-register instructions, so
  `asm86_regreg.py` patches them. Write `mul al,al`, not `mul al`. as86 without a file name waits for input forever.
- **Other EPROM images in the simulation of the board:** `cosim.py --rom <path>/ZVE-K2771.10-` runs them; with 1 MiB: `--no-zps --ops 4 --terminal kgs`.
- **Fast simulation:** `cc -O2 -o build/emu emu.c` in `A7100_V30IDE/sim`, then `./build/emu` for the options. Use it for programs and operating systems on the modified machine, `original/sim` for the hardware. `--slow 15` runs the whole machine at 15 MHz,
  `--log-kes` and `--log-io` show what a program does.
- **New ROM:** `make` and `make test` in `A7100_V30IDE/rom/v30ide` (bin86, python3, gcc). After a change of the source run both. A new feature gets a case in `test/test_rom.py`; the option `-v` shows the screens, words select cases.
- **Floppy programs:** `A7100_V30IDE/measure-floppy/build.sh` shows how to make a bootable image for the Gotek: own code from byte 0 on, volume label at 180H, 653312 bytes. The first byte must not be 01.
- **Branches:** the project's sessions can push but not delete branches on GitHub.

## 7. Work in progress

**Schematic of the front board** (wish of Jens, started 2026-12-28). A [draft](../original/front-board/README.md) in KiCad exists, traced from photos of both sides
of his spare board (level /06). It has all parts, but 155 of 384 pins are open, because tracks run below parts. The next step is the ohmmeter: Jens can measure on the spare board.
Every measured connection is one line in `original/front-board/tracks/`, then `nets.py` and `gen_front_board.py`. Traps found while tracing: tracks that pass close to a solder point look
connected, so nets are matched by the end points only; the drawing numbers of the parts are our own. The RESET key goes over R19 = 100 Ω directly to `/AUX-RESET`
(X4:B02, measured by Jens, 2026-12-28). A continuity tester does not beep through such a resistor, so measure in the ohm range.

**A7100_V30IDE** (started 2026-12-22). Known from Jens: the 8086 is replaced by a NEC V30 at 15 MHz, an IDE interface sits on a
piggyback board, a separate board holds 1 MiB of SRAM, a new ROM runs at 15 MHz. (Before that the original ROM was patched for the RAM; its floppy driver fails at 15 MHz, so ROM and boot ran at 3.6864 MHz and MUTOS switched to 15 MHz.)
The ZVE itself was rewired in places. It runs MUTOS 1700 with an own IDE driver. All announced data have arrived;
status, findings and open questions are in the [README](../A7100_V30IDE/README.md), the changes on the ZVE in [zve-changes.md](../A7100_V30IDE/zve-changes.md).
The IDE driver has three serious bugs around the change of the CF card, see the [review](../A7100_V30IDE/mutos-ide-driver.md). The first one was the explanation for the read errors of the master after a change of the card
(seen by Jens with a 128 MB SanDisk card), but the DOM answers the status 00 for a missing slave (2026-12-24), so the driver should not hang there: open again. Only SanDisk cards can be inserted during operation, probably because they check their mode again at the reset. Cisco 32 MB and no-name (MemoryPartner) cards are never recognised, also not by the new ROM.
Measured with the [test floppy](../A7100_V30IDE/cf-test-floppy/README.md#results-on-the-machine-version-10) on 2026-12-24: **both are in IDE mode as slave and their registers work at 15 MHz, only their status always reads 00.** Without a card the DOM gives this 00.
Version 1.1 proved that the cards work: read without the status, they give valid data. **The DOM covers their status**, a second hardware reset changes nothing, the short cable is not the cause. No program can repair this, so the ROM needs no change for them and the CF cards no longer delay the EPROMs.
For the present machine: SanDisk cards. For the reimplementation: separate channels, see [cf-hotplug.md](../A7100_V30IDE/cf-hotplug.md#cisco-and-no-name-cards).
The [boot floppy](../A7100_V30IDE/boot-floppy/README.md) loads the MUTOS kernel from the IDE device. It starts completely in the simulation with the patched ROM. Its one relevant bug: the i-node of the kernel must be below 2017.
**New ROM** (requested by Jens on 2026-12-23): [use, structure and tests](../A7100_V30IDE/rom/v30ide/README.md); wishes, decisions and findings are in [new-rom-plan.md](../A7100_V30IDE/rom/new-rom-plan.md). State:
- **V2.6 is in the EPROMs since 2026-12-26**, all tests GO, both IDE devices ready. V2.4 ran from the test floppy without an error; V2.4 and V2.5 were replaced before they came into the EPROMs. [Changes](../A7100_V30IDE/rom/v30ide/README.md#changes-in-v24-to-v26).
- Every version first runs from a [floppy that starts it in the RAM](../A7100_V30IDE/rom/v30ide/README.md#test-floppy-the-rom-in-the-ram). Change the EPROMs as rarely as possible, because every change stresses the board and its cables: on 2026-12-26 the +5 V wire of the IDE supply broke.
- **IDE failure after the change of the EPROMs (2026-12-26), solved:** `IDE . ?` at both clocks, with and without a CF card, yellow LED of the CF adapter dim. Cause: the +5 V wire was broken at the connector for CN4. The V2.6 test floppy, good before, showed the same error, so the ROM was excluded. `. ?` also comes if no device answers, because the open data lines keep the last value (simulated).
  The IDE LED at the front only shows accesses of the CPU. [Table for the search](../A7100_V30IDE/rom/v30ide/README.md#ide-failure-after-the-change-of-the-eproms).
- Known flaw of V2.3, only cosmetic (simulated 2026-12-24 with `emu.c --slow 4.9152 --fast 4.9152`): if the clock switch has no effect, the ACT later prints
  `4.92 MHz IS TOO FAST FOR THIS TEST, STAYING AT 4.92 MHz`. Corrected in V2.4.
- **Timer error after cold starts with V2.3 (2026-12-25), solved: the ROM read the timers in the wrong order.** Three power-ons after at least 20 minutes without power gave `CPU 15.00 MHz . ? . . .`; five other starts were good. Details: [results with the EPROMs](../A7100_V30IDE/rom/v30ide/README.md#results-with-the-eproms).
  **The PIT on the card (M5L8253P-5) holds only the value that was latched first.** If several counters are latched before the first one is read, the others are read while they count: wrong by 256 at a carry between the two bytes, or some bits are lost if it counts during the read pulse. Found with the [timer test floppy](../A7100_V30IDE/timer-test-floppy/README.md#cause) 1.1: the difference between the timers 0 and 2 (97, 32 and 98 ticks) fits to reading while counting (96, 32, 96) and not to latched values (-21, -7, -20).
  It happens at both clocks. The moment of the reading depends a little on the temperature, so the error came only after cold starts. **Rule: latch one counter and read it before the next one is latched.** The 82C54 can hold all three, the data sheet of the 8253 says nothing about it.
  Corrected in V2.6. Proven on the machine with [version 1.2 of the floppy](../A7100_V30IDE/timer-test-floppy/README.md#results-of-version-12) on 2026-12-25: 1319 errors with the old order, 0 with the new one, also with a warm machine. Hardware test floppy V1.2 checked for the same error on 2026-12-26: not affected. A cold start with V2.6 on 2026-12-27 was good.
  Dead ends: single accesses that fail at 15 MHz (assumption behind V2.4 and V2.5; 48,000 accesses without an error), a longer wait after the clock switch, slow EPROMs.
  Still true: the PIT works outside its data sheet at 15 MHz. 8253-5 (Intel): read and write pulse at least 300 ns, data stable 250 ns before the end of the write pulse; the card gives 200 and 133 ns. So V2.6 keeps the repetitions of V2.5. For a new board: more wait states for the port chips, or an 82C54-2 (same pins, 95 ns).
- **V2.3 can hang for ever at 15 MHz (simulated 2026-12-25, not seen on the machine):** if a single load of timer 1 is lost, the timer stands still and no time limit ends; one wrong read ends a limit up to 427 ms too early. V2.4 and later check and restart the timer. With 1 of 1000 PIT accesses failing, none of 40 starts of V2.3 was good, all 40 of V2.4 were.
  In V2.4 a lost load of timer 2 (baud rate) left the keyboard dead until RESET; V2.5 checks it.
- Monitor syntax (simulated 2026-12-24): the space after the command letter is optional, `OCC,20` = `O CC,20`, also in the original ROM. Since V2.3 only `OFF` alone switches the computer off;
  `OFF,20` and `O FF,20` write to port FF as before.
- [Measuring floppy](../A7100_V30IDE/measure-floppy/README.md): done. The floppy driver of the ROM fails at 15 MHz only because it waits 1.08 ms for the KES, which needs 1.10 ms after a reset. All parts of the ZVE and both IDE devices work at 15 MHz without errors.
- [Fast simulation](../A7100_V30IDE/sim/README.md#fast-simulation-emuc): done and adjusted to the measurements.
- **LACS** (question of Jens, 2026-12-25): his floppy of the A7150 starts on the A7100; most errors in his log come from differences of the hardware, [list](../A7100_V30IDE/hardware-test-floppy/README.md#lacs). The PDFs he sent are the documentation of the A7100 version.
  With the KES port changed from 004A to 0100 in three places, test 1E passes in the simulation (not tried on the machine), 14 up to a part for drives of the A7150. Start of LACS there: BREAK, then `B :F3:TEST` in the monitor. The own [hardware test floppy](../A7100_V30IDE/hardware-test-floppy/README.md) passes on the machine (V1.2, 2026-12-26).
- **Medium without MBR:** the ROM boots from the first partition or from a file system on the whole device. Found on 2026-12-24: with a rest of an old MBR (signature 55 AA) V2.0 looked only in the partition; V2.1 then tries the whole device.
- **15 MHz only** (question of Jens): possible, only the present ROM needs the slow clock. Recommendation: one clock on a new board; on the present card the new ROM switches at once and keeps the slow clock as a safety net. Accepted by Jens for the new ROM.
- **SCP 1700 and MUTOS start at 15 MHz on the machine** (Jens, 2026-12-23), with the present ROM and a [start floppy](../A7100_V30IDE/measure-floppy/README.md#start-floppy-for-15-mhz). MUTOS has run at 15 MHz for several hours, also with floppies, without errors.
- Other findings: the ACT does not boot automatically without a floppy; with the present wait logic 15 MHz is only 3 to 4 % faster than 12 MHz.

MUTOS kernels, dumps and kernel sources from the deliveries are Robotron software and stay out of the repository.

**Raspberry Pi in the 8086 socket** (planning since 2026-12-27): the rough plan in [raspi-adapter-plan.md](raspi-adapter-plan.md) is complete and was reviewed twice on 2026-12-28, the second time above all for the expensive card. The counter board is a [sample of the card](raspi-adapter-plan.md#counter-board) (decided on 2026-12-28), no question of the rough plan is open. The FPGA is the [MachXO2](raspi-adapter-plan.md#delivery-of-the-fpga), confirmed on 2026-12-28. Changed on 2026-12-30: the tests at 4.9 MHz use the [V30](raspi-adapter-plan.md#cpu-for-the-tests-v30-not-8086), not the 8086. Plan accepted by Jens on 2026-12-30, [critical review](raspi-adapter-review.md) finished on the same day and worked in. **Phase A released by Jens on 2026-12-30.** In work: A6, reference values of the present machine (RUN LED, times, +5 V; a copy of the DOM exists). Before the piggyback board is unplugged, the values must be complete. Then A7 (V30 with the 8284), A3 and the list of measurements; after that the Raspberry Pi 4B is bought. The idle loop of the MUTOS kernel executes `HLT`, so the RUN LED at rest should be mostly red. Nothing is developed yet.

## 8. Dead ends and traps

- **KiCad 7 netlist traps** (found while redrawing): a bus alias must not begin with "/", otherwise its members are not joined with the
  global labels of other pages, hence the aliases `ADR` and `DAT` for `/ADR` and `/DAT`. A power symbol is only global if its pin has the
  type `power_in`. KiCad's own page references do not know buses; the generator writes the property `Pages` instead.
- `make test` in `sim/` does nothing if the netlists did not change. After a change in `tools/gen_kicad.py` use `make -B`.
- **Better scans do not exist.** The scans come from decayed microfiches (Jens). Web search on 2026-12-21: tiffe.de has the
  same files only.
- **The LACS floppy for the A7100 was not found** (web search 2026-12-25: tiffe.de, robotrontechnik.de with its forum). Its number is 1.56.703000.0. The archive `BOS1810.rar` on tiffe.de (Teledisk image, sent by Jens on 2026-12-25) holds the LACS floppy of the A7150: after unpacking it is identical, byte for byte, with the one of Jens. The documents do not explain the name
  LACS, they only call it the leading program ("Leitprogramm").
- The K2771.50 solder side photo helps only near the connectors, because of the inner layers.
- Automatic tracing of lines in the scans works only in sparse areas; lines are thin and interrupted.
- `T123` is not a 74123 and `P450` not a TTL gate; see the type codes in the KiCad README.
- **Unicorn 2.1.4** executes `RETF` wrongly when memory reads are hooked (the new IP is lost). This looked like a crash in
  the KES reset, but neither board nor KES was at fault. Workaround: `cosim.py` executes `RETF` itself.
- `backplane.v`: decode signals must settle (`#1`) before the slave looks at `hit`, otherwise I/O 0000 times out.
- An open input of a TTL transceiver reads as High. The 8286/8287 models once passed the open level on, so the upper byte of a word input from
  a local port kept old values instead of FF.
- **as86, `end` and `fail` are no labels:** `end` gives "junk after operands" for the first line of the file.
- **as86, more:** `jmp`, `j` and conditional jumps are short ("address out of bounds" if the target is too far), `br` and `bne` … are long. `include` takes the path from the working directory, without quotes. `INSW` is only known for the 80186, write `.byte 0x6d`.
- **as86:** `reti` is a far return (CB), the return from an interrupt is `iret`. `ident` is the name of an instruction and cannot be a label. `j *+2` does not work. `rep` and segment prefixes are lines of their own before the instruction.
- `coverage.py` reads the source files again for every connection. Do not edit `sim/` while it runs, or run it in a copy.
- The 8288 model once enabled DEN without AEN. All single-master tests passed; only a test with CPU and disk controller at the
  same time showed the bus fight. Test bus sharing with overlapping accesses.
- After the HALT status the 8288 needs idle clocks before INTA, otherwise the vector reads as 00.
- `cosim.py`: do not cut delay loops while the serial line works or timer 0 runs beside them.
- `cosim.py` leaves out most memory accesses. Writes to the ZPS control byte must always reach the board, otherwise
  the self test shows a parity error that does not exist. The same line can fail for a real reason, see parity after power-on
  in section 4.

## 9. Open questions

1. Has the K2771.30 or .50 a third input at the interrupt OR gate? The A7150 material (p. 22) says `INTOR` X801 = X817 OR X833 OR X928/X809,
   the drawing of the K2771.10 shows only X817 and X833 (FNBW 11, 12 → 13, DPBO 3 → 4). Test on a card without jumpers at X809/X928:
   does X809 lead to an IC, or does X801 follow X809? Without effect in the A7100.
2. Does a real A7100 with a ZPS show `PARITY-TEST . . . . ?` after power-on, but GO after RESET? The ROM and the ZPS manual
   suggest it, figure 2.6.-1 of the operating manual shows GO.
3. Which ROM version did A7100 machines with the keyboard K7672 have? With its interrupt wiring V1.1 misses the key in the PIC test. (The new ROM of the A7100_V30IDE switches the transmitter off while it waits, command 16H; then TxRDY stays Low
   and the key arrives.)
4. No continuity check has been made on a real board. What to measure first:
   [candidates](verification.md#candidates-for-a-continuity-check). Most doubtful is the position of R2 and R3 at the crystals.
5. The analogue parts (IFSS current loop, crystals, RC networks) are only idealized in the simulation; values of discrete
   parts are not in the drawing. Their connections agree with the usual circuits (checked 2026-12-22).
6. The firmware of the K7637.9x is not documented. A dump of its EPROM (K573RF2, in a socket) would prove what triggers FF 11 and what
   it answers to `R`.
7. The graphics of the terminal card (KGS with ABG) are not part of the simulations; the text functions and the ASP are only in the fast one, as far as the hardware tests need them; the ASP manual has been read only in its technical data, the ABG manual in parts.
8. Why does the RESET key do nothing after a remote switch-on, and why does it need several presses otherwise? Holding it for 5 s and pulling the V.24 plug do not help (Jens, 2026-12-28), so the active `SET-DC-ON` signal is not the cause. The soft reset of the ZVE always works in this state, so the cause is on the front board. **The key pulls `/AUX-RESET` to GND over only 100 Ω, without logic in between (measured by Jens on the spare board, 2026-12-28)**, so only its contact and the tracks are left. The key (RFT TSE) has a contact of conductive rubber; the one of the spare board has 1.5 to 10 kΩ when pressed, so it is worn; needed is well below 1 kΩ. Open: the key of the machine itself, and why it fails completely after a remote switch-on. [State and next steps](front-board.md#reset-key-of-the-machine). The circuit diagram of the front board is only a [draft](../original/front-board/README.md).
9. Front board: what else is at `/AUX-RESET` (about 6.2 kΩ to 5PH, measured without supply), and what is the pinout of the E355D? See the [draft schematic](../original/front-board/README.md).
