# Hardware Test Floppy for the A7100 - Reference Manual

Program HWTEST for the A7100 and the A7100_V30IDE

| Subject | Valid for |
|---|---|
| Program | version V1.3 |
| CPU card | ZVE K2771.10 with 8086 (4.92 MHz), or with V30IDE board (NEC V30, 3.69 and 15 MHz) |
| Memory | 1 to 3 cards OPS K3571, also with ZPS, or a memory card without parity with up to 1 MiB |
| Terminal card | ABS K7071, or KGS K7070 with ABG K7072 |
| Disk controller | KES K5170 with AFS, up to 4 floppy drives |
| Options | ASP K8071, IDE interface with up to two devices, arithmetic processor 8087 |

The floppy contains a program that tests the hardware of the computer. It needs no operating system. The same floppy runs on a standard A7100 and on the A7100_V30IDE: the program finds out at the start which cards are present and skips the tests of the others.

The tests have the numbers of the Robotron test program LACS for the A7100 where the purpose is the same. The tests 30 to 34 belong to the A7100_V30IDE or are additions.

**Numbers and units.** Test numbers, addresses, port numbers and data values are hexadecimal, for example 5AA5. All other numbers are decimal. Memory addresses are printed with five digits (45678) or as segment and offset (4400:1678). K = 1024 bytes. Times are typical values.

## 1. Use

### 1.1 Requirements

The program can only run if these parts work: CPU, EPROMs, terminal card, keyboard, one floppy drive with the disk controller, and the memory from 00000 to 1FFFF. If one of them has failed, the self test of the ROM (ACT) is the first tool.

The floppy has 80 cylinders, two sides and 653,312 bytes: track 0 on side 0 with 16 sectors of 128 bytes (FM), all other tracks with 16 sectors of 256 bytes (MFM).

### 1.2 Start

1. Put the floppy into a drive and switch the computer on or press RESET. After the self test the ROM starts the program from the floppy.
2. If the self test ends in the monitor, for example after an error, type `B :F0:` with the number of the drive.
3. The program shows its version and what it has found, then the prompt `TEST>`.

```
HARDWARE TEST A7100 AND A7100_V30IDE, V1.3, 2027-01-01

CPU:    8086, 4.92 MHZ, NO 8087
MEMORY: 768 KBYTE, OPS WITH THE PARITY PORTS 00 02 40
FOUND:  ABS OR KGS  KES  ASP
```

| Line | Contents |
|---|---|
| `CPU:` | type of the CPU, its measured clock (both clocks if there is a clock switch), arithmetic processor |
| `MEMORY:` | size, then either the cards with parity (ZPS, ports of the parity error registers of the OPS cards) or `WITHOUT PARITY` |
| `FOUND:` | cards that answer: terminal card, disk controller, ASP, IDE interface |

**Compare these lines with the computer.** A card that does not answer is missing here, and its tests are skipped without an error.

4. Type `T` and RETURN. All tests that need no person run one after the other.

| Computer | Time for `T` |
|---|---|
| A7100 with 3 cards OPS and ASP | about 3 minutes |
| A7100_V30IDE with 992 K and ASP | about 4 minutes, because most tests run with both clocks |

A real floppy drive needs more time for test 14 than these values allow for.

### 1.3 Commands

Capital and small letters have the same effect. RETURN ends a command.

| Command | Effect |
|---|---|
| `T` | runs all tests except those marked with `*` in the list |
| `T 02 0A` | runs only these tests, in this order |
| `R` | as `T`, again and again |
| `R 02 0A` | as `T 02 0A`, again and again |
| `L` | list of all tests |
| `C S`, `C F`, `C B` | A7100_V30IDE: tests with the slow clock, with the fast clock, or with both one after the other. `C B` is the setting after the start |
| `H` | stop after every test with an error, on or off. Then any key continues, ESC ends the tests |
| `S` | summary: for each test the number of runs, of runs with errors, and of errors since the start |
| `I` | shows again what is in the computer |
| `?` | help |
| `E` | ends the program, back to the monitor |

**Any key stops the tests** as soon as the present test is finished. Tests that need a person (13, 15, 21, 22) and tests with a question run only if their number is typed.

Nothing is written to floppies or IDE devices, except by test 15 after a question.

### 1.4 Results

```
02  MEMORY FROM 20000               SLOW  20000 TO F7FFF
    ....>B0....>R1....>R2....>R3....>R4....>R5....>R6....>R7....>R8....>R9
                                                                PASSED
0E  BUS TIME-OUT                    FAST  10.0 MS               PASSED
16  ARITHMETIC PROCESSOR 8087       SLOW  NO 8087               SKIPPED
PASSES: 1  TESTS: 47  FAILED: 0  SKIPPED: 3
```

A result consists of the number and the name of the test, the clock (`SLOW` or `FAST`, only with a clock switch), a remark, and one of these words:

| Result | Meaning |
|---|---|
| `PASSED` | no error |
| `FAILED (5)` | number of errors. The number stops at 65,535 |
| `SKIPPED` | the test was not made. The remark tells the reason, for example `NO OPS`, `TOO LITTLE MEMORY`, `NEEDS A TEST PLUG`. This is not an error |

The last line shows how often the whole list was done (`PASSES`), how many tests have run, how many of them had errors, and how many were skipped. After errors a line with the numbers of these tests follows.

**Error messages.** Below its name a test prints the first four errors, the others are only counted. The tests 02 to 05 print a [table](#23-tests-of-the-memory) instead. Most messages have this form:

```
    PORT B, EXPECTED 0055, READ 0054
```

`EXPECTED` is the right value, `READ` the value that was found. Comparing the two in binary shows the wrong bits. Here it is bit 0.

**From the message to the fault**

| Observation | Probable reason |
|---|---|
| errors only with `FAST` | the part works, but not at 15 MHz |
| the same address or the same bit every time | a defective memory cell, line or chip |
| other addresses every time | bad contact, supply voltage, timing |
| errors in many tests | data bus, address bus or memory: look first at the test with the lowest number |
| one interrupt is missing in several tests | interrupt controller 8259, or the line of this level on the bus |

For errors that are rare use `R` with the number of the test and read the summary with `S`.

## 2. Tests

### 2.1 Overview

"Clocks" tells which tests run with the slow and with the fast clock on the A7100_V30IDE. `*` = only if selected by its number.

| No. | Name on the screen | Part under test | Clocks |
|---|---|---|---|
| 00 | `DATA BUS` | data lines, memory | both |
| 01 | `ADDRESS BUS` | address lines, memory | both |
| 02 | `MEMORY FROM 20000` | memory cells | both |
| 03 | `MEMORY BELOW 20000` | memory cells | both |
| 04 | `MEMORY KEEPS DATA FROM 20000` | refresh of the memory | slow |
| 05 | `MEMORY KEEPS DATA BELOW 20000` | refresh of the memory | slow |
| 06 | `PARITY LOGIC OF THE OPS` | parity circuit of the cards OPS | both |
| 07 | `PARITY LOGIC OF THE ZPS` | parity circuit of the ZPS | both |
| 08 | `BYTE AND WORD ACCESSES` | byte selection of CPU card and memory | both |
| 09 | `CPU INSTRUCTIONS` | CPU | both |
| 0A | `TIMER 8253` | counters on the CPU card | both |
| 0B | `INTERRUPT CONTROLLER 8259` | interrupts of the CPU card | both |
| 0C | `SOFTWARE INTERRUPTS, TRAPS` | CPU | both |
| 0D | `ROM CHECKSUM` | EPROMs | both |
| 0E | `BUS TIME-OUT` | time-out circuit of the CPU card | both |
| 0F | `PARALLEL INTERFACE 8255` | parallel chip of the CPU card | both |
| 12 | `KEYBOARD INTERFACE 8251` | serial chip of the CPU card | both |
| 13 * | `PRINTER INTERFACE WITH PLUG` | printer connector, test plug | both |
| 14 | `READ FLOPPIES` | disk controller, AFS, drives, reading | slow |
| 15 * | `WRITE TO A FLOPPY` | disk controller, AFS, drive, writing and formatting | slow |
| 16 | `ARITHMETIC PROCESSOR 8087` | 8087 | both |
| 1A | `ASP COUNTERS` | counters of the ASP | both |
| 1B | `ASP SERIAL INTERFACES` | V.24 and IFSS of the ASP | both |
| 1C | `ASP PARALLEL INTERFACE` | IFSP of the ASP | both |
| 1D | `TERMINAL CARD ABS, KGS` | terminal card | both |
| 1E | `DISK CONTROLLER KES` | disk controller without drives | both |
| 21 * | `SCREEN` | picture on the screen | |
| 22 * | `KEYBOARD` | keys | |
| 30 | `V30 INSTRUCTIONS` | V30 | both |
| 31 | `CLOCK SWITCH` | clock switch of the V30IDE board | |
| 32 | `CHIP REGISTERS, 20000 TIMES` | accesses to the chips of the CPU card | both |
| 33 | `BLOCK MOVES` | memory and bus with fast accesses | both |
| 34 | `IDE DEVICES` | IDE interface and devices | |

`T` runs them in the order 00–09, 30, 31, 0A–12, 32, 33, 16, 1A–1E, 14, 34.

### 2.2 Tests of the buses

**00 DATA BUS.** A single 1 and a single 0 go over every data line, in every block of 128 K. Between writing and reading the inverted word is on the bus, so that an open line cannot keep the right value by chance. Message: `WRONG DATA` with the address.

**01 ADDRESS BUS.** The word at 20000 and the words whose addresses differ from it in exactly one address line (A1 to A19) get different values. If a line has no effect or two lines are connected, two of the words are the same. Message: `ADDRESS LINE` with the address.

After an error in test 01 the tests 02 to 05 and 33 are skipped (`ERROR IN TEST 01`), because they would destroy the program.

### 2.3 Tests of the memory

**02 MEMORY FROM 20000, 03 MEMORY BELOW 20000.** March test in ten phases. The remark shows the range. The line below shows the progress, with a dot for a part of the memory and the name of each phase that is finished.

| Phase | Direction | Reads | Writes | Accesses |
|---|---|---|---|---|
| `B0` | upwards | | A55A | words |
| `R1` | upwards | A55A | 5AA5 | words |
| `R2` | upwards | 5AA5 | A55A | words |
| `R3` | downwards | A55A | 5AA5 | words |
| `R4` | downwards | 5AA5 | A55A | words |
| `R5` | upwards | A55A | 9494 | words |
| `R6` | upwards | 9494 | A5A5 | bytes |
| `R7` | downwards | A5A5 | 6B6B | words |
| `R8` | downwards | 6B6B | 5A5A | bytes |
| `R9` | upwards | 5A5A | | words |

This finds bits that cannot change, cells that influence each other, cells that are found at more than one address, and bad parity bits. A byte and its inverted value have the same parity bit. Therefore the phases from `R5` on use bytes with the parity bit 0 (94, 6B) and with the parity bit 1 (A5, 5A).

Test 03 moves the program to the upper memory while it tests the lower one, and shows no progress. It needs 256 K.

**04 MEMORY KEEPS DATA FROM 20000, 05 MEMORY KEEPS DATA BELOW 20000.** Every word gets a different value, which is made from its address. After 5 seconds without an access the values are compared. This is done four times: with the values, with their inverted values, and with both once more with the other parity bits. The test finds missing refresh and memory chips that lose data. `B` = written, `W` = waited, `R` = read.

**Messages of the tests 02 to 05**

```
    ADDRESS  EXPECTED  READ  WRONG BITS
    45678    A55A      A55B  0000 0000 0000 0001
    45678    9494      -     PARITY LOW BYTE, PORT 02
    ALL: 45678 TO 45678      0000 0000 0000 0001                FAILED (5)
```

| Column | Contents |
|---|---|
| `ADDRESS` | address of the word or byte. The first eight errors are printed |
| `EXPECTED`, `READ` | right value and value that was read. `-` = the data was not compared, because the parity error came first |
| `WRONG BITS` | bits that differ, from bit 15 to bit 0; or the kind of the parity error: `LOW BYTE`, `HIGH BYTE` or `BOTH BYTES`, then the port of the parity error register, `ZPS`, or `NO ERROR REGISTER` |
| `ALL` | lowest and highest address with an error, and all bits that were wrong at least once |

`IN THE PROGRAM` instead of a register means that the parity error came from another access than that to the tested memory.

The `ALL` line shows the kind of the fault: a single address is a defective cell, one bit in a large range is a memory chip or a data line, all bits in a range of 256 K are a memory card or its address jumpers.

**08 BYTE AND WORD ACCESSES.** Bytes and words at even and odd addresses in every block of 128 K, and block moves with all combinations of even and odd. A byte access must not change the byte beside it. Message: `MEMORY AT`.

**33 BLOCK MOVES.** 64 K of pseudo-random numbers go from block to block through the whole memory, at first with even, then with odd addresses, and are compared at the end. These are the fastest and most irregular accesses the CPU can make. An error is carried on with the data: the printed address is in the last block, the fault can be at the same offset in any block. The tests 02 and 04 tell which one. Needs 256 K.

**06 PARITY LOGIC OF THE OPS.** For each card the test looks for its parity error register and prints its number, address range and port:

```
06  PARITY LOGIC OF THE OPS
    OPS 1  00000 TO 3FFFF  PORT 00
    OPS 2  40000 TO 7FFFF  PORT 02
    OPS 3  80000 TO BFFFF  PORT 40
    ODD PARITY  EVEN PARITY                                     PASSED
```

Then two words of each card get wrong parity in the low byte, the high byte, and both. The register must show the right byte, the non-maskable interrupt must come if it is enabled, and nothing may happen with right parity. After that the whole memory is written with even parity, and all is done again with reversed roles (`EVEN PARITY`), so that both states of the parity bits are used.

| Message | Meaning |
|---|---|
| `PORT ?`, `NO ERROR REGISTER OR MORE THAN ONE BELONGS TO THIS CARD` | no register, or several of them, react to the card: parity circuit defective, or wrong jumpers for the port |
| `NUMBER OF PARITY PORTS AND CARDS` | a different number of registers and of cards with 256 K |
| `PARITY REGISTER` | the register shows a wrong value. 000F = no error |
| `NUMBER OF NMIS` | the interrupt is missing, or comes although it should not |

**07 PARITY LOGIC OF THE ZPS.** The same for the ZPS with its control byte at 00400. Messages: `NMIS, ERROR BITS` (high byte: number of interrupts, low byte: error bits), `ERROR BITS OF THE ZPS CANNOT BE CLEARED`.

### 2.4 Tests of the CPU

**09 CPU INSTRUCTIONS.** All instructions of the 8086 in all their forms: arithmetic and logic with results and flags, every register, all 24 ways of addressing without and with a segment prefix, jumps, calls and returns, stack, string instructions in both directions. Input and output, interrupts and the instructions for a coprocessor are parts of other tests. The messages (`RESULT`, `FLAGS`, `REGISTERS`, `ADDRESSING MODES` and so on) tell the group and with `OPCODE` the bytes of the instruction.

**0C SOFTWARE INTERRUPTS, TRAPS.** All 256 interrupt numbers, INTO, divide error, single step, and the flags after the return.

**30 V30 INSTRUCTIONS.** Instructions that the 8086 does not have: PUSHA, POPA, ENTER, LEAVE, shifts and multiplication with constants, bit and nibble instructions, and TEST1. Without a V30 it is skipped.

**16 ARITHMETIC PROCESSOR 8087.** Multiplication, division, square root and integers with 32 bits. Without an 8087 it is skipped.

### 2.5 Tests of the chips on the CPU card

**0A TIMER 8253.** The three counters run for 39 ms, five times, and are compared with each other. The remark shows the clock of the CPU. `COUNTER 1 (* 8)` and `COUNTER 2` are compared with counter 0. Do not press a key during this test, because counter 2 gives the clock for the keyboard.

**0B INTERRUPT CONTROLLER 8259.** Mask register with all values, 20 interrupts of the timer at level 2, and 20 that are masked and must not come. Messages: `MASK REGISTER`, `NO INTERRUPT 2 (TIMER)`, `INTERRUPTS ALTHOUGH MASKED`, `UNEXPECTED INTERRUPTS`.

**0D ROM CHECKSUM.** The sums of all bytes at even and at odd addresses must agree with the last word of the EPROMs. The high byte of the printed values belongs to the odd addresses. With a changed ROM without a new checksum this test fails although the EPROMs are good.

**0E BUS TIME-OUT.** An access to a port where nothing answers must end after 6.7 to 15 ms, the same for a memory address if there is a free one. The remark shows the time.

**0F PARALLEL INTERFACE 8255.** Port B with all values, handshake signal of the printer, bit PC7. A connected printer prints nothing.

**12 KEYBOARD INTERFACE 8251.** 256 characters through the test loop of the CPU card, then the interrupt at level 6. The keyboard restarts, this takes up to 1 s.

**32 CHIP REGISTERS, 20000 TIMES.** 20,000 accesses to the registers of each of the four chips. It finds rare errors, above all at 15 MHz. Do not press a key. Messages: `COUNTER 0`, `PORT B`, `MASK REGISTER`, `USART STATUS`.

```
32  CHIP REGISTERS, 20000 TIMES
    COUNTER 0 READ DURING A COUNT: 1 (SINCE THE START: 5)       PASSED
```

This line is not an error. The CPU and the 8253 have different crystals. If the program latches the counter at the very moment of a count, the 8253 can return a mixture: some bits belong to the old value, the others to the new one. At the step from DD00 to DCFF for example it can return DD80. The test counts such values for this run and since the start of the program. Every other wrong value of the counter is an error.

A few of them in many runs are normal. If the number grows with every run, or `FAILED` also appears, the 8253 or the data bus may be faulty, because a few single wrong bits look like such a mixture. Not every mixture is noticed: the counter goes on between writing and reading, so the test accepts all values up to 511 below the loaded one.

**13 PRINTER INTERFACE WITH PLUG.** Needs a [test plug](#3-test-plugs). Data lines, status lines, the signals /STROBE and /ACK, and the interrupt at level 4.

### 2.6 Tests of the card ASP

The tests use the port addresses and the interrupt level 3 of the standard settings.

**1A ASP COUNTERS.** All four channels must count and give 1024 interrupts per second. Messages with `CHANNEL 0` to `CHANNEL 3`: `COUNTER BITS THAT CHANGE`, `INTERRUPTS IN 50 MS`.

**1B ASP SERIAL INTERFACES.** Channel 0 is the V.24 interface S2, channel 1 the current loop interface IFSS. The parts are printed when they begin:

| Part | What it does | Plug |
|---|---|---|
| `POLLING` | 256 characters with even parity and 9600 baud through each channel, in the internal loop | no |
| `INTERRUPTS` | receivers and transmitters of both channels ask for an interrupt at the same time; the order must be right | no |
| `PLUG: POLLING` | as `POLLING`, through the drivers, the connectors and the plug | yes |
| `ENABLE` | the lines /CTS and /DCD enable transmitter and receiver | yes |
| `LINES` | ten changes of the control lines, each must give one interrupt and the right status | yes |
| `SYNC` | synchronous block with 19.2 kbit/s through S2, both directions with interrupts, checksum and CRC | yes |

`NO CHARACTER` with `READ FFFF` means that nothing was received. In the message `STATUS, DATA` the high byte is the error status of the receiver, the low byte the character.

**1C ASP PARALLEL INTERFACE.** Without a plug only the parity circuit (remark `ONLY PARITY BIT`). With a plug also the data lines, the signals S0 to S5 and the interrupt. `OUTPUT, INPUT`: the high byte tells the signals that were sent, the low byte those that came back.

### 2.7 Test of the terminal card

**1D TERMINAL CARD ABS, KGS.** The remark shows the card that has answered, for a KGS also the version of its ROM.

| Part | Messages |
|---|---|
| status register during valid, cancelled and wrong control sequences | `STATUS OF THE TERMINAL CARD`: bit 0 character for the CPU, bit 1 card not ready, bit 2 interrupt request, bit 7 wrong sequence |
| identification, ten times | `NO ANSWER TO ESC [ C`, `BEGIN OF THE ANSWER TO ESC [ C` |
| result of the self test of the card | `SELF-TEST OF THE TERMINAL CARD`: 0030 good, 0033 the card has found an error |
| interrupt at level 7 | `NO INTERRUPT 7 (TERMINAL CARD)` |
| KGS only: its diagnosis data | `DIAGNOSIS OF THE KGS, BITS`: bit 0 ROM, 1 RAM, 2 RAM of the ABG, 3 counter chip, 4 serial chip, 5 tests broken off. `DIAGNOSIS OF THE KGS, BYTE AND CONTENTS`: high byte number of the byte, low byte its contents |

If 1D is the only test in the command (`T 1D`), and no error was found so far, the card is also reset. It tests itself again, during this time the screen is dark (ABS about 3 s, KGS about 11 s). Then a second character set is loaded, four lines with characters and attributes are shown, and a KGS shows its test picture for up to 20 s. The [test picture](#210-tests-with-a-person) is described with test 21. The test waits up to 60 s for the card, then it reports that the card does not answer.

### 2.8 Tests of the disk controller and the drives

**1E DISK CONTROLLER KES.** The remark is the time that the controller needs after a reset. The next line shows the versions of the programs in its EPROMs: controller, second channel, AFS and AFP; `-` = not present. The test includes:

- a wrong wake-up block, which must be ignored, and reset
- the diagnostic programs of the controller for its ROM, RAM (ten times), counters and DMA
- transfers from and to odd and even addresses, also across the limits of 16 K and 64 K
- transfers with wrong parameters, which must be rejected with the error 0800
- programs for the processor UA 880 in the memory of the controller and in the system memory, with all its instructions
- transfers to a port of the controller
- 30 interrupts at level 5
- transfers while the CPU copies memory and uses its own chips

| Message | Meaning |
|---|---|
| `THE KES DOES NOT ANSWER` | no end of a command in 8 s |
| `KES DIAGNOSIS:` with `ROM`, `RAM`, `CTC`, `DMA`, `ALL TOGETHER` | the controller has found an error in itself. The [error status](#29-error-status-of-the-disk-controller) follows |
| `TRANSFER OF THE KES BUFFER`, `DATA OF THE KES`, `TRANSFER COUNTER OF THE KES` | wrong data or a wrong number of bytes between memory and controller |
| `UA 880, OPCODE` | wrong result of this instruction |
| `PORT B OF THE PPI DURING A TRANSFER`, `MASK OF THE PIC DURING A TRANSFER`, `THE CPU COPIES WRONG DATA DURING A TRANSFER OF THE KES` | the controller disturbs the CPU on the bus |

**14 READ FLOPPIES.** The test finds all drives with a readable floppy; the remark shows their names, for example `F1 F3`. It knows the formats with 16 × 256, 5 × 1024 and 8 or 9 × 512 bytes per track, 80 cylinders and two sides. At first the card AFS is tested: register, control line, characters and checksum in a loop. Then for each drive: movement to the first and the last cylinder and to one that does not exist, identification of sectors on side 0, transfers to the buffer of the controller, and reading. `T` reads every fourth cylinder, `T 14` all of them.

An access is repeated up to twice. If this was necessary, the remark shows the number of `RETRIES`. After four errors the test goes on with the next drive.

**15 WRITE TO A FLOPPY.** Asks for the number of the drive and then for confirmation:

| Answer | Effect |
|---|---|
| `YES` | every eighth cylinder is read, written with a pattern, compared, and gets its old contents again |
| `FORMAT` | **all data on the floppy is erased**: 80 cylinders with 16 × 256 bytes are formatted and read. Then as `YES` |
| anything else | `CANCELLED` |

The second part stops at ten cylinders (1, 9, 17 ... 73). At each stop both sides are read, written, compared and written back, so the drive is heard to seek, pause and seek again.

An error or a reset during the test can damage the contents also after `YES`. Use a floppy without important data.

The last part asks to open and close the drive. The controller must report the change with the right drive number. Any key skips this part.

Messages of the tests 14 and 15 contain drive, cylinder and head, for example `F1 CYLINDER 20 HEAD 0 READ ERROR 1000`. The number is the error status.

### 2.9 Error status of the disk controller

The messages of the tests 14, 15 and 1E contain the first two bytes of the error status as one number. Several bits can be set.

| Number | Meaning |
|---|---|
| 0008 | error in the RAM, the counters or the DMA of the controller, or no answer inside it |
| 0010 | error in the ROM of the controller |
| 0040 | wrong type of track when formatting |
| 0080 | end of the disk, or a cylinder that does not exist |
| 0100 | wrong sector format |
| 0200 | diagnostic error |
| 0400 | no index |
| 0800 | wrong function or parameter |
| 1000 | sector not found |
| 2000 | wrong sector address |
| 4000 | drive not ready, or no index with a floppy |
| 8000 | write protection |
| FFFF | error without a reason |

After a diagnostic program the line `STATUS` shows all 12 bytes, beginning with the low byte of this number.

### 2.10 Tests with a person

**21 SCREEN.** Seven pictures. Compare each with its description and answer the question in the last line: `Y` = right, `N` = wrong, `E` = end. At the end a table shows the answers.

| Picture | What must be seen |
|---|---|
| `BASIC FUNCTIONS` | a KGS first shows its own test picture for up to 20 s, see below. Then an inverse title, a line with normal and one with inverse characters, a line with the loaded second character set, and a line with the attributes, each word as it says |
| `FORMAT, CHARACTERS` | 25 lines with 80 characters, each line begins one character later. No character is missing at the edges |
| `ROLLING` | first 30 lines roll upwards in whole lines, then 29 lines smoothly, then ten lines come in at the top. At the end `ROLLING DOWN 1` to `10` stand above the rest of the smooth lines |
| `CURSOR` | two lines of stars that cross each other. The program has also read back 39 positions; wrong ones are printed as `POSITION OF THE CURSOR` and counted as errors |
| `ATTRIBUTES, ERASE` | 16 combinations of the attributes, each as its text says. Below, areas in lines of `#` are erased as the text in them says |
| `GEOMETRY` | the whole screen with squares of the same size, straight lines at the edges |
| `MODE VT52` | the numbers 1 and 2 above each other between two crosses, a line at the top, the rest of a line erased |

**Test picture of the KGS.** The firmware of the card draws a grid of 9 vertical and 6 horizontal lines, with fields in the four intensities and fields with stripes. The second vertical line has seven short marks, each made of two strokes in consecutive lines, the second one character further right. They belong to the test of the split control: when the picture is complete, the card hides it step by step from the bottom to the top, each time up to the next mark, until the text can be seen again.

**22 KEYBOARD.** Shows the code of every key in hexadecimal and, if it can be printed, the character: `61=a`. Function keys give more than one code. ESC pressed twice ends the test.

### 2.11 Tests of the A7100_V30IDE

**31 CLOCK SWITCH.** Measures both clocks and switches 1000 times. The slow clock must be 3.69 MHz ± 2 %, the fast one more than twice as fast. The remark shows both. Messages: `SLOW CLOCK IN 0.01 MHZ`, `THE FAST CLOCK IS NOT FASTER`, `BIT 4 OF PORT A`.

**34 IDE DEVICES.** Looks for both devices, only reading: four registers 2000 times with each clock, identification, and the first 64 sectors with each clock. The remark shows the devices: `D0` = device 0, `D1` = device 1.

| Message | Meaning |
|---|---|
| `REGISTER` | a register does not keep its value |
| `NO IDENTIFICATION: ERROR, STATUS` | the device does not answer the command. High byte: error register, low byte: status register |
| `CANNOT READ A SECTOR: ERROR, STATUS` | the same for a sector |
| `SLOW AND FAST CLOCK GIVE DIFFERENT DATA` | data transfer not reliable at 15 MHz |

A device whose status cannot be read is treated as not present.

## 3. Test plugs

The question `TEST PLUG FITTED (Y/N)?` appears only if test 13, 1B or 1C is selected by its number. Without a plug answer `N`. **Switch the computer off before a plug is fitted or removed.**

| Test | Connector | Connections |
|---|---|---|
| 13 | X5 of the CPU card (Centronics, 25 pins) | 1–10 (/STROBE–/ACK), 2–11 (PDAT1–PBUSY), 4–13 (PDAT3–SELECT), 6–15 (PDAT5–/FAULT), 8–12 (PDAT7–PE) |
| 1B | ASP, V.24 interface S2 (25 pins) | 2–3 (103–104), 4–5 (105–106), 8–20 (109–108), 6–21 (107–140), 18–25 (141–142), 15–17–24 (114–115–113) |
| 1B | ASP, IFSS | transmitter loop to receiver loop, one of them active |
| 1C | ASP, IFSP | A0–S0–D0–D4, A1–S1–D1–D5, A2–S2–D2–D6, A3–S3–D3–D7, A4–S4–SC–DP0, AC–S5 |

For test 1B the clock switch of the interface S2 on the ASP must be in the position "synchronous".

## 4. How the program works

| Subject | Value |
|---|---|
| Program | from 10000 on, about 42 K, stack and variables behind it |
| Control blocks of the disk controller | wake-up block at 01000, the other blocks inside the program |
| Buffers | memory from 20000 on |
| Screen | through the character output of the ROM, always with the slow clock |
| Clock switch | bit 4 of port A of the 8255. Used only if an IDE interface answers |
| Time limits | counter 1 of the 8253, read with the slow clock. If it stands still, the limits end early |
| Non-maskable interrupt | switched off except during the tests of memory with parity and of the parity circuits |

At the end (`E`) the program restores the interrupt vectors and the mask, and returns to the monitor. The memory from 10000 on has lost its contents, below it only the wake-up block at 01000 has changed. The next start from a floppy resets the disk controller.

## 5. What the program cannot find

- Faults that prevent the start: see [Requirements](#11-requirements).
- The graphics of the ABG, apart from what the KGS finds in its self test and shows in its test picture.
- The interfaces TABLE and PRINT of the KGS.
- Winchester drives (AFP) and floppies with 40 cylinders.
- Drivers and connectors of printer and ASP, if no test plugs are used.
- Writing to IDE devices.
- The speed of rotation and the adjustment of a floppy drive.
- The colours, brightness and sharpness of the picture, except by the user in test 21.
