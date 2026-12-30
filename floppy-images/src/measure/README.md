# Measuring floppy and start floppy for 15 MHz

Two small programs that start from a floppy, as preparation for a [new ROM](../../../A7100_V30IDE/rom/new-rom-plan.md). No new EPROMs are needed. They write nothing to a floppy, a CF card or the DOM.

| Floppy | Purpose | State (2026-12-23) |
|---|---|---|
| **measure** 1.0 | measures the modified card with the slow clock and at 15 MHz and returns to the monitor. Shows why the floppy driver of the present ROM fails at 15 MHz, and gives the numbers for the time-outs of a new one | run on the machine of Jens, [results below](#results-on-the-machine) |
| **boot15** 1.0 | switches to 15 MHz and then boots another floppy, which the present ROM cannot do. Shows if SCP and MUTOS can start at 15 MHz | **SCP and MUTOS start at 15 MHz on the machine of Jens** (2026-12-23). [How to use it](#start-floppy-for-15-mhz) |

| File | Content |
|---|---|
| [`measure.asm`](measure.asm), [`boot15.asm`](boot15.asm) | sources for as86 (Ubuntu package `bin86`), with comments |
| [`measure.bin`](measure.bin), [`boot15.bin`](boot15.bin) | the programs |
| [`build.sh`](build.sh) | makes the `.bin` files and the floppy images `measure.img` and `boot15.img`: 653312 bytes, track 0 side 0 FM, all other tracks MFM. The finished images are in [`floppy-images/`](../../README.md) |

## Results on the machine

Photo of Jens, 2026-12-23. ZVE with V30, piggyback board V1.1, SRAM card, ROM V1.1 with patches for the RAM in AT28C64 with 150 ns, KES, Gotek as F3.

```
IDE 0: ready after 2 ms, PQI IDE DiskOnModule, 125 MByte, 0 errors
IDE 1: ready after 2 ms, SanDisk SDCFH-128 , 122 MByte, 0 errors
                                               SLOW CLOCK      FAST CLOCK
 1 CPU clock (MHz)                              3.69           15.00
 2 2000H turns of LOOP in the RAM (ms)         35.56           11.45
 3 Wait loop of the ROM for 20 ms (ms)         33.36            8.22
 4 Errors of PIT, PPI, PIC, USART                0   0   0   0    0   0   0   0
 5 Errors of the EPROMs                            0               0
 6 Errors of the RAM                               0               0
 7 KES ready after a reset (ms)                 1.08 - 1.08     1.10 - 1.11
 8 KES ready after a long reset (ms)            1.08 - 1.09     1.10 - 1.11
 9 KES answer 100 ms after a reset (ms)         0.47 - 0.48     0.48 - 0.48
10 KES from status to BUSY = 0 (us)               17 - 17         15 - 15
11 KES commands lost without a pause               0               0
12 Own driver: read 4 KByte (ms)                 793             731
13 ROM driver with longer limit: open (ms)       560             700
14 ROM driver with longer limit: read (ms)      1218            1219
15 ROM: KES resets ok of 20, time (ms)            20    1.24       0    1.08
16 ROM: open the drive (ms)                      590          not ready
17 ROM: read 4 KByte (ms)                       1218            1219
```

- **The cause of the floppy problem is proven.** After a reset the KES needs 1.10 to 1.11 ms (line 7). At 15 MHz the 200 turns of `kes_reset` are over after 1.08 ms at the latest (line 15), so it fails by a few hundredths of a
  millisecond, every time. With the slow clock they last about 4 ms. The same driver with a longer limit works at 15 MHz (lines 13 and 14).
- **Everything else in the driver works at 15 MHz**, also directly from the EPROM (line 17). The short reset pulse (line 8), an early start command (line 9), the missing look at `BUSY` (lines 10 and 11) do no harm.
- **No wrong data at 15 MHz** from PIT, PPI, PIC, USART, EPROMs, RAM and both IDE devices, although several parts run outside their data sheets. One machine, one run, room temperature.
- `LOOP` in the SRAM card takes 16.0 clocks per turn with the slow clock and 21.0 at 15 MHz. So programs in the RAM become only 3.1 times faster with a clock that is 4.07 times higher. Code in the EPROM becomes 4.06 times faster.
- Both IDE devices are ready within 2 ms after a reset without a power cycle; 2 ms is the smallest value that the program can show. The time after power-on was not measured, it can be longer.
- One command for 4 KByte (line 12) is faster than 16 commands for one sector each (lines 14, 17), even though the drive is a Gotek.

## Use of the measuring floppy

1. Put the image into the Gotek (F3 in the machine of Jens). Press reset, so that the slow clock is on.
2. Start it with `B :F3:` in the monitor. If no other drive is ready, the ACT starts it.
3. It takes about half a minute, 10 s more if the second IDE device is missing and its data lines float. Then the monitor is back.

If it hangs, the last line on the screen tells where. A printer at the Centronics port should be off, it would get up to 32 characters (the ACT writes to it, too).
The program needs a V30, 336 KByte of RAM and the ROM V1.1. With another ROM it leaves out the lines that call the ROM.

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

## Start floppy for 15 MHz

1. Put `boot15.img` into the drive and boot it (`B`, or the ACT starts it). It switches to 15 MHz and prints `Change the floppy in drive F3, then press RETURN:`.
2. Change to the floppy with the system, press RETURN. If the drive is not ready, the program asks again.
3. The clock stays at 15 MHz until the next reset or until the system changes it.

It opens the drive with a copy of the KES driver of the ROM, in which only the limit in `kes_reset` is higher, and then jumps into the boot routine of the ROM (F800:07A5, behind `find_device`) with the state that this routine expects.
So the system starts as usual, only at 15 MHz. The program needs a V30 and the ROM V1.1, otherwise it stops with a message.

**Result on the machine (Jens, 2026-12-23): SCP 1700 and MUTOS 1700 both start at 15 MHz.** The simulation had shown the same. Before that, Jens had started SCP with the slow clock and switched to 15 MHz in BASIC (`OUT 206,132`, `OUT 206,148`);
after that reading and writing a floppy worked (`PIP TEST.CMD=PIP.CMD[V]`, image compared). MUTOS has run at 15 MHz for several hours, also with floppies, without errors (Jens, 2026-12-23), so a second measurement with a warm machine is not needed.

## Simulation

Both programs were tested with [`emu.c`](../../../A7100_V30IDE/sim/README.md#fast-simulation-emuc) before they went to the machine. Since then its times are adjusted to the results above, so it now shows the same lines, except for the floppy times (12 to 14, 16, 17),
which are not realistic, and line 15 with 1.00 ms instead of 1.08 ms.

The measuring program was also run with a KES that needs 0.7 to 50 ms or a longer reset pulse, that reports `BUSY` = 0 up to 2 ms late, with EPROMs and RAM that give wrong data at 15 MHz, without IDE board, without one of the IDE devices, on an
8086, and from F0. The faults show up in the lines that are made for them. With EPROMs that give wrong data in every second access the lines 15 to 17 crash, therefore they come last. The start floppy was also run with an empty drive, without
changing the floppy, on an 8086 and with another ROM.
