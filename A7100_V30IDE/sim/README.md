# Simulations of the modified ZVE

```
python3 run_inta.py        # interrupt acknowledge, about 2 min, needs Icarus Verilog
python3 run_mem.py         # memory accesses over the system bus, about 25 s
python3 run_local.py       # EPROM and ports of the board, about 25 s

cc -O2 -o build/emu emu.c  # the complete computer without its gates: runs ROM, floppies and operating systems, see fast simulation
python3 test_cpu.py        # compares the CPU of emu.c with Unicorn, about 25 s, needs pip install unicorn
```

## Interrupt acknowledge (`run_inta.py`)

Answers one question: which interrupt vector does the CPU read if the ZVE runs with a faster clock? Reason and conclusions are in
[zve-changes.md](../../docs/verification.md#divide-error-solved).

`run_inta.py` copies the netlist of the original card and the models of [`original/sim`](../../original/sim/README.md) to `build/` and changes in the copy: the CPU clock (50 % duty cycle, any
frequency), the timing of the CPU outputs, the two inverters of the INTA glitch fix (can be switched on and off), pull-up resistors at AD8 and AD9, and the delays of the 74125 GVEK and of the
signals `MCE` and `ALE` of the 8288. `inta.v` sets up the PIC like the ROM and runs one interrupt acknowledge.

| Case | Result (2026-12-22) |
|---|---|
| A: PIC alone, typical delays, without the fix | vector 00 at 15.6, 16.0 and 16.6 MHz; correct at 3.7–15.4 and 17 MHz |
| A: with the fix | correct at all tested clocks, 3.7–17 MHz |
| B: slave PIC with the address 3, typical delays | correct at 4.9, 10, 15 and 16 MHz |
| B: 74125 enable time 22 ns or more, `MCE` 20 ns, `ALE` off 10 ns, 15 MHz | slave address 0 instead of 3, time-out after 10 ms, vector 00 |
| B: the same with one pull-up at AD8 or AD9 | slave address 1 or 2, vector 00 |
| B: the same with pull-ups at AD8 and AD9 | correct |
| B: the same without pull-ups at 4.9 MHz | correct |

Case C (2026-12-23) adds the decoder of the piggyback board, its READY and `/LB-ADR` and the IDE data buffers, and puts `E` on the floating lines AD12–AD15. The results are the same at 3.69 and 15 MHz:

| IDE decoder | `E` in INTA cycle | IDE data lines | Vector (correct: 23) |
|---|---|---|---|
| earlier version (`/ADV-IO-ADR`) | none | | 23 |
| | first | 0000 or FFFF | 00 |
| | second | 0000 / FFFF | 00 / FF |
| | both | 0000 | 00 |
| earlier version, AD14 at GND over 1.5 kΩ | both | | 23 |
| present version (strobes) | both | | 23 |

Both decoders answer a real read of the IDE port E010 in the same run. The wiring of the earlier board is not known, only its decoder; the rest is taken from the present one.

Limits: digital models with fixed delays. The timing of the V30 is estimated. That it leaves AD0–AD15 open during the acknowledge and inserts three idle clocks between the two cycles is from the
NEC V20/V30 user's manual (October 1986). The clock limits show the mechanism, they are not the limits of a real card. Cases A and B run without the piggyback board.

## Memory accesses (`run_mem.py`)

How many clocks does a memory access over the system bus take? Results and explanation: [memory-timing.md](../docs/memory-timing.md).

Uses the same changed copy of the models. Three delays are set to the values that Jens measured (2026-12-23): enable delay of the 8288 (152 ns), response of the memory cards (OPS 466 and 490 ns, SRAM 10 ns), and the path from CLK over the
wait generator to `/AENC` (30 ns, measured 28 ns). `mem.v` runs four accesses one after the other and prints the times of the last one.

| CPU clock | Card | Wait generator starts with T2 | One clock later |
|---|---|---|---|
| 3.75 MHz | OPS 466 / 490 ns | 6 / 7 clocks | – |
| 4.9152 MHz | OPS 466 and 490 ns | 7 clocks | – |
| 15 MHz | OPS 466 and 490 ns | 14 clocks | 15 clocks |
| 15 MHz | SRAM, read and write | 7 clocks | 8 clocks |
| 15 MHz | SRAM, 8288 without enable delay | 5 clocks | 6 clocks |

"One clock later" is forced with a late end of `ALE`. The model does not check the recovery time of the 74LS175, so it cannot say how often this happens.

Reads from the SRAM card at other clocks (2026-12-23), for the question whether [15 MHz is the right clock](../rom/new-rom-plan.md#15-mhz-only):

| CPU clock | 3.69 MHz | 8 MHz | 10 MHz | 12 MHz | 13.3 MHz | 15 MHz | 16 MHz |
|---|---|---|---|---|---|---|---|
| Wait generator starts with T2 | 5 clocks, 1356 ns | 6, 750 ns | 6, 600 ns | 6, 500 ns | 7, 526 ns | 7, 466 ns | 7, 438 ns |
| One clock later | the same | the same | the same | the same | the same | 8, 533 ns | 8, 501 ns |

## EPROM and ports of the board (`run_local.py`)

How many wait states do accesses need that stay on the ZVE, how long are the strobes, and how slow may the EPROMs be? Uses the same changed copy of the models as `run_mem.py`. `local.v` reads 400 words from all four EPROMs, one port of the PPI, and writes one
port of the PIT. The script looks for the longest access time (in steps of 5 ns) with which all words are right.

| CPU clock | Clocks (EPROM, input, output) | `/RD` for a port | `/WR` for a port | Slowest EPROM |
|---|---|---|---|---|
| 3.6864 MHz | 5 | 814 ns | 542 ns | 510 ns |
| 4.9152 MHz | 5 | 610 ns | 407 ns | 375 ns |
| 10 MHz | 5 | 300 ns | 200 ns | 165 ns |
| 12 MHz | 5 | 250 ns | 167 ns | 135 ns |
| 15 MHz | 5 | 200 ns | 133 ns | **100 ns** |

- One wait state at every clock, because the ready signal comes from the wait generator and not from the chips.
- The time of the EPROM counts from `/CE`, which comes late from the address decoder; `/OE` is joined with it. If only the time from the address counted, 160 ns would be enough at 15 MHz.
- The manual of the card allows EPROMs up to 390 ns at 4.9152 MHz. The model is 15 ns stricter.
- Typical delays, 50 % duty cycle of the clock, estimated timing of the V30. Not measured on the card.
- **The machine agrees** (2026-12-23, [measuring floppy](../../floppy-images/src/measure/README.md#results-on-the-machine)): the wait loop of the ROM takes the same number of clocks at 3.69 and at 15 MHz, so the number of wait states does not change.
  2000 accesses to each port chip and 25 comparisons of the EPROMs (150 ns) at 15 MHz gave no error.

## Fast simulation (`emu.c`)

Runs a ROM image and programs from floppies in a fraction of the real time: the self test (ACT) and the start of SCP 1700 take less than a second. Made on 2026-12-23 for the [new ROM](../rom/new-rom-plan.md) and the
[measuring floppy](../../floppy-images/src/measure/README.md). The gates of the board are not simulated (that is [`original/sim`](../../original/sim/README.md) and the scripts above), only what a program sees: registers, times, interrupts.
Since 2027-01-01 its cards are also the test machine of the [emulator for the Raspberry Pi](../../A7100_RASPI/emulator/README.md), which has its own CPU.

```
mkdir -p build && cc -O2 -o build/emu emu.c
./build/emu --rom ../rom/v30ide/build/v30ide.rom                                      # self test, ends in the monitor
./build/emu --rom ../rom/v30ide/build/v30ide.rom --fd3 ../../floppy-images/cftest.img # floppy in F3
./build/emu --rom ROM --fd3 SCP.IMG --keys '~~~~_~~DIR_'                               # types keys: _ = RETURN, ~ = wait 2 s
./build/emu --rom ROM --slow 15 ...                                                    # 15 MHz from the first instruction on
./build/emu --rom ../rom/v30ide/build/v30ide.rom --hd0 DISK --on 'MONITOR  A' 'B_'     # types B as soon as this text is on the screen
```

It prints every line of the screen with the time in the simulated machine, and the last screen at the end. `./build/emu` without options lists all of them: clocks, images, keys, delays of KES, IDE devices and terminal card, logs of the KES
commands, ports and tones.

**Other set-ups:** `--ops N` with `--per` (OPS cards instead of the SRAM card), `--zps` (ZPS from 00000 to 1FFFF, only with `--ops`), `--asp`, `--plugs` (test plugs at the printer connector and the ASP), `--keyboard`, `--k7672-wiring`, `--8086` (stops with an error if the program uses an instruction of the V30), `--original 0` or `1` (ZVE without the V30IDE board: 4.92 MHz, no clock switch, no IDE interface, the open input PA4 reads 0 or 1; reports an error if port A becomes an output), `--no-ide`, `--no-kes`, `--no-kgs`, `--abs` (ABS instead of the KGS), `--fd-change N,SECOND` (floppy in drive N is changed at this time).

**Real firmware of the KGS:** `--kgs-rom ../../original/roms/ROM_KGS_K7070/KGS-K7070-152.rom` runs the EPROM contents of the card on a simulated UA 880 with its CTC, SIO, both planes of the ABG and the NMI after each picture, instead of the built-in model. Use it for everything that depends on the behaviour of the card. This includes the start time: the self test of the ROM ends at 17.0 s with it and at 13.6 s with the built-in model. The machine needs 23.6 s without a floppy (2026-12-30), 22.6 s after a soft reset, because a drive that is not ready costs 1.1 s there and only 0.03 s in the model (0.1 s with the real KGS), and the test of the KES takes 1.3 s instead of 0.2 s. `--kgs-picture FILE` writes the picture at the end (PBM, 640 × 400, first plane, so without bright, inverse and blinking).

**RAM on the planned Raspberry Pi card:** `--kes-bus NS` lets the memory answer the KES after NS nanoseconds. The KES then keeps the system bus for whole blocks of up to 4096 bytes (wire X1009–X1010 on the KES, the worst case; with X1010–X1011 the real KES releases the bus on request, this is not simulated), its data appear in the memory byte by byte, the CPU goes on and only waits for ports on the system bus, at most 10 ms (time-out of the ZVE). `--bus-retry` repeats a cycle that ended this way. The last line of the output counts blocks, waits and time-outs. With a CPU above about 15 MHz add `--kes-pulse 5`, because the new card keeps the length of the reset pulse of the KES. Results: [plan of the card](../../A7100_RASPI/plan.md#result-of-a3-times-and-rules).

**Faults** for tests of the ACT: RAM cell or address line (`--ram-fault`, `--ram-line`), wrong data at the fast clock (`--rom-slow`, `--ram-slow`, `--fast-only`), OPS without parity errors (`--bad-parity`), wrong parity bit of one byte (`--parity-fault`), dead timer or interrupt line
(`--pit-dead`, `--irq-dead`), accesses to the PIT that fail at the fast clock, one by one or at random (`--pit-lost`, `--pit-noise`), a timer that loses clocks (`--pit-slip`) or has a wrong bit when it is read (`--pit-bit`), values that are latched at the moment of a count (`--pit-race`, no fault, [seen](../../floppy-images/src/hardware-test/README.md#results-on-the-machine-version-12) with the KR580VI53), unreadable cylinders and sectors (`--fd-bad`, `--ide-bad`), AFS without characters in its loop (`--bad-afs`), terminal card that reports errors (`--bad-terminal`), CF card as device 1 that is faulty or inserted and removed at given times (`--cf`, `--cf-in`, `--cf-out`), KES that reports an error in its diagnosis (`--bad-kes`), parts of the ASP (`--bad-asp`), soft reset by PA5 (`--restart`; used by the
[CF test floppy](../../floppy-images/src/cf-test/README.md)). The [tests of the new ROM](../rom/v30ide/README.md#tests) and of the [hardware test floppy](../../floppy-images/src/hardware-test/README.md#tests-in-the-simulation) use them.

| Part | Model |
|---|---|
| CPU | V30 or 8086, instruction by instruction. V30: clock counts of the data sheet, prefetch queue, wait states. 8086: rough clock counts |
| wait states | EPROM and ports of the ZVE 1, ports of the IDE interface 0; SRAM card 1 at the slow clock, 2 at 5–12 MHz, 3 at 15 MHz, in 10 % of the accesses 4 (IDE and SRAM as captured on the machine on 2026-12-30) ([above](#memory-accesses-run_mempy)). `--ram-mix P` changes the part with 4, which moves the moments of all accesses a little |
| clock switch | bit 4 of port A of the PPI, as on the piggyback board; not there with `--original`. The time goes on correctly when the clock changes |
| PIT | 1.2288 MHz and 153.6 kHz, 20 ppm more than the nominal value, because the CPU has another crystal. **Holds only one latched value at a time, as the M5L8253P-5 on the card** ([measured](../../floppy-images/src/timer-test/README.md#cause)): a counter that is read without a latched value can be wrong at a carry and while it counts. `--pit-latches 3`: holds all three, like an 82C54 |
| word accesses to 8-bit ports | one bus cycle at an even address; the high byte is read as 00 from the system bus, FF from the ZVE |
| PIC, PPI, USART | what ACT, monitor and operating systems use, NMI, tone; keyboards K7637.9x and K7672, or none; BREAK |
| terminal card KGS or ABS | text with the control sequences for cursor, erasing, rolling, tabs and modes, VT52 mode, second character set (shown as `#`), answers to the status, position and identification requests, errors of wrong sequences in the status register, diagnosis data and test picture of the KGS, reset. **An answer only begins when the CPU has cleared INT of the request**, and the last character of `ESC c` and `ESC ^` is taken at once, both as in the firmware. Attributes are accepted but not shown. No graphics |
| KES | wake-up block, CCB, CIB, IOPB, reset, interrupt; functions 00–08, 0C (complete UA 880 with CTC, and AFS in a loop), 0D, 0E, 0F; versions 1.0; function 03 always reads side 0; four 5.25 inch drives with images in the formats of SCP/MUTOS (653312 bytes) and CP/K (816128 bytes). **Reads and seeks are much faster than on a real drive or Gotek** |
| IDE | two devices with IDENTIFY, READ SECTORS, WRITE SECTORS and FLUSH CACHE, times after a reset, images as in the real machine. Written sectors change only the memory; `--save-hd0 FILE` and `--save-hd1 FILE` write the whole device to a file at the end, so the image itself is never changed. A device without an image is empty and can be written, too |
| RAM | 992 KByte as with the SRAM card, or 1 to 3 cards OPS with parity and PER, also with a ZPS and its control byte |
| ASP | CTC with interrupts, SIO asynchronous and synchronous with CRC, interrupts, control lines, external enable, PIO with the IFSP signals of the test plug, vectors for the PIC. Only what the hardware tests use |

**Comparison with the machine of Jens (2026-12-23):**

| | Machine | Simulation |
|---|---|---|
| 2000H turns of `LOOP` in the SRAM card, 3.69 / 15 MHz | 35.56 / 11.45 ms | 35.56 / 11.47 ms |
| wait loop of the ROM in the EPROM, 3.69 / 15 MHz | 33.36 / 8.22 ms | 33.41 / 8.22 ms |
| 200 turns of the wait loop in `kes_reset` at 15 MHz | 1.08 ms | 1.00 ms |
| SCP 1700, BASIC, `FOR I=1 TO 20000:NEXT`, 3.69 / 15 MHz | 20 / 6 s (stopped by hand) | 19.9 / 7.0 s |
| highest slow clock with which the ACT passes | 3.75 MHz | 3.76 MHz |

The first two lines were used to adjust the model, the others are a check. The rule that had to be found: when a V30 jumps, it first finishes the prefetch that has begun, and the fetch at the new address starts six clocks later. So `LOOP` needs
16 clocks per turn at an even address with one wait state, 20 at an odd one, and 21 in the SRAM card at 15 MHz.

**What runs** (ROM V1.1 with patches for the 1 MiB card, slow clock; with `--slow 15` and a [changed ROM](../rom/new-rom-plan.md#15-mhz-only), also completely at 15 MHz): ACT, monitor, SCP 1700 V2.2 (`DIR`, `PIP` with writing, BASIC), CP/K 86 V2.2,
the IDE boot loader and MUTOS 1700 from an image of the DOM of the machine at 15 MHz, with shell, programs and writing to the file system (2026-12-30). The [new ROM](../rom/v30ide/README.md) starts all of them, too. The disk images are third-party software and not in the repository.

`test_ide.py` checks writing to the IDE devices with the small program [`test_ide.asm`](test_ide.asm): several sectors in one command, reading back, a bad sector, the end of the device, contents of the saved image.

`test_cpu.py` runs random instructions in `emu.c` and in Unicorn and compares registers, flags and memory: 0 differences in 2 × 30,000 instructions. Known differences between the 8086 and later CPUs are left out, clock counts cannot be compared.

The models of ZPS, ASP and the test plugs were checked with the Robotron tests 07, 13, 1A, 1B and 1C of the LACS floppy for the A7150, the model of the KES with its tests 1E and 14 (with the KES port of the A7100). They pass (2026-12-25), 14 up to a part that belongs to the A7150.

Not modelled: printer (it only takes the characters), 8087, second interrupt controller, the time that the KES takes from the system bus.
