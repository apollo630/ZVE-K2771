# Hardware test floppy

A collection of 33 tests for the hardware of an A7100, in the style of the Robotron test floppy "LACS". It starts from a floppy drive without an operating system and runs on a standard A7100 (8086, memory cards OPS, with or without ZPS and ASP) and on the A7100_V30IDE (V30, SRAM card, IDE, clock switch).

**State (2026-12-25): version 1.0. All tests pass in the [simulation](#tests-in-the-simulation). It has not run on a real machine yet**, so an error there can still be an error of the program. Test 16 (8087) has never run against an 8087, because the simulation has none.

**Why:** the LACS floppy for the A7100 (Robotron number 1.56.703000.0) has not been found. The one for the A7150 also runs on an A7100, but reports errors where the hardware differs: [comparison](#lacs). This program is new, it contains no Robotron code.

| File | Content |
|---|---|
| `hwtest.asm` | source for as86 (Ubuntu package `bin86`): start, commands. It includes `lib.asm`, `detect.asm`, `t_*.asm` (the tests), `texts.asm` and `vars.asm` |
| [`build.sh`](build.sh) | makes `hwtest.bin` and the floppy image `hwtest.img`, which is also in [`disk-images/`](../disk-images/README.md) |
| [`test_hwtest.py`](test_hwtest.py) | runs the floppy in the simulation, with different computers and with faults |

## Use

1. Select [`hwtest.img`](../disk-images/hwtest.img) in the Gotek and start the computer with it, or type `B :F3:` in the monitor (with the number of the drive). 640 KByte floppy: track 0 side 0 FM, all others MFM.
2. The program shows what it has found: CPU and its clock, 8087, memory, ZPS, parity ports of the OPS cards, terminal card, KES, ASP, IDE interface. **Compare this with the computer.** A card that is missing in this list does not answer, and its tests are skipped without an error.
3. `T` runs all tests, about 2 minutes. The last lines tell the numbers of the tests with errors. The screen shows only the last 25 lines, so repeat such a test alone (`T 0A`) and take a photo of its messages.

| Command | Effect |
|---|---|
| `T` | all tests except those with `*` in the list |
| `T 02 0A` | only these tests, in this order |
| `R`, `R 02 0A` | the same again and again, for rare errors. **Any key stops after the present test**, also with `T` |
| `L` | list of the tests |
| `C S`, `C F`, `C B` | A7100_V30IDE: tests with the slow clock, the fast clock, both one after the other (default) |
| `H` | wait for a key after a test with errors: on, off. ESC stops the tests there |
| `S` | summary: runs, failed runs and errors of every test since the start, with a stop when the screen is full |
| `I` | what is in the computer |
| `?` | help |
| `E` | back to the monitor |

Each line shows number, name, clock, a remark and the result: `PASSED`, `FAILED (n)` with the number of errors, or `SKIPPED` with the reason. The first four errors of a test are printed below its name, with hexadecimal values.

Nothing is written to floppies or IDE devices, except by test 15 after a question.

## Tests

The numbers up to 1E are the ones of the LACS floppy if the purpose is the same. "Both clocks" on the A7100_V30IDE means that the test runs once with each clock.

| No. | Test | What it does |
|---|---|---|
| 00 | data bus | one 1 and one 0 on every data line, in every 128 KByte |
| 01 | address bus | changes one address line at a time (A1 to A19) and looks if another word is found. After an error the tests 02 to 05 and 33 are skipped, because they would destroy the memory of the monitor |
| 02 | memory from 20000 | march test: six times through the memory, upwards and downwards, with A55A and 5AA5. Finds bad cells and cells that influence each other. One dot for each time |
| 03 | memory below 20000 | the same. The program and the data of the monitor move to the upper memory meanwhile. Needs 256 KByte |
| 04, 05 | memory keeps data | writes a different value to every word, waits 5 s, compares; then with inverted values. Finds missing refresh |
| 06 | parity logic of the OPS | writes wrong parity to both halves of each card and checks the parity error register and the NMI. Remark: card and its port, for example `2:02` |
| 07 | parity logic of the ZPS | the same with the control byte of the ZPS at 00400 |
| 08 | byte and word accesses | single bytes and words at even and odd addresses, block moves with all combinations |
| 09 | CPU instructions | 57 arithmetic and logic operations with results and flags, registers, jumps, strings, addressing modes, 20 times |
| 30 | V30 instructions | PUSHA, ENTER, shifts and IMUL with constants, bit and nibble instructions of the V30 |
| 31 | clock switch | measures both clocks and switches 1000 times. Slow: 3.69 MHz ± 2 %; fast: only shown |
| 0A | timer 8253 | compares the three counters with each other. Remark: clock of the CPU |
| 0B | interrupt controller 8259 | mask register, 20 timer interrupts, 20 masked ones |
| 0C | software interrupts, traps | INT 00 to INT FF, INTO, single step, divide error |
| 0D | ROM checksum | sums of the even and odd addresses against the last word of the ROM; right for all ROMs made with the tools of this repository and for the original V1.1 |
| 0E | bus time-out | a port and, if there is room, a memory address that do not exist: 6.7 to 15 ms. Remark: measured time |
| 0F | parallel interface 8255 | port B with all values, handshake signal, PC7. A printer prints nothing |
| 12 | keyboard interface 8251 | 256 characters through the test loop of the ZVE, interrupt 6. The keyboard restarts, this takes up to 1 s |
| 32 | chip registers | 20,000 accesses each to 8253, 8255, 8259 and 8251, for rare errors at 15 MHz. Do not press a key |
| 33 | block moves | 64 KByte of random numbers go through the whole memory, with even and odd addresses, and are compared at the end. The address of an error is in the last block; the fault can be in any of them, at the same offset. Needs 256 KByte |
| 16 | arithmetic processor 8087 | a small calculation |
| 1A | ASP counters | all four channels: counting and interrupts, 1024 per second |
| 1B | ASP serial interfaces | V.24 and IFSS with 9600 baud, 256 characters through the internal loop, with [plugs](#test-plugs) also outside |
| 1C | ASP parallel interface | parity bit; with a plug also data, signals S0 to S5 and interrupt |
| 1D | terminal card ABS or KGS | asks for the identification ten times, interrupt 7. Remark: the answer |
| 1E | disk controller KES | wrong wake-up block, reset (remark: time), its four diagnostic programs, transfers from and to odd and even addresses and across a 64 KByte limit, a small program for the UA 880, interrupt 5, transfers while the CPU copies memory |
| 14 | read floppies | all drives with a readable floppy (16 × 256, 5 × 1024, 8 or 9 × 512 bytes per track, 80 cylinders, two sides). Every fourth cylinder; all of them with `T 14`. Up to three attempts; the remark tells the number of repetitions |
| 34 | IDE devices | registers, IDENTIFY and the first 64 sectors, with both clocks compared. Only reading |
| 13 * | printer interface | only with a [plug](#test-plugs): data and status lines, /STROBE and /ACK, interrupt 4 |
| 15 * | write to a floppy | asks for the drive and for `YES`. Reads every eighth cylinder, writes a pattern, compares it, and writes the old contents back. An error or a reset in between can damage the contents. No formatting |
| 21 * | screen | all characters, attributes, cursor positions; the user has to judge |
| 22 * | keyboard | shows the code of every key, ESC twice ends the test |

After the test of the KES or the floppies the card uses the control blocks of this program. The monitor resets it before it boots.

### Test plugs

The question `TEST PLUG FITTED (Y/N)?` comes only if one of the tests 1B, 1C or 13 is selected by its number. Switch the computer off before you fit a plug.

| Test | Connector | Connections |
|---|---|---|
| 13 | X5 of the ZVE (Centronics, DB25) | 1–10 (/STROBE–/ACK), 2–11 (PDAT1–PBUSY), 4–13 (PDAT3–SELECT), 6–15 (PDAT5–/FAULT), 8–12 (PDAT7–PE) |
| 1B | ASP, V.24 | transmitted data to received data (103–104) |
| 1B | ASP, IFSS | transmitter loop to receiver loop, one of them active |
| 1C | ASP, IFSP | A0–S0–D0–D4, A1–S1–D1–D5, A2–S2–D2–D6, A3–S3–D3–D7, A4–S4–SC–DP0, AC–S5 |

The connections for 1C are those of the Robotron plug 1.56.700522.5. The ones for 13 are derived from the values that the Robotron test expects with its plug 1.56.700520.0, so that plug should fit, too; its drawing has not been seen. The Robotron test 1B needs the clock switch of the interface S2 on the ASP in the position "synchron"; the same probably applies here.

## How it works

- The boot record loads the program to 10000 with the floppy driver of the ROM. The screen output also uses the ROM; everything else, also the access to the KES, is part of the program.
- The clock switch (bit 4 of port A of the PPI) is only used if the IDE interface answers. The screen is always used with the slow clock.
- Every wait has a time limit, measured with counter 1 of the 8253. It is read with the slow clock, so rare errors of the 8253 at 15 MHz ([known problem](../rom/v30ide/README.md#results-with-the-eproms)) make only the tests 0A, 0B and 32 fail. If the counter stands still, the waits end early instead of never.
- The ROM V1.1 enables the NMI with each character it prints. The program disables it again, because the tests 03 and 05 also change the control byte of the ZPS and the vector of the NMI.
- The program needs a working CPU, ROM, ABS or KGS, keyboard, floppy drive and memory from 00000 to 1FFFF. Without them the self test of the ROM ([ACT](../rom/v30ide/doc/ACT-Monitor.md)) is the tool.

## Tests in the simulation

`test_hwtest.py` runs 47 cases in the [fast simulation](../sim/README.md#fast-simulation-emuc) (needs `build.sh` here and `make` in `../rom/v30ide`), last on 2026-12-25 without an error:

- **good computers:** A7100_V30IDE with the patched and the new ROM; A7100 with 8086 and three OPS, with one OPS at port 42, with ZPS, two OPS and ASP
- **faults:** RAM cell, address lines, RAM and ROM too slow for 15 MHz, OPS without parity errors, dead counters, rare errors of the 8253, broken interrupt lines, KES diagnosis, unreadable floppy and IDE sectors, slow or missing IDE devices, every channel of the ASP

Each fault must be reported by the right test. The simulation models of ZPS, ASP and test plugs were checked with the Robotron tests 07, 13, 1A and 1C, which also pass there.

## LACS

The A7100 documentation (operating manual, volume 3 "Fehlerortung", 1.56.702003.1/78, 1986) describes the original test floppy "PSU-Diskette 1.56.703000.0" with the program LACS. The floppy for the A7150 contains mostly the same modules (numbers 1.56.7030xx); the others (1.56.7047xx) are made for the A7150.

Errors of the A7150 floppy on an A7100 that are no hardware faults:

| Test | Reason |
|---|---|
| 0A | expects the speed of an 8086, fails with a V30 |
| 0D, 12 | ROM checksum and keyboard interface of the A7150 |
| 14, 15, 1E | the KES has the port 004A in the A7150 and 0100 in the A7100. With this port changed in three places, test 1E gets past the reset in the simulation |
| 13, 1B, 1C | need test plugs |
| 16 | needs an 8087 |
| 23, 24 | graphics hardware of the A7150 |

**Not covered here, but by LACS:** graphics (ABG; test 1D of LACS), formatting of floppies, Winchester drives, the interrupts of the serial interfaces of the ASP.
