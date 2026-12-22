# Logic simulation of the ZVE K2771.10

A digital simulation of the complete board, generated from the same netlists as the KiCad schematic
(`schematics/K2771.10/kicad/netlist/sheet*.net.txt`). It answers one question: **does the board, wired exactly as
transcribed from the scans, do what the operating manual describes?**

```
cd sim
make test        # 4 test groups in parallel (make -j4), about 10 s
make coverage    # opens every connection once and runs the tests, about 5 min on 4 cores
python3 cosim.py --progress      # runs the self test of the original A7100 ROM on the board, about 7 min (needs: pip install unicorn)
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
| `backplane.v` | MMS16 bus with memory, I/O, slave PIC and second bus master; dual-port memory on X2 |
| `tests.v` | self-checking tests, grouped by manual chapter |
| `coverage.py`, `coverage.txt` | which connections are confirmed by the tests |
| `cosim.py`, `cosim.v` | original ROM on the simulated board: Unicorn executes the instructions, every bus cycle runs on the board |

## What is tested

Clock frequencies, reset, wait states, all 32 KB of the EPROMs, the PROM decoder for all memory blocks and EPROM
types, system bus memory and I/O (word, even byte, odd byte with swap, odd word), bus arbitration, `LOCK`,
`/OVERRIDE`, the I/O decoder for 00C0–00DF, PPI and Centronics handshake, PIT, USART at 9600 Bd over the current loop,
break detection, the DTR/RTS test loop, PIC interrupts, bus-vectored interrupts with a slave PIC at every level, NMI
and its mask, the bus time-out, the dual-port memory seen by the CPU and by another bus master, the control inputs of
tab. 7-3, HALT and reset during operation. In addition the tests watch all buses for two drivers fighting each other,
the 50 ns set-up times on the system bus, and a list of forbidden signal combinations.

## Results (2026-12-21)

**Functional tests:** 255 checks, 0 failures; no bus fights, no set-up time violations. Some measured values:

| Quantity | Simulation | Manual |
|---|---|---|
| CPU clock, PCLK, `/BCLK` | 4.915, 2.458, 9.83 MHz | same |
| EPROM access | 1 wait state, data 301 ns before the CPU samples it with 390 ns EPROMs | 1 wait state |
| System bus access, 300 ns memory | 2 wait states | depends on the memory |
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
| EPROM pin 26 (4 sockets) | no function in a 2764; +5 V according to the manual |
| DPBW.12 | `/SB-MODE-C`: always High for the local I/O addresses, which never use the system bus |
| EDDS.15 | PC1 only leads to the unused wire-wrap pin X909 |
| GLBO.06/.07 | RC network of the time-out |

## The original ROM on the simulated board

`cosim.py` starts the ROM of the A7100 (monitor V1.1) at FFFF0 with reset and lets it run its power-on self test, the
"A 7100 Confidence Test". The board shows this on the terminal port:

```
A C T  -  A 7100 CONFIDENCE TEST,  V1.1
 TEST:                                                        STATUS:

USART/TIMER     . .                                             GO
KEYBOARD        . . . . .                                       GO
ABS or KGS/ABG  . . . . . . . .                                 GO
PIC             . .*.5.                                         GO
ROMCHECKSUM     .                                               GO
RAM-TEST                    TOTAL MEMORY = 256K
  OPS <= 256K   . .                                             GO
PARITY-TEST     . . . . .                                       GO
  OPS PER 00    . .                                             GO
GENERAL         . . . . . . . . .                               GO
```

The ROM checks the PIT against the CPU clock, sends and receives over the USART, uses PIC interrupts, the NMI, the PPI,
the system bus and the length of the bus time-out (6.7 to 15 ms). None of the words it fetched through the board was wrong.
The run stops before the test of the storage devices, because no disk controller is modelled.

What has to be known to judge this result:

- Keyboard (on the current loop), terminal card (ports 0200/0202, `/INT7`) and the parity register of the memory module
  (port 0000, `/INT0`) are models that answer **as the ROM expects**. They are not based on documents of these devices.
  The operator who presses a key in the PIC test is part of the model, too.
- The instruction simulator has no clock count. Time passes in bus cycles, in the delay loops and with a fixed 40 clocks
  per `IN` instruction. Delay loops are cut after 200,000 clocks, except the ones the ROM measures with the PIT.
- A word is fetched or read through the board once and then taken from a copy until it changes; of the memory
  above 16 KB every 32nd word uses the board. Port accesses always do.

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

- **`/BHE` is not latched.** Pin 34 of the 8086 goes straight to the driver COBO; the latch AEBW stores it too, but its
  output (pin 12) is open on every drawing and on the board. In T2–T4 pin 34 carries the status bit S7, whose value
  the data sheet does not define. The board therefore only works because the CPU keeps the `/BHE` level there. The CPU
  model assumes this; `S7_IS_BHE = 0` in `cpu_bfm.v` shows the failure (word writes lose the high byte).
- T4 and `/CLK-T4` stay active while the bus is idle, and stop in HALT. This looks like the free-slot signal for the
  arbiter on the dual-port memory module: if it switches the local bus over at the trailing edge of
  `/CLK-T4`, CPU and system bus accesses never disturb each other, even in the middle of a waiting CPU cycle.
- `/SB-RAM-MODE` resets the wait generator, so an interrupted CPU cycle starts its wait state count again.
