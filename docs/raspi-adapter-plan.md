# Raspberry Pi in the 8086 socket: assessment and draft plan

Status (2026-12-27): **draft, planning only, nothing is to be developed yet** (Jens). Jens has decided for possibility B of [reimplementation.md](reimplementation.md). The recommendations below are proposals until he has answered the remaining [open questions](#open-questions).
Marks: **[M]** measured on the machine, **[D]** data sheet or manual, **[C]** conclusion or estimate, not tested.

## Requirements of Jens (2026-12-27)

1. The clock switch stays available in the emulation.
2. The ZVE goes back to its original state (4.9 MHz at the CPU socket, no INTA glitch fix). Reset, clock switch and IDE LED are wired from the adapter.
3. The V30IDE functions first use the ports of the ZVE, or a partial emulation of them.
4. ROM: the EPROMs of the card or files in Linux, selectable.
5. IDE drive 0 (DOM) becomes a file. The CF card stays as it is, with flat cable and supply from the adapter.
6. Slot 4 above the ZVE is free for the height; its panel can hold connectors. Supply over the socket or by an extra cable?
7. Programming without taking the card out.
8. Choice of the Raspberry Pi model.
9. Web interface for the configuration.
10. Bare metal, Linux or both; not much more than 5 s until the emulated CPU starts.
11. Schematic and layout in the current KiCad, if possible without SMD parts, or SMD parts fitted by the manufacturer.
12. The adapter board must be right the first time and have all connectors that will be needed later.

## Recommendations

- **An FPGA between Raspberry Pi and socket.** The socket has 34 used signals at 5 V, the Raspberry Pi 28 pins at 3.3 V. The FPGA makes the bus cycles, so delays of the Raspberry Pi only make a cycle later, not wrong.
- **Candidate for the FPGA: Lattice MachXO2 (or MachXO4), TQFP-144.** It lies between CPLD and FPGA: the configuration is in the internal flash, no extra memory is needed, and the Raspberry Pi can program it. Jens asked for a CPLD as an alternative (2026-12-27): the
  [ATF1508AS](https://www.microchip.com/en-us/product/atf1508as) (5 V, 128 macrocells, in production) would need two or three chips [C] and leaves no room for recording bus cycles. It stays the fallback.
- **The card is also the memory card on the system bus** (idea of Jens, 2026-12-27) and answers the KES out of the RAM in the Raspberry Pi. The SRAM card is no longer needed, see [KES](#access-of-the-kes-to-the-memory).
- **Own card in slot 4, short cable to the socket.** +5 V and GND come from X1, the card sits in the guides and has its own panel. The CPU socket is near the panel edge of the ZVE. The FPGA must be beside the Raspberry Pi: according to the [PiStorm FAQ](https://pistorm.github.io/faq/hardware/) extension cables fail there. Only the slow 5 V side uses the cable.
- **RAM in the Raspberry Pi belongs to the basic function.** At 4.9 MHz an access to the SRAM card takes about 1000 ns (5 clocks) [C], today 468 ns [M]. An emulated CPU without own RAM would be slower at memory accesses than the present V30.
- **Compute Module 4.** GPIO directly at the processor, 4.7 mm high, Ethernet, HDMI, USB, eMMC, antenna socket; 1.4 A typical ([data sheet](https://pip-assets.raspberrypi.com/categories/634-raspberry-pi-compute-module-4/documents/RP-008168-DS-4-cm4-datasheet.pdf)). A Raspberry Pi 4B for the test set-up.
  Pi 5 and CM5 are unsuitable: the RP1 adds typically 1 µs per access, reads at least twice that ([RP1 data sheet](https://pip-assets.raspberrypi.com/categories/892-raspberry-pi-5/documents/RP-008370-DS-1-rp1-peripherals.pdf)).
- **Linux first, bare metal only if measurements ask for it.** The emulator runs on a reserved core and is written without dependence on Linux.
- **Start time:** 5 s are not proven. Raspberry Pi documents about 6.8 s until the start of Linux on a CM5 without tuning ([white paper](https://pip-assets.raspberrypi.com/categories/685-app-notes-guides-whitepapers/documents/RP-010196-WP-1-Optimising%20boot%20time%20on%20Raspberry%20Pi%20single-board%20computers.pdf)); no reliable value for the CM4 was found. It hardly matters, because the KGS needs about 9 s after power-on. RESET restarts only the emulated CPU.
- **Supply not through the CPU socket.** The 5 V supply of the A7100 gives 40 A (operating manual p. 84).
- **SMD parts fitted by the manufacturer**, only connectors and pin headers soldered by hand. The connectors of the CM4 and the FPGA are SMD parts; the level shifters also exist as DIP-20.
- **Test set-up with bought modules on the real ZVE before the board is ordered.** This is the main protection for requirement 12, which nobody can guarantee.

## Findings for the design

- **No wire for the clock switch:** the emulator sees every write to C8 and CE. It must also return bit 4 when port A is read, because R3 of the piggyback board is gone. Only one wire to the ZVE remains: `/AUX-RESET` (X4:B02). The IDE LED is driven by the new card at X1:C11 of slot 4; Jens moves the wire at the backplane from slot 3 to slot 4 (2026-12-27).
- **Going back in two steps:** first only by plugging: 8284 into the socket DLBG, `/LBADDRIN` and `/LBADROUT` bridged at the plug for CN1. The soldering comes last, so the present state can be restored until then.
- **CF card alone on its own channel, as master.** The software shows it as slave. This removes the [covered status](../A7100_V30IDE/cf-hotplug.md#cisco-and-no-name-cards).
- The V30 must be emulated, not only the 8086: the boot loader of the V30IDE uses `INSW`.
- A fast CPU needs minimum distances between two accesses to PIT, PIC and USART, and a slow mode for delay loops.
- Until the Raspberry Pi is ready, pull-ups keep `/S0`–`/S2` High (passive). Without 3.3 V no current may flow into FPGA or Raspberry Pi.
- The 28 GPIOs hardly leave room for a serial console and the programming of the FPGA: the pin list comes before the schematic.
- Switching off cuts the power of Linux: read-only system, safe writing of the disk image.
- With a RAM size of 896K unpatched SCP 1700 and CP/K disks should pass their [RAM search](../A7100_V30IDE/sram/README.md#the-search-loop) [C].
- Already present: [`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc) as the base of the CPU core, and the [simulation of the ZVE](../original/sim/README.md), in which the FPGA design can replace the CPU model.
- KiCad: current release 10.0.9 (December 2026).

## Access of the KES to the memory

The KES is a bus master: it reads its commands from the memory on the system bus and transfers the sectors itself, in byte cycles. RAM in the Raspberry Pi does not see that by itself. Jens does not want to keep the SRAM card for it (2026-12-27).

**Solution: the card in slot 4 takes the place of the memory card.** It takes address, `/MRDC` and `/MWTC` from X1, reads or writes the byte in the RAM of the Raspberry Pi and answers with `/XACK`. Emulated CPU and KES then use the same memory, no area needs a special treatment.

- **Time:** the KES waits as long as `/XACK` is missing (KES manual, 3.3.5) and calculates with 600 ns for the memory, about 2 µs per byte (3.1.8) [D]. No time limit of the KES was found in the manual (raw OCR text read). A slower answer only makes the transfer longer [C].
- **Danger of a deadlock [C]:** the KES keeps the bus while it waits for `/XACK`. If the emulated CPU waits for the same bus at this moment and the Raspberry Pi serves nothing else, both wait for ever. So the interface between Raspberry Pi and FPGA must never block; the KES is also served while a CPU cycle is waiting.
- **The SRAM card must be out when this function is on**, because it answers every address. The function can be switched off in the FPGA, then the SRAM card works as before.
- Fallback if it does not work: SRAM card in slot 2, and the areas of the running KES command are accessed over the bus.
- Pins: 20 address lines, 8 data lines and about 5 control signals. `/DAT8`–`/DATF` are not needed for the KES; whether they are connected for the future is decided in B4.

## Test set-up

Proposal of 2026-12-27, to be confirmed in phase B before anything is bought.

| Part | Purpose |
|---|---|
| Raspberry Pi 4B | same processor as the CM4 |
| [MachXO2 breakout board](https://www.mouser.com/datasheet/2/225/MachXO2BreakoutBoardEvaluationKitUsersGuide-952920.pdf) LCMXO2-7000HE-B-EVN | 108 I/Os at header holes with 2.54 mm pitch, 3.3 V, programming over USB |
| [SN74LVC245AN](https://www.ti.com/product/SN74LVC245A), DIP-20 | level shifter: 5 V at the pins with 3.3 V supply, no current when it is off (Ioff). Also possible in sockets on the final board |
| Measuring board 1, own, only through-hole parts | plugs into the CPU socket, all 34 signals on pin headers for the FPGA board and the logic analyser |
| Measuring board 2, own, only through-hole parts | card for slot 4, signals of X1 on pin headers |

The logic analyser of Jens has 40 channels and 100 MHz, but its clips do not reach the chips when a board is plugged in. The pin headers solve this. The two boards also check socket plug, X1 and the outline of the card before the final board is made.

## Open questions

Answered by Jens on 2026-12-27: the card goes into slot 4. KES and Gotek stay in use. The CF card must be changeable during operation (switched supply and card detection, so the CF adapter changes). The SRAM card shall go. 8284, 74S08 and 8086 are there.

| No. | Question | Proposal |
|---|---|---|
| 1 | Is the [test set-up](#test-set-up) all right? | yes |
| 2 | MachXO2 or a classic CPLD? | MachXO2 |
| 3 | Connectors at the panel? | RJ45, USB-A, USB-C, HDMI, antenna, boot button |
| 4 | Which ROM stays in the sockets? | V2.6, V1.1 as a file |

## Plan

Each task fits into one thread. After each phase Jens decides about the next one. FPGA, schematic, layout and debugging: high effort; documentation and small programs: medium.

| Phase | Tasks | Condition for the next phase |
|---|---|---|
| **A Basics** | A1 requirements · A2 signals and bus cycles at the socket at 4.9 MHz · A3 access of the KES to the RAM of the Raspberry Pi: times, rules against a deadlock, checked in `emu.c` with SCP and MUTOS · A4 table of ports: real, observed or emulated · A5 space and supply, measured by Jens · A6 image of the DOM, reference values of the machine | design, KES solution and connectors are fixed |
| **B Simulation** | B1 V30 core out of `emu.c`, instruction tests · B2 speed on a Pi 4 · B3 choice of the logic chip (MachXO2, MachXO4, ATF1508AS) · B4 pin list and protocol between Raspberry Pi and FPGA; pins are scarce, CPU, X1 and CF card must share lines · B5 read, write, READY, reset · B6 interrupts, HALT, NMI, minimum distances · B7 memory card for the KES, also together with CPU accesses · B8 FPGA design in the ZVE simulation · B9 IDE channel | self test ends with GO in the simulation |
| **C Test set-up** | C1 measuring board 1 (socket) · C2 measuring board 2 (slot 4) · C3 ZVE back to 4.9 MHz by plugging, reference measurement at the socket · C4 first bus cycles · C5 CPU emulated with the SRAM card, self test · C6 RAM in the Raspberry Pi without the SRAM card, KES test, SCP and MUTOS from floppy · C7 DOM as a file · C8 CF card · C9 start time and jitter, Linux or bare metal | MUTOS runs for several hours; no board is ordered before |
| **D Board** | D1 schematic: supply and power-up order · D2 CM4, panel, recovery · D3 FPGA, level shifters, socket cable · D4 CF channel, LED, reset, reserve, test points · D5 independent check of the schematic · D6 mechanics, 1:1 print fitted by Jens · D7 layout · D8 independent check of the layout · D9 production data, order by Jens · D10 start-up in steps | the board does everything the test set-up did |
| **E System** | E1 Linux: read-only, fast start, update with fallback · E2 configuration: ROM, RAM size, images · E3 clock switch and speeds · E4 web interface · E5 final soldering on the ZVE | – |

Possible later: emulation of PIT and PPI, network for MUTOS, floppies as files.
