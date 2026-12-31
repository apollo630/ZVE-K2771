# A7100 Confidence Test (ACT) and Monitor Commands - Reference Manual

ROM of the CPU card ZVE K2771 with NEC V30 or Intel 8086, with or without the V30IDE board

| Subject | Valid for |
|---|---|
| ROM | version V2.7 with monitor V1.5 |
| CPU card | ZVE K2771.10 or K2771.50, with one of the [set-ups](#18-set-ups-of-the-cpu-card) described in section 1.8 |
| CPU | NEC V30 or Intel 8086 |
| V30IDE board | clock 3.69 and 15 MHz, IDE interface. Not necessary |
| Memory | memory card without parity with up to 1 MiB, or 1 to 3 cards OPS K3571 |
| Terminal card | ABS K7071, or KGS K7070 with ABG K7072 |
| Disk controller | KES K5170, and up to two IDE devices |
| Keyboard | K7637.9x or K7672 |

The ACT is the self test of the ROM. It runs after every RESET. It tests the CPU card, the memory, the terminal card, the keyboard and the disk controllers, and then starts the operating system.

The examples in this manual show a CPU card with NEC V30 and V30IDE board, if nothing else is said.

This manual explains how to read the screen of the ACT, what every test does, what an error means, and what the ACT cannot find. [Chapter 8](#8-new-monitor-commands) describes the monitor commands that are new or changed compared with the original ROM V1.1.

The source files of the ROM are described in the [README of the ROM](../README.md), the ACT of the original ROM V1.1 in [a7100-act-monitor.md](../../../../original/docs/a7100-act-monitor.md).

**Numbers and units.** Addresses, port numbers and data values are hexadecimal, for example 5AA5. All other numbers are decimal. K = 1024 bytes, MiB = 1,048,576 bytes. Times are typical values.

## 1. Overview

### 1.1 Screen after a successful test

```
A C T - A7100 CONFIDENCE TEST, V2.7 V30IDE VERSION, 2026-12-31
 TEST:                                                        STATUS:
CPU 3.69 MHz   . . . .      NEC V30                             GO
CPU 15.00 MHz  . . . . .    CLOCK SWITCHED                      GO
USART/TIMER    . .                                              GO
KEYBOARD       . . . . .                                        GO
RAM-TEST                    TOTAL MEMORY = 992K
  RAM <= 992K  . . . . . . . .                                  GO
ABS or KGS/ABG . . . . . . . .                                  GO
PIC            . . *. ?.                                        GO
ROMCHECKSUM    .                                                GO
GENERAL        . . . - . . . . .                                GO
STORAGE-DEVICES
  KES          . . . . . . .                                    GO
  :F0:         .                                             NOT READY
  :F1:         .                                             NOT READY
  :F2:         .                                             NOT READY
  :F3:         .                                             NOT READY
  IDE          . .                                              GO
  :I0:         .   PQI IDE DiskOnModule, 125 MiB                GO
  :I1:         .   SanDisk SDCFH-128, 122 MiB                   GO
A C T  SUCCESSFUL...NOW BOOTING SYSTEM
```

While the PIC test waits for a key, its line also shows `KEYS: A=ABORT C=NO BOOT T=TEST`.

### 1.2 How to read a line

Every line belongs to one test. A test consists of several **checks**, which run one after the other. Each check prints one **symbol**, so the first symbol from the left is the result of check 1, the second one the result of check 2, and so on.

Example:

```
KES          . . ? . . . .                                   NOGO <--------
```

The test `KES` has 7 checks. The third symbol is `?`, so check 3 has failed; the other six have passed. The table of the test in [chapter 2](#2-description-of-the-tests) says what check 3 is: the RAM of the disk controller. Because one check has failed, the result of the line is `NOGO`.

In this manual the word *check* always means a position in the line, and *symbol* always means the printed character.

**The symbols**

| Symbol | Meaning |
|---|---|
| `.` | The check has passed. |
| `?` | The check has failed. The only exception is the PIC test: it prints the key that was pressed, and `?` in this place means "no key was pressed". This is not an error, see [PIC](#29-pic). |
| `-` | The check was not made, because it is not possible or not useful in this situation. It counts neither as passed nor as failed. |
| `*` | Only in the PIC test: a character that is printed to test the interrupt of the terminal card. It is not a result. The symbol behind it is the result. |

If a line has fewer symbols than described in chapter 2, the test has ended early: after this error the remaining checks would make no sense.

**The result at the end of the line**

| Result | Meaning |
|---|---|
| `GO` | No check of the line has failed. |
| `NOGO <--------` | At least one check of the line has failed. |
| `NOT READY` | Only for drives: there is no disk in the drive, its door is open, or there is no such drive or IDE device. This is not an error. |
| `NOT FITTED` | Only for `CLOCK SWITCH` and `IDE`: the CPU card has no V30IDE board. This is not an error. |
| `NOT USED` | Only for `CLOCK SWITCH`: the CPU is an 8086, so the V30IDE board stays at the slow clock. This is not an error. |

**Where the symbol `-` can appear**

| Line | Reason |
|---|---|
| `GENERAL`, check 4 | The check needs a memory address where nothing answers. With 992 K of RAM and 32 K of EPROM there is no such address, see [GENERAL](#211-general). |
| `CLOCK SWITCH`, `IDE` | The part is not fitted or not used, see [Set-ups of the CPU card](#18-set-ups-of-the-cpu-card). |
| `KES`, after a `?` | The disk controller did not answer in time. The remaining checks would only wait for it again. |
| `ABS or KGS/ABG`, all 8 checks | Only in [operation from the RAM floppy](#17-operation-from-the-ram-floppy). |

### 1.3 Order and times

The table shows a start without errors at 15 MHz with 992 K of RAM and a KGS.

| Seconds after RESET | What happens | Lines on the screen |
|---|---|---|
| 0 | Tests with the slow clock (3.69 MHz): first 4 K of the RAM, interrupt controller, type of the CPU, clock and timers, V30IDE board, check sum of the EPROMs | stored: title, `CPU 3.69 MHz` |
| about 0.6 | A program in the RAM switches to 15 MHz, waits 0.1 s, and tests whether the CPU card works with this clock. If it does, 15 MHz stays on | stored: `CPU 15.00 MHz` |
| until 2.9 | Wait of 2 s until the keyboard and the cards are ready, then the tests of the USART and the keyboard | stored: `USART/TIMER`, `KEYBOARD` |
| 2.9–3.5 | Long tone. From now on the key BREAK is accepted, see [Keys](#16-keys) | |
| 3.5–6.5 | Time for the operator to press BREAK | |
| 6.6 | Short tone, then the ROM looks for the memory and tests it. With OPS cards the parity test follows | stored: `RAM-TEST`, `PARITY-TEST` |
| 9.4 | Short tone: the memory tests are finished | |
| 9.5 | The terminal card is ready (a KGS needs about 9 s). It is tested, then all stored lines appear at once | all lines up to `ABS or KGS/ABG` |
| 9.7–12.8 | PIC test. It includes 3 s in which the operator can press a key | `PIC` |
| 12.9 | EPROMs, timers, time-out circuit, ports | `ROMCHECKSUM`, `GENERAL` |
| 13.0–13.3 | Disk controller, floppy drives, IDE devices | `STORAGE-DEVICES` |
| 13.5 | Result, then the operating system or the monitor starts | |

The ACT takes longer if the CPU stays at the slow clock, if there is a disk in a floppy drive, or if a test fails and is repeated.

**Why the first lines appear late.** The terminal card needs about 9 s for its own self test and cannot show anything before. The ROM stores its lines in the RAM (00C70–00EFF) until then and prints them together. So the screen shows all lines in the order in which the tests were made. The memory for the lines is large enough for the longest case: 3 OPS cards, and all tests fail and are repeated.

### 1.4 What happens when a test fails

1. A test that has failed at 15 MHz is repeated at once with the slow clock. The result of the repetition is in a second line, which begins with `AT 3.69 MHz`.
2. **The repetition passes:** the part works, but not at 15 MHz. The ROM prints `15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz`, and all following tests run with the slow clock.
3. **The repetition fails, too:** the clock is not the reason. The CPU goes back to 15 MHz for the following tests.
4. In both cases the ACT continues with the next test. At the end the result is NOGO, and no operating system is started.

If the CPU card cannot switch its clock, a failed test is not repeated, and the ACT continues with the next one.

Three lines are not repeated: the two lines `CPU`, because they test the clock itself, and the line `ABS or KGS/ABG`, because the terminal card can be tested only once after a RESET.

Example: a memory card that is too slow for 15 MHz.

```
RAM-TEST                    TOTAL MEMORY = 992K
  RAM <= 992K  . . . . ? . . .                                 NOGO <--------
    FIRST ERROR AT 8000:1000: BA34 WRITTEN, BA35 READ
  AT 3.69 MHz               TOTAL MEMORY = 992K
  RAM <= 992K  . . . . . . . .                                  GO
  15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz
```

**Repetition of the timer tests.** At 15 MHz the read and write pulses for the port chips are very short. So a single access to the timer chip PIT 8253 could fail although the chip is good. Therefore every check that uses the timers is repeated with the same clock if it fails: up to 99 times at 15 MHz, up to 9 times with the slow clock. If one repetition passes, the check has passed, the result is `GO`, and the system is started as usual. An additional line below the test says that this has happened:

| Message | Lines | Meaning |
|---|---|---|
| `TIMERS DISAGREED (9830 1229 14023), REPETITIONS: 1` | `CPU`, `USART/TIMER`, `GENERAL` | The three timers did not give the same time when the clock was measured, see [How the clock is measured](#21-tests-before-the-first-line). The numbers in brackets are the counts of the timers 0, 1 and 2 in the last bad measurement. Timers 0 and 2 should have the same number, timer 1 one eighth of it. At 15 MHz the correct numbers are 9830, 1229 and 9830. In this example timer 2 was wrong. |
| `TIMER INTERRUPT, REPETITIONS: 1` | `PIC` | The interrupt of timer 0 did not come at first (check 1). |
| `TIME-OUT TEST, REPETITIONS: 1` | `GENERAL` | The measured time of the time-out was wrong at first (check 4 or 5). |

`REPETITIONS: 1` means that the first repetition was good. If all repetitions fail, the check has failed, and the line ends with `NOGO`. A message that appears now and then is harmless. If it appears at every start, the timer chip works at its limit. A faster type with the same pins, for example the 82C54-2, has a larger reserve.

The time limits of the ROM and the clock of the keyboard interface are protected in a similar way: the ROM starts timer 1 again if it has stopped or gives an impossible value, and it checks timer 2 after loading it for the USART. There is no message for this.

Some errors are so serious that the ACT cannot continue. They are signalled with tones and lamps, see [Fatal errors](#3-fatal-errors).

### 1.5 Result of the ACT

The last line shows the result and what the computer does next.

| Message | Meaning | Next step |
|---|---|---|
| `A C T  SUCCESSFUL...NOW BOOTING SYSTEM` | All tests have passed, and at least one floppy drive or IDE device is ready. | The first floppy with a boot label is started. If there is none, a countdown of 5 s follows, then the system on the IDE device is started. |
| `A C T  SUCCESSFUL...NOW BOOTING A SYSTEM called "TEST"` | The same, after the key `T`. | The same, but the file `test` is started. |
| `A C T  COMPLETE...GO AND EXIT TO MONITOR` | All tests have passed, and the key `C` was pressed. | Monitor |
| `A C T  COMPLETE...NOGO AND EXIT TO MONITOR` | At least one test has failed, or no drive or IDE device is ready. | Monitor |
| `A C T  ABORTED...AND EXIT TO MONITOR` | The ACT was ended early: with the key `A`, or with BREAK after the long tone. The remaining tests were not made. | Monitor |
| `<** INTERRUPTED **>` | BREAK was pressed during the PIC test or later. | Monitor |

A floppy disk that cannot be read gives `NOGO` in the line of its drive, but it does not change the result of the ACT.

The monitor starts with the message `MONITOR  A 7100, V1.5`. V1.5 is the version of the monitor, V2.7 the version of the complete ROM.

### 1.6 Keys

| When | Key | Effect |
|---|---|---|
| from the beginning of the long tone until 3 s after its end | BREAK | The RAM test is left out, and the ACT ends after the PIC test. This is useful after a program has crashed: its memory contents are still there and can be examined with the monitor. Only the RAM 00000–00FFF has been changed by the ACT. |
| PIC test, for 3 s | `A` | Abort: end the ACT and go to the monitor. |
| | `C` | Make all tests, then go to the monitor instead of starting a system. |
| | `T` | Make all tests, then start the file `test` instead of the operating system. |
| | blank | Keyboard test: the PIC test is repeated and shows every key that is pressed. Any key other than blank ends the repetition and then has its normal effect. |
| | any other key, or no key | Make all tests, then start the operating system. |
| from the PIC test on | BREAK | Stop the ACT at once and go to the monitor. |

### 1.7 Operation from the RAM floppy

The *RAM floppy* is a boot floppy that contains a copy of the ROM. It loads the copy into the RAM and runs it there. In this way a version of the ROM can be tried without programming EPROMs. The ACT makes the same tests, with these differences:

| Subject | Difference |
|---|---|
| Title | It contains `V2.7 V30IDE FROM RAM` instead of `V2.7 V30IDE VERSION`. |
| RAM-TEST | The copy of the ROM occupies the RAM from F0000 to F7FFF. This part is not tested, so the screen shows `960K` instead of `992K`. |
| ABS or KGS/ABG | All 8 symbols are `-`. The terminal card can be tested only once after a RESET, and the ROM in the EPROMs has done this before the floppy was started. |
| ROMCHECKSUM and the lines `CPU` | They test the EPROMs on the CPU card, not the copy in the RAM. The copy is checked by the program that loads it. |
| Floppy drives | The drive with the RAM floppy shows `NO BOOT LABEL`. So the ACT does not start the RAM floppy again. |

### 1.8 Set-ups of the CPU card

The ROM finds out at the start which CPU is fitted and whether the V30IDE board is there. No jumper has to be set.

| CPU | V30IDE board | Clock on the screen | Clock switch on the screen | Line `IDE` |
|---|---|---|---|---|
| V30 | yes | 3.69 MHz, then 15 MHz | `CLOCK SWITCHED` in the line `CPU 15.00 MHz` | tested |
| 8086 | yes | 3.69 MHz | line `CLOCK SWITCH` with `15 MHz ONLY WITH A V30` and `NOT USED` | tested |
| V30 or 8086 | no | 4.91 or 4.92 MHz | line `CLOCK SWITCH` with `NOT FITTED` | `NOT FITTED` |

Start of the ACT with an 8086 and three OPS cards on a CPU card without the V30IDE board:

```
CPU 4.92 MHz   . . . .      INTEL 8086                          GO
CLOCK SWITCH   -                                             NOT FITTED
USART/TIMER    . .                                              GO
...
  IDE          -                                             NOT FITTED
```

With an 8086 and the V30IDE board the second line is:

```
CLOCK SWITCH   -            15 MHz ONLY WITH A V30           NOT USED
```

**How the V30IDE board is recognised.** The clock after RESET is 3.69 MHz with the V30IDE board, and 4.92 MHz with the original clock generator of the ZVE.

1. If the measured clock is not between 4.30 and 5.40 MHz, the board is there.
2. If the clock is in this range, the ROM reads the control register of the IDE interface twice. If the interface answers both times, the board is there, or another board with the same interface.
3. Otherwise there is no board. The ROM also assumes this if the clock is in this range and timer 0 is defective, because timer 0 is needed for step 2.

So a defective IDE interface on the V30IDE board is not taken for a missing one: its clock of 3.69 MHz shows that the board is there, and the line `IDE` ends with `NOGO`.

**Effects**

- *8086:* the CPU stays at the slow clock, because an 8086 cannot work at 15 MHz. All tests are the same as with a V30.
- *No V30IDE board:* the ROM never uses the bit of the clock switch. Port A of the PPI, which also reads the status signals of the printer, always stays an input.
- The result of the ACT does not depend on the lines `NOT FITTED` and `NOT USED`. Without the IDE interface a system can only be started from a floppy.
- An operating system can need a V30, whatever the ROM does.

## 2. Description of the tests

Each section shows the line of a test without errors, then the checks in the order of the symbols. The column "`?` means" names the part that is probably defective.

### 2.1 Tests before the first line

These tests run directly after RESET with the slow clock. They have no line of their own on the screen.

1. **Ports.** The port chip PPI 8255A is set up: port A as input, ports B and C as outputs. This also switches off the non-maskable interrupt (NMI). RESET selects the slow clock.
2. **RAM 00000–00FFF.** The ROM needs this part of the RAM for its variables and its stack. It is tested without using any RAM, and its contents are kept.
   - Data: the values A55A and 5AA5 are written to every word and read back, first at the address 00400, then at all others.
   - Address lines A1 to A11: 5555 is written to the address 0, then AAAA to the addresses 2, 4, 8 … 800. If the word at the address 0 changes, two addresses lead to the same memory cell, and an address line is defective.
   - Address lines A12 to A19: the same with the addresses 01000, 02000, 04000 … 80000.
   - An error here is a [fatal error](#3-fatal-errors), because the ROM cannot work without this RAM.
3. **Interrupt controller.** The PIC 8259A is set up, and all interrupts are switched off.
4. **Type of the CPU.** The ROM recognises the CPU by the instruction `MUL`: after the multiplication 40 × 40 the zero flag of the 8086 is 0, but the V30 leaves this flag unchanged.
5. **Clock and timers.** The ROM measures the clock of the CPU with the three timers of the PIT 8253, see below. An error of timer 1 or timer 2 is a fatal error: timer 1 is needed for all waiting times, and timer 2 for the connection to the keyboard.
6. **V30IDE board.** The ROM looks for the board, see [Set-ups of the CPU card](#18-set-ups-of-the-cpu-card). If a program has started the ROM at 15 MHz without a RESET, the ROM switches to the slow clock and measures again.

**How the clock is measured.** The CPU executes the same short program twice. In the first run it shifts a register 600 times by 55 bits, in the second run 600 times by 255 bits. An 8086 needs more clocks for each bit, so it shifts by 5 and by 55 bits. The second run takes exactly 120,000 clocks more. Everything else, for example the time for the memory accesses, is the same in both runs and cancels out. All three timers measure the time of both runs. At the end of a run the ROM latches the value of one timer and reads it before it latches the next one, because the PIT 8253 holds only one latched value at a time. The short delays between the timers are also the same in both runs.

- Clock in MHz = 120,000 / (time of the second run − time of the first run, in µs). The times of timer 2 are used, or those of timer 0 if timer 2 is defective.
- The three timers must give the same time, apart from small tolerances: timers 0 and 2 count with 1.2288 MHz and may differ by 6 counts. Timer 1 counts with 153.6 kHz, so it is less precise. It may differ from the others by 5 of its own counts.
- If one timer differs from the two others, the measurement is repeated up to 99 times (9 times with the slow clock), see [What happens when a test fails](#14-what-happens-when-a-test-fails). If the difference remains, this timer is reported as defective.
- All three timers get their clock from the same crystal. If the frequency of this crystal is wrong, the timers still agree with each other, but the measured clock of the CPU is wrong.

### 2.2 CPU, slow clock

`CPU 3.69 MHz   . . . .      NEC V30`

The line shows the measured clock and the type of the CPU.

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The CPU executes instructions. Its type is shown on the right: `NEC V30` or `INTEL 8086`. | Does not appear. |
| 2 | The RAM 00000–00FFF works. | Does not appear: an error of this RAM is a [fatal error](#3-fatal-errors) and ends the ACT before. |
| 3 | Timer 0 agrees with the other timers, and the slow clock is between 3.30 and 5.40 MHz. | Timer 0 is defective, or the slow clock is wrong. The V30IDE board supplies 3.69 MHz, the original clock generator of the ZVE 4.92 MHz. |
| 4 | The check sum of the EPROMs is correct, see [ROMCHECKSUM](#210-romchecksum). | An EPROM is defective, wrongly programmed, or in the wrong socket. |

For the next test the ROM keeps the check sums of the four single EPROMs.

Without the V30IDE board the line begins with `CPU 4.92 MHz` or `CPU 4.91 MHz`. Both are correct: the exact clock is about 4.915 MHz, and the tolerance of the crystals decides how it is rounded.

### 2.3 CPU, 15 MHz

`CPU 15.00 MHz  . . . . .    CLOCK SWITCHED`

This test decides whether the CPU continues at 15 MHz. It is made only with a V30 and the V30IDE board. Otherwise a line `CLOCK SWITCH` appears in its place, see [Set-ups of the CPU card](#18-set-ups-of-the-cpu-card). The EPROMs could be too slow for this clock, and then the CPU would read wrong instructions from them. Therefore the ROM copies the test program to the RAM and runs it there. The program waits 0.1 s after the switch before it starts with the checks. The clock is switched with bit 4 of port A of the PPI (0 = 15 MHz, 1 = slow clock).

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The switch bit of port A changes from 1 to 0. | The PPI or the clock switch on the V30IDE board is defective. |
| 2 | The measured clock is at least 7.50 MHz, and the three timers agree. | The text on the right shows the reason. `EXPECTED AT LEAST 7.50 MHz`: the clock has not changed although the switch bit has, or the oscillator for the fast clock has a wrong frequency. `TIMERS DISAGREE`: the clock is correct, but one timer does not agree with the others. |
| 3 | The four EPROMs are read 4 times. Each time their check sums are the same as with the slow clock. | An EPROM is too slow for 15 MHz. |
| 4 | 64 blocks of 256 bytes (every second one) are copied from the EPROMs to the RAM and compared with the EPROMs. | The EPROMs or the RAM are too slow for 15 MHz. |
| 5 | 256 different values are written to the mask register of the PIC and to port B of the PPI, and read back. | The PIC or the PPI is too slow for 15 MHz. |

The line begins with the clock that was measured after switching. If the clock has not changed, the line begins with `CPU 3.69 MHz` for a second time. The ROM does not expect exactly 15 MHz: every clock from 7.50 to 500 MHz is accepted.

| Text | Meaning |
|---|---|
| `CLOCK SWITCHED` | All checks have passed. The CPU continues at 15 MHz. |
| `STAYING AT 3.69 MHz` | At least one of the checks 1, 3, 4 and 5 has failed. The CPU goes back to the slow clock and stays there for the rest of the ACT. |
| `EXPECTED AT LEAST 7.50 MHz` | Only check 2 has failed, because the clock is too slow. The switch goes back to the position for the slow clock. |
| `TIMERS DISAGREE` | Only check 2 has failed, because the timers have not agreed in any of the 100 measurements. The CPU continues at 15 MHz. |

If the RAM is much too slow for 15 MHz, the test program itself crashes. Then the computer stops here, without a tone and without a message.

### 2.4 USART/TIMER

`USART/TIMER    . .`

The USART 8251A is the serial interface to the keyboard. Timer 2 supplies its clock (9600 baud).

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The USART is reset and set to 9600 baud, 8 data bits, no parity, 2 stop bits. Then its output is connected to its own input (test loop, switched on with the signal RTS), and it sends the value 55. The value must be sent within 20 ms, and the USART must not report a parity, overrun or framing error. | The USART is defective or gets no clock. |
| 2 | Timer 2 agrees with the other timers. | Timer 2 of the PIT is defective. |

The ROM does not compare the received value with the one that was sent.

### 2.5 KEYBOARD

`KEYBOARD       . . . . .`

Two types of keyboard are possible, and the ROM finds out which one is connected. The test loop of the USART test helps here: while it is on, the line to the keyboard is interrupted for a short time. The K7637.9x takes this as a reset and answers with the values FF and 11. The K7672 does not answer.

| Step | K7637.9x | K7672 |
|---|---|---|
| Reset | was made by the interrupted line. FF and 11 arrive within 1 s each | nothing arrives for 1 s. The ROM sends `ESC c`, the keyboard answers with 11 within 2 s |
| Question for the status | the ROM sends `R` | the ROM sends `ESC [ 5 n` |
| Answer | FF, then `ESC [ 0 n` | `ESC [ 0 n` = no error, `ESC [ 3 n` = error |

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The self test of the keyboard has passed: its answer contains `0`. | The keyboard has found an error in itself, or its answer is missing. |
| 2 | The keyboard reports that it is ready (value 11). | The keyboard is not ready. |
| 3 | The ROM can send all characters: each time the USART is ready to send within 20 ms. | The USART is defective. |
| 4 | All expected characters arrive in time. The limit is 100 ms for each one if the table above gives no other time. | The keyboard is not connected or does not answer. |
| 5 | All other received characters have the expected value. | An unknown keyboard is connected, or the line is disturbed. |

Without a keyboard the line is `KEYBOARD       ? ? . ? ?`, because a missing character also counts as a wrong one.

### 2.6 RAM-TEST

```
RAM-TEST                    TOTAL MEMORY = 992K
  RAM <= 992K  . . . . . . . .                                  GO
```

This test has three stages: the ROM finds out how much memory the computer has, tests all of it, and shows the result for each region of 128 K. A short tone marks the beginning and another one the end.

**Stage 1: How much memory is there?**

- *Type of the memory card.* An OPS card has a parity error register (PER), which can be read at one of the ports 00, 02, 40 and 42. If one of these ports answers like a PER, the ROM assumes OPS cards. If none does, it assumes memory without parity.
- *Size of the memory.* The ROM goes through the address space in blocks of 16 K, from 04000 up to the beginning of the EPROMs at F8000. At the first address of the block it writes two different values (5AA5 and A55A) to two neighbouring words, reads them back, and then restores the old contents. If both values are read back correctly, the block contains memory. If not, the ROM tries the same at three more addresses, spread over the block. Only if all four attempts fail, there is no memory in this block. In this way a single defective memory cell does not make a whole block disappear.
- The search ends at the first block without memory. The memory below this block is the `TOTAL MEMORY`. Memory behind a gap is not found.

**Stage 2: Test of the memory.** All memory from the address 01000 to the end is tested in three parts:

| Part | What the ROM does | Which errors it finds |
|---|---|---|
| 1. Copying | It fills the block 04000–07FFF with 8192 different values (1234, then always 6F35 more) and checks them. Then it copies this block to the memory before it, and from each block to the next one until the end of the memory. The copies are made with `REP MOVSW`, the fastest memory access of the CPU. At the end each block is compared with its neighbour. | Defective address lines inside a block, and memory that is too slow for fast accesses. |
| 2. Single bytes | In each block, 64 words are written in two steps: first only the low byte, then only the high byte. Then both bytes are read one by one. | Writing or reading one byte of a word affects the other byte. |
| 3. Fixed values | It fills the complete memory with A55A. Then it goes through all blocks: each one must still contain A55A, is filled with 5AA5 and checked again. | Bits that are always 0 or always 1. It also finds two blocks that share the same memory cells because of a defective address line: writing to the first block then changes the second one before its turn. |

After the test the memory contains the value 5AA5, as with the original ROM. The test of 992 K takes 2.8 s at 15 MHz.

**Stage 3: Result.** The checks of this test are regions of the memory. A symbol `?` means that at least one error was found in its region.

| Line | When it appears | Meaning of the symbols |
|---|---|---|
| `RAM <= 992K` | Memory without parity. The number is the end of the memory. | One symbol for each region of 128 K: symbol 1 for 00000–1FFFF, symbol 2 for 20000–3FFFF, and so on. With 992 K the last region has only 96 K (E0000–F7FFF). |
| `OPS <= 256K`, `OPS <= 512K`, `OPS <= 768K` | OPS cards. There is one line for each card of 256 K. | Two symbols, one for each half (128 K) of the card. If a half of a card is missing, its symbol is `?`. |

**Error message.** If there are errors, one more line shows the first one:

`FIRST ERROR AT 2000:3456: A55A WRITTEN, A55B READ`

- The address is given as segment:offset. 2000:3456 is the address 23456.
- The two values are the one that was written and the one that was read. Compare them digit by digit. If the two right digits differ, the error is in the low byte (chip U5 of the memory card A7100_SRAM). If the two left digits differ, it is in the high byte (chip U6).
- For this message the ROM reads the memory cell once more. **If both values are equal, the second reading was correct.** Such an error comes and goes. Typical reasons are a bad contact, a weak supply voltage, or memory that is slightly too slow.

### 2.7 PARITY-TEST

```
PARITY-TEST    . . . .                                          GO
  OPS PER 00   . .                                              GO
  OPS PER 02   . .                                              GO
```

This test is made only with OPS cards. Memory without parity has nothing to test here, so the lines are missing.

**Background.** An OPS card stores an additional parity bit with every byte. When a byte is read, the card checks whether the parity bit still fits. If it does not, the card reports a parity error in two ways: it clears a bit in its parity error register PER (bit 0 for the low byte, bit 1 for the high byte), and it requests a non-maskable interrupt (NMI). For test purposes the card can be told to use the wrong parity (write 0 to the PER). Writing 1 selects the correct parity again and clears the error.

**Line `PARITY-TEST`:** did the cards report a parity error during the RAM test?

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The PER at the port 00 shows no error. | The card with this PER has reported a parity error during the RAM test. |
| 2 | The same for the port 02. | The same for this card. |
| 3 | The same for the port 40. | The same for this card. |
| 4 | The same for the port 42. | The same for this card. |

If there is no card at a port, its symbol is `.`.

**Lines `OPS PER xx`:** can the card detect a parity error? The ROM makes such an error on purpose. There is one line for each card. xx is the port of the PER that has reported the error, so the line also shows which port the card uses. The cards may use the four ports in any order.

| Check | What is tested | `?` means |
|---|---|---|
| 1 | A memory cell in the middle of the card is read with the wrong parity. A PER must show the error. | No PER has reported the error. The line then begins with `OPS PER ??`, and both symbols are `?`. The parity circuit of the card is defective. |
| 2 | The same reading is repeated with the NMI switched on. The NMI must reach the CPU. | The card has detected the error, but the interrupt did not reach the CPU. |

The message `TWO OPS CARDS HAVE THE SAME PER ADDRESS` means that two cards use the same port. The jumpers of one of the cards must be changed.

### 2.8 ABS or KGS/ABG

`ABS or KGS/ABG . . . . . . . .`

This test checks the terminal card and the connection between it and the CPU. The terminal card is either an ABS or a KGS with the graphics card ABG. It has its own processor, its own EPROMs and its own self test after RESET. The CPU exchanges bytes with it over the data port 0202 and reads its state from the status port 0200:

| Signal | Meaning |
|---|---|
| OBF (output buffer full) | The card has sent a byte that the CPU has not read yet. |
| IBF (input buffer full) | The card has not taken the last byte of the CPU yet. |
| INT | The card requests an interrupt. |
| ERR | The card reports an error. |

**How the test works.** First the ROM waits until the terminal card has finished its own self test, at most 20 s. Then the ROM and the card go through a fixed sequence, which is described in section 3.2.2 of the KGS manual. The card has 200 ms for each step.

1. The card has sent a first byte, so OBF must be 1. INT and ERR must be 0. The ROM reads the byte without using its value. After this OBF must be 0.
2. The ROM sends the value AA. The card must answer with 55.
3. The ROM sends the value 55. The card must set INT and ERR. The ROM clears both signals.
4. The card sends the results of its own self test as one byte.

The first three symbols show what the card has found in its own self test. The other five show errors that the ROM or the card has found during the sequence above.

| Check | What is tested | `?` means |
|---|---|---|
| 1 | Result of the card: the graphics card ABG. Only with a KGS. | The KGS has found that the ABG is missing or defective. |
| 2 | Result of the card: the check sum of the EPROMs on the terminal card. | The check sum is wrong. An EPROM of the terminal card is defective. The EPROMs of the CPU card are not meant. |
| 3 | Result of the card: all other parts of its self test. With a KGS these are its RAM, its serial interface SIO, its timer chip CTC, and the copying of its program from the EPROM to the RAM. | The terminal card has found an error in one of these parts, so the card itself is defective. It does not report which part. |
| 4 | The values that the CPU and the card exchange are correct. | Wrong data between the CPU and the terminal card. |
| 5 | The signal ERR: it is 0 at the beginning, and the card can set it. | ERR is defective. |
| 6 | The signal INT: it is 0 at the beginning, and the card can set it. | INT is defective. |
| 7 | The signal IBF: the card takes every byte in time. | IBF is defective, or the card does not react. |
| 8 | The signal OBF: it appears when the card sends a byte and disappears when the CPU has read it. | OBF is defective, or the card does not answer. |

**Errors 4 and 7.** Without correct data or with a defective IBF, no message could appear on the screen. Therefore these two errors are normally signalled with tones, see [Fatal errors](#3-fatal-errors). The symbol `?` appears for them only if the card has not sent a first byte (OBF was 0 at the beginning).

**KGS without ABG.** The KGS tests the ABG only if its switch S3/4 is OFF (factory setting). If S3/4 is ON, check 1 always passes, even if the ABG is missing. The KGS needs the ABG for the picture and for scrolling, therefore operation without an ABG is not supported.

**Start of the ACT without a RESET.** If a program has started the ACT, the terminal card had no RESET and does not take part in the sequence. The ROM recognises this because OBF is 0 at the beginning. The test values can then appear as characters on the screen. The ACT continues.

### 2.9 PIC

`PIC            . . *. ?.`

This test checks whether interrupts reach the CPU. The interrupt controller PIC 8259A collects the interrupt requests of the cards on its inputs IR0 to IR7 and passes them to the CPU. The test uses three of these inputs: IR2 (timer 0), IR7 (terminal card) and IR6 (keyboard).

Before the first check the ROM writes the value B9 to the mask register of the PIC and reads it back. If the value is wrong, the PIC itself is defective: the line is `PIC            ?`, and the test ends.

This line contains two characters more than there are checks. It is read as follows:

| Place in the line | Example | Meaning |
|---|---|---|
| 1st character | `.` | Result of check 1 |
| 2nd character | `.` | Result of check 2 |
| 3rd character | `*` | Test character, printed to make the terminal card request an interrupt |
| 4th character | `.` | Result of check 3 |
| 5th character | `?` | The key that was pressed, or `?` if no key was pressed within 3 s |
| 6th character | `.` | Result of check 4, always `.` |

| Check | What is tested | `?` means |
|---|---|---|
| 1 | Interrupt IR2: timer 0 is started and requests an interrupt after 0.4 ms. It must reach the CPU within 20 ms. | The PIC or timer 0 is defective, or the connection between them is interrupted. |
| 2 | The terminal card sets its signal INT within 200 ms after it has received a character. The CPU reads this signal from the status port, without an interrupt. | The terminal card does not request interrupts. |
| 3 | Interrupt IR7: the ROM prints the character `*`. The interrupt of the terminal card must reach the CPU within 100 ms. | If check 2 has passed, the card makes the request, but it does not reach the CPU. The interrupt line is interrupted, or the PIC is defective. |
| 4 | Interrupt IR6: the ROM waits 3 s for a key. If a key is pressed, the keyboard interrupt reaches the CPU, and the key is shown. | Does not appear. The ROM cannot know whether nobody has pressed a key or the interrupt does not work. |

Examples of lines without an error:

| Line | Meaning |
|---|---|
| `PIC            . . *. ?.` | No key was pressed. |
| `PIC            . . *. C.` | The key `C` was pressed, and the keyboard interrupt works. |
| `PIC            . . *.` | Check 4 was left out, because BREAK was pressed at the start. |

To test the keyboard interrupt, press a key during the 3 s. If it does not appear in the line, the interrupt does not work. The keys that control the ACT are described in [section 1.6](#16-keys).

### 2.10 ROMCHECKSUM

`ROMCHECKSUM    .`

This test has one check: the contents of the four EPROMs on the CPU card are correct. The ROM adds all bytes at even addresses from F8000 to FFFFD, and separately all bytes at odd addresses. Each of the two sums is reduced to 8 bits. Both must be equal to the check word that is stored at FFFFE. The original ROM uses the same method.

If the check sum is wrong, the ROM looks for the defective EPROM and shows its number:

`ROMCHECKSUM    ?            EPROM 262`

This is possible because every single EPROM also has a check sum of its own, which must end with 00.

| EPROM | Socket | Contents |
|---|---|---|
| 262 | CGCL | F8000–FBFFF, even addresses |
| 260 | AWCL | F8000–FBFFF, odd addresses |
| 261 | BOCL | FC000–FFFFF, even addresses |
| 259 | AHCL | FC000–FFFFF, odd addresses |

The same check is already made at the start with the slow clock (`CPU 3.69 MHz`, check 4). Here it is repeated with the clock that is used for the rest of the operation, normally 15 MHz.

### 2.11 GENERAL

`GENERAL        . . . - . . . . .`

This test checks the timers, the time-out circuit and the port chip of the CPU card.

| Check | What is tested | `?` means |
|---|---|---|
| 1 | Timer 0 agrees with the other timers, and the clock of the CPU fits to the selected clock: 3.30 to 5.40 MHz for the slow one, at least 7.50 MHz for the fast one. | Timer 0 is defective, or the clock of the CPU is wrong. |
| 2 | Timer 1 agrees with the other timers. | Timer 1 is defective. |
| 3 | Timer 2 agrees with the other timers. | Timer 2 is defective. |
| 4 | Time-out of a memory access, see below. `-` if the memory reaches up to the EPROMs. | The time-out does not come after the correct time, or something answers at an address that should be free. |
| 5 | Time-out of a port access, see below. | The same for the port FFFF. |
| 6 | Port A of the PPI: bits 6 and 7 must be 1. They are signals of the dual port memory ZPS, which is not used with this ROM. | The PPI is defective, or a ZPS is connected. |
| 7 | Port B of the PPI: the value 55 is written and read back. | The PPI is defective. |
| 8 | Port B of the PPI: the value AA is written and read back. | The PPI is defective. |
| 9 | Port C of the PPI: bits 4 to 7 must be 0 after the PPI has been set up again. Then bit 4 is set to 1 and read back. | The PPI is defective. |

**What the time-out is.** When the CPU reads from an address or a port, it waits until the memory or the card answers. If there is no memory or no card at this address, no answer would ever come, and the CPU would wait forever. Therefore a circuit on the CPU card ends such an access after about 10 ms. Checks 4 and 5 read from a place where nothing answers and measure how long it takes. The time must be between 6.7 and 15 ms.

- Check 4 reads the first memory address behind the RAM.
- Check 5 reads the port FFFF.

**Why check 4 shows `-` with 992 K.** The RAM ends at F7FFF, and the EPROMs begin at F8000. So every memory address gives an answer, and there is no address to test the time-out with. This does not matter in practice, because with this memory a memory access without an answer cannot happen. The time-out circuit itself (monoflop 74LS123) is the same for memory and ports, and check 5 tests it. With OPS cards there are free addresses behind the RAM, so check 4 is made and shows `.` or `?`.

**Printer port.** Port B is also the data output of the printer port, so the values 55 and AA appear there for a short time. A printer does not print them, because the strobe signal is not given.

### 2.12 STORAGE-DEVICES: KES

`KES          . . . . . . .`

This test checks the disk controller KES. The KES has its own processor and can test itself. The ROM starts these tests and reads the results.

| Check | What is tested | Time limit | `?` means |
|---|---|---|---|
| 1 | The KES is there and answers: the ROM resets it, prepares its control blocks in the RAM and starts it. The KES must report that it is ready (BUSY = 0). | 1 s | The KES is missing, has a wrong address, or is defective. The test ends. |
| 2 | Self test of the KES: check sum of its EPROM. | 5 s | The EPROM of the KES is defective. |
| 3 | Self test of the KES: its RAM. | 5 s | The RAM of the KES is defective. |
| 4 | Self test of the KES: its timer chip CTC. | 5 s | The CTC of the KES is defective. |
| 5 | Self test of the KES: its DMA chip, which transfers the data. | 5 s | The DMA chip of the KES is defective. |
| 6 | Interrupt IR5: the KES requests it at the end of a command, and it must reach the CPU. | 20 ms after the command | The interrupt line of the KES or the PIC is defective. |
| 7 | Data transfer: 4 K with 2048 different values are sent from the RAM to the buffer of the KES. Then they are sent back to another place in the RAM and compared. | 5 s for each direction | Data are changed on the way, or the transfer does not work. |

If the KES does not answer within the time limit of the checks 2 to 7, this check fails, and the symbols of all remaining checks are `-`.

After an error the test is repeated with the slow clock. If it fails again, the next line shows the error codes, and the floppy drives are not tested:

```
  KES          . ? - - - - -                                   NOGO <--------
  AT 3.69 MHz  . ? - - - - -                                   NOGO <--------
    ROM FF
```

In this example the KES did not answer after the start of check 2.

| Code | Check | Meaning |
|---|---|---|
| `ROM`, `RAM`, `CTC`, `DMA` with a number | 2, 3, 4, 5 | Error code of the KES. The codes are listed in section 3.2.3 of the KES manual. The code of `RAM` has 4 digits. `FF` = the KES did not answer, or it reported an error without a code. |
| `INT` | 6 | `FF` = no interrupt. Any other value is the status that the KES reported after the command. |
| `TRF` (transfer) | 7 | `FF` = the data were wrong, or the KES did not answer. Any other value is the status that the KES reported after the command. |

### 2.13 Floppy drives

`:F0:         .                                             NOT READY`, and the same for `:F1:` to `:F3:`

This test finds out which drives contain a disk and whether the disk can be booted. Each line has one check: the first 128 bytes of track 0 can be read. The ROM resets the KES and tries to read them as from a 5.25 inch disk, then as from an 8 inch disk. It makes up to 3 attempts. If this works, it looks for the boot label.

| Symbol and text | Result | Meaning |
|---|---|---|
| `.` | `NOT READY` | There is no disk in the drive, its door is open, or there is no such drive. This is not an error. |
| `.   NAME` | `GO` | The disk has a valid boot label, so it can be booted. The name in the label is shown (up to 10 characters). |
| `.   SCP OR CP/K` | `GO` | The disk has a valid boot label and begins with a program file. The start disks of these two systems are made in this way. |
| `.   NO BOOT LABEL` | `GO` | The disk can be read, but it is not marked as bootable. It is skipped when a system is started. |
| `?` | `NOGO` | The drive is ready, but the disk cannot be read. This does not change the result of the ACT. |

The ROM only reads the disk and never writes to it.

**Boot label.** Bootable disks of the A7100 have a volume label in the iRMX format. The ROM reads two fields of it, the flags and the block size. The place of these fields depends on the first byte of the disk:

| First byte of the disk | Kind of disk | Name | Flags (1 byte) | Block size (2 bytes, low byte first) |
|---|---|---|---|---|
| not 01 | loader of a system, for example MUTOS | 180–189 | 18A | 19C–19D |
| 01 | program file: start disk of SCP 1700 or CP/K | none, the line shows `SCP OR CP/K` | 0B | 1D–1E |

The numbers in the last three columns are hexadecimal byte positions, counted from the beginning of the disk. The label is valid if both conditions are met:

1. **Flags:** bit 0 is 1 (the label is valid), and the bits 4 to 7 are 0 (not used). The bits 1 to 3 describe the format: MFM, two sides, 5.25 inch.
2. **Block size:** the value is 128 or 256.

This has the following consequences:

- An empty disk (all bytes 00 or E5) and a disk that contains only files have no label. The line shows `NO BOOT LABEL`, and the ROM continues with the next drive.
- A valid label only says that the disk was marked as bootable. The ROM does not check whether the loader on the disk works.
- The original ROM uses bit 0 of the flags only to decide whether the format can be taken from the label. It boots from the first drive with a readable disk, with or without a label.
- The monitor command `B :F3:` boots a disk even if it has no label.
- The RAM floppy has bit 4 of the flags set on purpose. The original ROM ignores this bit and boots the disk. This ROM finds no valid label and does not start it again.

### 2.14 IDE

```
  IDE          . .                                              GO
  :I0:         .   PQI IDE DiskOnModule, 125 MiB                GO
  :I1:         .                                             NOT READY
```

This test checks the IDE interface of the V30IDE board and finds out which devices are connected. Without the board the line is `IDE          -` with the result `NOT FITTED`, and the lines of the devices are missing. `:I0:` is the master, `:I1:` the slave.

**Line `IDE`:** the interface

| Check | What is tested | `?` means |
|---|---|---|
| 1 | The V30IDE board answers when the control register at the port E02C is read. | The board does not answer, and the time-out has ended the access after about 10 ms. The test ends, and the lines of the devices are missing. |
| 2 | Both devices get a reset of 1 ms. After it they must become ready within 10 s. | At least one device still reports that it is busy, or no device answers at all. |

**Lines `:I0:` and `:I1:`:** the devices

These lines only give information, so their symbol is always `.`. If a device was found, its name (up to 28 characters) and its size follow, and the result is `GO`. If not, the result is `NOT READY`, which is not an error.

A device is found in two steps:

1. If the status register reads FF for 0.5 s, there is no device.
2. Otherwise the values 55 and AA are written to two registers of the device and read back, and the device must answer the command IDENTIFY with 512 bytes of data. This second step is necessary because a master can answer in place of a missing slave.

The size is calculated from the number of sectors that IDENTIFY reports for LBA: sectors / 2048 = size in MiB (1,048,576 bytes). Manufacturers usually count in MB (1,000,000 bytes), so the number on the device is higher. The ACT reads no sector of the device and writes nothing to it.

**Line `NO DEVICE IS READY`** with the result `NOGO`: neither a floppy drive nor an IDE device is ready, so there is nothing to boot from.

## 3. Fatal errors

A fatal error is an error after which the ACT cannot continue. It occurs before the screen can be used. Therefore the ROM signals it with the tone and with the lamps RUN (green) and HALT (red). The signals and the error numbers are the same as in the operating manual of the A7100. The signal continues until RESET is pressed.

| Signal | Error | Meaning |
|---|---|---|
| Fast beeps without end | 1 | There is no RAM, or the RAM at the address 00400 is defective. |
| Fast beeps without end, and RUN and HALT alternate very fast | 2 | The RAM is defective at another address of 00000–00FFF, or one of the address lines A1 to A19 is defective. The lamps are controlled by an interrupt. If its vector cannot be stored in the RAM, the signal is the same as for error 1. |
| No tone, RUN and HALT alternate about 3 times per second | 3 | Timer 1 or timer 2 is defective. |
| 1 series of 32 beeps, then RUN and HALT alternate about once per second | 4 | The terminal card does not take data: it is missing, it did not become ready within 20 s after the RAM test, or it did not take a character within 3 s (signal IBF). |
| 2 series of 32 beeps, then as above | 4 | The data between the CPU and the terminal card are wrong. |
| 3 series of 32 beeps, then as above | 4 | Both: the terminal card does not take data, and the data are wrong. |

One more situation can be recognised without the screen:

| Signal | Meaning |
|---|---|
| Nothing at all, not even the long tone about 3 s after RESET | The CPU does not run, the EPROMs cannot be read, or the RAM is much too slow for 15 MHz. |

## 4. Limits of the test

The result `GO` means that the computer can boot, and that the memory, the chips and the controllers have passed the checks described above. It does not mean that every function of the computer has been tested. The following is not covered:

| Subject | What is not tested |
|---|---|
| Checks that always pass | Some symbols only show that a step was made and can never become `?`: checks 1 and 2 of `CPU 3.69 MHz`, check 4 of `PIC`, and the check in the lines `:I0:` and `:I1:`. |
| Memory | The time-out of a memory access with 992 K. The part of a 1 MiB card behind the EPROMs (F8000–FFFFF), which the CPU cannot reach. How long the memory keeps its contents. Errors that occur only with certain values in neighbouring cells. |
| Parity and NMI | Memory without parity has neither. The NMI is tested only with OPS cards. |
| EPROMs | Two errors in the same EPROM that cancel each other out in the check sum. |
| Interrupts | IR0, IR3 and IR4. IR1 (BREAK) and IR6 (keyboard) are tested only if the operator presses a key. |
| Ports | The signals at the connectors: the printer port with strobe and acknowledge, and the external serial interface. The functions "soft reset" and "switch off" (SET-DC-OFF) are never used by the ACT, because they would stop the computer. |
| Bus | Only the KES is tested as a card that accesses the RAM by itself. |
| Floppy drives | Writing, all tracks behind the first one, and drives without a disk. |
| IDE | Reading and writing of sectors, and the interrupt of the interface, which is not used. |
| Graphics | Only what the KGS reports about the ABG. |
| Clock switch | The signal of the clock switch on a CPU card without the V30IDE board, because port A is never used as an output there. |
| Clock | The accuracy of the crystal for the timers. If its frequency is wrong, all times and MHz values are wrong by the same factor. |
| Temperature | The test at 15 MHz is made once, directly after RESET. A chip that becomes too slow when it is warm is not found later. |

## 5. Troubleshooting

| Screen | Possible cause |
|---|---|
| `CPU 15.00 MHz  . . ? ? .` and `STAYING AT 3.69 MHz` | The EPROMs are too slow for 15 MHz. Use faster ones. |
| `CPU 3.69 MHz   . . . ?` and `ROMCHECKSUM    ?   EPROM nnn` | The EPROM with this number is defective, wrongly programmed, in the wrong socket, or has a bad contact. |
| `TIMERS DISAGREED`, `TIMER INTERRUPT` or `TIME-OUT TEST` with `REPETITIONS`, but `GO` | A check with the timer chip PIT 8253 has failed at first, for example because of a single bad access, and was repeated with success. Harmless if it is rare. |
| `CPU 15.00 MHz  . ? . . .` with `TIMERS DISAGREE` | The timer chip PIT 8253 does not work at 15 MHz or is defective. |
| `CPU 3.69 MHz   . ? . . .` with `EXPECTED AT LEAST 7.50 MHz` | The clock switch on the V30IDE board or its fast oscillator. |
| `RAM <= …` with one `?` | A memory chip is defective or has a bad contact. The line `FIRST ERROR` shows the address and the byte. |
| `RAM <= …` with many `?` | An address or data line is defective, or the supply voltage of the memory card is bad. If the test passes `AT 3.69 MHz`, the memory is too slow. |
| `TOTAL MEMORY` is smaller than expected | The memory does not answer from this address on. For example, `TOTAL MEMORY = 512K` means that nothing was found at 80000. |
| `KEYBOARD       ? ? . ? ?` | The keyboard is not connected. |
| `PIC            ? . *. ?.` | Interrupt IR2: timer 0, the PIC, or the connection between them. |
| `PIC            . . *? ?.` | The interrupt line IR7 of the terminal card is interrupted. |
| `KES          ?` | The KES is missing or has a wrong address. |
| `KES          . . . . . ? .` with `INT FF` | The interrupt line IR5 of the KES is interrupted. |
| `IDE          ?` | The V30IDE board, its cables or its address decoder. |
| `CLOCK SWITCH   -` with `NOT FITTED` although the V30IDE board is there | The clock is 4.92 instead of 3.69 MHz, and the IDE interface does not answer: the board does not supply the clock, or it has no supply voltage. |
| `IDE          . ?` | No device answers, or one device stays busy: the supply voltage and the cable of the devices, or the setting master/slave. |
| `IDE` is `GO`, but `:I0:` and `:I1:` are `NOT READY` | No device is connected, it has no supply voltage, or both devices have the same setting (master/slave). |

## 6. Limits and constants

This chapter lists the time limits, the ports and the RAM that the ACT uses. All times that begin with `T_` are measured with timer 1, so they do not depend on the clock of the CPU. The names are the ones used in the source file `config.s`.

| Name | Value | Use |
|---|---|---|
| `TIMER_REPEAT`, `TIMER_REPEAT_SLOW` | 99, 9 | repetitions of a check with the timers after an error, at 15 MHz and with the slow clock |
| `CLOCK_SETTLE` | 0.1 s | wait after the switch to 15 MHz (counted instructions, not a timer) |
| `CLOCK_PAUSE` | 12 ms | wait between two measurements of the clock (counted, too) |
| `T_CARDS` | 2 s | wait after RESET until the keyboard and the cards are ready |
| `T_TONE`, `T_BREAK` | 0.6 s, 3 s | length of the long tone, then time to press BREAK |
| `T_SCREEN` | 20 s | the terminal card must become ready |
| `T_ANSWER` | 200 ms | the terminal card must react in each step of its test |
| `T_CHAR` | 3 s | the terminal card must take a character |
| `T_USART` | 20 ms | the USART must send a character (typical: 1.2 ms) |
| `T_KEYB`, `T_KEYB_FIRST`, `T_KEYB_RESET` | 100 ms, 1 s, 2 s | the keyboard must answer: normally, first character, after `ESC c` |
| `T_KEY` | 3 s | time to press a key in the PIC test |
| `T_KES_RESET`, `T_KES_BUSY` | 1 s, 100 ms | the KES must become ready after a reset (typical: 1.1 ms), after a command |
| `T_KES_TEST`, `T_KES_COMMAND` | 5 s, 15 s | one part of the self test of the KES, longest disk command |
| `T_IDE_RESET`, `T_IDE_COMMAND` | 10 s, 10 s | the IDE devices must become ready after a reset (typical: 1.5 ms), longest command |
| `T_IDE_BOOT` | 5 s | countdown before a system is started from an IDE device |
| `SLOW_MIN`, `SLOW_MAX` | 3.30, 5.40 MHz | allowed range of the slow clock |
| `ORIGINAL_MIN` | 4.30 MHz | from this value to `SLOW_MAX` the clock can come from the original clock generator |
| `FAST_MIN`, `FAST_MAX` | 7.50, 500 MHz | allowed range of the fast clock. The upper value is close to the limit of the measurement |

| Ports used by the ACT | |
|---|---|
| 00, 02, 40, 42 | parity error registers (PER) of the OPS cards |
| C0, C2 | PIC 8259A: command, mask |
| C8, CA, CC, CE | PPI 8255A: ports A, B, C, mode |
| D0, D2, D4, D6 | PIT 8253: timers 0, 1, 2, mode |
| D8, DA | USART 8251A: data, status and command |
| 0100 | KES: port for starting a command |
| 0200, 0202 | terminal card: status, data |
| E010–E01E, E02C | IDE interface |
| FFFF | no device, used for the time-out test |

| RAM used by the ACT | |
|---|---|
| 00000–003FF | interrupt vectors |
| 00428–00944 | variables of the monitor and the KES driver |
| 00A50–00AB7 | variables of the ACT |
| 00AB8–00C6F | copy of the program that tests 15 MHz |
| 00C70–00EFF | stored lines until the screen works |
| 00F00–00FFF | stack |
| 01000–0303F | control blocks and buffers of the KES test |
| last 6 K of the RAM | buffer for the data of IDENTIFY and for booting |

After the RAM test the memory from 01000 on contains the value 5AA5, except for the parts that are used later.

## 7. Differences from the ACT of the original ROM V1.1

| Subject | Original V1.1 | V2.7 |
|---|---|---|
| Title | `A C T  -  A 7100 CONFIDENCE TEST,  V1.1` | version V2.7, `V30IDE VERSION` and the date |
| CPU | 8086 only, no line | 8086 or V30. Two lines `CPU` with the type of the CPU, the measured clock and the test at 15 MHz |
| Times | waiting loops, which are correct for one clock only | all times are measured with a timer. A check of the timers that fails is repeated at once, every other test that fails with the slow clock |
| Type of memory | the cards ZPS and OPS are required. With 992 K without parity the ACT ends with `ABORTED` | memory without parity is allowed (`RAM <= 992K`). The ZPS is not supported |
| RAM-TEST | one value and its inverse | also different values, fast copies and single bytes. The address and the values of the first error are shown |
| ROMCHECKSUM | only good or bad | also the number of the defective EPROM |
| GENERAL | the time-out of a memory access is always tested | `-` if there is no free memory address |
| KES | error codes on the screen | the same codes. `FF` = no answer, or an error without a code |
| Floppy drives | only the result | also the name of the disk or `NO BOOT LABEL`. A disk without a label is skipped when a system is started |
| IDE | not supported | the lines `IDE`, `:I0:` and `:I1:` |

## 8. New monitor commands

The monitor V1.5 has all commands of the monitor V1.1 of the original ROM. Two commands are new: `Q` and `OFF`. The command `B` can now also boot from IDE devices. All other commands are unchanged. Every command is entered with RETURN. Small and capital letters have the same effect.

| Command | Function | Compared with V1.1 |
|---|---|---|
| `Q`, `QS`, `QF` | show the clock of the CPU, or switch it to slow or fast | new |
| `OFF` | switch the computer off | new |
| `B` | boot from a floppy or an IDE device | extended |

### 8.1 Q: CPU clock

| Input | Effect |
|---|---|
| `Q` | Measures the clock of the CPU and shows it, for example `15.00 MHz`. |
| `QS` | Switches to the slow clock (S = slow), then measures and shows it: `3.69 MHz`. |
| `QF` | Switches to the fast clock (F = fast), then measures and shows it: `15.00 MHz`. |

The value on the screen is always measured with the timers and is not a stored number. The selected clock stays active until the next `QS`, `QF` or RESET. It is also used by a system that is started with `B`: `QS`, followed by `B`, boots with the slow clock.

Any other character after `Q` gives `Syntax Error`. `QS` and `QF` need a V30 and the V30IDE board. With an 8086, or without the board, the monitor answers with `Bad Command`; `Q` alone works with every set-up.

### 8.2 OFF: switch the computer off

| Input | Effect |
|---|---|
| `OFF` | Sets the signal SET-DC-OFF (port CC, bit 5). The main power supply switches off, the auxiliary supply stays on. |

The command has the same effect as `O CC,20`. The computer is switched off at once, without a question. The contents of the RAM are lost. An operating system that is still running in the memory cannot close its files.

The computer is switched off only if the line contains nothing but `OFF`. In all other cases `O` is the output command as before: `OFF,20` writes the value 20 to the port FF, and `O FF` without a value gives `Syntax Error`.

### 8.3 B: boot

| Input | Boots from |
|---|---|
| `B` | the first floppy with a boot label in the drives `:F0:` to `:F3:`. If there is none, from the IDE devices `:I0:` and `:I1:`. There is no countdown as after the ACT. |
| `B NAME` | the same devices, but another file is started. The loader on a floppy gets the name as its parameter. From an IDE device the ROM loads the file `/name`. |
| `B :F3:` or `B :F3:NAME` | only this floppy drive (`:F0:` to `:F3:`), even if the disk has no boot label. |
| `B :I1:` or `B :I1:NAME` | only this IDE device (`:I0:` = master, `:I1:` = slave). |

From an IDE device the ROM loads a kernel file from the root directory of a V7 file system. The file system can be in the first partition, or it can occupy the whole device. Without a name the ROM loads `/mutos`. A name can have up to 14 characters and is converted to small letters.

| Message | Meaning |
|---|---|
| `BOOTING FROM :I0: /mutos ... OK` | The kernel has been loaded and is started now. |
| `NOT READY` | There is no disk in the floppy drive, or no such IDE device. |
| `NO FILE SYSTEM` | The IDE device contains no V7 file system. |
| `FILE NOT FOUND` | The file does not exist in the root directory. |
| `FILE IS NOT A KERNEL` | The file does not begin with a valid program header. |
| `READ ERROR` | The disk or the IDE device cannot be read. |
| `UNKNOWN DEVICE` | The name of the device is not one of `:F0:` to `:F3:`, `:I0:` or `:I1:`. |
