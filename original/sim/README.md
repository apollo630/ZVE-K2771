# Logic simulation of the ZVE K2771.10

A digital simulation of the complete board, generated from the same netlists as the KiCad schematic
(`schematics/K2771.10/kicad/netlist/sheet*.net.txt`). It answers one question: **does the board, wired exactly as
transcribed from the scans, do what the operating manual describes?**

```
cd sim
make test        # 4 test groups in parallel (make -j4), about 10 s
make coverage    # opens every connection once and runs the tests, about 5 min on 4 cores
python3 cosim.py --progress      # self test of the original ROM in a complete A7100, 5 to 10 min (needs: pip install unicorn)
```

Needs Icarus Verilog 12 or newer and Python 3.

## Files

| File | Content |
|---|---|
| `gen_verilog.py` | netlist → `build/board.v`; one module instance per IC, named by position code, no wiring added by hand |
| `jumpers_K2771.10.txt` | wire-wrap jumpers of the A7100 (manual tab. 7-21) |
| `models_ttl.v`, `models_lsi.v` | behavioural models of the TTL and Intel-type parts from the data sheets, typical delays |
| `prom_cwcl.hex` | contents of the 74S571 address decoder, from the manual, appendix 4 |
| `cpu_bfm.v` | 8086 bus timing model (maximum mode); the tests call it instead of running code |
| `backplane.v` | MMS16 bus with memory, I/O, slave PIC and second bus master; dual-port memory ZPS on X2; memory cards OPS with parity |
| `tests.v` | self-checking tests, grouped by manual chapter |
| `led_status.v` | shares of the raw CPU status and of the status latched for the RUN and HALT LED (call: first lines of the file) |
| `coverage.py`, `coverage.txt` | which connections are confirmed by the tests |
| `cosim.py`, `cosim.v` | original ROM (or other images with `--rom`) on the simulated board: Unicorn executes the instructions, every bus cycle runs on the board |
| `peripherals.py` | the other devices of the A7100 for `cosim.py`: terminal card ABS or KGS, disk controller KES, keyboard |

## What is tested

Clock frequencies, reset, wait states, all 32 KB of the EPROMs, the PROM decoder for all memory blocks and EPROM
types, system bus memory and I/O (word, even byte, odd byte with swap, odd word), bus arbitration, `LOCK`,
`/OVERRIDE`, the I/O decoder for 00C0–00DF, PPI and Centronics handshake, PIT, USART at 9600 Bd over the current loop,
break detection, the DTR/RTS test loop, PIC interrupts, bus-vectored interrupts with a slave PIC at every level, NMI
and its mask, the bus time-out, the dual-port memory seen by the CPU and by another bus master, ZPS and OPS with the timing
and parity logic of their manuals, word input from 8 bit ports, CPU and disk controller working on both memories at the same time, the control inputs of tab. 7-3, HALT and reset during operation. In addition the tests watch all buses for two drivers fighting each other,
the 50 ns set-up times on the system bus, and a list of forbidden signal combinations.

## Results (2026-12-22, repeated on 2026-12-24 and 2026-12-30)

**Functional tests:** 279 checks, 0 failures; no bus fights except the one a test provokes (write to the EPROM area), no set-up time violations. Some measured values:

| Quantity | Simulation | Manual |
|---|---|---|
| CPU clock, PCLK, `/BCLK` | 4.915, 2.458, 9.83 MHz | same |
| EPROM access | 1 wait state, data 301 ns before the CPU samples it with 390 ns EPROMs | 1 wait state |
| ZPS access of the CPU (data after 485 ns) | 1 wait state, cycle 1017 ns | 1 wait state, 1020 ns (ZPS manual) |
| System bus access, 300 ns memory; OPS (562 ns) | 2 wait states; 4 wait states (3 with the measured 466–490 ns, see [memory-timing.md](../../A7100_V30IDE/docs/memory-timing.md)) | depends on the memory |
| USART | 9600 Bd, 104.2 µs per bit | 9600 Bd |
| Bus time-out | 10 ms (RC value set in the model) | 10 ms |

**Coverage:** 831 of 876 IC connections are confirmed, which means that at least one test fails if the connection is opened.
26 more are inputs tied to High, where an open pin behaves the same. The remaining ones are listed in `coverage.txt`:

| Connection | Why no test notices it |
|---|---|
| crystals of DLBG and DLAW | ideal clock source in the model |
| DLBG.01 `CSYN` = GND | an open input reads as Low in the model; it would read as High in reality |
| AHDS.23 `/TEST`, .24/.25 `QS1`/`QS0`, .31 `RQ/GT0` | only used by `WAIT`, the 8087 or a debugger |
| AEBW.08 | stores `/BHE` in the latch, but the output is open (see below) |
| ENBW.04 | `/LBC-MCE` only makes `/INTA-CYCLE` start one state earlier than `/LBC-INTA` |
| EPROM pin 26 (4 sockets) | no function in a 2764; X716 is open in the factory setting |
| DPBW.12 | `/SB-MODE-C`: always High for the local I/O addresses, which never use the system bus |
| EDDS.15 | PC1 only leads to the unused wire-wrap pin X909 |
| GLBO.06/.07 | RC network of the time-out |

## The original ROM in a complete A7100

`cosim.py` starts the ROM of the A7100 (monitor V1.1) at FFFF0 with reset and lets it run its power-on self test ACT
("A 7100 Confidence Test") up to the prompt of the monitor. The board sits in an A7100 as in figure 2.6-1 of the operating
manual (volume 1): 640 KB of memory, disk controller with four drives, and an operator who presses `C`.

| Device | Model | Based on |
|---|---|---|
| ZPS K2071, 128 KB on X2 | `backplane.v` | manual: access times, early acknowledge, bus arbiter, control byte at 00400, parity check of both bytes, `/HIGH`, `/LOW`, `ZPS-INTR`, `/ZPS-NMI` |
| 2 × OPS K3571, 256 KB each | `backplane.v` | manual: access times, parity error register (PER) at port 00 and 02, `/INT0` |
| KES K5170 with 4 drives | `peripherals.py` | manual: write-only port 0100, command blocks, order of the end messages, status semaphore, byte-wise bus master transfers, `/INT5`; the drives are only present or missing |
| ABS K7071 or KGS K7070 | `peripherals.py` | manuals: status bits, start-up dialogue with AA and 55, error byte, `/INT7`; characters are collected, not displayed |
| Keyboard K7637.9x or K7672, 9600 Bd on the current loop | `peripherals.py` | K7672: receives characters, agrees with its command table. K7637.9x: counts the edges on the line, its answers are known only from the ROM, see [a7100-system.md](../docs/a7100-system.md#keyboards). Option `--keyboard` |

The memory contents are random at the start; the parity bits fit them, as after a reset. Useful options (`--help` shows all):
`--cold` (random parity as after power-on), `--ops N`, `--no-zps`, `--terminal kgs`, `--drives zero,none,…`,
`--key A|C|T|break|none`, `--keyboard k7637|k7672`, `--k7672-wiring`, `--fault NAME`, `--trace`.

### Result

```
A C T  -  A 7100 CONFIDENCE TEST,  V1.1
 TEST:                                                        STATUS:

USART/TIMER     . .                                             GO
KEYBOARD        . . . . .                                       GO
ABS or KGS/ABG  . . . . . . . .                                 GO
PIC             . .*.C.                                         GO
ROMCHECKSUM     .                                               GO
RAM-TEST                    TOTAL MEMORY = 640K
  ZPS <= 128K   .                                               GO
  OPS <= 384K   . .                                             GO
  OPS <= 640K   . .                                             GO
PARITY-TEST     . . . . .                                       GO
  ZPS           . .                                             GO
  OPS PER 00    . .                                             GO
  OPS PER 02    . .                                             GO
GENERAL         . . . . . . . . .                               GO
STORAGE-DEVICES
  KES           . . . . . . .                                   GO
   :F0:         .                                               GO
   :F1:         .                                               GO
   :F2:         .                                               GO
   :F3:         .                                               GO

A C T  COMPLETE...GO AND EXIT TO MONITOR
MONITOR  A 7100, V1.1
.
```

All lines agree with figure 2.6-1. The run takes 4.9 million instructions, 146,000 bus cycles of the CPU, 11,410 of the disk controller,
6 interrupts and 3 NMI. Wait states: 1 for EPROM, ZPS and the ports of the board, 2 for ports on the system bus, 4 for the OPS.
The program also compares:

- **Chips after the self test:** the registers of USART, PPI, PIT and PIC contain the values of section 2.7.2.
- **Interrupt pointers:** types 00–04 and 20–27 point to monitor routines. The manual (table 2.7-1) says that all do; the
  other pointers still contain the pattern of the memory test.
- **Duration:** about 20 s on a real machine (estimated, see below); the manual says about 15 s.

### What the lines of the self test say about the board

The meaning of every dot is described in [a7100-act-monitor.md](../docs/a7100-act-monitor.md). In the simulation a line
stands for these parts of the ZVE:

| Line | Parts of the board that take part |
|---|---|
| USART/TIMER | USART with the DTR/RTS test loop, PIT counter 2 as baud rate generator, measured against the CPU clock |
| KEYBOARD | USART in both directions over the current loop drivers |
| ABS or KGS/ABG | system bus I/O at 0200 and 0202, byte transfers. The dots are the bits 7 to 0 of the error byte of the card |
| PIC | interrupts of PIT counter 0 (IR2), `/INT7` from the system bus (IR7) and the USART (IR6), INTA cycles |
| ROMCHECKSUM | all four EPROMs |
| RAM-TEST | ZPS on the local bus X2, OPS on the system bus with arbitration and wait states |
| PARITY-TEST | `/HIGH`, `/LOW` at PPI port A, `/INT0` and `/ZPS-NMI` to the NMI, its mask in PPI port C |
| GENERAL | all PIT counters, the bus time-out for memory and I/O (6.7 to 15 ms accepted), PPI ports A, B, C |
| KES | the board gives the system bus to another master, which reads and writes the ZPS through the board; `/INT5` (IR5) |

Failures look as the manual says, too: a defective memory cell (`--fault ram`) gives `OPS <= 384K  ? .  NOGO`, a missing disk gives `. NOT READY`, no key `?` with GO, key `A` ends the test with
`A C T  ABORTED...AND EXIT TO MONITOR`, and an ABG error (`--terminal kgs --terminal-error 80`) a `?` as the first dot of the ABS line.

### Findings about the ROM

- **Parity after power-on.** With `--cold` the test reports `PARITY-TEST . . . . ?` and NOGO: a parity error of the ZPS. The ROM
  writes one byte at the start of every 16 KB block and reads it back before it fills the block (`ram_probe` in
  `act_init.s`). The ZPS checks both bytes of the word (its manual, section 3.8), and the other one still has the random parity
  of the power-on state, so the error latch is set. The OPS checks bytes separately and stays without error. After a reset the
  parity is right and the line is GO. Whether a real A7100 with ZPS behaves like this is not known.
- **Interrupt wiring for the keyboard K7672** (`--k7672-wiring`, operating manual tab. 1.4.5.-1: receiver OR transmitter interrupt
  at IR6). ROM V1.1 does not see the key of the operator: `PIC . .*.?.`, still GO, and the computer boots. TxRDY keeps IR6 High
  while the transmitter is enabled, so a received character makes no edge, and the ROM sets the PIC to edges (ICW1 17H).
  The KEYBOARD test and the monitor read the USART without interrupts and work. The wiring needs software that switches the
  transmitter off when it has nothing to send. Which ROM the machines with a K7672 had is not known.
- **1 MB of RAM on the system bus** (`--ops 4`, with or without `--no-zps`): the ROM finds 992K, because the EPROM hides the RAM from
  F8000 on. RAM-TEST then ends with `Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) !` and the ACT aborts, although no cell is bad. See
  [a7100-act-monitor.md](../docs/a7100-act-monitor.md#more-ram-than-the-act-allows).

### Fatal errors (manual, section 2.6.5)

| `--fault` | Manual | Simulation |
|---|---|---|
| `no-memory`, `cell-401` | endless fast beeps, RUN on | a beep every 64 ms, no HALT |
| `low-memory` (cell 00800) | RUN and HALT alternate very fast, endless fast beeps | HALT 41 ms, RUN 13 ms (18 Hz), a beep each time |
| `crystal` (12 instead of 14.7 MHz) | RUN and HALT alternate with about 3 Hz, no tone | 3.0 Hz, no tone |
| `abs-ibf`, `abs-data`, `abs-both` | 1, 2 or 3 series of 32 fast beeps, then RUN and HALT with about 1 Hz | 1, 2 or 3 series of 32 beeps, then HALT 0.60 s, RUN 0.46 s |

### How exact this is

- The instruction simulator has no clock count. Time passes in bus cycles, in the delay loops and with a fixed 40 clocks
  per `IN` instruction. Delay loops are cut after 20,000 clocks, except the ones that the ROM measures with the PIT.
  The time on a real machine is estimated with 14 clocks per instruction and the delay loops in full length.
- A word is fetched or read through the board once and then taken from a copy until it changes; of the memory above
  16 KB every 32nd word uses the board. During the parity test all accesses do, port accesses always.
- Refresh cycles of the memory cards, which lengthen some accesses by up to 650 ns, are not simulated.
- Unicorn 2.1 loses the new instruction pointer of `RETF` while memory reads are watched. `cosim.py` therefore
  executes this instruction itself.

## What the simulation does not show

- It confirms function, not copper: a connection that is electrically equivalent (swapped inputs of one NAND
  gate, for example) or an input tied to High looks the same when it is wrong. `coverage.txt` lists every connection
  whose interruption is not noticed.
- Analogue parts are replaced by ideal behaviour: crystals, reset RC network, time-out RC network, and the current
  loop with optocouplers and SN75450 transistors.
- Delays are typical values. This is not a worst-case timing analysis.
- The models were written from data sheets for the operating modes used on this board; other modes print a warning.
- Contents of `prom_cwcl.hex` were read from a scanned table. The 4 settings of the jumpers X720–X723 give
  exactly the address ranges of manual tab. 3-7, which makes a reading error unlikely.

## Findings about the circuit

- **The data drivers wait for the bus because of the 8288.** `/SB-DA-CS` depends only on DEN of the 8288 GJDI, not on `/SB-AEN`. While
  the CPU waits for the bus with a write cycle, only the AEN input of the 8288 (pin 6) keeps DEN low (data sheet: TAEVNV).
  Without it the write data would disturb the reads of the disk controller. A replacement for the 8288 must have this function.
- **Late status.** The 8288 and 8289 accept a status that comes after `CLK` has fallen, if it is valid 35 and 65 ns before `CLK` rises in T1 (data sheets: TSVCH). The models did not do this until 2026-12-30: they started the cycle one
  clock later, which hid the effect of a slow CPU. The model of the 8086 gives the status early, so its results did not change.
- **`/BHE` is not latched.** Pin 34 of the 8086 goes straight to the driver COBO; the latch AEBW stores it too, but its
  output (pin 12) is open on every drawing and on the board. In T2–T4 pin 34 carries the status bit S7, whose value
  the data sheet does not define. The board therefore only works because the CPU keeps the `/BHE` level there. The CPU
  model assumes this; `S7_IS_BHE = 0` in `cpu_bfm.v` shows the failure (word writes lose the high byte).
- T4 and `/CLK-T4` stay active while the bus is idle, and stop in HALT. They tell the ZPS when the local bus is free. The ZPS
  manual (section 3.3) confirms it: `/ALES` blocks other bus masters, the leading edge of `/CLK-T4` ends the block. With
  this arbiter CPU and system bus accesses never disturb each other, even in the middle of a waiting CPU cycle.
- `/SB-RAM-MODE` resets the wait generator, so an interrupted CPU cycle starts its wait state count again.
