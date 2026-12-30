# Plan for the clean reimplementation

A long-term goal of Jens: a separate folder beside `original/` and `A7100_V30IDE/` (since 2026-12-30 [`A7100_RASPI/`](README.md)) with a clean new CPU card for the A7100. Three possibilities are collected here. **Jens decided for possibility B on 2026-12-27.** The plan is in [plan.md](plan.md); it is a draft, the development has not started. This page keeps the comparison.

| | A: new board with SRAM, IDE and CPLD | B: Raspberry Pi in the CPU socket | C: new board, the Raspberry Pi does nearly everything |
|---|---|---|---|
| Idea of Jens | 2026-12-22 | 2026-12-22 | 2026-12-24 |
| Board | completely new ZVE | the existing ZVE, small adapter in place of the 8086/V30 | completely new ZVE |
| CPU | real V30 | emulated on one core without operating system, the other cores run Linux | the same as B |
| PIC, PIT, PPI, USART (82xx) and logic (74xx) | real, or in the CPLD | real, on the old board | emulated by the Raspberry Pi |
| ROM | real | on the board, or an image in the Raspberry Pi | image in the Raspberry Pi |
| RAM | SRAM on the board | in the Raspberry Pi or on the SRAM card | in the Raspberry Pi |
| IDE, network | IDE on the board, no network | image files or USB, network of the Raspberry Pi | the same as B |
| Old parts that are still needed | V30 | the complete ZVE | only the connectors to the machine |

## Possibility C in detail

The board only keeps what must be there physically:

- the connector X1 with drivers for the system bus MMS 16, and level shifters: the Raspberry Pi works with 3.3 V and must not see 5 V
- the interface of the keyboard (IFSS current loop), if wanted also printer and V.24
- the Raspberry Pi with its supply

Everything else becomes software: CPU, RAM, ROM, interrupt controller, timers, ports, disks, network. KES, ABS or KGS and ASP stay in the machine and are used over the system bus.

**What it needs, assessment of 2026-12-24, nothing tested:**

1. **A CPLD or a small FPGA stays necessary.** 20 address lines, 16 data lines, commands, `/XACK`, interrupts and arbitration are more signals than the 28 pins of the Raspberry Pi, and their timing is too fast for a program alone. It would be similar to the
   [PiStorm](https://github.com/captain-amygdala/pistorm), which connects a Raspberry Pi to the socket of a 68000 through a CPLD. The bus logic is the main work in this possibility.
2. **The KES is a bus master.** It reads its commands from the RAM and writes the sectors there. If the RAM is in the Raspberry Pi, the board must also answer as a memory card (address compare, `/XACK`), for a master with 8 bits as well.
   The simple way out is to leave the SRAM card in the machine and to use it at least for the buffers of the KES. If the disks are images in the Raspberry Pi, the KES can be left out completely.
3. **All timing becomes a setting.** Programs that count loops need a speed like the original, or a slow mode. The [new ROM](../A7100_V30IDE/rom/v30ide/README.md) already fits: it measures the clock instead of expecting a value (since V2.1, tried in the simulation up to 100 MHz),
   and all its waits use the timer. The timer therefore has to run with the right frequency in the emulation, independent of the speed of the CPU.
4. **Start-up time.** The CPU core must be ready before the other cards give up, or it must hold the reset line `/INIT` until then. Linux may start later on the other cores.
5. **Already present in this repository:** a model of CPU, PIC, PIT, PPI, USART, KES, KGS and IDE that runs the ROM, SCP 1700, CP/K and the start of MUTOS ([`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc)), the complete schematic with the bus logic,
   and a [simulation of the bus](../original/sim/README.md) in which a new bus interface can be tested.

## How the possibilities fit together

B and C share the largest part, the emulation on the Raspberry Pi. B needs only the CPU bus of an existing, working board, which takes care of the system bus. So the order **B, then C** divides the work: first the emulation with known hardware, then the 82xx chips move into the program one after the other,
at last the new board with its own bus interface. The disadvantage of B is that it needs a ZVE and the wear of its CPU socket. A is the only one that keeps a real CPU. (Jens chose B on 2026-12-27; whether C follows is open.)

## Requirements that are already known

- One clock is enough, the reasons for two clocks are only in the old ROM: [new-rom-plan.md](../A7100_V30IDE/rom/new-rom-plan.md#15-mhz-only).
- Memory accesses without wait states (goal of Jens, 2026-12-23): [memory-timing.md](../A7100_V30IDE/docs/memory-timing.md). For B and C this is solved if the RAM is in the Raspberry Pi.
- **DOM and CF card on separate IDE channels, each alone and as master**, and a switched supply for the CF card. Reason, proven on the machine on 2026-12-24: on the common cable the DOM covers the status of some cards, which are then invisible although they work, and no program can change it.
  Details, cost and placing of the connectors: [cf-hotplug.md](../A7100_V30IDE/docs/cf-hotplug.md#proposal-for-the-reimplementation). This concerns possibility A and a next revision of the piggyback board. For B the CF card goes into a USB card reader and the DOM becomes an image (decided on 2026-12-27), so there is no IDE cable any more.

## Open questions

The questions that were collected here (cards that stay in the machine, real or emulated CPU, model of the Raspberry Pi) are continued in [plan.md](plan.md#open-questions). The CPU will be emulated (Jens, 2026-12-27).
