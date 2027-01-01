# Floppy images

The newest version of every floppy that is made in this repository, ready for a Gotek (rule of Jens, 2026-12-24). 653312 bytes each, track 0 side 0 FM, all other tracks MFM. Boot them with `B :F3:`, or start the machine with the floppy inserted.

| Image | Version | Purpose | Run on the machine |
|---|---|---|---|
| [`v30ide-ram.img`](v30ide-ram.img) | ROM V2.7, 2027-01-01 | runs the [new ROM](../A7100_V30IDE/rom/v30ide/README.md#test-floppy-the-rom-in-the-ram) in the RAM, without changing the EPROMs. For V30 and 8086 | V2.7 not yet, V2.6 yes |
| [`cftest.img`](cftest.img) | 1.1, 2026-12-24 | [tests CF cards](src/cf-test/README.md) beside the DOM | yes |
| [`measure.img`](measure.img) | 1.0, 2026-12-23 | [measures the card](src/measure/README.md) at both clocks | yes |
| [`boot15.img`](boot15.img) | 1.0, 2026-12-23 | [start floppy](src/measure/README.md#start-floppy-for-15-mhz): switches to 15 MHz, then boots another floppy | yes |
| [`timertest.img`](timertest.img) | 1.2, 2026-12-25 | [compares two ways to read the timers of the PIT](src/timer-test/README.md), for the timer error after a cold start | yes |
| [`hwtest.img`](hwtest.img) | 1.3, 2027-01-01 | [hardware test](src/hardware-test/README.md) for a standard A7100 and the A7100_V30IDE, like the Robotron floppy LACS | [test 32 of V1.3](src/hardware-test/README.md#results-on-the-machine-version-13) and [all of V1.2](src/hardware-test/README.md#results-on-the-machine-version-12), no errors |
| [`v30ideboot.img`](v30ideboot.img) | 1.1 | [loads the MUTOS kernel](src/boot/README.md) from the IDE DOM or the CF card, by Jens | by Jens |

The sources are in `src/`, one folder with a README for each floppy; only the source of `v30ide-ram.img` is with the [ROM](../A7100_V30IDE/rom/v30ide/README.md).

`./build.sh` builds all of them from the sources and copies them here. Run it after every change of a floppy or of the ROM, and update the table. The names stay the same, older versions are in the history of the repository.

Not here: disks with SCP 1700, CP/K or MUTOS. They are Robotron software and stay out of this public repository.
