# Project notes: findings, decisions, open questions

The durable record of what this project has found out. **Read it before starting work. Update it with every pull request**,
and as soon as a finding is established. Rules for this file:

- Record hardware facts, decisions, documentation errors, open questions, workflows and dead ends.
- Link to a detailed document if there is one; do not copy it.
- Give source and date. Mark what is assumed or not yet merged. Correct or remove entries that turn out to be wrong.
- English only, no personal details.

Last update: 2026-12-22 (state of `main` after PR 4, plus the documents in `docs/`).

## 1. Where to find what

| Subject | Document |
|---|---|
| Manual of the CPU card (`ZVEK2771.pdf`): parts, addresses, interrupts, connectors, jumpers | [ZVEK2771_manual_summary.md](ZVEK2771_manual_summary.md) |
| A7100 self test ACT, memory layout, monitor interrupts (operating manual p. 99–111) | [a7100-act-monitor.md](a7100-act-monitor.md) |
| Scans, title block, sheet structure, Robotron drawing conventions | [scan-analysis.md](../schematics/K2771.10/analysis/scan-analysis.md) |
| Every chip with position, type and marking | [chip-placement.md](../schematics/K2771.10/analysis/chip-placement.md) |
| KiCad schematic: conventions, type codes, second source, known gaps | [kicad/README.md](../schematics/K2771.10/kicad/README.md) |
| Logic simulation: use, results, limits, circuit findings | [sim/README.md](../sim/README.md), [coverage.txt](../sim/coverage.txt) |
| Commented as86 sources of the A7100 ROM | [src/README.md](../roms/ROM_A7100/src/README.md) |

Kept outside the repository, in the shared project folder:

| File | Content |
|---|---|
| `handbuch/ZVEK2771_OCR_roh.txt` | raw OCR text of `ZVEK2771.pdf` (German) |
| `handbuch/a7100-betriebsdokumentation-bd1/page099.jpg` … `page111.jpg` | photos of the A7100 operating manual |
| `KES-K5170.pdf` | document on the disk controller KES, 99 scanned pages, no text layer (provided by Jens 2026-12-22) |

## 2. Status

| Goal | Status |
|---|---|
| Read the manual | done; summary in `docs/` |
| KiCad schematic of the K2771.10 | complete, no open pins (PR 1, 2, 3); netlist style, not measured on hardware |
| Simulation of the board | 255 checks pass, 831 of 876 IC connections confirmed, original ROM runs (PR 3) |
| Sources of the A7100 ROM | done, `make` rebuilds the ROM byte-identical (PR 4) |
| Simulation of the complete A7100 (ZPS, 2 × OPS, KES with 4 drives) | in work, not merged; see section 7 |

## 3. Decisions by Jens

| Date | Decision |
|---|---|
| 2026-12-21 | Everything in the repository is in English. |
| 2026-12-21 | Unclear connections: first use the manual, data sheets, board photos and a thorough web search; ask Jens only if it is still unclear. |
| 2026-12-21 | Identify all chips before working on uncertain nets. |
| 2026-12-22 | The ROMs of the A7150 (ACT 2.1, 2.2, 2.3) and of the K8918 will not be disassembled. |
| 2026-12-22 | The simulation follows the A7100 operating manual (meaning of the ACT tests, memory layout). |
| 2026-12-22 | Findings are kept permanently in the repository, in this file, and updated with every pull request. |

## 4. Hardware facts

CPU card:

- K2771.10, .30 and .50 have identical hardware. Only the wire-wrap jumpers and the firmware differ (Jens, 2026-12-21).
  The PCB has 6 layers according to the manual, so photos show only part of the tracks.
- Position codes such as `FNCW` are PCB coordinates (base 24, 1.27 mm). This is a good check for misread codes; see
  [chip-placement.md](../schematics/K2771.10/analysis/chip-placement.md).
- `/BHE` is used without a latch. The board relies on the CPU keeping the `/BHE` level on pin 34 (status S7) in T2–T4,
  which the data sheet does not define. Details in [sim/README.md](../sim/README.md).
- PROM CWCL (74S571) pin 13 is connected to ENBO (74LS00) pin 11, as drawn. Confirmed by the photos of the K2771.50 and
  the second source. The handwritten net number 577 there is wrong. No measurement needed.
- The NMI is masked by PC7 = `/NMI-DIS` of the PPI, not by a `NMI-MASK` jumper.
- Jumper X803–X823 connects IRQ0 to the inverted bus line `/INT1`. The manual calls this "IRQ0 = Low", which is true
  as long as nothing drives `/INT1`.

Other cards of the A7100 (from the ROM and the manuals of the cards; not checked on hardware):

- **ZPS** (dual-port memory, 00000–1FFFF): control byte at memory address 00400. Bit 0: 0 = odd, 1 = even parity. Bits 1,
  2, 3 enable `/HIGH` and `/LOW`, `ZPS-INTR`, `/ZPS-NMI`; 0 clears the error flip-flop and holds it. Cleared by `/INIT`.
  The ROM writes 0F to provoke errors, 00, and 0E for normal operation. Source: ZPS K 2071 manual, 2.2.4 and 3.8.
  Write it twice when the parity changes. `/HIGH` and `/LOW` appear only while `ZPS-INTR` is enabled, too. The A7100
  normally has no ZPS (operating manual p. 67–71).
- **OPS** (memory, 256K): parity error register (PER) at I/O 00, 02, 40 or 42. Write: bit 0 = 1 normal, 0 inverted parity;
  every write clears it. Read: 0F = no error; bit 0 or 1 low = error in the low or high byte; bit 2 low = ADR11 was 1;
  bit 3 is always 1. An error pulls `/INT0` (NMI) until the PER is read or written. Source: OPS K 3571 manual,
  2.2.4 and 3.7. Address ranges: with ZPS from 20000, 60000, A0000, without from 00000, 40000, 80000.
- **KES** (disk controller): protocol of the Intel iSBC 215. I/O 0100: 02 = reset, 00 = end reset / clear interrupt,
  01 = start. Wake-up block at 01000, CCB at 006F0, CIB 10H and IOPB 20H bytes after it. Interrupt `/INT5`.
  Port 0100 is write only; a read access gets no answer. Channel 2 (0101) is not supported by the firmware. Device codes:
  0 Winchester, 1 floppy 8", 3 floppy 5.25". Source: KES K 5170 manual, 3.1.3 and 3.2 (error status 3.2.3, diagnostic
  3.2.14).
- **ABS and KGS**: I/O 0200 status (bit 0 OBF, 1 IBF, 2 INT, 7 ERR; writing clears INT and ERR), 0202 data, interrupt
  `/INT7`. INT is set when the card has processed a character. The start sequence with the CPU (AA, 55, error byte) is in
  the KGS K 7070 manual, 3.2.2; `abs_test` in the ROM follows it.
- **Interrupts of the A7100**: IR0 8087, IR1 BREAK, IR2 timer 0, IR3 ASP, IR4 printer, IR5 KES, IR6 keyboard, IR7 ABS/KGS;
  NMI = parity error of ZPS or OPS. Source: operating manual p. 29–33.
- **Keyboard**: the ROM knows two kinds. (a) answers `ESC c` with 11 and `ESC [5n` with `ESC [0n`; (b) sends FF 11 by itself
  after power-on and answers `R` with FF `ESC [0n`.

## 5. Errors found in documents

| Document | Error |
|---|---|
| A7100 operating manual p. 100 | Dots of USART/TIMER are described in the wrong order. ROM V1.1 prints the USART first, then timer 2 (`usart_result` in `act_main.s`). |
| A7100 operating manual p. 109, tab. 2.7.-1 | KES wake-up blocks "64 Kbyte": the range 1000–103F is 64 bytes. Boot buffer "6 Kbyte": the range XC800–XFFFF is 14 Kbyte. |
| K2771.10 drawing | R1–R4 next to the crystals V5 and V6 are missing, but fitted on the boards. |
| K2771.10 drawing | Handwritten net numbers were added later and are partly wrong. The drawing has priority. |
| ROM V1.1 | `svc_uservec` returns with a wrong stack for AL > 2. More observations in the [ROM README](../roms/ROM_A7100/src/README.md). |
| Early analysis of this project (superseded) | X715/X717 swapped, two 8259 on sheet 3 (there is one), T123 taken as a 74123 (it is a 7423). Corrected in the netlists. |
| `sim/jumpers_K2771.10.txt` | The comment of X726–X727 says "/RDY1 enable". The net is `CSYNC` (pin 1) of the 8284 DLBG = GND, as in manual tab. 7-21. The connection itself is right. |

**Second source.** [Stefan311/MMS16-KiCad-Umsetzung](https://github.com/Stefan311/MMS16-KiCad-Umsetzung) was compared at commit `a8dd3cf`
(1,555 pins). It has no licence file, so do not copy its files. Four errors on our side were corrected. The differences on
the other side are listed in the [KiCad README](../schematics/K2771.10/kicad/README.md). A later check of its files added:

- AHDS (8086): the library symbol has UCC on pin 11 instead of 40 and GND on 29 instead of 1 and 20, so the CPU has no supply
  in the layout.
- FLBO (74LS175): the sheet still uses an old symbol; the one in the library is already right.
- The wire-wrap pins X719, X724 and X725 are missing. X719 is needed in the A7100 (EPROM pin 26 = +5 V).
- Pin `X912a1` is really X902. C201 belongs to +12 V, not +5 V.

A [German error list](https://claude.ai/artifact/FfJC6qAxEbLabDhjY7fCV4) for the author was written on 2026-12-22. Jens sends it himself.

## 6. Workflows

- **Schematic:** edit only `schematics/K2771.10/kicad/netlist/sheet*.net.txt`, never the `.kicad_sch` files. Then run
  `tools/gen_kicad.py`, export the PDF again, compare KiCad's exported netlist with the source, and run
  `make -j4 test` in `sim/`.
- KiCad references must end in a number, therefore ICs are `D1`… and the position code is a field. `kicad-cli` 7 has no ERC;
  the consistency checks in the KiCad README replace it.
- **Reading sheet 1:** use the K2771.30 scan (`schematics/K2771.30/scan/stitched/ZVE30_1.TIF`). It is almost identical and
  legible everywhere. Sheets 2 and 3 exist only as noisy K2771.10 scans.
- **Check pins that look certain, too.** The first pass had errors in pins that were never marked as uncertain.
- **Manual:** `ZVEK2771.pdf` has no text layer. OCR with tesseract (German, `--psm 6`); rotated tables fail, so look at
  the page images (`pdftoppm -r 200`).
- **Simulation:** Icarus Verilog 12 or newer. `make -j4 test` takes about 10 s, `make coverage` 5 to 10 min, the ROM run
  `cosim.py --progress` 7 to 8 min. `cosim.py` needs the Python package unicorn; use a virtual environment.
- **ROM sources:** `make` with bin86. as86 cannot produce the ASM86 form of register-to-register instructions, so
  `asm86_regreg.py` patches them. Write `mul al,al`, not `mul al`. as86 without a file name waits for input forever.
- **Branches:** the project's sessions can push but not delete branches on GitHub.

## 7. Work in progress (not merged, state 2026-12-22)

Simulation of the A7100 as in fig. 2.6.-1 of the operating manual, on branch `claude/project-thread-t6aroe`:

- With ZPS and 2 × OPS (640K) the ACT shows GO from USART/TIMER to GENERAL, with the same lines as in the manual.
- The fatal error signals of section 2.6.5 match: no RAM or cell 401 bad = a beep every 64 ms, no HALT; error in 0–0FFF =
  HALT/RUN with 18 Hz and beeps; wrong crystal = 3.0 Hz without tone; ABS dead = series of 32 beeps, then about 1 Hz.
- The KES with four drives, as a second bus master, is still being worked on.

## 8. Dead ends and traps

- **Better scans do not exist.** The scans come from decayed microfiches (Jens). Web search on 2026-12-21: tiffe.de has the
  same files only.
- The K2771.50 solder side photo helps only near the connectors, because of the inner layers.
- Automatic tracing of lines in the scans works only in sparse areas; lines are thin and interrupted.
- `T123` is not a 74123 and `P450` not a TTL gate; see the type codes in the KiCad README.
- **Unicorn 2.1.4** executes `RETF` wrongly when memory reads are hooked (the new IP is lost). This looked like a crash in
  the KES reset, but neither board nor KES was at fault. Workaround: `cosim.py` executes `RETF` itself (not merged yet).
- `backplane.v`: decode signals must settle (`#1`) before the slave looks at `hit`, otherwise I/O 0000 times out.
- After the HALT status the 8288 needs idle clocks before INTA, otherwise the vector reads as 00.
- `cosim.py`: do not cut delay loops while the serial line works or timer 0 runs beside them.

## 9. Open questions

1. Which of the two keyboard kinds in the ROM is the K7637.9 and which the K7672?
2. No continuity check has been made on a real board. Known limits: [sim/README.md](../sim/README.md).
3. The analogue parts (IFSS current loop, crystals, RC networks) are only idealized in the simulation; values of discrete
   parts are not in the drawing.
4. The schematic is a netlist-style schematic with labels. A redrawing in the original layout has not been started.
