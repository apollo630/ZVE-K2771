# Timer test floppy

A small program that starts from a floppy and compares the three timers of the PIT 8253 on the ZVE again and again, with the slow clock and at 15 MHz. Nothing is written to a floppy or an IDE device.

**Purpose:** ROM V2.3 reported a timer error after cold starts of Jens' machine ([results](../../../A7100_V30IDE/rom/v30ide/README.md#results-with-the-eproms)). The versions 1.0 and 1.1 showed the cause: **the timers count correctly, but the ROM read them in an order that this PIT does not support** ([below](#cause)). Version 1.2 compares the old order with the new one of ROM V2.6 and [proved the cause on the machine](#results-of-version-12).

**State (2026-12-26): done.** All three versions have run on the machine, results below. ROM V2.6 with the new order is in the EPROMs since 2026-12-26, the timer error is gone.

| File | Content |
|---|---|
| [`timertest.asm`](timertest.asm) | source for as86 (Ubuntu package `bin86`), with comments |
| [`build.sh`](build.sh) | makes `timertest.bin` and the floppy image `timertest.img`, which is also in [`floppy-images/`](../../README.md) |
| [`test_timertest.py`](test_timertest.py) | 8 cases in the [fast simulation](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc): two ROMs, a PIT that holds all values, wrong bits, lost clocks, accesses that fail |

## Use

1. Select the image in the Gotek and switch on. A cold start is not necessary, but does no harm.
2. If the ACT is good, the floppy starts by itself. If it ends in the monitor, type `B :F3:`.
3. The table is complete after about 60 s. Then the monitor is back. Take a photo.

**Good result:** errors in the rows `ALL`, none in the rows `ONE`; the last line is `>>> ERRORS WITH ALL: n, WITH ONE: 0`. RESET stops the test.

## What the program does

One run: load all timers with 0 (= 65536), then read them 9 times at intervals of about 1 ms. Every row of the table stands for 250 runs. There are four rows every 20 s:

| Row | Order of the accesses | Clock |
|---|---|---|
| `ALL SLOW`, `ALL 15MHz` | latch the timers 0, 1 and 2, then read them. ROM V2.3 to V2.5 | 3.69 or 15 MHz |
| `ONE SLOW`, `ONE 15MHz` | latch and read timer 0, then timer 1, then timer 2. Since ROM V2.6 | 3.69 or 15 MHz |

The left half compares timer 2 with timer 0 (same clock, 1.2288 MHz), the right half timer 1 with timer 0 (timer 1 has one eighth of the clock). The usual difference is the median of all runs of the row. Allowed are 3 ticks for timer 2 and 12 for timer 1. One tick is 1/1.2288 us.

| Column | Meaning | Points to |
|---|---|---|
| START | the difference is wrong from the first sample on | a timer was loaded with a wrong number or started late |
| JUMP | only one sample is wrong, the next one is right again | the timer counts right, but a wrong value was read |
| STEP | wrong from one sample on | a timer has lost or gained clocks |

Behind the three numbers are the two most frequent sizes of the errors with their number, for example `-32*11`: 11 errors with the size -32. Sizes of 1024 and more are shown as -512 or +511.

The lines below the table show the first run with an error for each kind of row: the pair, the difference in all 9 samples, the number of the wrong sample, and the values of the timers 0, 1 and 2 in this sample, as they were read (hexadecimal, they count down).

## Results of version 1.2

Run by Jens on 2026-12-25 at 20:44 with a warm machine, ROM V2.3, the ACT before it was good. **`>>> ERRORS WITH ALL: 1319, WITH ONE: 0`.** This proves the [cause](#cause): only the order of the accesses is different.

| Row, 250 runs each | Timer 2, after 0, 20 and 40 s | Most frequent size | Timer 1, after 0, 20 and 40 s | Most frequent sizes |
|---|---|---|---|---|
| `ALL SLOW` | 105, 108, 109 | +4 | 43, 43, 41 | +57, +60 |
| `ALL 15MHz` | 281, 280, 282 | +256, +257 | 6, 11, 10 | +25, +119 |
| `ONE SLOW` | **0, 0, 0** | | **0, 0, 0** | |
| `ONE 15MHz` | **0, 0, 0** | | **0, 0, 0** | |

- All errors are of the kind JUMP: the timers count right, single values are read wrong.
- First run with an error, timers 0, 1 and 2: `C898 F909 C830` (SLOW, sample 7, 4 too many), `D920 FB22 D801` (15MHz, sample 6, 257 too many). In the second one timer 2 is just below a carry between the two bytes, as expected from the cause.
- The machine was warm. So the error does not need a cold machine, only an unlucky moment.

## Results of version 1.1

Run by Jens on 2026-12-25 after more than one hour without power. Power-on at 19:48: `CPU 15.00 MHz  . ? . . .`, NOGO; `USART/TIMER` and `GENERAL` were good. Run 1 ended at 19:50, run 2 at 19:54. Version 1.1 used only the order `ALL`. `MIXED` means: accesses with the slow clock, waiting at 15 MHz.

Errors of timer 2 in 250 runs (START, JUMP, STEP) and their most frequent size:

| Seconds | Run 1, SLOW | Run 1, 15MHz | Run 1, MIXED | Run 2, SLOW | Run 2, 15MHz | Run 2, MIXED |
|---|---|---|---|---|---|---|
| 0 | 0 200 13, +7 | **93 32 172, -256** | 0 169 2, +6 | 0 210 10, +7 | 0 45 0, +14 | 0 265 78, +256 |
| 15 | 0 204 6, +7 | 5 149 6, +256 | 0 126 13, +6 | 0 212 8, +7 | 0 25 0, +15 | 0 260 90, +256 |
| 30 | 0 203 11, +7 | 0 38 2, +4 | 0 220 60, +255 | 0 212 8, +7 | 0 39 0, +4 | 0 311 62, +256 |
| 45 | 0 208 5, +7 | 0 33 2, +7 | 2 170 34, +4 | 0 210 8, +7 | 0 31 1, +8 | 0 339 58, +256 |
| 60 | 0 209 4, +7 | 0 35 2, +7 | 1 9 3, +4 | 0 216 4, +7 | 0 34 0, +4 | 0 357 43, +7 |

Timer 1: 75 to 90 errors in every row SLOW, 5 to 13 at 15 MHz, 33 to 75 with MIXED, almost all of them JUMP.

First run with an error, timers 0, 1 and 2: run 1 `D7ED FAF4 D788` (SLOW), `FB1D FF61 FAFD` (15MHz), `F980 FF26 F900` (MIXED); run 2 `D7ED FAF3 D788`, `FB0D FF5F FAE0`, `E567 FCA2 E406`.

In the first row at 15 MHz the usual difference is itself wrong: in about 157 of 250 runs the first value of timer 2 was wrong by 256, and the program took the other 93 for the errors.

## Cause

The 8253 can latch the value of a counter, so that both bytes belong together although it goes on counting. **The PIT on the card (Mitsubishi M5L8253P-5) holds only the value that was latched first.** If the timers 1 and 2 are latched before timer 0 has been read, the commands have no effect, and both are read while they count. Then two things go wrong:

- **Carry between the two bytes:** timer 2 is at C804, the program reads 04. 5 ticks later (17 with the slow clock) the timer is at C7FF, and the program reads C7. The result C704 is wrong by 256.
- **Count during the read pulse:** all bits are 0 that are 0 in the old or in the new value. F920 and F91F give F900. This explains the sizes 4, 7, 8, 15, 16, 31 and so on, and why all of them have the same sign.

**Proof:** the difference between the timers 0 and 2 shows when timer 2 was really read. In ticks, without the error that is shown for the sample:

| Row | Calculated, value latched | Calculated, read while counting | Photos |
|---|---|---|---|
| SLOW | -21 | 96 | 97 |
| 15MHz | -7 | 32 | 32 and 31 |
| MIXED | -20 | 96 | 98 and 97 |

- With this behaviour the [simulation](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc) shows the same kind of table (SLOW: 180 JUMP, 7 STEP, size +7, and even the same value D788 in the same sample, calculated with 9.832 MHz / 8 for the timers), and with ROM V2.3 the line of the photo: `CPU 15.00 MHz  . ? . . .    EXPECTED AT LEAST 7.50 MHz  NOGO`.
- WRITE and READ of version 1.0 latched one timer and read it at once: no error in 48,000 tests.
- The numbers of errors do not agree everywhere, because they depend on the exact moment of every access.

**Why only after a cold start?** V2.3 measures once with fixed delays, so it always reads timer 2 at almost the same count. The bad window is only 5 ticks wide, and in the simulation V2.3 misses it by about 10 of 14,300 ticks. In the cold machine the wait loop was about 1 % faster (1251 instead of 1267 ticks for the first sample). Probably the SRAM card needs 3 instead of 4 wait states more often then. This is a guess, not measured.

**Data sheets:** the one of the Intel 8253 describes the latch for one counter and says nothing about several ones. The one of the 82C54 allows it: "Multiple Counter Latch Commands may be used to latch more than one Counter." For the Mitsubishi chip no data sheet with a statement about it was found.

**Rule for own programs: latch one counter and read it before the next one is latched.** The other floppies here do this already. The [hardware test floppy](../hardware-test/README.md) V1.2 was checked for it on 2026-12-26 (question of Jens): all four places that read a timer latch one and read it at once, and in the simulation about 490,000 reads in all tests on both computers had no second latch before the first value was read.

## Results of version 1.0

Run by Jens on 2026-12-25 about 17:40, after 10 minutes without power. The ACT of ROM V2.3 before it was good. Version 1.0 tested two things for each clock:

| Test | Slow clock | 15 MHz |
|---|---|---|
| WRITE, READ: load a timer, latch and read it 20 us later; 8 × 999 times for each timer. Errors below about 50 ticks are not seen | **0 errors** | **0 errors** |
| COUNT: start all timers, wait 9 ms, latch all, read all, compare; 8 × 250 times. All accesses with the slow clock. Allowed: 6 ticks between the timers 0 and 2, 24 for timer 1 | timer 2 wrong in 312 of 2000 runs, 37 to 44 in every row | see the next table |

COUNT at 15 MHz, 250 runs in each row:

| Seconds | 0 | 15 | 30 | 45 | 60 | 75 | 90 | 105 |
|---|---|---|---|---|---|---|---|---|
| timer 0 | 13 | 35 | 120 | 132 | 146 | 139 | 106 | 159 |
| timer 1 | 30 | 122 | 1 | 0 | 0 | 0 | 0 | 0 |
| timer 2 | 18 | 37 | 121 | 137 | 154 | 148 | 153 | 159 |

If only the timers 0 and 2 differ, both get an error, because it is not clear which one is wrong. The errors of COUNT have the [cause above](#cause); accesses at 15 MHz are not the reason.

**Data sheet of the 8253-5** (Intel): read and write pulse at least 300 ns, data stable 250 ns before the end of the write pulse, data valid 200 ns after the start of the read pulse. The card gives 200 ns for reading and 133 ns for writing at 15 MHz. So the PIT works outside its data sheet, but no error from this has been seen.
