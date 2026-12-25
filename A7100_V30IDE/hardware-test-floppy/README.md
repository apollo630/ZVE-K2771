# Hardware test floppy

A collection of 33 tests for the hardware of an A7100, in the style of the Robotron test floppy "LACS". It starts from a floppy drive without an operating system and **runs on an original A7100** (8086, memory cards OPS, with or without ZPS and ASP) **and on the A7100_V30IDE** (V30, SRAM card, IDE, clock switch).

**State (2026-12-25): version 1.1. All tests pass in the [simulation](#tests-in-the-simulation) of both computers. No version has run on a real machine yet**, so an error there can still be an error of the program. Test 16 (8087) has never run against an 8087, because the simulation has none.

**Use, all tests, messages and test plugs: [reference manual](doc/Hardware-Test.md) ([PDF](doc/Hardware-Test-V1.1.pdf)).** What it looks like: [simulation-output.txt](simulation-output.txt).

**Why:** the LACS floppy for the A7100 (Robotron number 1.56.703000.0) has not been found. The one for the A7150 also runs on an A7100, but reports errors where the hardware differs: [comparison](#lacs). This program follows the description of the 23 tests in the A7100 documentation (wish of Jens: rebuild all of them, and add tests for V30 and IDE). It is new and contains no Robotron code.

| File | Content |
|---|---|
| `hwtest.asm` | source for as86 (Ubuntu package `bin86`): start, commands. It includes `lib.asm`, `detect.asm`, `t_*.asm` (the tests), `texts.asm` and `vars.asm` |
| [`gen_cputab.py`](gen_cputab.py) | makes `cputab2.asm`, operands and results for test 09. Needs the Python package `unicorn` |
| [`gen_kesz80.py`](gen_kesz80.py) | makes `kesz80.asm`, the programs for the UA 880 of the disk controller in the tests 1E and 14. Needs the Python package `z80` and the Ubuntu package `z80asm` |
| [`build.sh`](build.sh) | makes `hwtest.bin` and the floppy image `hwtest.img`, which is also in [`disk-images/`](../disk-images/README.md). The two generated files are in the repository, so the generators are only needed after a change |
| [`test_hwtest.py`](test_hwtest.py) | runs the floppy in the simulation, with different computers and with faults |
| [`simulation_output.py`](simulation_output.py) | writes `simulation-output.txt` |
| [`doc/`](doc) | reference manual, `make_pdf.py` makes the PDF. Its name contains the version |

## Quick start

1. Select [`hwtest.img`](../disk-images/hwtest.img) in the Gotek and start the computer with it, or type `B :F3:` in the monitor (with the number of the drive).
2. Compare the lines `CPU`, `MEMORY` and `FOUND` with the computer.
3. `T` runs all tests: about 3 minutes on an A7100, 4 minutes on the A7100_V30IDE, plus the time of a real drive. The last lines tell the numbers of the tests with errors. The screen shows only 25 lines, so repeat such a test alone (`T 0A`) and take a photo of its messages.

Nothing is written to floppies or IDE devices, except by test 15 after a question.

## Changes in version 1.1

| Test | New |
|---|---|
| 02 to 05 | ten phases with progress on the screen, patterns for both states of the parity bits, table of the errors with address, wrong bits or parity register |
| 06, 07 | range and port of each card, all tests also with even parity |
| 09 | all instructions in all forms, message with the opcode |
| 1B | interrupts in the right order; with a plug external enable, status lines, synchronous transfer with CRC |
| 1D | status register, self test and diagnosis of the card; alone also reset, second character set, test picture |
| 1E | firmware versions, wrong transfers, all instructions of the UA 880, port transfers, 30 interrupts, chips of the ZVE during a transfer |
| 14 | AFS, movements, sector identifications, transfers to the buffer |
| 15 | formatting, message of the drive when the floppy is changed |
| 21 | seven parts, cursor positions checked automatically |

## Test plugs

The connections are in the [manual](doc/Hardware-Test.md#3-test-plugs). Their sources: 1C is the Robotron plug 1.56.700522.5. The V.24 plug for 1B follows from the signals that the documentation and the Robotron test expect. The one for 13 is derived from the values that the Robotron test expects with its plug 1.56.700520.0, so that plug should fit, too; its drawing has not been seen.

## How it works

- The boot record loads the program to 10000 with the floppy driver of the ROM. The screen output also uses the ROM; everything else, also the access to the KES, is part of the program.
- The clock switch (bit 4 of port A of the PPI) is only used if the IDE interface answers. The screen is always used with the slow clock.
- Every wait has a time limit, measured with counter 1 of the 8253. It is read with the slow clock, so errors of the 8253 at 15 MHz, where it works outside its data sheet, make only the tests 0A, 0B and 32 fail. If the counter stands still, the waits end early instead of never; then test 1E can fail, too. Such errors have not been seen on the machine: the timer error of the ROM V2.3 had [another cause](../timer-test-floppy/README.md#cause), the order of the accesses. This floppy always latches one counter and reads it at once, which is right.
- The ROM V1.1 enables the NMI with each character it prints. The program disables it again, because the tests 03 and 05 also change the control byte of the ZPS and the vector of the NMI.
- The program needs a working CPU, ROM, ABS or KGS, keyboard, floppy drive and memory from 00000 to 1FFFF. Without them the self test of the ROM ([ACT](../rom/v30ide/doc/ACT-Monitor.md)) is the tool.

## Tests in the simulation

`test_hwtest.py` runs 55 cases in the [fast simulation](../sim/README.md#fast-simulation-emuc) (needs `build.sh` here and `make` in `../rom/v30ide`), last on 2026-12-25 without an error:

- **good computers:** A7100_V30IDE with the patched and the new ROM; A7100 with the original ROM, 8086 and three OPS, with KGS or ABS, with one OPS at port 42, with ZPS, two OPS and ASP
- **faults:** RAM cell, parity bit, address lines, RAM and ROM too slow for 15 MHz, OPS without parity errors, dead counters, rare errors of the 8253, broken interrupt lines, KES diagnosis, AFS, terminal card, unreadable floppy and IDE sectors, slow or missing IDE devices, every channel of the ASP

Each fault must be reported by the right test. The simulation models of KES, ZPS, ASP and test plugs were checked with the Robotron tests 07, 13, 1A, 1B, 1C and 1E, which also pass there.

## LACS

The A7100 documentation (operating manual, volume 3 "Fehlerortung", 1.56.702003.1/78, 1986) describes the original test floppy "PSU-Diskette 1.56.703000.0" with the program LACS. The floppy for the A7150 contains mostly the same modules (numbers 1.56.7030xx); the others (1.56.7047xx) are made for the A7150.

Errors of the A7150 floppy on an A7100 that are no hardware faults:

| Test | Reason |
|---|---|
| 0A | expects the speed of an 8086, fails with a V30 |
| 0D, 12 | ROM checksum and keyboard interface of the A7150 |
| 14, 15, 1E | the KES has the port 004A in the A7150 and 0100 in the A7100. With this port changed in three places, test 1E passes in the simulation and 14 runs until its part for drives of the A7150 |
| 13, 1B, 1C | need test plugs |
| 16 | needs an 8087 |
| 23, 24 | graphics hardware of the A7150 |

**Differences to the 23 tests of the A7100 documentation** (00 to 0E, 13, 14, 1A to 1E, 21):

- The programs, messages and data are different, only the purpose and the order of the steps are the same.
- Test 1D: the plug test of the KGS interfaces (TABLE, PRINT) is missing, because it needs graphics firmware that has to be loaded into the card.
- Additional: 0F, 12, 15, 16, 22 and 30 to 34. In LACS the number 0F stands for a memory complex of the A7150.
- Not included: tests that only exist for the A7150 (0F, 15 with AFP, 1F, 23, 24, floppies with 40 cylinders in drives with 80) and Winchester drives.
