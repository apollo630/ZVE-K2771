# Measuring floppy

A small program that starts from a floppy, measures the modified card with the slow clock and at 15 MHz, and returns to the monitor. It is the first step to a [new ROM](../rom/new-rom-plan.md):
it shows why the floppy driver of the present ROM fails at 15 MHz, and gives the numbers for the time-outs of a new one. No new EPROMs are needed. It writes nothing to a floppy, a CF card or the DOM.

**State (2026-12-23):** version 1.0, tested in the [simulation](../sim/README.md#fast-simulation-emuc), sent to Jens for his Gotek. No results from the machine yet.

| File | Content |
|---|---|
| [`measure.asm`](measure.asm) | source for as86 (Ubuntu package `bin86`), with comments |
| [`measure.bin`](measure.bin) | the program |
| [`build.sh`](build.sh) | makes `measure.bin` and the floppy image `measure.img`: 653312 bytes, track 0 side 0 FM, all other tracks MFM. The image is not stored here |

## Use

1. Put the image into the Gotek (F3 in the machine of Jens). Press reset, so that the slow clock is on.
2. Start it with `B :F3:` in the monitor. If no other drive is ready, the ACT starts it.
3. It takes about half a minute, 10 s more if the second IDE device is missing and its data lines float. Then the monitor is back.

If it hangs, the last line on the screen tells where. A printer at the Centronics port should be off, it would get up to 32 characters (the ACT writes to it, too).
The program needs a V30, 336 KByte of RAM and the ROM V1.1 (original or patched). With another ROM it leaves out the lines that call the ROM.

## What the lines mean

Left column: 3.6864 MHz. Right column: 15 MHz, only for the measured part. Between the measurements the program goes back to the slow clock, prints there and reads the timer there.

| Line | Measurement | What it is good for |
|---|---|---|
| IDE 0, 1 | time from the end of the reset (`SRST`) until the device is ready, name, size. Then 50 × IDENTIFY at 15 MHz, number of words that differ from the slow read | waiting time of the IDE loader in the ROM |
| 1 | CPU clock: 250 shifts by 255 against 250 shifts by 55, exactly 50,000 clocks | is the clock switch really on, is the clock right |
| 2 | 2000H turns of `LOOP` in the SRAM card | window of the timer test for 15 MHz, wait states of the SRAM card |
| 3 | wait routine of the ROM for 20 ms (`keyb_wait_short`, F800:3BB6): 5800 turns of `LOOP` in the EPROM | how wrong the counted delays of the ROM are, wait states of the EPROM |
| 4 | 2000 accesses each to PIT, PPI, PIC and USART with pauses, number of errors | the strobes are shorter than the data sheets allow |
| 5 | EPROMs compared 25 times with a copy in the RAM, number of wrong words | are the EPROMs fast enough at 15 MHz |
| 6 | 64 KByte copied and compared 4 times as words, once as single bytes, number of errors | SRAM card at 15 MHz |
| 7 | 20 resets of the KES as the ROM does them, shortest and longest time from the end of the reset to `BUSY` = 0 | **the ROM waits only about 1 ms at 15 MHz** |
| 8 | the same with a reset pulse of 2 ms | is the pulse of the ROM too short at 15 MHz? Then line 7 shows `no answer` and line 8 a time |
| 9 | the same with the short pulse, but the start command comes 100 ms after the reset. Time from the start command | does the KES lose a start command that comes too early? Then line 7 shows `no answer` and line 9 a time |
| 10 | 50 commands, time from the status semaphore to `BUSY` = 0 | the ROM starts the next command after a counted delay without a look at `BUSY` |
| 11 | 50 commands that start directly after the status of the command before, number of commands without an answer (stops at 3) | does this do any harm |
| 12 | 4 KByte from cylinder 1 with commands of the program | the KES at 15 MHz without the ROM |
| 13, 14 | KES driver of the ROM, copied into the RAM, with one change: `kes_reset` waits 65535 turns instead of 200. Open the drive, read 4 KByte | **works at 15 MHz if the time-out is the only fault** |
| 15 | `kes_reset` of the ROM, 20 times: number of answers in time, longest duration | fails at 15 MHz if the time-out is the fault |
| 16, 17 | driver of the ROM, unchanged, in the EPROM. Line 17 opens the drive with the slow clock and only reads at 15 MHz | shows which part of the driver fails |

Messages instead of a number: `no answer` (3 s), `not ready` (`kes_open` found no floppy), `read error` (`kes_read` gave up), `hangs` (8 s, ended by a watchdog), `error` and the hard error bytes of the KES, `wrong` (data
differ from those of the slow read), `other ROM`.

## Results in the simulation

```
V30IDE MEASURING FLOPPY 1.0, 2026-12-23, STARTED FROM F3
IDE 0: ready after 2 ms, KINGSTON-SIM MASTER 128MB , 95 MByte, 0 errors
IDE 1: ready after 349 ms, CF CARD-SIM SLAVE 512MB , 47 MByte, 0 errors
                                               SLOW CLOCK      FAST CLOCK
 1 CPU clock (MHz)                              3.69           15.00
 2 2000H turns of LOOP in the RAM (ms)         31.12            9.02
 3 Wait loop of the ROM for 20 ms (ms)         31.90            7.85
 4 Errors of PIT, PPI, PIC, USART                0   0   0   0    0   0   0   0
 5 Errors of the EPROMs                            0               0
 6 Errors of the RAM                               0               0
 7 KES ready after a reset (ms)                 1.88 - 1.88     1.90 - 1.90
 8 KES ready after a long reset (ms)            1.88 - 1.88     1.90 - 1.90
 9 KES answer 100 ms after a reset (ms)         0.01 - 0.01     0.00 - 0.00
10 KES from status to BUSY = 0 (us)               26 - 26         29 - 29
11 KES commands lost without a pause               0               0
12 Own driver: read 4 KByte (ms)                  40              40
13 ROM driver with longer limit: open (ms)        25              24
14 ROM driver with longer limit: read (ms)        83              79
15 ROM: KES resets ok of 20, time (ms)            20    2.05       0    0.97
16 ROM: open the drive (ms)                       25          not ready
17 ROM: read 4 KByte (ms)                         83              79
Ready. Please take a photo of the screen.
```

The lines 7 to 17 only show what was put into the model: a KES that needs 1.9 ms after a reset. This value is **assumed**. It lies between the limits of the ROM, 0.97 ms at 15 MHz and 2.05 ms with the slow clock (line 15), and with it the
command `B` gives `No device ready` at 15 MHz and works with the slow clock, as on the machine of Jens. The floppy times are not realistic.

The program was also run with a KES that needs 0.7 ms or a longer reset pulse, that reports `BUSY` = 0 up to 2 ms late, with EPROMs and RAM that give wrong data at 15 MHz, without IDE board, without one of the IDE devices, on an
8086, and from F0. The faults show up in the lines that are made for them. With EPROMs that give wrong data in every second access the lines 15 to 17 crash, therefore they come last.
