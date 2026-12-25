# Floppy images

The newest version of every floppy that is made in this repository, ready for a Gotek (rule of Jens, 2026-12-24). 653312 bytes each, track 0 side 0 FM, all other tracks MFM. Boot them with `B :F3:`, or start the machine with the floppy inserted.

| Image | Version | Purpose | Run on the machine |
|---|---|---|---|
| [`v30ide-ram.img`](v30ide-ram.img) | ROM V2.6, 2026-12-25 | runs the [new ROM](../rom/v30ide/README.md#test-floppy-the-rom-in-the-ram) in the RAM, without changing the EPROMs | not yet (V2.4: yes) |
| [`cftest.img`](cftest.img) | 1.1, 2026-12-24 | [tests CF cards](../cf-test-floppy/README.md) beside the DOM | yes |
| [`measure.img`](measure.img) | 1.0, 2026-12-23 | [measures the card](../measure-floppy/README.md) at both clocks | yes |
| [`boot15.img`](boot15.img) | 1.0, 2026-12-23 | [start floppy](../measure-floppy/README.md#start-floppy-for-15-mhz): switches to 15 MHz, then boots another floppy | yes |
| [`timertest.img`](timertest.img) | 1.2, 2026-12-25 | [compares two ways to read the timers of the PIT](../timer-test-floppy/README.md), for the timer error after a cold start | not yet (1.0 and 1.1: yes) |
| [`hwtest.img`](hwtest.img) | 1.2, 2026-12-25 | [hardware test](../hardware-test-floppy/README.md) for a standard A7100 and the A7100_V30IDE, like the Robotron floppy LACS | not yet ([1.1: yes](../hardware-test-floppy/README.md#results-on-the-machine-version-11), 1D, 14 and 21 with errors of the program) |
| [`v30ideboot.img`](v30ideboot.img) | 1.1 | [loads the MUTOS kernel](../boot-floppy/README.md) from the IDE DOM or the CF card, by Jens | by Jens |

`./build.sh` builds all of them from the sources and copies them here. Run it after every change of a floppy or of the ROM, and update the table. The names stay the same, older versions are in the history of the repository.

Not here: disks with SCP 1700, CP/K or MUTOS. They are Robotron software and stay out of this public repository.
