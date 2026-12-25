# A7100_V30IDE

Modification of a ZVE K2771 by Jens: NEC V30 at 15 MHz instead of the 8086, IDE interface on a piggyback board, separate 1 MiB SRAM
board (A7100_SRAM), patched ROM. The machine runs MUTOS 1700 with an own IDE driver. The unmodified card is in
[`../original/`](../original/README.md).

**Status (2026-12-25): the [schematic](schematic/README.md) of the complete modified card is done ([PDF](schematic/A7100_V30IDE.pdf)). The [patched ROM](rom/README.md) is filed and explained. The IDE driver is [reviewed](mutos-ide-driver.md), its source stays out of the repository. The [boot floppy](boot-floppy/README.md) is filed and tested in the simulation. All data announced by Jens have arrived. The [new ROM](rom/v30ide/README.md) V2.3 is fitted since 2026-12-25; a timer error at three cold starts, five good starts ([results](rom/v30ide/README.md#results-with-the-eproms)). The cause is the order in which the ROM reads the timers; V2.6 corrects it, passes the simulation and has not run on the machine yet.**

## Folders

Folders are created when their data arrive.

| Folder | Content | Status |
|---|---|---|
| [`machine-configuration.md`](machine-configuration.md) | **which card is in which slot** of the machine, checked against the manuals | present |
| [`ide-board/`](ide-board/README.md) | piggyback board A7100_V30IDE V1.1: KiCad project, production data, GAL sources, connection to the ZVE | present |
| [`sram/`](sram/README.md) | the A7100_SRAM board, for information; why SCP 1700 and CP/K do not boot with 1 MiB, and how they would | present |
| [`zve-changes.md`](zve-changes.md) | all changes on the ZVE: cut tracks, wires, replaced or removed parts, jumpers | present |
| [`memory-timing.md`](memory-timing.md) | measured memory accesses at 3.75 and 15 MHz with OPS and SRAM card, where the wait states come from | present |
| [`cf-hotplug.md`](cf-hotplug.md) | why only SanDisk cards can be inserted during operation and why the master gets read errors, tests and proposals | present |
| [`rom/`](rom/README.md) | patched ROM: images, tools of Jens, every patch explained | present |
| [`rom/v30ide/`](rom/v30ide/README.md) | **new ROM**: runs at 15 MHz, self test for this machine, boots from floppies and IDE. Sources, manual, tests. [Reasons and findings](rom/new-rom-plan.md), also if the machine can run [at 15 MHz only](rom/new-rom-plan.md#15-mhz-only) | V2.3 is in the EPROMs of the machine (2026-12-25), V2.6 is ready for the test |
| [`measure-floppy/`](measure-floppy/README.md) | floppy that measures the card at both clocks, with the results of the machine; start floppy that boots other floppies at 15 MHz | present |
| [`timer-test-floppy/`](timer-test-floppy/README.md) | floppy that tests the timer chip at both clocks. It found the [cause](timer-test-floppy/README.md#cause) of the timer error after a cold start: the PIT holds only one latched value at a time | 1.0 and 1.1 have run on the machine (2026-12-25). 1.2 compares the old and the new order of the accesses, not yet run |
| [`hardware-test-floppy/`](hardware-test-floppy/README.md) | floppy with 33 hardware tests like the Robotron floppy LACS, for a standard A7100 and for this machine, with a [reference manual](hardware-test-floppy/doc/Hardware-Test-V1.2.pdf) | 1.2 (2026-12-25), passes in the simulation, not yet run on the machine. 1.1 ran there, 1D, 14 and 21 had errors of the program |
| [`cf-test-floppy/`](cf-test-floppy/README.md) | floppy that tests CF cards beside the DOM, to find out why some are not recognised | done: the DOM covers the status of the cards |
| [`mutos-ide-driver.md`](mutos-ide-driver.md) | review of the IDE driver for MUTOS 1700; the source is not in this repository (decision of Jens, 2026-12-22) | present |
| [`boot-floppy/`](boot-floppy/README.md) | boot loader that loads the MUTOS kernel from the IDE device, own as86 code, with a test and a review | present |
| [`disk-images/`](disk-images/README.md) | the newest images of all floppies above, ready for a Gotek | present |
| [`schematic/`](schematic/README.md) | complete modified ZVE with the piggyback board, changes against the original marked in red | present |
| `tools/` | generator and check of the schematic | present |
| [`sim/`](sim/README.md) | simulation of the interrupt acknowledge and of accesses to memory, EPROM and ports at 15 MHz; [`emu.c`](sim/README.md#fast-simulation-emuc) runs the ROM, SCP 1700 and the start of MUTOS in less than a second | present |
| `pics/` | photos of the piggyback board, the modified card and the machine, sketches and timing measurements (photos reduced to 3000 pixels; the date in `DSC*` is wrong) | present |

## Plan

1. File the data as received, check that they are complete.
2. Write the changes on the ZVE as a machine-readable list relative to the original netlists
   (`../original/schematics/K2771.10/kicad/netlist/`), so that original and modification cannot drift apart.
3. Check the list against the piggyback board, the ROM and the photos.
4. Generate the schematic of the modified card and compare its netlist with the list. (Steps 1–4 done for the ZVE and the piggyback board.)
5. Disassemble the ROM changes against the commented sources of V1.1. (Done: [rom/README.md](rom/README.md).)

## Findings

- **1 MiB RAM on real hardware:** the [photo of 2023-10-22](sram/pics/IMG_20231022_174628_436.jpg) shows `TOTAL MEMORY = 992K`, exactly what the simulation predicts for the
  original ROM. The patched ROM then prints `BAD RAM OR UNEXPECTED RAM SIZE, SKIP PARITY TEST` and continues; the simulation of the patched image shows the same.
- The same photo shows MUTOS 1700 V1.1 with 880k, `V30 IDE Based E000`, and two flash disks (master: IDE DOM, 125 MiB; slave: CF card, 977 MiB).
- **PCLK:** the D71011 gives half the CPU clock, so the USART gets 7.5 MHz at its CLK input in fast mode (original 2.4576 MHz). That is more than the
  8251A is specified for (from memory, to be checked with the data sheet; the CMOS version MSM82C51A-2 allows 6.25 MHz). The baud rate comes from the PIT and does not change. The keyboard works at 15 MHz in MUTOS and SCP.
- The timers and the bus clock keep their own crystal (9.832 MHz), only the CPU side changes its speed.

- **Race in the interrupt acknowledge** of the original circuit, found by Jens with the ASP at 15 MHz, fixed with two inverters: [zve-changes.md](zve-changes.md#inta-glitch-fix-no-4).

- **Clock:** ROM, ACT and boot floppy run at 3.6864 MHz, MUTOS switches to 15 MHz (Jens, 2026-12-22): [reasons](ide-board/README.md#clock-switching-and-the-reason-for-it). Only the present ROM needs the slow clock
  ([15 MHz only](rom/new-rom-plan.md#15-mhz-only)); the [new ROM](rom/v30ide/README.md) switches to 15 MHz itself.
- **The parts work at 15 MHz** (measured 2026-12-23): no wrong data from PIT, PPI, PIC, USART, EPROMs, SRAM card and both IDE devices. The floppy driver of the ROM fails only because it waits 1.08 ms for the KES, which needs 1.10 ms after a reset:
  [results](measure-floppy/README.md#results-on-the-machine).
- **Memory at 15 MHz:** 3 or 4 wait states with the SRAM card, 10 or 11 with the OPS. Two of them come from the enable delay of the 8288, the rest from the wait generator and the READY logic: [memory-timing.md](memory-timing.md).
  Goal of Jens for a future version: no wait states at all.
- **Jumpers:** all wire-wrap jumpers of the modified card are in the original state (Jens, 2026-12-22).
- **Slots** (Jens, 2026-12-22 and 2026-12-24): the ZVE is in slot 3 (third from below), the 1 MiB SRAM card in slot 2, in place of the OPS cards. All slots: [machine-configuration.md](machine-configuration.md).
  Conclusions from the slot table of the operating manual ([a7100-system.md](../original/docs/a7100-system.md#slots-17)), not measured:
  - Slot 3 is the normal ZVE slot of a machine without a ZPS (set-ups a1 and a2).
  - Slot 3 is on neither secondary bus. `/HIGH`, `/LOW` and `/PROM-LOCK` on X2 therefore reach no other card, and the SRAM card can reach the ZVE only over the
    system bus X1.
  - The priority chain is not affected: the KES (slot 5) and the graphics or character card (slot 6) come before the ZVE, the normal OPS slots
    (2, 4, 1 or 7) after it.
  - X1:C11 is listed as "no bus connection" for every slot, so the IDE LED wire has to start at the contact of slot 3. In another slot the LED
    stays dark, everything else on that contact stays unaffected.

## Open questions

1. Do the read errors of the master after a change of the CF card come from the driver, as expected? Tests in [cf-hotplug.md](cf-hotplug.md#tests).
2. The V30 has to keep the `/BHE` level on pin 34 in T2–T4, because the card does not latch it
   ([simulation](../original/sim/README.md#findings-about-the-circuit)). The machine runs, so it seems to do so.
3. An IDE access starts as a system bus cycle: `/LBADROUT` depends on `/IORC` or `/AIOWC`, which come after the address. Does the arbiter request the system bus
   before that? To be checked in the simulation.

Solved:

- **Slot of the SRAM card** (2026-12-24, Jens): slot 2, see [machine-configuration.md](machine-configuration.md).
- **SCP 1700 and MUTOS start at 15 MHz** (2026-12-23, Jens, with the [start floppy](measure-floppy/README.md#start-floppy-for-15-mhz)). MUTOS has run at 15 MHz for several hours, also with floppies, without errors.
  So the new ROM boots at 15 MHz.
- **EPROM and ports of the board at 15 MHz** (2026-12-23): one wait state as at the slow clock, by [simulation](sim/README.md#eprom-and-ports-of-the-board-run_localpy) and by the measured time of a loop in the EPROM. So the EPROMs should have 100 ns, and
  the strobes for PPI, PIT, PIC and USART are only 200 ns (read) and 133 ns (write) long, less than the data sheets ask for (8259A: 235 and 290 ns). The ROM chips are AT28C64-15PC with 150 ns (Jens, 2026-12-24). In the machine all of
  them work without errors.
- **Divide error caused by a floating bus** (2026-12-23, Jens): an earlier version of the IDE decoder answered interrupt acknowledge cycles. The present decoder does not. The resistor in Jens' memory was a pull-down
  at AD14 and is not needed any more: [zve-changes.md](../docs/verification.md#divide-error-solved).
