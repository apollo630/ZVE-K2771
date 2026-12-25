# Timer test floppy

A small program that starts from a floppy and compares the three timers of the PIT 8253 on the ZVE again and again, with the slow clock and at 15 MHz. Nothing is written to a floppy or an IDE device.

**Purpose:** the self test of the new ROM sometimes reports a timer error after a cold start of Jens' machine ([results](../rom/v30ide/README.md#results-with-the-eproms)). The floppy shall show the cause.

**State (2026-12-25):** version 1.0 has run once on the machine, [results below](#results-of-version-10). Version 1.1 shows size and kind of the errors; tested in the simulation, not yet run on the machine.

| File | Content |
|---|---|
| [`timertest.asm`](timertest.asm) | source for as86 (Ubuntu package `bin86`), with comments |
| [`build.sh`](build.sh) | makes `timertest.bin` and the floppy image `timertest.img`, which is also in [`disk-images/`](../disk-images/README.md) |
| [`test_timertest.py`](test_timertest.py) | 7 cases in the [fast simulation](../sim/README.md#fast-simulation-emuc): two ROMs without an error, wrong bits, lost clocks, accesses that fail |

## Use

1. Switch the machine off for at least 30 minutes. Select the image in the Gotek.
2. Switch on. If the ACT reports the timer error and goes to the monitor, take a photo and type `B :F3:`. If the ACT is good, the floppy starts by itself.
3. The first row appears about 4 s after the start, the table is complete after about 75 s. Then the monitor is back. Take a photo.

Start it again with `B :F3:` to go on. RESET stops it. The test begins about 15 to 30 s after power-on, because the ACT and the terminal card come first.

## What the program does

One run: load all timers with 0 (= 65536), then read them 9 times at intervals of about 1 ms. Every row of the table stands for 250 runs. There are three rows every 15 s:

| Row | Accesses to the timers | Waiting between them |
|---|---|---|
| `SLOW` | 3.69 MHz | 3.69 MHz |
| `15MHz` | 15 MHz | 15 MHz, as in the ROM |
| `MIXED` | 3.69 MHz | 15 MHz. The clock is switched twice for every sample |

The left half compares timer 2 with timer 0 (same clock, 1.2288 MHz), the right half timer 1 with timer 0 (timer 1 has one eighth of the clock). The usual difference is the median of all runs of the row. Allowed are 3 ticks for timer 2 and 12 for timer 1. One tick is 1/1.2288 us.

| Column | Meaning | Points to |
|---|---|---|
| START | the difference is wrong from the first sample on | a timer was loaded with a wrong number or started late |
| JUMP | only one sample is wrong, the next one is right again | the timer counts right, but a wrong value was read |
| STEP | wrong from one sample on | a timer has lost or gained clocks |

Behind the three numbers are the two most frequent sizes of the errors with their number, for example `-32*11`: 11 errors with the size -32. Sizes of 1024 and more are shown as -512 or +511. A size of 16, 32 or 64 points to a single wrong bit.

The last lines show the first run with an error of each kind of row: the pair, the difference in all 9 samples, the number of the wrong sample, and the values of the timers 0, 1 and 2 in this sample, as they were read (hexadecimal, they count down).

## Results of version 1.0

Run by Jens on 2026-12-25 about 17:40, after 10 minutes without power. The ACT of ROM V2.3 before it was good. Version 1.0 tested two things for each clock:

| Test | Slow clock | 15 MHz |
|---|---|---|
| WRITE, READ: load a timer, read it 20 us later; 8 × 999 times for each timer. Errors below about 50 ticks are not seen | **0 errors** | **0 errors** |
| COUNT: start all timers, wait 9 ms, compare; 8 × 250 times. All accesses with the slow clock. Allowed: 6 ticks between the timers 0 and 2, 24 for timer 1 | timer 2 wrong in 312 of 2000 runs, 37 to 44 in every row | see the next table |

COUNT at 15 MHz, 250 runs in each row:

| Seconds | 0 | 15 | 30 | 45 | 60 | 75 | 90 | 105 |
|---|---|---|---|---|---|---|---|---|
| timer 0 | 13 | 35 | 120 | 132 | 146 | 139 | 106 | 159 |
| timer 1 | 30 | 122 | 1 | 0 | 0 | 0 | 0 | 0 |
| timer 2 | 18 | 37 | 121 | 137 | 154 | 148 | 153 | 159 |

If only the timers 0 and 2 differ, both get an error, because it is not clear which one is wrong.

- **Accesses that fail at 15 MHz are not the main cause**, at least not when the card is warm: 24,000 loads and readings at 15 MHz without a large error, and COUNT finds errors although it makes no access at 15 MHz.
- The ACT was good in spite of this, because the ROM allows 40 ticks between timer 1 and the others and ignores a difference that only exists between the timers 0 and 2. So small differences seem to be normal on this machine, and the ACT only reports large ones.
- With the slow clock timer 2 was either good or clearly wrong (more than 24 ticks against timer 1), never only a little (timer 0 has no error, see the note above): a jump of a fixed size, for example one wrong bit, fits better than a slow drift. The size is not known, version 1.1 shows it.
- Not excluded: a weakness of the test. The simulation shows none of these errors.

**Data sheet of the 8253-5** (Intel): read and write pulse at least 300 ns, data stable 250 ns before the end of the write pulse, data valid 200 ns after the start of the read pulse. The card gives 200 ns for reading and 133 ns for writing at 15 MHz.
