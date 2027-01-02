# Hardware test floppy

A collection of 33 tests for the hardware of an A7100, in the style of the Robotron test floppy "LACS". It starts from a floppy drive without an operating system and **runs on an original A7100** (8086, memory cards OPS, with or without ZPS and ASP) **and on the A7100_V30IDE** (V30, SRAM card, IDE, clock switch).

**State (2027-01-01): version 1.3, only test 32 is [different](#changes). It [runs on the machine](#results-on-the-machine-version-13) without an error. All tests pass in the [simulation](#tests-in-the-simulation) of both computers. Version 1.2 on the machine: [on the A7100_V30IDE](#results-on-the-machine-version-12) `T` ended with 47 tests, 0 failed, 3 skipped; 14, 15, 21, 22 and `T 1D` also pass there. The [two errors of version 1.1](#results-on-the-machine-version-11) are gone. Only the tests with [plugs](#test-plugs) have not run on the machine, because there are no plugs.** **On an unmodified ZVE with its 8086 `T` also ends without an error** with the SRAM card (2026-12-31) and with three OPS (2027-01-01, [results](#results-on-the-machine-version-12)). Test 16 (8087) has never run against an 8087, because the simulation has none.

**Use, all tests, messages and test plugs: [reference manual](doc/Hardware-Test.md) ([PDF](doc/Hardware-Test-V1.3.pdf)).** What it looks like: [simulation-output.txt](simulation-output.txt).

**Why:** the LACS floppy for the A7100 (Robotron number 1.56.703000.0) has not been found. The one for the A7150 also runs on an A7100, but reports errors where the hardware differs: [comparison](#lacs). This program follows the description of the 23 tests in the A7100 documentation (wish of Jens: rebuild all of them, and add tests for V30 and IDE). It is new and contains no Robotron code.

| File | Content |
|---|---|
| `hwtest.asm` | source for as86 (Ubuntu package `bin86`): start, commands. It includes `lib.asm`, `detect.asm`, `t_*.asm` (the tests), `texts.asm` and `vars.asm` |
| [`gen_cputab.py`](gen_cputab.py) | makes `cputab2.asm`, operands and results for test 09. Needs the Python package `unicorn` |
| [`gen_kesz80.py`](gen_kesz80.py) | makes `kesz80.asm`, the programs for the UA 880 of the disk controller in the tests 1E and 14. Needs the Python package `z80` and the Ubuntu package `z80asm` |
| [`build.sh`](build.sh) | makes `hwtest.bin` and the floppy image `hwtest.img`, which is also in [`floppy-images/`](../../README.md). The two generated files are in the repository, so the generators are only needed after a change |
| [`test_hwtest.py`](test_hwtest.py) | runs the floppy in the simulation, with different computers and with faults |
| [`simulation_output.py`](simulation_output.py) | writes `simulation-output.txt` |
| [`doc/`](doc) | reference manual, `make_pdf.py` makes the PDF. Its name contains the version |

## Quick start

1. Select [`hwtest.img`](../../hwtest.img) in the Gotek and start the computer with it, or type `B :F3:` in the monitor (with the number of the drive).
2. Compare the lines `CPU`, `MEMORY` and `FOUND` with the computer.
3. `T` runs all tests: about 3 minutes on an A7100, 4 minutes on the A7100_V30IDE, plus the time of a real drive. The last lines tell the numbers of the tests with errors. The screen shows only 25 lines, so repeat such a test alone (`T 0A`) and take a photo of its messages.

Nothing is written to floppies or IDE devices, except by test 15 after a question.

## Results on the machine (version 1.3)

Run by Jens on 2027-01-01 (ZVE K2771.50 with V2.7, 8086 still soldered, SRAM card): `R 32` with **806 passes, 0 failed, `SINCE THE START: 11`**. So none of the four chips gave a wrong answer in about 16 million rounds each. The 11 values latched during a count are one in 73 runs; with version 1.2 it was 3 in 55. The reason for the difference is not known, probably the changed program meets the moment of a count less often. The other tests are the same as in version 1.2 and were not repeated. **Again on 2027-01-02** with the [new CPU socket and a Siemens SAB 8086-P](../../../A7100_RASPI/cpu-socket.md#test-in-the-machine): full run with 23 tests, 0 failed, 6 skipped; `R 32` with 474 passes, 0 failed, `SINCE THE START: 10`.

## Results on the machine (version 1.2)

Run by Jens on 2026-12-26 (same cards as below, ROM V2.6 in the EPROMs), 20 photos of the screen. `V30, 3.69 AND 15.00 MHZ, NO 8087`, `992 KBYTE WITHOUT PARITY`, all cards found.

| Command | Result |
|---|---|
| `T` | **`TESTS: 47 FAILED: 0 SKIPPED: 3`**, the same numbers as in the simulation. Bus time-out 10.7 ms, 1D: `KGS ROM 11`, 1E: 1.1 ms, `KES 1.0 CHANNEL 2 - AFS 1.8 AFP -`, 14: F3, 34: D0 and D1 |
| `T 14` | `PASSED` |
| `T 21` | all seven pictures `GOOD`, the cursor positions read back are right |
| `T 1D` | `PASSED` with both clocks, with reset, second character set and test picture |
| `T 15` | drive F2, `FORMAT`: `PASSED`. After the formatting the drive seeks, pauses and seeks again. This is right: ten stops at the cylinders 1, 9 ... 73, at each of them both sides are read, written, read and written back |
| `T 22` | good (told by Jens, no photo) |
| `T 13` | `SKIPPED`, no test plug |

**ZVE K2771.50 with an 8086, not modified** (Jens, 2026-12-31; ROM V2.7, SRAM card, the other cards as above): `T` without an error, 6 tests skipped, everything recognised correctly. The simulation of this computer skips the same number: 06 (no OPS), 07 (no ZPS), 16 (no 8087), 30 (no V30), 31 and 34 (no IDE interface).

**The same ZVE with three OPS and the ABS, an original A7100** (Jens, 2027-01-01; ASP in slot 1): `768 KBYTE, OPS WITH THE PARITY PORTS 00 02 40`, `T` ends with **`TESTS: 24 FAILED: 0 SKIPPED: 5`**, the same as in the simulation (07, 16, 30, 31, 34). Clock 4.91 MHz, bus time-out 12.4 ms, 1D: `ABS`, 1E: 1.3 ms. `T 1D` alone also passes. Photos: [start](../../../A7100_V30IDE/pics/hwtest-8086-768k-start-2027-01-01.jpg), [end](../../../A7100_V30IDE/pics/hwtest-8086-768k-end-2027-01-01.jpg), [terminal card](../../../A7100_V30IDE/pics/hwtest-8086-768k-terminal-card-2027-01-01.jpg).

**Test 32 again and again on the same ZVE** (Jens, 2027-01-01 in the evening; ROM V2.7, 8086 still soldered, SRAM card): `R 32` gave about one error every 2 minutes, 3 in the first 55 runs; all other automatic tests on the photo 2 runs each without an error. Four lines are known, all of counter 0. Each of them is a mixture of two neighbouring values of the counter, 12 ticks after it was loaded:

| `EXPECTED` | `READ` | Latched at the step |
|---|---|---|
| DD0C | DD80 | DD00 → DCFF |
| 8C8C | 8CC0 | 8C80 → 8C7F |
| 270C | 2780 | 2700 → 26FF |
| CE0C | CE80 | CE00 → CDFF |

So the test was too strict, and the card shows no fault here (conclusion from the values and the simulation, not measured with a scope). The PIT of this card is a KR580VI53. Jens was not sure if the two errors without a note were also of counter 0. Version 1.3 counts such values instead of reporting them.

**Test picture of the KGS** (`ESC ^`, first part of 21): the seven short marks at the second vertical line and the slow erasing from the bottom to the top belong to it. They test the split control: the picture is hidden step by step up to the next mark (KGS manual, "Aufruf Testbild"; firmware 1453 to 15BE, marks from the table at 1561). The simulation with the real firmware draws the same marks at the same places. It shows only one of the two graphics planes, so two of the bright fields are missing there.

![Test picture on the machine (left) and in the simulation (right)](../../../A7100_V30IDE/pics/kgs-test-picture-machine-simulation.jpg)

## Results on the machine (version 1.1)

First run by Jens on 2026-12-25 (ZVE with V30, KGS and ABG, KES, ASP, no OPS), photos of the screen. `CPU`, `MEMORY` (992 KBYTE WITHOUT PARITY) and `FOUND` were right.

| Test | Result |
|---|---|
| 08, 09, 0A to 0F, 12, 1A, 1B, 1C, 30 to 33 | `PASSED` with both clocks. Clocks 3.69 and 15.00 MHz, bus time-out 10.6 and 10.7 ms |
| 07, 16 | `SKIPPED`, no ZPS and no 8087 |
| 1E | `PASSED` with both clocks, 1.1 ms, `KES 1.0 CHANNEL 2 - AFS 1.8 AFP -` |
| 1D, 21 | **the computer hangs**, no key works. Error of the program |
| 14 | `F3 CYLINDER ... HEAD 1 SECTOR IDENTIFICATION, SECTOR AND HEAD 0600` on every cylinder that was checked, `FAILED (12)`. Error of the program: cylinder and sector are right, only the side is 0. Reading of both sides had no errors |
| 00 to 06 | not on the photos |
| 34, 13, 15, 22 | not run yet |

**Cause of the hang:** the KGS sends the first character of an answer only after the CPU has cleared INT of the request in the status register, also if the CPU does not use INT (KGS manual, "Behandlung der Bits INT und ERR"; the firmware waits in a loop at 063D). Version 1.1 did not clear it. So the KGS waited for the CPU and took no more characters, and the output routine of the ROM waited for the KGS without a limit. The tests before 1D ask the card for nothing.
The real firmware also showed a second error: after `ESC c` and `ESC ^` the KGS takes the last character at once, so "character taken" does not mean that the reset or the test picture has ended. Version 1.2 sends `CAN` and waits for its INT.

**Cause in test 14:** function 08 (seek) with head 1 does not select the side, so function 03, which reads at the present position, reads side 0 (conclusion from the 12 messages, not from the firmware). The Robotron test only checks side 0, version 1.2 does the same. Both sides are still checked by reading them.

Both errors stayed hidden because the simulation was more tolerant than the cards. With the [real firmware of the KGS](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc) and the corrected model of the KES it now shows the same picture with version 1.1: hang in 1D and 21, `FAILED (12)` in 14.

## Changes

**Version 1.3** (2027-01-01, wish of Jens): test 32 recognises a value of counter 0 that was latched at the moment of a count ([found on the machine](#results-on-the-machine-version-12)). It is counted and shown, not reported as an error. How: the test remembers the distance between the loaded and the read value of the last good access. A wrong value is such a mixture if it agrees with one of the four values V around this distance in all bits that V and V - 1 have in common. Calculated for wrong bits that are noticed at all: of errors in bit 4, 5, 6 and 7 the test takes 25, 12, 6 and 3 % for a mixture, above that at most 1.4 %, of random values almost none. So a faulty line is still reported.

**Version 1.2:** INT cleared for every answer of the terminal card (1D, 21), end of reset and test picture found with `CAN`, sector identification only on side 0 (14).

**Version 1.1:**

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
- Every wait has a time limit, measured with counter 1 of the 8253. It is read with the slow clock, so errors of the 8253 at 15 MHz, where it works outside its data sheet, make only the tests 0A, 0B and 32 fail. If the counter stands still, the waits end early instead of never; then test 1E can fail, too. Such errors have not been seen on the machine: the timer error of the ROM V2.3 had [another cause](../timer-test/README.md#cause), the order of the accesses. This floppy always latches one counter and reads it at once, which is right.
- The ROM V1.1 enables the NMI with each character it prints. The program disables it again, because the tests 03 and 05 also change the control byte of the ZPS and the vector of the NMI.
- The program needs a working CPU, ROM, ABS or KGS, keyboard, floppy drive and memory from 00000 to 1FFFF. Without them the self test of the ROM ([ACT](../../../A7100_V30IDE/rom/v30ide/doc/ACT-Monitor.md)) is the tool.

## Tests in the simulation

`test_hwtest.py` runs 61 cases in the [fast simulation](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc) (needs `build.sh` here and `make` in `A7100_V30IDE/rom/v30ide`), last on 2027-01-01 without an error:

- **good computers:** A7100_V30IDE with the original ROM (started from the monitor) and with the new one; A7100 with the original ROM, 8086 and three OPS, with KGS or ABS, with one OPS at port 42, with ZPS, two OPS and ASP
- **real firmware of the KGS:** all tests, and 1D and 21 alone
- **faults:** RAM cell, parity bit, address lines, RAM and ROM too slow for 15 MHz, OPS without parity errors, dead counters, rare errors of the 8253, a wrong bit of it, values latched during a count, broken interrupt lines, KES diagnosis, AFS, terminal card, unreadable floppy and IDE sectors, slow or missing IDE devices, every channel of the ASP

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
