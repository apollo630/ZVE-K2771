# A7100 Confidence Test (ACT) and Monitor Commands - Reference Manual

ROM of the CPU card ZVE K2771.10 with the V30IDE board

| Subject | Valid for |
|---|---|
| ROM | version V2.3 with monitor V1.4 |
| CPU card | ZVE K2771.10 with NEC V30 and V30IDE board (clock 3.69 and 15 MHz, IDE interface) |
| Memory | card without parity with up to 1 MiB, or 1 to 3 cards OPS K3571 |
| Terminal card | ABS K7071, or KGS K7070 with ABG K7072 |
| Disk controller | KES K5170, and up to two IDE devices |
| Keyboard | K7637.9x or K7672 |

The ACT is the self test of the ROM. It runs after every RESET, checks the CPU card, the memory, the terminal card, the keyboard and the disk controllers, and then starts the operating system. This manual describes every test, every sign and message on the screen, the error signals, and the limits of the tests. [Chapter 8](#8-new-monitor-commands) describes the monitor commands that are new or changed compared with the original ROM V1.1.

The source files of the ROM are described in the [README of the ROM](../README.md), the ACT of the original ROM V1.1 in [a7100-act-monitor.md](../../../../original/docs/a7100-act-monitor.md).

**Conventions.** Addresses, ports and data are hexadecimal, for example 5AA5. K = 1024 bytes, MiB = 1,048,576 bytes. Times are typical values. The *RAM floppy* is a floppy that loads the ROM into the RAM and runs it there without a change of the EPROMs; what is different then is in [section 1.7](#17-operation-from-the-ram-floppy).

## 1. Overview

### 1.1 Screen after a successful test

```
A C T - A7100 CONFIDENCE TEST, V2.3 V30IDE VERSION, 2026-12-24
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

While the PIC test waits for a key, its line shows `KEYS: A=ABORT C=NO BOOT T=TEST`.

### 1.2 Signs

| Sign | Meaning |
|---|---|
| `.` | this step is good |
| `?` | this step has failed. The line ends with `NOGO <--------`. One exception: in the PIC test `?.` means "no key was pressed", which is good |
| `-` | **this step was not made, because it is not possible here.** It is neither good nor bad and does not count. There are exactly three places, see below |
| `*` | PIC test: the character whose interrupt is tested |
| `GO` | all steps of the line are good |
| `NOGO` | at least one step of the line has failed |
| `NOT READY` | drive without a disk, door open, drive or IDE device missing. No error |
| fewer signs than usual | the test ended early, because the following steps make no sense after this error (PIC, KES, IDE, CPU with an 8086) |

Where a `-` can appear:

| Line | Reason |
|---|---|
| GENERAL, 4th sign | The step reads an address where no memory answers. With 992 KByte of RAM and 32 KByte of EPROM there is no such address, see [GENERAL](#211-general) |
| KES, after a `?` | The controller did not answer in time. The other steps would only wait |
| ABS or KGS/ABG, all 8 signs | Only in [operation from the RAM floppy](#17-operation-from-the-ram-floppy) |

### 1.3 Order and times

| Seconds after RESET | Step | Screen |
|---|---|---|
| 0 | V30 or 8086? RAM 00000–00FFF, PIC, clock and timers, sums of the EPROMs, all with the slow clock (3.69 MHz) | stored: title, `CPU 3.69 MHz` |
| about 0.6 | check at 15 MHz by a program in the RAM, then 15 MHz stays on | stored: `CPU 15.00 MHz` |
| until 2.7 | wait of 2 s for the keyboard and the cards, then USART and keyboard | stored: `USART/TIMER`, `KEYBOARD` |
| 2.7–3.3 | long tone. BREAK is possible from here on | |
| 3.3–6.3 | time for BREAK | |
| 6.4 | short tone, search for memory, RAM test, with OPS also the parity test | stored: `RAM-TEST`, `PARITY-TEST` |
| 9.2 | short tone, end of the RAM test | |
| 9.4 | the terminal card is ready (KGS: about 9 s). Its test, then all stored lines appear at once | all lines up to `ABS or KGS/ABG` |
| 9.6–12.7 | PIC test, 3 s of it for a key | `PIC` |
| 12.8 | EPROMs, timers, time-outs, ports | `ROMCHECKSUM`, `GENERAL` |
| 12.8–13.2 | disk controller, floppy drives, IDE | `STORAGE-DEVICES` |
| 13.4 | result, then boot or monitor | |

A disk in a floppy drive takes additional time. Errors do, too, because the test is repeated.

**Lines before the screen works.** The terminal card needs about 9 s for its own self test. Until then the output goes to a buffer in the RAM (00C50–00EFF) and is printed as soon as the card is ready, so the screen shows everything in the order in which it happened. The buffer is large enough for the longest case: 3 OPS, all tests bad and repeated.

### 1.4 When a test fails

1. A test that fails at 15 MHz is repeated at once with the slow clock. The second line begins with `AT 3.69 MHz`.
2. If it passes now, the clock is the reason: `15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz`. The rest runs with the slow clock.
3. If it fails again, the clock is not the reason, and the computer goes back to 15 MHz.
4. In both cases the ACT goes on to the end, but the result is NOGO and nothing is booted.

The two lines `CPU` and the line `ABS or KGS/ABG` are not repeated: the CPU lines are the check of the clock itself, and the dialogue with the terminal card is possible only once.

Example: a memory card that is too slow for 15 MHz.

```
RAM-TEST                    TOTAL MEMORY = 992K
  RAM <= 992K  . . . . ? . . .                                 NOGO <--------
    FIRST ERROR AT 8000:1000: BA34 WRITTEN, BA35 READ
  AT 3.69 MHz               TOTAL MEMORY = 992K
  RAM <= 992K  . . . . . . . .                                  GO
  15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz
```

### 1.5 Result

| Message | Meaning, what follows |
|---|---|
| `A C T  SUCCESSFUL...NOW BOOTING SYSTEM` | all tests GO and at least one floppy drive or IDE device ready. Boot: first floppy with a boot label, else countdown of 5 s, then IDE |
| `A C T  SUCCESSFUL...NOW BOOTING A SYSTEM called "TEST"` | the same after the key `T` |
| `A C T  COMPLETE...GO AND EXIT TO MONITOR` | all GO, key `C` was pressed |
| `A C T  COMPLETE...NOGO AND EXIT TO MONITOR` | at least one test failed, or no device is ready |
| `A C T  ABORTED...AND EXIT TO MONITOR` | key `A`, BREAK after the long tone, or the CPU is an 8086. The remaining tests were not made |
| `<** INTERRUPTED **>` | BREAK from the PIC test on |

NOGO in the line of a single floppy drive (disk unreadable) does not count for the result.

The monitor then reports with `MONITOR  A 7100, V1.4`. V2.3 is the version of the complete ROM, V1.4 the version of the monitor in it.

### 1.6 Keys

| When | Key | Effect |
|---|---|---|
| from the long tone until 3 s after it | BREAK | no RAM test, the ACT ends after the PIC test. The memory of a crashed program can be examined in the monitor; only 00000–00FFF has been used by the ACT |
| PIC test, 3 s | `A` | go to the monitor |
| | `C` | all tests, then the monitor |
| | `T` | all tests, then boot the file `test` |
| | blank | repeat the PIC test and show every key, until another key is pressed. That key has its normal effect |
| | any other, or none | all tests, then boot |
| from the PIC test on | BREAK | stop at once, go to the monitor |

### 1.7 Operation from the RAM floppy

The ACT is the same as from the EPROMs, with these differences:

| Subject | Difference |
|---|---|
| Title | `V2.3 V30IDE FROM RAM` instead of `V2.3 V30IDE VERSION` |
| RAM-TEST | the ROM occupies F0000 to F7FFF, so the memory ends at F0000: `960K` instead of `992K` |
| ABS or KGS/ABG | eight times `-`. The terminal card makes this dialogue only once after RESET, and the ROM in the EPROMs has made it already |
| ROMCHECKSUM, `CPU` lines | the EPROMs on the card are checked, not the copy in the RAM. The loader checks the copy |
| Floppy drives | the RAM floppy itself shows `NO BOOT LABEL`, so it is not started again |

## 2. Description of the tests

### 2.1 Start without a line on the screen

All of this runs with the slow clock.

1. **Ports.** The PPI 8255A gets its mode (port A input, B and C output). This switches the NMI off. RESET selects the slow clock; if a program has jumped here at 15 MHz, the ROM switches back.
2. **V30 or 8086?** `MUL` with a result of 0 leaves the zero flag of the V30 alone, but the 8086 clears it. With an 8086 a long tone of about 0.7 s comes at once. The message follows when the screen works.
3. **RAM 00000–00FFF**, the place for the variables and the stack. No RAM is used for this test, and the contents are kept.
   - Every word is written with A55A and 5AA5 and read back, first the word at 00400, then all others.
   - Address lines A1 to A11: 5555 in cell 0, AAAA in the cells 2, 4, 8 … 800. Cell 0 must not change.
   - Address lines A12 to A19: the same with the addresses 01000, 02000, 04000 … 80000.
   - An error here is a [fatal error](#3-fatal-errors) with tones, because without this RAM nothing else can run.
4. **PIC** gets its mode, all interrupts are masked.
5. **Clock and timers** are measured, see below. An error of timer 1 or 2 is a fatal error, because all waits use timer 1, and the keyboard needs timer 2.

**How the clock is measured:** the V30 shifts a register 600 times by 55 bits, then 600 times by 255 bits. The second run needs exactly 120,000 clocks more; everything else, also the wait states, is the same in both runs and drops out. All three timers count both runs.

- MHz = 120,000 clocks / time. The time comes from timer 2, or from timer 0 if timer 2 is bad.
- Timers 0 and 2 count with 1.2288 MHz and may differ by 6 ticks. Timer 1 counts with 153.6 kHz and may differ by 40 ticks of the others (5 of its own).
- If one timer differs from both others, this one is bad.
- All three timers get their clock from the same crystal. If this crystal is wrong, the timers agree, but the MHz value is wrong.

### 2.2 CPU, slow clock

`CPU 3.69 MHz   . . . .      NEC V30`

| Sign | Step | `?` means |
|---|---|---|
| 1 | the CPU is a V30 | with an 8086 the line is `CPU  ?  INTEL 8086, A V30 IS NEEDED`, and the ACT ends after the PIC test. In this line sign 1 is always good |
| 2 | RAM 00000–00FFF | always good here: an error is a fatal error before |
| 3 | timer 0 runs like the others, and the clock is between 3.30 and 5.40 MHz | timer 0 or the slow clock. 3.69 MHz comes from the V30IDE board, 4.92 MHz would be the original clock generator |
| 4 | sum of the EPROMs, see [ROMCHECKSUM](#210-romchecksum) | an EPROM is defective, wrongly programmed or in the wrong socket |

The MHz value is the measured one. The sums of the four EPROMs are kept for the next step.

### 2.3 CPU, 15 MHz

`CPU 15.00 MHz  . . . . .    CLOCK SWITCHED`

This check decides whether the computer stays at 15 MHz. Its program is copied to the RAM and runs there, so it does not need the EPROMs before they are checked. The PPI switches the clock with port A, bit 4 (0 = 15 MHz).

| Sign | Step | `?` means |
|---|---|---|
| 1 | the switch bit has changed | port A of the PPI or the switch on the V30IDE board |
| 2 | the clock is 7.50 MHz or more, and the timers agree. There is no fixed value: the ROM measures the clock and accepts every one up to 500 MHz | the clock has not changed, or the oscillator |
| 3 | the four EPROM sums are read 4 times and are the same as with the slow clock | an EPROM is too slow for 15 MHz |
| 4 | 64 pieces of 256 bytes from the EPROMs (every second 256 bytes) are copied to the RAM and compared | EPROM or RAM too slow |
| 5 | 256 values are written to the mask register of the PIC and to port B of the PPI and read back | PIC or PPI too slow |

| Text | Meaning |
|---|---|
| `CLOCK SWITCHED` | all good, 15 MHz stays on |
| `STAYING AT 3.69 MHz` | error in sign 1, 3, 4 or 5. The rest of the ACT runs with the slow clock |
| `EXPECTED AT LEAST 7.50 MHz` | only sign 2 is bad. The switch stays in the fast position |

The line always begins with the measured clock. If the clock did not change, it is `CPU 3.69 MHz` a second time.

If the RAM is so slow that the program itself crashes, the computer hangs here without a tone.

### 2.4 USART/TIMER

`USART/TIMER    . .`

| Sign | Step | `?` means |
|---|---|---|
| 1 | The USART 8251A is reset and gets its mode (9600 baud, 8 bits, no parity, 2 stop bits). It sends 55 in the test loop of the card (RTS connects transmitter and receiver). The character must leave within 20 ms, without parity, overrun or framing error | USART or its clock |
| 2 | timer 2, which makes the baud rate, runs like the others | timer 2 of the PIT |

The received character itself is not compared.

### 2.5 KEYBOARD

`KEYBOARD       . . . . .`

The ROM finds out which keyboard is connected. For the keyboard, the test loop of the USART test looks like an interruption of its line. The K7637.9x takes it as a reset and answers by itself with FF and 11. The K7672 says nothing.

| | K7637.9x | K7672 |
|---|---|---|
| start | FF and 11 come within 1 s each | nothing for 1 s, then the ROM sends `ESC c` (reset); 11 comes within 2 s |
| question | `R` | `ESC [ 5 n` |
| answer | FF, `ESC [ 0 n` | `ESC [ 0 n` = good, `ESC [ 3 n` = error |

| Sign | Step | `?` means |
|---|---|---|
| 1 | self test of the keyboard: `0` in the answer | the keyboard reports an error |
| 2 | ready code 11 | keyboard not ready |
| 3 | the transmitter of the USART was free within 20 ms for every character | USART |
| 4 | all characters came in time (100 ms if nothing else is given) | keyboard or cable |
| 5 | all other characters were right | wrong keyboard, disturbed line |

Without a keyboard the line is `? ? . ? ?`, `NOGO`: a character that does not come also counts as wrong.

### 2.6 RAM-TEST

The line begins with a short tone and ends with one.

**Search for memory.** The ROM reads the four ports 00, 02, 40 and 42. An OPS has a parity error register (PER) at one of them. Then it looks at every block of 16 K up to the EPROMs at F8000: a block exists if one of four places in it keeps two different words. The contents do not change.

| Line | When | Signs |
|---|---|---|
| `TOTAL MEMORY = 992K` | always | end of the RAM that was found |
| `RAM <= 992K` | **no PER answers.** Memory without parity. The type of the card cannot be recognised, so the line does not name it | one for each 128 K, the last one for the 96 K from E0000 to F7FFF |
| `OPS <= 256K`, `OPS <= 512K`, `OPS <= 768K` | at least one PER answers | one line for each card, one sign for each half of 128 K. A half that does not exist is an error |

**The test** runs over all cells from 01000 to the end:

| Part | What happens | Finds |
|---|---|---|
| 1 | The block 04000–07FFF gets 8192 different words (1234, then always + 6F35) and is checked. It is copied to the block before it, then from each block to the next one with `REP MOVSW`, the fastest accesses of the CPU. Then each block is compared with its neighbour | wrong address lines inside a block, errors with fast accesses |
| 2 | In each block 64 words from offset 2000 on: write only the low byte, then only the high byte, read both bytes one by one | a byte access that changes or reads the other half |
| 3 | All cells get A55A. Then block after block is checked for A55A, gets 5AA5 and is checked again | bits that stay 0 or 1; two blocks that share the same cells because of a wrong address line |

At the end all cells contain 5AA5, as with the original ROM. 992 K take 2.8 s at 15 MHz.

**Error message**, only for the first error:

`FIRST ERROR AT 2000:3456: A55A WRITTEN, A55B READ`

- The address is segment:offset, here 23456.
- Compare the numbers digit by digit. A difference in the two right digits is in the low byte (chip U5 of the memory card A7100_SRAM), in the two left ones in the high byte (U6).
- The cell is read once more for this message. **If both values are the same, the second access was good:** the error comes and goes, so look for contacts, supply voltage or timing.

The other bad regions are shown by the signs.

### 2.7 PARITY-TEST

Only with OPS cards. Memory without a PER has no parity, so the line is missing then.

```
PARITY-TEST    . . . .                                          GO
  OPS PER 00   . .                                              GO
  OPS PER 02   . .                                              GO
```

An OPS stores a parity bit for every byte. If it does not fit when the byte is read, bit 0 (low byte) or bit 1 (high byte) in the PER becomes 0, and the card requests an NMI. Writing 0 to the PER selects the wrong parity on purpose, writing 1 selects the right one and clears the error.

| Line | Sign | Step |
|---|---|---|
| PARITY-TEST | 1–4 | no parity error during the RAM test in the PER 00, 02, 40 and 42. A PER that is not there counts as good |
| OPS PER xx, one line for each card | 1 | a cell in the middle of the card is read with the wrong parity: a PER must report it. xx is the port of this PER. The cards may use the ports in any order |
| | 2 | the same with the NMI switched on: the CPU must get it |

| Text | Meaning |
|---|---|
| `OPS PER ??   ? ?` | no PER has reported the error |
| `TWO OPS CARDS HAVE THE SAME PER ADDRESS` | change the jumpers of one card |

### 2.8 ABS or KGS/ABG

`ABS or KGS/ABG . . . . . . . .`

Terminal card ABS, or KGS with the graphics card ABG. Status port 0200: OBF = the card has sent a byte, IBF = the card has not taken the last byte yet, INT, ERR. Data port 0202.

First the ROM waits up to 20 s until the card has finished its own self test (IBF = 0). Then follows the dialogue that the KGS manual describes in section 3.2.2; every step of the card may take 200 ms:

1. OBF must be 1, INT and ERR 0. A blind read must clear OBF.
2. The ROM sends AA, the card must answer 55.
3. The ROM sends 55, the card must set INT and ERR. The ROM clears both.
4. The card sends a byte with all errors that it has found itself. The errors found by the ROM are added.

| Sign | `?` means |
|---|---|
| 1 | graphics card ABG is missing or defective, reported by the KGS |
| 2 | sum of the EPROMs of the card, reported by the card |
| 3 | self test of the terminal card, reported by the card |
| 4 | wrong data between CPU and card |
| 5 | signal ERR |
| 6 | signal INT |
| 7 | signal IBF |
| 8 | signal OBF |

The KGS tests the ABG only if its switch S3/4 is OFF (factory setting). With S3/4 ON sign 1 is always `.`, even if the ABG is missing. The KGS needs the ABG for the picture and for scrolling, therefore operation without an ABG is not supported.

With wrong data or a bad IBF nothing could be read on the screen. So these errors give a [fatal error](#3-fatal-errors) with tones, and `?` in sign 4 or 7 appears only in special cases.

If OBF was 0 at the begin, the card had no RESET, because a program has started the ACT. Then the test bytes can appear as characters on the screen, and the ACT goes on.

### 2.9 PIC

`PIC            . . *. ?.`

First the mask register of the 8259A gets B9 and is read back. If this fails, the line is `PIC  ?` and ends here.

| Sign | Step | `?` means |
|---|---|---|
| 1 | interrupt IR2 of timer 0, 0.4 ms after its start, limit 20 ms | PIC, timer 0 or the line between them |
| 2 | the terminal card sets its INT bit after a character, limit 200 ms | terminal card |
| 3 | `*` is printed; the terminal card must request IR7 within 100 ms | interrupt line of the terminal card |
| 4 | 3 s for a key by interrupt IR6. The key is printed, `?` = no key. **Always good**, with and without a key | |

So `PIC . . *. ?.` without a key and `PIC . . *. C.` after `C` are both good. To test the keyboard interrupt, press a key and see if it appears. After BREAK at the start and with an 8086 step 4 is left out.

### 2.10 ROMCHECKSUM

`ROMCHECKSUM    .`

The bytes at even and at odd addresses of F8000–FFFFD are added separately, folded to 8 bits each and compared with the check word at FFFFE. This is the method of the original ROM.

`ROMCHECKSUM    ?            EPROM 262` names the bad chip. For this, every EPROM has a sum of its own that ends with 00.

| Name | Socket | Contents |
|---|---|---|
| 262 | CGCL | F8000–FBFFF, even addresses |
| 260 | AWCL | F8000–FBFFF, odd addresses |
| 261 | BOCL | FC000–FFFFF, even addresses |
| 259 | AHCL | FC000–FFFFF, odd addresses |

It is the same check as in the line `CPU 3.69 MHz`, but at 15 MHz and after all other tests.

### 2.11 GENERAL

`GENERAL        . . . - . . . . .`

| Sign | Step | `?` means |
|---|---|---|
| 1 | timer 0 runs like the others, and the clock fits to the position of the switch (3.30–5.40 MHz, or 7.50 MHz and more) | timer 0 or clock |
| 2 | timer 1 | timer 1 |
| 3 | timer 2 | timer 2 |
| 4 | **time-out of a memory access:** read the first address behind the RAM. Nothing answers there, so the ZVE must end the access by itself after about 10 ms; 6.7 to 15 ms are allowed. `-` if the RAM reaches up to the EPROMs | time-out circuit; at once = something answers there |
| 5 | **time-out of an I/O access:** the same with port FFFF | time-out circuit; at once = something answers there |
| 6 | port A of the PPI: bits 6 and 7 are 1. They are signals of the dual port memory ZPS, which is not used here | PPI, or a ZPS is connected |
| 7 | port B: write 55 and read it back | PPI |
| 8 | port B: write AA and read it back | PPI |
| 9 | port C: the bits 4 to 7 are 0 after the mode word, then bit 4 can be set | PPI |

**Sign 4 with 992 K.** The RAM ends at F7FFF, and the EPROMs begin at F8000. Every memory address gets an answer, so the time-out of a memory access cannot be tested, and the sign is `-`.
On the ZVE one circuit (monoflop 74LS123) ends every access without an answer, for memory and I/O alike. Sign 5 and the IDE test check this circuit. Only the path of a memory read without an answer stays untested, and with this memory such an access cannot happen.
With OPS cards there is a gap behind the RAM, and sign 4 is `.` or `?`.

The values 55 and AA also appear at the outputs of the printer port, without the strobe signal.

### 2.12 STORAGE-DEVICES: KES

`KES          . . . . . . .`

| Sign | Step | Limit |
|---|---|---|
| 1 | reset of the disk controller for 1 ms, control blocks in the RAM, start: BUSY must become 0 | 1 s |
| 2 | check sum of its EPROM | 5 s |
| 3 | its RAM | 5 s |
| 4 | its timer chip CTC | 5 s |
| 5 | its DMA chip | 5 s |
| 6 | interrupt IR5 at the end of a command | 20 ms after the command |
| 7 | 4 K with 2048 different words go to the buffer of the KES and come back to another place in the RAM (02040 → KES → 01040). They must be equal | 5 s each way |

Signs 2 to 5 are functions of the KES itself (function 0F). The buffers 01040–0303F are the same as in the original ROM.

- Sign 1 is `?`: no KES. The line ends.
- Another step does not answer in time: the remaining ones are `-`.
- After an error the floppy drives are not tested, and a line with codes follows:

```
  KES          . ? - - - - -                                   NOGO <--------
  AT 3.69 MHz  . ? - - - - -                                   NOGO <--------
    ROM FF
```

| Code | Meaning |
|---|---|
| `ROM`, `RAM`, `CTC`, `DMA` with a number | error code of the KES, see its manual, section 3.2.3. `RAM` has 4 digits |
| `INT` | FF = no interrupt, else the operation status of the command |
| `TRF` (transfer) | FF = wrong data or no answer, else the operation status |
| `FF` with the others | no answer, or an error without a code |

### 2.13 Floppy drives

`:F0:         .                                             NOT READY`, the same for `:F1:` to `:F3:`

The ROM resets the KES, reads the first 128 bytes of track 0 as a 5.25 inch disk, then as an 8 inch disk, up to 3 times. After that it reads the label at 180.

| Line | Meaning |
|---|---|
| `.  ` … `NOT READY` | no disk, door open or no drive |
| `.  NAME` … `GO` | disk with a valid boot label, with the name from the label (10 characters) |
| `.  SCP OR CP/K` … `GO` | the disk begins with a program file, as the start disks of these systems do |
| `.  NO BOOT LABEL` … `GO` | the disk can be read, but nothing can be booted from it |
| `?` … `NOGO` | the drive is ready, but the disk cannot be read. Does not count for the result |

The disk is only read, never written.

**Boot label.** Bootable disks of the A7100 have a volume label in the iRMX format. The ROM reads two fields of it. Where they are depends on the first byte of the disk:

| First byte of the disk | Kind | Name | Flags (1 byte) | Block size (2 bytes, low byte first) |
|---|---|---|---|---|
| not 01 | loader of a system, for example MUTOS | 180–189 | 18A | 19C–19D |
| 01 | program file, start disk of SCP 1700 or CP/K | none, the line shows `SCP OR CP/K` | 0B | 1D–1E |

All numbers are byte offsets from the begin of the disk. The label counts if both conditions are true:

1. **Flags:** bit 0 is 1 (label valid) and the bits 4 to 7 are 0 (not used). The bits 1 to 3 give the format: MFM, two sides, 5.25 inch.
2. **Block size:** exactly 128 or 256.

Consequences:

- An empty disk (all 00 or all E5) and a disk with files only have no label. The line shows `NO BOOT LABEL`, and the ACT goes on to the next device.
- The label says that somebody has marked the disk as bootable. The ROM does not check whether the loader behind it works.
- The original ROM only looks at bit 0 of the flags to find the format. It boots the first drive with a readable disk, with or without a label.
- `B :F3:` in the monitor boots a disk also without a label.
- The RAM floppy has bit 4 of the flags set on purpose. The original ROM ignores this bit and boots the disk, this ROM finds no valid label.

### 2.14 IDE

```
  IDE          . .                                              GO
  :I0:         .   PQI IDE DiskOnModule, 125 MiB                GO
  :I1:         .                                             NOT READY
```

`:I0:` is the master, `:I1:` the slave.

| Line | Sign | Step |
|---|---|---|
| IDE | 1 | the control register E02C answers. Without the V30IDE board the time-out would end this access after about 10 ms. In an error the line ends, and there are no lines for the devices |
| | 2 | both devices get a reset of 1 ms and must be ready within 10 s. `?` = one stays busy |
| `:I0:`, `:I1:` | 1 | always `.`. If the device is there, its name (at most 28 characters) and size follow, else `NOT READY` |

How a device is found: if the status stays FF for 0.5 s, nobody drives the bus, so there is none. Otherwise two registers must keep the values 55 and AA, and the command IDENTIFY must deliver 512 bytes. The second condition is needed because a master can answer for a missing slave.

The size is the number of sectors for LBA from IDENTIFY, divided by 2048, so 1 MiB = 1,048,576 bytes. Manufacturers count in MB = 1,000,000 bytes, so their numbers are higher. No sector is read here, and nothing is written.

`NO DEVICE IS READY` … `NOGO`: neither a floppy drive nor an IDE device is ready.

## 3. Fatal errors

These errors come before the screen can be used, so the ROM gives signals with the tone and the lamps RUN (green) and HALT (red). They are the ones of the operating manual. Only RESET ends them.

| Signal | Error | Meaning |
|---|---|---|
| endless fast beeps | 1 | no RAM, or the cells 00400 and 00401 are bad |
| endless fast beeps, RUN and HALT alternate very fast | 2 | another cell of 00000–00FFF, or an address line A1 to A19. If the place for the interrupt vector is bad, too, the signal is the one of error 1 |
| no tone, RUN and HALT alternate with 3 Hz | 3 | timer 1 or 2 |
| 1 series of 32 beeps, then RUN and HALT alternate with 1 Hz | 4 | terminal card: missing, does not become ready within 20 s after the RAM test, or does not take a character within 3 s (IBF) |
| 2 series | 4 | terminal card: wrong data |
| 3 series | 4 | terminal card: IBF and data |

| Other signal | Meaning |
|---|---|
| long tone directly after RESET | the CPU is an 8086 |
| nothing, not even the long tone after 3 s | the CPU does not run, no EPROM is read, or the RAM is much too slow for 15 MHz |

## 4. Limits of the test

The result GO means that the computer can boot and that memory, chips and controllers work as described above. The following is not tested:

| Subject | Not tested |
|---|---|
| Signs that cannot fail | signs 1 and 2 of `CPU 3.69 MHz`, sign 4 of `PIC`, the sign of `:I0:` and `:I1:`. They only show that the step was made |
| Memory | time-out of a memory access with 992 K; the part of a 1 MiB card behind the EPROMs (F8000–FFFFF), which the CPU cannot reach; how long the cells keep their contents; errors that depend on certain patterns in neighbouring cells |
| Parity and NMI | with memory without parity neither exists. The NMI is only tested with OPS cards |
| EPROMs | two errors in one chip that compensate each other in the sum |
| Interrupts | IR0, IR3 and IR4 are not tested. IR1 (BREAK) and IR6 (keyboard) only if the operator presses a key |
| Ports | data at the connectors: printer port with its strobe and acknowledge, serial interface to the outside. Soft reset and SET-DC-OFF are never used by the ACT, because they would stop the computer |
| Bus | only the KES is tested as another bus master |
| Floppy | writing; all tracks behind the first one; drives without a disk |
| IDE | writing and reading of sectors, its interrupt (it is not used) |
| Graphics | only what the terminal card reports about the ABG |
| Clock | the accuracy of the PIT crystal: if it is wrong, all times and MHz values are wrong by the same factor |
| Temperature | the check at 15 MHz is made once after RESET. Chips that become too slow when they are warm are not found later |

## 5. Troubleshooting

| Screen | Possible cause |
|---|---|
| `CPU 15.00 MHz  . . ? ? .`, `STAYING AT 3.69 MHz` | EPROMs too slow for 15 MHz: use faster ones |
| `CPU 3.69 MHz   . . . ?` and `ROMCHECKSUM ? EPROM nnn` | this EPROM: programming, socket, contacts |
| `RAM` line with one `?` | chip or contact, see the address in `FIRST ERROR` |
| `RAM` line with many `?` | address or data line, supply of the card. If the line `AT 3.69 MHz` is good: timing |
| `TOTAL MEMORY` smaller than expected | the first block of 16 K without memory is at this address |
| `KEYBOARD       ? ? . ? ?` | keyboard not connected |
| `PIC            . . *? ?.` | interrupt line IR7 of the terminal card |
| `PIC            ? . *. ?.` | timer 0 or IR2 |
| `KES          ?` | card not fitted, or its address |
| `KES          . . . . . ? .` with `INT FF` | interrupt line IR5 |
| `IDE          ?` | V30IDE board, its cables, or its address decoder |
| `IDE          . ?` | one device stays busy: supply, cable, master and slave setting |
| `:I0:` and `:I1:` `NOT READY`, `IDE` good | no device, no supply, or both with the same setting |

## 6. Limits and constants

All times are measured with timer 1 and do not depend on the CPU clock. The names are the ones in the source file `config.s`.

| Name | Value | Use |
|---|---|---|
| `T_CARDS` | 2 s | wait after RESET for the keyboard and the cards |
| `T_TONE`, `T_BREAK` | 0.6 s, 3 s | long tone, then time for BREAK |
| `T_SCREEN` | 20 s | the terminal card has to become ready |
| `T_ANSWER` | 200 ms | one step in the dialogue with the terminal card |
| `T_CHAR` | 3 s | the terminal card has to take a character |
| `T_USART` | 20 ms | the USART has to send a character (1.2 ms) |
| `T_KEYB`, `T_KEYB_FIRST`, `T_KEYB_RESET` | 100 ms, 1 s, 2 s | answers of the keyboard |
| `T_KEY` | 3 s | time for a key in the PIC test |
| `T_KES_RESET`, `T_KES_BUSY` | 1 s, 100 ms | KES after a reset (typical: 1.1 ms), after a command |
| `T_KES_TEST`, `T_KES_COMMAND` | 5 s, 15 s | one part of its self test, longest disk command |
| `T_IDE_RESET`, `T_IDE_COMMAND` | 10 s, 10 s | IDE device after a reset (typical: 1.5 ms), longest command |
| `T_IDE_BOOT` | 5 s | countdown before booting from IDE |
| `SLOW_MIN`, `SLOW_MAX` | 3.30, 5.40 MHz | allowed slow clock |
| `FAST_MIN`, `FAST_MAX` | 7.50, 500 MHz | allowed fast clock; the upper value is near the limit of the measurement |

| Ports used by the ACT | |
|---|---|
| 00, 02, 40, 42 | parity error registers of the OPS cards |
| C0, C2 | PIC 8259A: command, mask |
| C8, CA, CC, CE | PPI 8255A: ports A, B, C, mode |
| D0, D2, D4, D6 | PIT 8253: timers 0, 1, 2, mode |
| D8, DA | USART 8251A: data, status and command |
| 0100 | KES: wake-up port |
| 0200, 0202 | terminal card: status, data |
| E010–E01E, E02C | IDE |
| FFFF | no device, for the time-out test |

| RAM used by the ACT | |
|---|---|
| 00000–003FF | interrupt vectors |
| 00428–00944 | variables of the monitor and the KES driver |
| 00A50–00AAF | variables of the ACT |
| 00AB0–00C4F | copy of the program that checks 15 MHz |
| 00C50–00EFF | buffer for the output before the screen works |
| 00F00–00FFF | stack |
| 01000–0303F | wake-up block and buffers of the KES test |
| last 6 K of the RAM | buffer for IDENTIFY and for booting |

After the RAM test all cells from 01000 on contain 5AA5, except those used later.

## 7. Differences from the ACT of the original ROM V1.1

| Original V1.1 | V2.3 |
|---|---|
| title `A C T  -  A 7100 CONFIDENCE TEST,  V1.1` | version V2.3, `V30IDE VERSION` and the date |
| no line for the CPU | two lines `CPU` with V30 test, clock and check at 15 MHz |
| tests counted by instructions, for one clock only | all times by timer; a failed test is repeated with the slow clock |
| RAM-TEST wants cards ZPS and OPS, 992 K end with ABORTED | memory without parity is allowed, `RAM <= 992K`. ZPS is not supported |
| RAM: pattern and inverse pattern | also different words, fast copies and single bytes; address and values of the first error |
| ROMCHECKSUM without details | names the bad EPROM |
| GENERAL: time-out of memory always read | `-` if there is no free address |
| KES: error codes on the screen | the same, with `FF` for no answer or no code |
| floppy drives: only the result | also the name of the disk, or `NO BOOT LABEL`. A disk without a label is skipped when booting |
| no IDE | `IDE`, `:I0:`, `:I1:` |

## 8. New monitor commands

Monitor V1.4 has all commands of the monitor V1.1 of the original ROM. The commands `Q` and `OFF` are new, and `B` has been extended by the IDE devices. All other commands are unchanged. Every command ends with RETURN, small and capital letters have the same effect.

| Command | Function | Compared with V1.1 |
|---|---|---|
| `Q`, `QS`, `QF` | show the CPU clock, switch it to slow or fast | new |
| `OFF` | switch the computer off | new |
| `B` | boot from a floppy or an IDE device | extended |

### 8.1 Q: CPU clock

| Input | Effect |
|---|---|
| `Q` | measures the CPU clock and shows it, for example `15.00 MHz` |
| `QS` | switches to the slow clock (S = slow) and shows it: `3.69 MHz` |
| `QF` | switches to the fast clock (F = fast) and shows it: `15.00 MHz` |

The value is measured with the timers, it is not a constant. The selected clock remains active until the next `QS`, `QF` or RESET, also for a system that is booted with `B`: `QS` followed by `B` boots with the slow clock.

Any other character after `Q` gives `Syntax Error`. With an 8086 as CPU the command is not available, the monitor reports `Bad Command`.

### 8.2 OFF: switch the computer off

| Input | Effect |
|---|---|
| `OFF` | sets the signal SET-DC-OFF (port CC, bit 5). The main power supply switches off, the auxiliary supply stays on |

The command has the same effect as `O CC,20`. It is executed at once, without a query. Data in the RAM is lost, and open files of an operating system are not closed.

Only `OFF` alone in the line switches the computer off. `O` is still the output command: `OFF,20` writes 20 to port FF, and `O FF` without data gives `Syntax Error`.

### 8.3 B: boot

| Input | Boots |
|---|---|
| `B` | the first floppy with a boot label in `:F0:` to `:F3:`, else from the IDE devices `:I0:` and `:I1:`. There is no countdown as after the ACT |
| `B NAME` | the same with another file: the loader of a floppy gets the name as its parameter, from an IDE device the ROM loads `/name` |
| `B :F3:` or `B :F3:NAME` | only from this floppy drive (`:F0:` to `:F3:`), also without a boot label |
| `B :I1:` or `B :I1:NAME` | only from this IDE device (`:I0:` = master, `:I1:` = slave) |

From an IDE device the ROM loads a kernel from the root directory of a V7 file system, in the first partition or on the whole device. Without a name it loads `/mutos`. The name has at most 14 characters and is converted to small letters.

| Message | Meaning |
|---|---|
| `BOOTING FROM :I0: /mutos ... OK` | the kernel is loaded and is started |
| `NOT READY` | no floppy or no IDE device |
| `NO FILE SYSTEM` | no V7 file system on the IDE device |
| `FILE NOT FOUND` | the file is not in the root directory |
| `FILE IS NOT A KERNEL` | the file has no valid program header |
| `READ ERROR` | the medium cannot be read |
| `UNKNOWN DEVICE` | the device name is not one of `:F0:` to `:F3:`, `:I0:`, `:I1:` |
