# A7100_V30IDE

Modification of a ZVE K2771 by Jens: NEC V30 at 15 MHz instead of the 8086, IDE interface on a piggyback board, separate 1 MiB SRAM
board (A7100_SRAM), [new ROM](rom/v30ide/README.md). The machine runs MUTOS 1700 with an own IDE driver. The unmodified card is in
[`../original/`](../original/README.md).

**Status (2027-01-01): the [schematic](schematic/README.md) of the complete modified card is done ([PDF](schematic/A7100_V30IDE.pdf)). The IDE driver is [reviewed](docs/mutos-ide-driver.md), its source stays out of the repository. The [boot floppy](../floppy-images/src/boot/README.md) is filed and tested in the simulation. All data announced by Jens have arrived. The [new ROM](rom/v30ide/README.md) V2.6 is in the EPROMs since 2026-12-26, all tests GO, also after a cold start. V2.7, which also supports the 8086 and a ZVE without the V30IDE board, runs on a second card with an 8086 since 2026-12-31 ([first test](rom/v30ide/README.md#first-test-of-v27), SRAM card and OPS, without an error). The timer error of V2.3 after cold starts is gone; its cause was the order in which the ROM read the timers ([proof](../floppy-images/src/timer-test/README.md#results-of-version-12)).**

## Folders

Only the hardware of today is described here. The planned card with a Raspberry Pi is in [`../A7100_RASPI/`](../A7100_RASPI/README.md).

| Folder | Content | Status |
|---|---|---|
| [`schematic/`](schematic/README.md) | **[schematic (PDF)](schematic/A7100_V30IDE.pdf)** of the complete modified ZVE with the piggyback board, changes against the original marked in red | present |
| [`ide-board/`](ide-board/README.md) | piggyback board A7100_V30IDE V1.1: KiCad project ([schematic as PDF](ide-board/kicad/a7100_v30ide.pdf)), production data, GAL sources, connection to the ZVE | present |
| [`docs/zve-changes.md`](docs/zve-changes.md) | all changes on the ZVE: cut tracks, wires, replaced or removed parts, jumpers | present |
| [`sram/`](sram/README.md) | the A7100_SRAM board, for information; why SCP 1700 and CP/K do not boot with 1 MiB, and how they would | present |
| [`rom/v30ide/`](rom/v30ide/README.md) | **new ROM**: for V30 and 8086, runs at 15 MHz with the V30, self test for this machine, boots from floppies and IDE. Sources, manual, tests. [Reasons and findings](rom/new-rom-plan.md), also if the machine can run [at 15 MHz only](rom/new-rom-plan.md#15-mhz-only) | V2.6 is in the EPROMs of the machine (2026-12-26), all tests GO, also after a cold start (2026-12-27). V2.7 (2027-01-01): runs with an 8086 on a second card, with V30 and IDE simulation only |
| [`docs/machine-configuration.md`](docs/machine-configuration.md) | **which card is in which slot** of the machine, checked against the manuals | present |
| [`docs/memory-timing.md`](docs/memory-timing.md) | measured memory accesses at 3.75 and 15 MHz with OPS and SRAM card, where the wait states come from | present |
| [`docs/cf-hotplug.md`](docs/cf-hotplug.md) | why only SanDisk cards can be inserted during operation and why the master gets read errors, tests and proposals | present |
| [`docs/mutos-ide-driver.md`](docs/mutos-ide-driver.md) | review of the IDE driver for MUTOS 1700; the source is not in this repository (decision of Jens, 2026-12-22) | present |
| [`docs/mutos-improvements.md`](docs/mutos-improvements.md) | findings about the speed of the MUTOS kernel and of the IDE driver, possible improvements (2027-01-01) | present |
| `tools/` | generator and check of the schematic | present |
| [`sim/`](sim/README.md) | simulation of the interrupt acknowledge and of accesses to memory, EPROM and ports at 15 MHz; [`emu.c`](sim/README.md#fast-simulation-emuc) runs the ROM, SCP 1700 and the start of MUTOS in less than a second | present |
| `pics/` | photos of the piggyback board, the modified card and the machine, sketches and timing measurements (photos reduced to 3000 pixels; the date in `DSC*` is wrong) | present |

The floppies made for this card are in [`floppy-images/`](../floppy-images/README.md), the images directly there and the sources in `src/`:

| Folder in `floppy-images/src/` | Content | Status |
|---|---|---|
| [`measure/`](../floppy-images/src/measure/README.md) | floppy that measures the card at both clocks, with the results of the machine; start floppy that boots other floppies at 15 MHz | present |
| [`timer-test/`](../floppy-images/src/timer-test/README.md) | floppy that tests the timer chip at both clocks. It found the [cause](../floppy-images/src/timer-test/README.md#cause) of the timer error after a cold start: the PIT holds only one latched value at a time | done (2026-12-25): 1.2 compared the old and the new order of the accesses on the machine, 1319 errors against 0 |
| [`hardware-test/`](../floppy-images/src/hardware-test/README.md) | floppy with 33 hardware tests like the Robotron floppy LACS, for a standard A7100 and for this machine, with a [reference manual](../floppy-images/src/hardware-test/doc/Hardware-Test-V1.3.pdf) | 1.3 (2027-01-01, only test 32 changed), passes in the simulation, test 32 also on the machine (806 runs); 1.2 passes on the machine (2026-12-26: 47 tests, 0 failed, 3 skipped; 14, 15, 21, 22 also good; tests with plugs not run) |
| [`cf-test/`](../floppy-images/src/cf-test/README.md) | floppy that tests CF cards beside the DOM, to find out why some are not recognised | done: the DOM covers the status of the cards |
| [`boot/`](../floppy-images/src/boot/README.md) | boot loader that loads the MUTOS kernel from the IDE device, own as86 code, with a test and a review | present |

## Plan

1. File the data as received, check that they are complete.
2. Write the changes on the ZVE as a machine-readable list relative to the original netlists
   (`../original/schematics/K2771.10/kicad/netlist/`), so that original and modification cannot drift apart.
3. Check the list against the piggyback board, the ROM and the photos.
4. Generate the schematic of the modified card and compare its netlist with the list. (Steps 1–4 done for the ZVE and the piggyback board.)
5. Disassemble the ROM changes against the commented sources of V1.1. (Done. The patched ROM is replaced by the [new ROM](rom/v30ide/README.md) and was removed on 2026-12-27.)

## Findings

- **1 MiB RAM on real hardware:** the [photo of 2023-10-22](sram/pics/IMG_20231022_174628_436.jpg) shows `TOTAL MEMORY = 992K`, exactly what the simulation predicts for the
  original ROM. The patched ROM used at that time then prints `BAD RAM OR UNEXPECTED RAM SIZE, SKIP PARITY TEST` and continues; the simulation of the patched image shows the same.
- The same photo shows MUTOS 1700 V1.1 with 880k, `V30 IDE Based E000`, and two flash disks (master: IDE DOM, 125 MiB; slave: CF card, 977 MiB).
- **PCLK:** the D71011 gives half the CPU clock, so the USART gets 7.5 MHz at its CLK input in fast mode (original 2.4576 MHz). That is more than the
  8251A is specified for (from memory, to be checked with the data sheet; the CMOS version MSM82C51A-2 allows 6.25 MHz). The baud rate comes from the PIT and does not change. The keyboard works at 15 MHz in MUTOS and SCP.
- The timers and the bus clock keep their own crystal (9.832 MHz), only the CPU side changes its speed.

- **Race in the interrupt acknowledge** of the original circuit, found by Jens with the ASP at 15 MHz, fixed with two inverters: [zve-changes.md](docs/zve-changes.md#inta-glitch-fix-no-4).

- **Clock:** ROM, ACT and boot floppy run at 3.6864 MHz, MUTOS switches to 15 MHz (Jens, 2026-12-22): [reasons](ide-board/README.md#clock-switching-and-the-reason-for-it). Only the present ROM needs the slow clock
  ([15 MHz only](rom/new-rom-plan.md#15-mhz-only)); the [new ROM](rom/v30ide/README.md) switches to 15 MHz itself.
- **The parts work at 15 MHz** (measured 2026-12-23): no wrong data from PIT, PPI, PIC, USART, EPROMs, SRAM card and both IDE devices. The floppy driver of the ROM fails only because it waits 1.08 ms for the KES, which needs 1.10 ms after a reset:
  [results](../floppy-images/src/measure/README.md#results-on-the-machine).
- **Memory at 15 MHz:** 3 or 4 wait states with the SRAM card, 10 or 11 with the OPS. Two of them come from the enable delay of the 8288, the rest from the wait generator and the READY logic: [memory-timing.md](docs/memory-timing.md).
  Goal of Jens for a future version: no wait states at all.
- **Jumpers:** all wire-wrap jumpers of the modified card are in the original state (Jens, 2026-12-22).
- **Slots** (Jens, 2026-12-22 and 2026-12-24): the ZVE is in slot 3 (third from below), the 1 MiB SRAM card in slot 2, in place of the OPS cards. All slots: [machine-configuration.md](docs/machine-configuration.md).
  Conclusions from the slot table of the operating manual ([a7100-system.md](../original/docs/a7100-system.md#slots-17)), not measured:
  - Slot 3 is the normal ZVE slot of a machine without a ZPS (set-ups a1 and a2).
  - Slot 3 is on neither secondary bus. `/HIGH`, `/LOW` and `/PROM-LOCK` on X2 therefore reach no other card, and the SRAM card can reach the ZVE only over the
    system bus X1.
  - The priority chain is not affected: the KES (slot 5) and the graphics or character card (slot 6) come before the ZVE, the normal OPS slots
    (2, 4, 1 or 7) after it.
  - X1:C11 is listed as "no bus connection" for every slot, so the IDE LED wire has to start at the contact of slot 3. In another slot the LED
    stays dark, everything else on that contact stays unaffected.

## Open questions

1. Do the read errors of the master after a change of the CF card come from the driver, as expected? Tests in [cf-hotplug.md](docs/cf-hotplug.md#tests).
2. The V30 has to keep the `/BHE` level on pin 34 in T2–T4, because the card does not latch it
   ([simulation](../original/sim/README.md#findings-about-the-circuit)). The machine runs, so it seems to do so.
3. An IDE access starts as a system bus cycle: `/LBADROUT` depends on `/IORC` or `/AIOWC`, which come after the address. Does the arbiter request the system bus
   before that? To be checked in the simulation.

Solved:

- **Slot of the SRAM card** (2026-12-24, Jens): slot 2, see [machine-configuration.md](docs/machine-configuration.md).
- **SCP 1700 and MUTOS start at 15 MHz** (2026-12-23, Jens, with the [start floppy](../floppy-images/src/measure/README.md#start-floppy-for-15-mhz)). MUTOS has run at 15 MHz for several hours, also with floppies, without errors.
  So the new ROM boots at 15 MHz.
- **EPROM and ports of the board at 15 MHz** (2026-12-23): one wait state as at the slow clock, by [simulation](sim/README.md#eprom-and-ports-of-the-board-run_localpy) and by the measured time of a loop in the EPROM. So the EPROMs should have 100 ns, and
  the strobes for PPI, PIT, PIC and USART are only 200 ns (read) and 133 ns (write) long, less than the data sheets ask for (8259A: 235 and 290 ns). The ROM chips are AT28C64-15PC with 150 ns (Jens, 2026-12-24). In the machine all of
  them work without errors.
- **Divide error caused by a floating bus** (2026-12-23, Jens): an earlier version of the IDE decoder answered interrupt acknowledge cycles. The present decoder does not. The resistor in Jens' memory was a pull-down
  at AD14 and is not needed any more: [zve-changes.md](../docs/verification.md#divide-error-solved).
