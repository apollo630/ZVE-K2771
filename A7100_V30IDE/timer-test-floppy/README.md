# Timer test floppy

A small program that starts from a floppy and tests the timer chip (PIT 8253) of the ZVE again and again, with the slow clock and at 15 MHz. Nothing is written to a floppy or an IDE device.

**Purpose (2026-12-25):** the self test of the new ROM reports a timer error at every cold start of Jens' machine so far ([results](../rom/v30ide/README.md#results-with-the-eproms)). The probable cause is that single accesses to the PIT fail at 15 MHz, but this is not proven. The floppy shows whether accesses fail or a timer counts wrong, which timer it is, if it only happens at 15 MHz, and if it stops when the card gets warm.

**State:** version 1.0, tested in the simulation, not yet run on the machine.

| File | Content |
|---|---|
| [`timertest.asm`](timertest.asm) | source for as86 (Ubuntu package `bin86`), with comments |
| [`build.sh`](build.sh) | makes `timertest.bin` and the floppy image `timertest.img`, which is also in [`disk-images/`](../disk-images/README.md) |
| [`test_timertest.py`](test_timertest.py) | 5 cases in the [fast simulation](../sim/README.md#fast-simulation-emuc): two ROMs without an error, accesses that fail at 15 MHz, timer 2 that is never loaded, timer 2 that loses clocks |

## Use

1. Switch the machine off until the card is cold. Select the image in the Gotek.
2. Switch on. If the ACT reports the timer error and goes to the monitor, type `B :F3:` at once. If the ACT is good, the floppy starts by itself.
3. The first row appears about 7 s after the start, one more every 15 s, 8 rows in 2 minutes. Then the values of the first four access errors follow, and the monitor is back. Take a photo.

Start it again with `B :F3:` to go on. RESET stops it. The first test begins about 15 to 30 s after power-on, because the ACT and the terminal card come first; so an error that only exists in the first seconds is not seen.

## What the numbers mean

Each row has nine numbers of errors for the slow clock and nine for 15 MHz, always for the timers 0, 1 and 2:

| Column | Test | An error means |
|---|---|---|
| WRITE | load the timer with a changing number, wait 20 us, keep the value and read it, 999 times. The access has the clock of the column | the number in the timer is wrong: writing failed |
| READ | the same test | the number in the timer is right (it is read again with the slow clock), but the first reading was wrong |
| COUNT | start all timers, wait 9 ms, compare them, 250 times. All accesses are made with the slow clock, only the wait has the clock of the column | the timer has counted wrong although no fast access was involved |

- A wrong bit in the low byte can be too small to be seen, or a writing error can be counted as a reading error if the wrong number is near to the right one.
- If only the timers 0 and 2 differ by a little, it is not clear which one is wrong; both get an error.

| Result | Conclusion |
|---|---|
| errors only in WRITE and READ at 15 MHz | accesses fail at 15 MHz: the pulses are too short for the PIT, or the way to it (decoder, bus driver, contact) is too slow. [82C54-2](../rom/v30ide/README.md#changes-in-v24-and-v25) or repetitions in the ROM help |
| all three timers have a similar number of errors | the common part: pulses, data bus, decoder |
| errors of one timer only | this counter in the chip, so the chip itself |
| errors also in WRITE and READ with the slow clock | contact, data bus or a defective chip, not the clock |
| errors in COUNT | clock input or gate of a timer, for example a contact at the wire-wrap pins X903, X905 or X927; not the accesses |
| no errors, although the ACT had one just before | the error only exists in the first seconds after power-on, or it is very rare |

**Data sheet of the 8253-5** (Intel): read and write pulse at least 300 ns, data stable 250 ns before the end of the write pulse, data valid 200 ns after the start of the read pulse. The card gives 200 ns for reading and 133 ns for writing at 15 MHz.
