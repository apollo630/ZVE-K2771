# Raspberry Pi in the 8086 socket: assessment and draft plan

Status (2026-12-27): **draft, planning only, nothing is to be developed yet** (Jens). Jens has decided for possibility B of [reimplementation.md](reimplementation.md). What he has confirmed is listed under [open questions](#open-questions); the rest are proposals until these questions are answered.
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
- **FPGA: Lattice MachXO2, TQFP-144** (accepted by Jens, 2026-12-27; successor MachXO4). It lies between CPLD and FPGA: the configuration is in the internal flash, no extra memory is needed, and the Raspberry Pi can program it. Jens asked for a CPLD as an alternative (2026-12-27): the
  [ATF1508AS](https://www.microchip.com/en-us/product/atf1508as) (5 V, 128 macrocells, in production) would need two or three chips [C] and leaves no room for recording bus cycles. It stays the fallback.
- **The card is also the memory card on the system bus** (idea of Jens, 2026-12-27) and answers the KES out of the RAM in the Raspberry Pi. The SRAM card is no longer needed, see [KES](#access-of-the-kes-to-the-memory).
- **Own card in slot 4, about 154 mm wide, short cable to the socket**, see [shape of the card](#shape-of-the-card-panel-and-socket-cable). +5 V and GND come from X1, the card has its own panel. The FPGA must be beside the Raspberry Pi: according to the [PiStorm FAQ](https://pistorm.github.io/faq/hardware/) extension cables fail there. Only the slow 5 V side uses the cable.
- **RAM in the Raspberry Pi belongs to the basic function.** At 4.9 MHz an access to the SRAM card takes about 1000 ns (5 clocks) [C], today 468 ns [M]. An emulated CPU without own RAM would be slower at memory accesses than the present V30. The limit is the bus, not the Raspberry Pi, see [speed](#speed-and-origin-of-the-cpu-emulation).
- **Compute Module 4.** GPIO directly at the processor, 4.7 mm high, Ethernet, HDMI, USB, eMMC, antenna socket; one USB 2.0 port; 1.4 A typical ([data sheet](https://pip-assets.raspberrypi.com/categories/634-raspberry-pi-compute-module-4/documents/RP-008168-DS-4-cm4-datasheet.pdf)). The USB sockets of a Raspberry Pi 4B are about [16 mm high](https://xemstudio.com/objects/raspberry-pi-4-b/), the slot allows 13.5 mm (manual of the ZVE), so it does not fit on a normal card. With a cut-out in the card it probably does, see [Raspberry Pi 4B on the final card](#raspberry-pi-4b-on-the-final-card).
  Pi 5 and CM5 are unsuitable: the RP1 adds typically 1 µs per access, reads at least twice that ([RP1 data sheet](https://pip-assets.raspberrypi.com/categories/892-raspberry-pi-5/documents/RP-008370-DS-1-rp1-peripherals.pdf)).
- **Linux first, bare metal only if measurements ask for it.** The emulator runs on a reserved core and is written without dependence on Linux.
- **Start time:** 5 s are not proven. Raspberry Pi documents about 6.8 s until the start of Linux on a CM5 without tuning ([white paper](https://pip-assets.raspberrypi.com/categories/685-app-notes-guides-whitepapers/documents/RP-010196-WP-1-Optimising%20boot%20time%20on%20Raspberry%20Pi%20single-board%20computers.pdf)); no reliable value for the CM4 was found. It hardly matters, because the KGS needs about 9 s after power-on. RESET restarts only the emulated CPU.
- **Supply not through the CPU socket.** The 5 V supply of the A7100 gives 40 A (operating manual p. 84).
- **SMD parts fitted by the manufacturer**, only connectors and pin headers soldered by hand.
- **[Test set-up](#test-set-up) on the real ZVE before the final board is ordered.** This is the main protection for requirement 12, which nobody can guarantee.

## Findings for the design

- **No wire for the clock switch:** the emulator sees every write to C8 and CE. It must also return bit 4 when port A is read, because R3 of the piggyback board is gone. Only one wire to the ZVE remains: `/AUX-RESET` (X4:B02). The IDE LED is driven by the new card at X1:C11 of slot 4; Jens moves the wire at the backplane from slot 3 to slot 4 (2026-12-27).
- **Going back in two steps:** first only by plugging: 8284 into the socket DLBG, `/LBADDRIN` and `/LBADROUT` bridged at the plug for CN1. The soldering comes last, so the present state can be restored until then.
- **CF card alone on its own channel, as master.** The software shows it as slave. This removes the [covered status](../A7100_V30IDE/cf-hotplug.md#cisco-and-no-name-cards).
- The V30 must be emulated, not only the 8086: the boot loader of the V30IDE uses `INSW`.
- A fast CPU needs minimum distances between two accesses to PIT, PIC and USART, and a slow mode for delay loops. Status reads of a busy IDE device are slowed down, too, see [changing the card](#changing-the-card-under-mutos).
- Until the Raspberry Pi is ready, pull-ups keep `/S0`–`/S2` High (passive). Without 3.3 V no current may flow into FPGA or Raspberry Pi.
- The 28 GPIOs hardly leave room for a serial console and the programming of the FPGA: the pin list comes before the schematic.
- **Switching off by program** (idea of Jens, 2026-12-27): the emulator sees the write that sets PC5 = `SET-DC-OFF` (`OFF` of the monitor, `O CC,20`, power off of MUTOS; also the single-bit command at CE). It holds it back, closes and syncs the images, and only then does
  the real write. The web interface uses the same way. It does not cover the mains switch, a power failure or the switch-off after a fan failure, so the read-only system and prompt writing of the disk image stay necessary. MUTOS must write its own buffers before, as today.
- **Programming:** normally over the network (Linux, emulator, and the FPGA from the Raspberry Pi). The boot button pulls `nRPIBOOT` of the CM4 Low at power-on; then a PC can write the eMMC over USB-C. This is only for the first installation and for rescue.
- With a RAM size of 896K unpatched SCP 1700 and CP/K disks should pass their [RAM search](../A7100_V30IDE/sram/README.md#the-search-loop) [C].
- Already present: [`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc) as the base of the CPU core, and the [simulation of the ZVE](../original/sim/README.md), in which the FPGA design can replace the CPU model.
- KiCad: current release 10.0.9 (December 2026).

## Shape of the card, panel and socket cable

![Slot 4: panel and view from above](pics/slot4-panel.svg)

Drawn with [`gen_slot4_panel.py`](pics/gen_slot4_panel.py). The panel measures 262 × 20 mm, the screws are about 255 mm apart (Jens, 2026-12-27, first coarse measurement) [M]. This fits the standard for a panel of 6 U: 261.9 mm, holes 255.85 mm apart, board 233.35 mm
([HEITEC](https://elektronik.heitec.de/04-elektronik/03-gehaeusetechnik/Technology-Expertise.pdf)) [D]; 20 mm is the width of 4 HP. So standard panels, screws and brackets should fit [C]. The handles are taken from photos (about 13–31 mm from each end), the connectors have typical sizes [C]; all this is measured again [before the design](#to-be-measured-before-the-design).

Positions along the panel, in mm from its left end, seen from the rear, taken from photos of the machine (about ±3 mm) [C]:

| Position | What |
|---|---|
| 39–112 | opening of the closed housing at slot 4. Only connectors in this range can be reached from outside |
| 113–181 | behind the housing cover, the CF adapter sits here on its inner side |
| 120–171 | present 40-pin CF cable, comes straight out through the opening for X4 of the ZVE |
| 180–233 | connectors TABL of the KGS (slot 6) and keyboard of the ZVE (slot 3) |
| 190–242 | CPU socket of the ZVE, 28–45 mm behind the panel |

- **The CF cable stays where it is today** (Jens, 2026-12-27): further right it would be bent too much and cover TABL. Its connector is in the card at 116–166, so the cable goes straight to the adapter, one slot higher than today. The side of pin 1 is taken from the adapter, so that the cable is not twisted.
- **44-pin IDE connector instead of 40 pins** (idea of Jens): 2.0 mm pitch, about 50 mm wide instead of 58 mm. Pins 41 and 42 carry +5 V, pin 43 GND ([pinout](https://old.pinouts.ru/HD/Ata44Internal.shtml)) [D], so the separate supply cable is not needed. Pin 44 can carry the card detection [C].
  The adapter (Delock IDE2CF-A1) has the holes for it at CN4. To change there: solder in a 2 × 22 pin header, remove the transistor circuit for the reset (the FPGA does this), JP3 from slave to master, card detection to pin 44. JP1 (external supply or 44-pin IDE) and JP2 (+5 V) are already right.
  To be measured before: what pin 44 of CN4 is connected to, and whether the detection uses `/CD1`, `/CD2` or both. The connector on the card is shrouded, because a reversed plug would put +5 V on signal pins.
- **Card about 154 × 160 mm, only X1.** On the right it ends at about 168 mm, so the space above the CPU socket stays free up to the KES in slot 5. Jens had the same idea (cut-out in the new card, 2026-12-27). The SRAM card (138 × 77 mm, only X1) shows that a narrow card works.
  Expected: 4 layers (signal, GND, supply, signal) because of HDMI, Ethernet, USB and FPGA. The level shifters are SMD parts here.
- **Socket board:** a small board that stays on the ZVE and carries the plug for the CPU cable, see [socket board](#socket-board).
- **CPU cable:** flat cable, 50 wires, about 20 cm: 34 signals, `/AUX-RESET`, GND. Pressed connectors with strain relief, no soldered single wires, because Jens fears broken cables. Jens can press the plugs himself in a vice with smooth jaws, with a flat piece of wood on both sides; afterwards every wire is checked with a multimeter, also against its neighbours. It leaves the socket board towards the inside of the machine (idea of Jens, 2026-12-27), makes a loop with about 4 cm of slack, is folded once and ends at the right edge of the new card.
  Harting specifies at least 50 or 250 mating cycles, depending on the performance level ([catalogue](https://b2b.harting.com/files/livebooks/en/PRD0200000100166/downloads/livebook.pdf#page=11), p. 08.05) [D]; the better one is chosen. About 78 mm are free for the plug: a 50-pin header of 73 mm fits, one with ejector levers (83 mm and more, same catalogue p. 08.07) does not.
- **Fitting:** ZVE and new card are connected on the table and go into slots 3 and 4 together. In the machine no plug of the CPU cable is touched. Taking out in reverse order, always both cards.

![Fitting both cards together in four steps, seen from the side](pics/slot4-fitting.svg)

- **Panel in one piece** over the whole width with both original screws and both handles: boot button, LEDs, USB-C, HDMI, RJ45, antenna, the opening for the CF cable, and a slot at the upper edge for the measuring cable. The earlier version with a removable cover is not needed any more, because nothing has to be plugged in through slot 4.
- **Only one USB connector fits** into the 73 mm that the housing leaves open, if HDMI, RJ45, antenna and boot button stay there, too. The CM4 has only one USB port anyway. Decided by Jens (2026-12-27): USB-C, with an adapter for sticks and keyboards; the boot button also switches the port to device mode for the rescue.
- To be checked with the socket board and the 1:1 print: height of the stack on the socket, loop and fold of the CPU cable between ZVE and KES while both cards are pushed in, distance from the panel to the CF adapter in the housing cover.

## CPU cable: type, reflections, crosstalk

Question of Jens, 2026-12-27.

- **Type:** ordinary flat cable with 50 wires, 1.27 mm pitch, stranded 28 AWG, about 20 cm, two pressed plugs with 2.54 mm pitch and strain relief. An internal 50-wire SCSI flat cable has the same pitch and plugs ([SCSI-2, chapter 5](https://www.staff.uni-mainz.de/tacke/scsi/SCSI2-05.html)), but often it is too long and has more plugs. Round external SCSI cables are too stiff.
- **Values:** 102 ohm between two GND wires, 4.86 ns/m, 47.5 pF/m ([3M 3365](https://www.farnell.com/datasheets/190363.pdf)) [D]. So 20 cm are 1 ns and about 10 pF.
- **Calculated with [cable-noise.py](cable-noise.py) [C]:** 20 bus lines switch together, 35 signals and 15 GND wires. Simplified model, good for comparing, not for exact values.

| Order of the wires | Series resistors | Largest noise on a quiet line | Noise on `CLK` | Bus settled |
|---|---|---|---|---|
| as the pins of the 8086, GND at the end | 47 ohm | 1.4–1.8 V, at `NMI` | 0.8–1.0 V | after more than 70 ns |
| **groups between GND wires** | none | 0.4–0.9 V | 0.1 V | 35–66 ns |
| **groups between GND wires** | **47 ohm** | **0.2–0.4 V** | below 0.1 V | 14–18 ns |

- **Consequences for the design (D3):** the order of the wires is chosen by us, not taken from the socket. `CLK` lies between two GND wires; `NMI` and the other control lines are separated from the bus; bus lines in groups of two or three between GND wires. Series resistors of about 47 ohm on the card and on the socket board, level shifters with 3.3 V outputs and without needlessly fast edges.
- Reflections are not critical: one clock lasts 203 ns. Only edges of `CLK` and `NMI` matter at every moment. `CLK` and `NMI` are checked with the oscilloscope in the test set-up (C3, C4).

## Speed and origin of the CPU emulation

Questions of Jens, 2026-12-27.

- **Slower than today only without own RAM.** Then every memory access goes over the bus of the ZVE at 4.9 MHz. With the RAM in the Raspberry Pi only real inputs and outputs use the bus (KGS, KES, ports, EPROMs if selected). The speed of the emulated CPU does not depend on the 4.9 MHz.
- **Rough estimate for a Raspberry Pi 4B with Linux: like a V30 with 150–300 MHz**, 10 to 20 times the present speed [C], to be measured in B2:
  - `emu.c` with all its time calculations runs 41 million instructions per second on a server with a 2.3 GHz Xeon (784 million in 19.2 s, ROM V2.6 and boot of SCP at 200 MHz) [M]. The V30 at 15 MHz makes 0.96 million per second in the same simulation.
  - Geekbench 6, one core: [Raspberry Pi 4 at 1.5 GHz 340](https://www.raspberrypi.com/news/benchmarking-raspberry-pi-5/), [a Xeon of this type 940](https://browser.geekbench.com/v6/cpu/baseline/1173153). So about 15 million per second.
  - A core without the exact clock counting should be faster, a load on the other cores and accesses to the bus make it slower. Screen and floppy do not become faster.
- **Free emulations of the V30:** [NEC core of MAME](https://git.redump.net/mame/plain/src/devices/cpu/nec/nec.cpp?h=xtal) (V20, V30, V33; BSD-3-Clause); [Neko Project II kai](https://github.com/AZO234/NP2kai) (PC-98, MIT licence, mentions the V30, not checked further); [MartyPC](https://github.com/dbalsom/martypc) (V20, preliminary).
- **Recommendation: the own core out of `emu.c`** (B1). It already starts SCP and the kernel of MUTOS and knows the cards of the machine. It is checked with [test data recorded from a real V20](https://codeberg.org/virtualxt/v20), usually 10,000 tests per instruction. V20 and V30 have the same microcode except for the INTA cycles ([source](https://martypc.blogspot.com/2024/05/exploring-nec-v20-cpu.html)), the bus cycles differ. The MAME core is a second reference.

## Socket board

![Socket board on the ZVE from above and in section](pics/socket-board.svg)

Draft of 2026-12-27, nothing is designed yet. One piece is needed; a manufacturer usually delivers five, so there are spares. Two layers, only through-hole parts, about 73 × 40 mm: 40 round pins downwards, a right-angle box header with 50 pins that opens to the inside of the machine, two holes for a pull strap.

- **No bracket** (question of Jens, 2026-12-27). A 50-pin plug may need up to 100 N (Harting catalogue, p. 08.05), a turned-pin socket holds only about 1 N per pin ([Preci-Dip](https://precidip.com/en/Products/DIL-SIL-TO-Sockets/pview/110-PP-640-41-001101.html)), so about 40 N for 40 pins [D]. A bracket was planned for this reason, but it is only needed if the plug is pulled while the board sits in the socket.
  Jens' order avoids this: first pull the board out of the socket, then the plug out of the board. What remains is the force of the cable loop, a few newtons at most [C].
- **This must be done on the table, not in the machine [C]:** above the board only about 8 mm are free up to the KES, too little for fingers, and the 40 pins would have to be found without seeing them. So ZVE and new card always leave the machine together.
- **Room below [C]:** the ZVE allows parts up to 13.5 mm (manual, 1.2). The lower side of the board is at 16.5 mm: CPU socket about 4.5 mm, two spare sockets of 4.2 mm each, pin strip about 3.6 mm. So no part of the ZVE that keeps to this limit can touch it, whatever stands there. With only one spare socket it would be 12.3 mm; whether that is enough is decided after measuring.
  Below the board are parts of the EPROMs, the wire-wrap pins beside the CPU, some resistors and two capacitors, and one end of the 8251. The keyboard connector is no longer covered. The wires at the wire-wrap pins must be pressed down.
- **Room above and beside [C]:** highest point about 28 mm, the KES begins at about 36 mm. The cable no longer runs back over the board. On the right the board ends about 2 mm before the guide rail of slot 4. The new card does not use this rail, so it could be removed if it is in the way.
- **Only round pins of about 0.5 mm:** the turned contacts take 0.40 to 0.56 mm [D]. Square pins of 0.64 mm would destroy them.
- **Pitch:** the pads of the LSI chips on the ZVE have 2.5 mm, chips and usual sockets 2.54 mm. Over 20 pins this makes 0.76 mm. The socket on Jens' card is measured first; if it has 2.5 mm, the board gets pins with this pitch and the spare sockets must be replaced by something else.

- **Plugging, on the table:** plug the CPU cable into both boards, support the ZVE right below the socket, press the socket board straight down. Then push both cards in together, the new card a little ahead: first the new card home, then the ZVE. With the Raspberry Pi 4B on the card this order is necessary, because its sockets are behind the bent upper edge of the ZVE panel.
- **Taking out:** loosen both panels, pull the ZVE out of the backplane by about 1 cm, then the new card, then both together. The slack of the cable allows about 4 cm of difference. Hold both cards while carrying them; a card hanging from the cable would pull the board out of the socket.
- **Pulling the board, on the table:** straight up with the pull strap, or lift both ends in turn by about 1 mm with a flat plastic tool. Only then pull the plug if necessary. The spare sockets stay in the CPU socket. The original socket so sees very few mating cycles (specified: at least 100 [D]).
- **Check before the order:** Jens fills in the [list of measurements](#to-be-measured-before-the-design), then a model of cardboard or from a 3D printer with the same outline and height is fitted in the machine. The model shows collisions that no drawing from photos can exclude.

## Measuring with all cards in place

- Measuring header with 50 pins on the card: 34 CPU signals, 6 signals of X1 or for debugging, 10 GND, with series resistors. A flat cable leads through the slot of the panel to a pin strip outside. For this the housing cover is taken off.
- The leads of a logic analyser plug onto the pins (2.54 mm pitch) without clips. 40 channels cover all signals at the same time.
- **The pin strip follows the logic analyser** (Jens, 2026-12-27): it has 5 pods with 8 inputs each (0 to 7), followed by a GND connection that is required. So the strip has five groups of 9 pins, 0 to 7 and GND, labelled with the number of the pod. The other 5 GND pins of the header are spread over the flat cable.
- **Not all pods are equally fast:** 40 channels with 10 ns steps, 24 channels with 4 ns (pods 1, 2 and 5), 16 channels with 2 ns (pods 1 and 5). So the signals whose edges matter go to pods 1 and 5. Proposal, fixed in task D4:

| Pod | Finest step | Signals |
|---|---|---|
| 1 | 2 ns | `CLK`, `READY`, `RESET`, `/S0`, `/S1`, `/S2`, `/BHE`, `/LOCK` |
| 5 | 2 ns | `INTR`, `NMI`, `/TEST`, `QS0`, `QS1`, `RQ/GT0`, and from X1 `/XACK`, `/MRDC` |
| 2 | 4 ns | `AD0`–`AD7` |
| 3 | 10 ns | `AD8`–`AD15` |
| 4 | 10 ns | `A16`–`A19`, `/MWTC` from X1, 3 signals for debugging |

- The FPGA can record bus cycles in addition.

Is the present equipment sufficient (logic analyser with 40 channels, 2-channel oscilloscope with 100 MHz, function generator)? **Yes** for all signals at the CPU socket and on X1:

| Task | Judgement |
|---|---|
| Bus cycles at 4.9 MHz | One clock is 203 ns. 100 MSa/s on all 40 channels gives 10 ns steps, about 20 samples per clock. The control signals alone can be recorded with 2 ns |
| Long recordings | 128K samples are 1.3 ms at 100 MSa/s, or about 26 ms with the CPU clock as external clock |
| Levels, edges, supplies at power-on | oscilloscope, two signals at a time, the rest with the logic analyser |
| Raspberry Pi to FPGA (3.3 V, fast) | leads of 25 cm are too long for this. The FPGA records these signals itself |
| HDMI, USB, Ethernet | cannot be measured with this equipment. Tested by use only, so the layout must follow the reference |

Needed in addition, if not there: calliper, multimeter, USB-to-serial adapter with 3.3 V levels for the console, bench supply with current limit for the first power-on of a new card outside of the machine.

## Access of the KES to the memory

The KES is a bus master: it reads its commands from the memory on the system bus and transfers the sectors itself, in byte cycles. RAM in the Raspberry Pi does not see that by itself. Jens does not want to keep the SRAM card for it (2026-12-27).

**Solution: the card in slot 4 takes the place of the memory card.** It takes address, `/MRDC` and `/MWTC` from X1, reads or writes the byte in the RAM of the Raspberry Pi and answers with `/XACK`. Emulated CPU and KES then use the same memory, no area needs a special treatment.

- **Time:** the KES waits as long as `/XACK` is missing (KES manual, 3.3.5) and calculates with 600 ns for the memory, about 2 µs per byte (3.1.8) [D]. No time limit of the KES was found in the manual (raw OCR text read). A slower answer only makes the transfer longer [C].
- **Danger of a deadlock [C]:** the KES keeps the bus while it waits for `/XACK`. If the emulated CPU waits for the same bus at this moment and the Raspberry Pi serves nothing else, both wait for ever. So the interface between Raspberry Pi and FPGA must never block; the KES is also served while a CPU cycle is waiting.
- **The SRAM card must be out when this function is on**, because it answers every address. The function can be switched off in the FPGA, then the SRAM card works as before.
- Fallback if it does not work: SRAM card in slot 2, and the areas of the running KES command are accessed over the bus.
- Pins: 20 address lines, 8 data lines and about 5 control signals. `/DAT8`–`/DATF` are not needed for the KES; whether they are connected for the future is decided in B4.

## Raspberry Pi 4B on the final card

Proposal of 2026-12-27, after Jens asked what exactly is too high and found the cost high. **To be decided by Jens.** If he agrees, this replaces the CM4, the separate test card and the parts of this document that belong to them.

![Raspberry Pi 4B on the card: section, view from above, panel](pics/pi4-on-card.svg)

- **Only two parts are too high [D]:** USB 16.0 mm and RJ45 13.5 mm (just at the limit). All others are low: pin header 8.5 mm, audio 6.0 mm, camera and display connectors 5.5 mm, USB-C 3.2 mm, HDMI 3.0 mm, processor 2.4 mm ([list](https://xemstudio.com/objects/raspberry-pi-4-b/)).
- **Solution: a cut-out in the card**, about 58 × 28 mm at the rear edge (Jens had suggested a cut-out in the card before). The Raspberry Pi is plugged upside down onto the card with its normal 40-pin header; USB and RJ45 reach down into the cut-out and stand a few millimetres behind the panel.
- **Heights above the ZVE [C]**, with the measured panel of the ZVE:

| Part | From | To |
|---|---|---|
| Parts of the ZVE | 0 | at most 13.5 |
| Panel of the ZVE (slot 3) | −3.8 | 16.0–16.5, measured |
| Panel of the new card (slot 4) | about 16.5 | 36.5 |
| USB sockets, reaching down | 31.3 | 15.3 |
| RJ45, reaching down | 31.3 | 17.8 |
| New card, upper side | | 20.3 |
| Header: socket 8.5, pins of the Raspberry Pi 2.5 | 20.3 | 31.3 |
| Board of the Raspberry Pi | 31.3 | 32.9 |
| Its solder pins, shortened from about 2 to 1 mm | 32.9 | 33.9 |
| Solder pins of the KES, expected | 36 | |

  So there are **1.8 mm to the parts of the ZVE** and **2.1 mm to the KES**. A foil between Raspberry Pi and KES is planned in any case.
- **Measurements of Jens (2026-12-27) [M], accuracy 0.5 mm:** upper edge of the ZVE panel 16.0 mm above the board on the left and 16.5 mm on the right (the middle cannot be measured); white resistor network 3 mm below this edge, so 13.0–13.5 mm high; metal collar of the Centronics connector 4.5 mm below the edge; solder pins of the ZVE at most 3 mm.
  The KES is expected to have the same solder pins, which gives the 36 mm of the table. It is measured before the design (row 8).
- **Panel closed at the bottom, two USB ports (proposal).** The bent upper edge of the ZVE panel reaches about 4 mm inwards, measured from its outer side (Jens, 2026-12-27, roughly measured [M]). The sockets stand behind it, so about 4.5 mm behind the outer side of the panel. This is true for RJ45, too: it is high enough above the edge, but its front is in one line with the USB sockets.
  Only RJ45 and the two USB ports on the side of the KES get openings, larger than the plugs: about 17 × 16 mm for RJ45 and 35 × 12 mm for USB. Below the USB opening 6.5 mm of the panel remain, below RJ45 about 2 mm, above both 1.5 mm. A printer plug on the Centronics connector does not touch the USB plugs.
- **RJ45 plug behind the panel** (question of Jens, 2026-12-27). The latch of a plug reaches [12.0–13.2 mm](https://www.ieee802.org/3/minutes/jul03/2003-066a_IEEE802-3_Liaison_rev1_att2.pdf) behind the edge where it locks in the socket. About 9–11 mm of it should stick out of the socket [C, estimate], so about 5 mm out of the panel. A user of a case with [about 3 mm](https://forums.pimoroni.com/t/considering-the-coupe-for-pi3-issues-with-ethernet-spring-clip/2147) has no problem with it.
  Sockets of this type are made with the [latch towards the board](https://www.taoglas.com/datasheets/TMJG4926HENL.pdf). If this is true for the Raspberry Pi 4B, the latch points up to the KES, whose panel has no connectors. To be checked: the network cable that will be used, plugged into any device; at least 8 mm of the latch must stick out, and the boot may be 16 × 15 mm at most (row 12).
- **The panel of the ZVE is not filed.** Jens has offered this. The bent edge would have to be removed completely on a width of about 40 mm, which changes an original part for good, and the measurements do not need it.
- **Open at the bottom, four USB ports (alternative):** the sockets stand flush with the outer side of the panel and must be above the edge of the ZVE panel. Between this edge (16.5) and the KES (36) are 19.5 mm, the Raspberry Pi needs 18.6 mm. With the best spacer only about 0.5 mm remain on each side.
  That is as much as the error of the measurement, and cards bend and have some play in the guide rails. Therefore this variant is not recommended any more. The choice stays open (question 3).
- **Consequence for fitting and removing:** the USB sockets end 0.7–1.2 mm below the upper edge of the ZVE panel. So the new card goes in first and comes out last; it cannot be pulled out alone while the ZVE is in its slot. ZVE and new card leave the machine together anyway.

![Sockets of the Raspberry Pi with plugs, between the panels of slots 3 and 5](pics/pi4-plugs.svg)

- **A lower header is not needed:** low sockets exist (such as the [Samtec SLW series](https://uk.rs-online.com/web/p/pcb-sockets/7679451P)), but the Raspberry Pi hangs upside down. Every millimetre less brings the USB sockets one millimetre closer to the ZVE, where only 1.8 mm are free. A lower header would only make sense without the USB sockets, for example with a Zero 2 W.
- **One card instead of two.** The card needs no fast pairs: HDMI, Ethernet, USB and the supplies of the processor are on the Raspberry Pi. This removes the part of the layout that cannot be checked here. The first piece of this card is the test card, and it stays in the machine if it works.
- **Programming and rescue without USB-C** (question of Jens, 2026-12-27). The SD card is written on a PC before it is fitted. After that Linux, emulator and FPGA are updated over the network (RJ45).
  For the rescue a USB stick at the panel starts a second system, which can write the SD card again ([USB boot](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/raspberry-pi/boot-msd.adoc)). As a last way the Raspberry Pi can also start from a server in the network.
  Writing the card directly from a PC with a USB cable works only at the [USB-C socket](https://pip-assets.raspberrypi.com/categories/685-app-notes-guides-whitepapers/documents/RP-009276-WP-1-Using%20OTG%20mode%20on%20Raspberry%20Pi%20SBCs.pdf), and only after a [permanent setting](https://github.com/raspberrypi/usbboot) of the chip. It is not needed.
- **A small boot button at the panel stays.** An earlier version of this plan searched for a USB stick first at every start (`BOOT_ORDER=0xf14`). Without a stick this costs [up to 20 s, at least 5 s](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/raspberry-pi/eeprom-bootloader.adoc), which does not fit the wanted start time. So the normal order is the SD card first (`0xf41`), and the button on one GPIO with pull-up selects USB first (condition `[gpioN=0]` in the settings of the bootloader).
  Without the button the stick would only start if the SD card cannot be read at all, not if its Linux is damaged. The GPIO is chosen in B4.
- **Supply** over the 40-pin header; the [product brief](https://pip-assets.raspberrypi.com/categories/545-raspberry-pi-4-model-b/documents/RP-008344-DS-2-raspberry-pi-4-product-brief.pdf) allows this (5 V, at least 3 A) and names production until at least January 2034.
- **The 40-pin header keeps other ways open:** a Zero 2 W (flat, no Ethernet), or a CM4 on a bought carrier with the same header, as fallback if the Pi 4B does not fit.

Disadvantages:

- HDMI (micro) is inside the machine, reachable only with the housing open or with a short extension. It is only needed for debugging, the normal way is the web interface. Accepted by Jens (2026-12-27).
- No antenna socket. WLAN in the closed metal housing is not reliable; Ethernet or a USB WLAN stick at the panel instead.
- USB-C is inside and stays free; two USB-A sockets are at the panel instead. It must not be connected to a supply or a PC while the card supplies the Raspberry Pi over the header.
- The SD card can only be changed with the card out. Alternative: start from a USB stick.
- Only two of the four USB ports can be used if the panel is closed at the bottom. They are enough for a rescue stick and one more device, such as a WLAN stick.
- The sockets are about 4.5 mm behind the outer side of the panel. Plugs are tried with the 1:1 print. The panel is fastened to the card with one bracket on each side of the cut-out and one at the right end of the card.
- The solder pins on the back of the Raspberry Pi must be shortened with a side cutter.

| Item | EUR, estimated |
|---|---|
| Socket board, connectors, cable | 40–60 |
| Card with cut-out, 2 of 5 fitted (as the test card) | 250–350 |
| Raspberry Pi 4B, 1 GB ([44.20 EUR](https://geizhals.de/raspberry-pi-4-modell-b-a2081093.html), 2026-12-27) to 2 GB | 45–85 |
| Connectors, panel, cables | 50–70 |
| **Everything** | **385–565** |

The way with test card and CM4 card costs about 845–1160 EUR. If the first card has a fault that cannot be repaired by hand, a second run costs about 250–350 EUR in this variant, 350–500 EUR for the CM4 card.

## CF card over USB instead of IDE

Proposal of 2026-12-27 after a question of Jens (does the CF adapter make the card larger and more expensive?). **To be decided by Jens**, together with the [Raspberry Pi 4B on the card](#raspberry-pi-4b-on-the-final-card).

- **Principle:** the emulator must imitate the IDE controller anyway, because the DOM becomes a file. The CF card becomes the second drive of the same imitation: a block device or an image file in Linux. MUTOS sees no difference, and existing CF cards stay readable.
- **What is no longer needed on the card [C]:** about 26 lines, 2–3 level shifters, the 44-pin connector, the switched supply, and all changes at the present CF adapter.
- **FPGA pins:** the MachXO2-7000 in TQFP-144 has [114 I/O](https://sg.rs-online.com/web/p/cplds/1684395) [D]. CPU 34, X1 about 33 and Raspberry Pi about 27 make about 95. With 26 more for the CF card it would be about 120, so lines would have to be shared (B4). Without them everything fits.
- **Size and cost [C]:** the CPU connector can move to the left, so the card could be about 120 instead of 154 mm wide. For two fitted cards this saves about 30–60 EUR. The main advantage is a simpler card with fewer sources of errors; tasks B9, C8 and D4 become much smaller.

| Variant | Result |
|---|---|
| Slot panel with a CF socket and another interface than IDE | only found with IDE. Internal USB readers have the [3.5 inch format](https://docs.rs-online.com/905e/0900766b81681af3.pdf) (130 × 105 × 25 mm), too large |
| **Small external USB reader behind the present slit** | **recommended.** Example ICY BOX IB-CR301-U3, 55 × 44 × 12 mm, CF I, fixed cable, about 15 EUR, see [reader behind the housing cover](#reader-behind-the-housing-cover) |
| SD card instead of CF | fits through the slit (24 instead of 43 mm wide), saves nothing |
| USB to IDE bridge of a 2.5 inch housing with the present adapter | not recommended: made for fixed disks, a changed card is probably only recognised after plugging the bridge again (experience, not proven) |
| USB stick | possible at any time in addition, only saves the reader |
| Images on the SD card of the Raspberry Pi, changed in the web interface | possible at any time in addition, no extra cost |

- **Format:** the emulator accepts whole media (as the CF cards today) and image files. For sticks a FAT file system with an image file is proposed: easy to copy on a PC, several images on one stick. Images have a fixed size, so writing to them does not change the FAT.
- **Consequences:** Linux is fixed, bare metal alone is no longer possible. An IDE connector cannot be added later without a new card. The choice between CF, stick and web interface can be changed at any time, because it does not affect the card.
- **To be checked:** time for a write that is really finished on the card, and whether Linux notices every change of the card in the reader. The second test needs only the reader and any Linux computer, also an old Raspberry Pi.

### Changing the card under MUTOS

Question of Jens, 2026-12-27: can the card be changed during operation with the present driver? **Yes, the driver can stay unchanged** [C, from the [driver review](../A7100_V30IDE/mutos-ide-driver.md), not tested].

- The driver still sees a DOM as master and a CF card as slave. It identifies the card again at every open, so a new card is noticed there.
- The card has no electrical connection to the DOM any more, and the emulator always gives a defined status, also without a card. The [read errors of the master](../A7100_V30IDE/cf-hotplug.md#problem-2-read-errors-of-the-master) should not appear again, whatever their cause is.
- **`umount` before the card is pulled.** `hdclose` flushes the cache of the card. The emulator reports the end of this command only after the data are on the card (`fsync`).
- **Old blocks in the buffer cache** of MUTOS after a change (review, point 3) cannot be seen by the emulator. Workaround: before the next `mount`, read more blocks from the block device of the master than the cache holds. A small change in the driver would solve it.
- `/dev/cf` must not be opened while the card is mounted (review, point 2).
- **Requirement for the emulator: the time-outs of the driver are counted loops** (65535 turns, about 0.5 s at 15 MHz). On a CPU 10 to 20 times faster they end after 25–50 ms, too early for a busy card. So a status read while BSY is set must take a minimum time, for example 0.1 ms (then about 6.5 s). The driver stays unchanged.

### Reader behind the housing cover

Question of Jens, 2026-12-27: does a reader fit mechanically, also with the cards in the slots, and are there angled USB plugs? **Yes, a reader with a fixed cable opposite the CF slot fits**, as far as photos can show it. A reader with a USB socket on its short side does not fit with a plug. Positions are accurate to about 3 mm; the depth is calculated from the perspective of one photo [C, estimate].

![USB card reader behind the housing cover, from the rear and in section](pics/cf-reader.svg)

- **Reader (recommended):** [ICY BOX IB-CR301-U3](https://www.alternate.de/ICY-BOX/IB-CR301-U3-Kartenleser/html/product/1513920), 55 × 44 × 12 mm, CF I, SD and microSD, one card at a time, aluminium housing, USB 3.0, 14.90 EUR on 2026-12-27 [D]. The product pictures show [D; sizes estimated]:
  - The fixed cable leaves opposite the CF slot, near the middle. Built in, it points downwards.
  - The CF slot is near the underside, middle of the card about 4 mm above it. With the underside towards the rear wall of the cover and thin foam tape this matches the present slit. The slots for SD and microSD are behind the cover and cannot be used.
  - A card sticks out of the reader by about 25 mm, so about 23 mm above the cover; today it is about 16 mm according to a photo. To be checked with the reader.
  - The present slit (about 53 × 7 mm, estimate) is large enough for a card of 42.8 × 3.3 mm. With foam tape of 1 mm the card lies about 3–7 mm from the inner side of the rear wall, so the slit must be open there. The reader is pushed against the slit from the inside.
  - Not given: length of the cable. It is short, so an extension is planned, see below. CF II is stated by one shop and not by others; count on CF I only. The present cards are suitable (Jens, 2026-12-27).
- **Second choice:** [Delock 91007](https://geizhals.at/delock-multi-slot-cardreader-91007-a3552929.html), 56.6 × 43.5 × 13.2 mm, CF I and II. Its USB socket is a Mini-B on the short side. The bent edge of the large opening stands only about 2–5 mm beside it, an angled plug needs about 10 mm or more [C]. The cable would have to be soldered to its board and led out at the lower side.
- **Not suitable:** Delock 91500 is flatter (10.3 mm), but has a fixed cable of 8 cm and takes only CF I; [Transcend RDF8](https://cdn.transcend-info.com/products/images/modelpic/331/EN_RDF8_PS_1905.pdf) has 67.6 × 45 × 15.2 mm, too wide; Delock 91005 has 69 × 64 × 14 mm, too large.
- **Width:** about 62–64 mm between the bent edge of the large opening and the opening for TABL, which has no bent edge. **Height:** the reader ends about 45 mm below the upper edge of the cover, today's adapter is about 80 mm long.
- **Depth:** about 20–23 mm from the rear wall of the cover to the panels. The reader needs about 13 mm with foam tape; today's adapter with plug, cable and DOM needs about 18–20 mm.
- **Cards in the slots:** the reader is in front of ABG and KGS, whose panels are flat there (VIDEO and PRINT end at about 103 mm, TABL begins at about 188 mm). The KES panel has a screw at about 111 mm, below the reader.
- **Fastening:** foam tape as today, or a small holder at the two present screws of the adapter (about 118 mm / 40 mm and 176 mm / 9 mm below the upper edge). The lower screw is behind the reader and needs a flat head or is left out. Foam of the right thickness brings the CF slot in line with the slit.
- **USB plug at the Raspberry Pi: extension with a plug angled upwards.** The plug lies in front of the flat panel of the KES, and the second USB port and the network plug stay free. Example: [extension of 1 m, type A angled up/down, to type A socket](https://www.berrybase.de/easy-usb-2.0-kabel-a-stecker-900-oben-unten-gewinkelt-a-buchse-schwarz/laenge-1-00-m), 4.5 mm thick, 5.80 EUR; Delock 85185 is the same with 0.5 m. The plug of the reader and the rest of the cable stay behind the cover, in front of the flat panels of slots 3 to 5.
  The straight plug of the reader directly in the port is possible if its cable is long enough, but it sticks out about 5 cm with the bend of the cable. An angled adapter does not fit: with the plug of the reader in it, it would reach up to the plug at PRINT. A plug angled to the side would cover the second port or touch the edge of the cover.
  Soldering a cable with an angled plug into the reader is possible, but not needed: 4 wires (+5 V, D−, D+, GND) are enough for USB 2.0. Whether the aluminium housing can be opened without damage is not known.
- **Cable:** through the gap between the edge of the large opening and the panels. If the gap is smaller than the cable, the edge needs a notch. The plug is pulled before the cover is taken off.
- **Alternative to be tested with a Raspberry Pi 4B:** its USB-C socket inside the machine as a host ([setting](https://techoverflow.net/2021/09/14/how-to-set-raspberry-pi-4-usb-c-to-host-mode), USB 2.0), cable through an opening of the panel behind the cover. Then both ports stay free. Not verified: whether the socket supplies the reader if the Raspberry Pi is supplied over the 40-pin header.

## Test set-up

Proposal of 2026-12-27 for the way with the CM4 on the final card. Not needed if the [Raspberry Pi 4B goes onto the final card](#raspberry-pi-4b-on-the-final-card).

![Test card in slot 4 with the Raspberry Pi behind the machine](pics/test-setup.svg)

- **The Raspberry Pi 4B does not go into the slot.** The test card is about 100 mm longer than a normal card and sticks out at the rear. The Raspberry Pi is plugged upside down onto this outer part, right beside the FPGA. Height does not matter there, and the measuring header is reachable. The rear cover of the housing stays off during the tests.
- **The test card is the final card without the CM4 section.** It has the same FPGA (TQFP-144), the same SMD level shifters, the same X1, CPU cable and CF connector, fitted by the manufacturer. What works there is copied into the final schematic.
  This replaces the earlier proposal with the [MachXO2 breakout board](https://www.trustedparts.com/en/part/lattice/LCMXO2-7000HE-B-EVN) and DIP level shifters: the breakout board costs 147.50 USD, the single FPGA about 30 EUR ([Digi-Key](https://www.digikey.de/en/products/detail/lattice-semiconductor-corporation/LCMXO2-7000HC-4TG144C/2785707), 2026-12-27), and the breakout board would not test the part of the circuit that is needed later.

| Part | Test | Final machine |
|---|---|---|
| Socket board, CPU cable, CF cable, CF adapter | yes | **the same parts** |
| FPGA and level shifters | on the test card | own chips on the final card, same types |
| Raspberry Pi | 4B, outside | CM4 on the card, same processor |
| Emulator, FPGA design, Linux | yes | the same, with small changes |

So there are three own boards: socket board, test card and the final card. After the tests the test card stays as a reference for debugging. It cannot stay in the machine, because the housing does not close.

## Layers, layout and cost of the final card

- **4 layers** (signal, GND, supply, signal). The FPGA package, the CM4 connectors and the pairs of HDMI, Ethernet and USB do not need more [C]. The original ZVE has 6. The socket board has 2, the test card 4 like the final card.
- **Can Claude design it? With limits.** Schematic, pin lists and FPGA logic can be checked by program and in the simulation of the ZVE. HDMI, Ethernet, USB and the switched supplies follow the [Compute Module 4 IO Board](https://pip-assets.raspberrypi.com/categories/756-raspberry-pi-compute-module-4-io-board/documents/RP-008172-DS-1-cm4io-datasheet.pdf), which Raspberry Pi calls a reference design.
  Not verifiable without hardware: signal quality of the fast pairs, noise, heat and the mechanical fit. So nobody can promise that the first board is right, and a second production run should be in the budget. Protection: test card, 1:1 model, two independent checks (D5, D8), and a review of schematic and layout by an experienced person before the order.
- **Way out for the fast pairs:** a bought carrier board for the CM4 such as [CM4-NANO-B](https://www.waveshare.com/cm4-nano-b.htm) (56 × 41 mm, Ethernet, mini HDMI, USB-A, 40-pin header). Then the own card has no fast pairs at all. Height and position of its connectors do not fit the panel without further work; to be checked in D2 before the own circuit is drawn.

Cost, estimated on 2026-12-27, with VAT, rounded. Exact prices need the parts list:

| Item | EUR | Basis |
|---|---|---|
| Socket board (5 pieces), connectors, cable | 40–60 | estimate |
| Test card, 2 of 5 fitted | 250–350 | estimate, see below |
| Raspberry Pi 4B, 2 GB | 75–85 | [67.50 USD](https://www.cnx-software.com/2026/04/01/raspberry-pi-4-3gb-launched-for-83-75-further-price-increases-announced-across-the-board-for-4gb-ram-hardware/) without VAT |
| **Test set-up** | **365–495** | |
| Final card, 2 of 5 fitted | 350–500 | estimate, see below |
| CM4 with eMMC and WLAN, 1 GB/8 GB to 2 GB/16 GB | 78–95 | [Welectron](https://www.welectron.com/Raspberry-Pi-CM4-Compute-Module_1) |
| Connectors, panel, cables | 50–70 | estimate |
| **Final card complete** | **480–665** | |

Basis for the fitted cards: a manufacturer names [281 USD](https://jlcpcb.com/blog/reduce-pcb-assembly-cost-prototype) for two fitted boards of 140 × 75 mm with 4 layers and 75 types of parts, without shipping. The cards here are larger, have fewer types of parts and an expensive FPGA. A second run of the final card would cost about 350–500 EUR again.

## To be measured before the design

**No board is designed or ordered before this list is complete** (Jens, 2026-12-27: measure everything again exactly before building). All positions in this document come from photos and have an error of about 2–3 mm. Tool: calliper; result to 0.1 mm where possible.

| No. | What | Used for | Value from photos or data sheets |
|---|---|---|---|
| 1 | Panel: length, height, distance and diameter of the screws, thickness, material, distance to the board | panel | 262 × 20 mm, 255 mm |
| 2 | Opening of the closed housing at slot 4: left and right edge, height | connectors | 39–112 mm |
| 3 | Present CF cable: left and right edge, distance from the panel to the CF adapter | CF connector | 120–171 mm |
| 4 | CPU socket: first to last contact of one row (47.5 or 48.3 mm), distance of the rows, height above the board, distance to the right edge of the card and to the panel | socket board | 4.5 mm high, last pin 8.9 mm from the edge, rows 31 and 46 mm behind the panel |
| 5 | Heights around the CPU socket: keyboard connector, wire-wrap pins with wires, optocouplers, capacitors, EPROMs in their sockets. Also the highest part between 40 and 105 mm from the left edge, up to 90 mm behind the panel (body of the Centronics connector, the white upright resistor networks beside it and what follows) | socket board, Raspberry Pi 4B | at most 13.5 mm; measured at the resistor network: 13.0–13.5 mm |
| 6 | Panel of the ZVE: upper edge above the component side of the board, and how far its bent upper edge reaches into the machine, from the outer side | Raspberry Pi 4B | measured: 16.0 mm on the left, 16.5 mm on the right (±0.5); bent edge about 4 mm (roughly) |
| 7 | Guide rails of slot 4: inner edge left and right, height | socket board, card | right rail begins 2–3 mm inside of the card edge |
| 8 | Longest solder pin or wire on the solder side of the KES, measured from its board; same area as in row 5 and above the CPU socket. With the closed panel up to about 4.5 mm fit | plug, card | at most 3 mm; measured at the ZVE: at most 3 mm |
| 9 | X1: position to the left edge of the card and to the panel; depth of the card | card | 160 mm |
| 10 | CF adapter: what pin 44 of CN4 is connected to, card detection, side of pin 1 | CF cable | – |
| 11 | Raspberry Pi 4B, as soon as one is there: height of the USB sockets above the board, position of the two ports, longest solder pin on the back, side of the latch of the RJ45 socket, front of the RJ45 and USB sockets in front of the board | Raspberry Pi 4B | 16.0 mm, about 2 mm |
| 12 | Network cable, plugged into any device: how far the latch sticks out of the socket, size of the boot | Raspberry Pi 4B, panel | at least 8 mm needed; boot at most 16 × 15 mm |
| 13 | Slit for the CF card: width, height, distance from the rear wall of the cover; inside of the cover: distance from the bent edge of the large opening to the opening for TABL and to the left end of the slit | USB card reader | slit about 53 mm wide, 1–8 mm from the wall, at least 3–7 mm needed; 62–64 mm between edge and opening |
| 14 | Free depth behind the cover: put a ball of modelling clay on the panel of the KGS and one on the edge of the large opening, screw the cover on, measure the thickness | USB card reader and its cable | at the KGS at least 16 mm, at the edge at least 5 mm |

Afterwards the outlines are printed 1:1 and fitted, and the model of the socket board is tried in the machine.

## Open questions

Answered by Jens on 2026-12-27: the card goes into slot 4. KES and Gotek stay in use. The CF card must be changeable during operation (switched supply and card detection, so the CF adapter changes). The SRAM card shall go. MachXO2 instead of a classic CPLD.
RJ45, USB-C, HDMI, antenna and boot button at the panel. The DOM is removed, the CF cable stays at its present place. 8284, 74S08, 8086 and a logic analyser with 40 channels are there.

| No. | Question | Proposal |
|---|---|---|
| 1 | [Raspberry Pi 4B on the final card](#raspberry-pi-4b-on-the-final-card) and only one card, or CM4 with a separate [test card](#test-set-up)? | Raspberry Pi 4B; after the measurements of 2026-12-27 it fits with about 2 mm on both sides |
| 2 | Which ROM stays in the sockets? | V2.6, V1.1 as a file |
| 3 | For later, in task D6 (Jens, 2026-12-27): lower edge of the panel [open below the USB sockets](#raspberry-pi-4b-on-the-final-card) with four USB ports, or closed with two? Only with the Raspberry Pi 4B on the card | closed with two ports; open leaves only about 0.5 mm on each side |
| 4 | [CF card over USB](#cf-card-over-usb-instead-of-ide) and no IDE connector on the card? | yes, with a small USB reader behind the present slit |

## Plan

Each task fits into one thread. After each phase Jens decides about the next one. FPGA, schematic, layout and debugging: high effort; documentation and small programs: medium.

| Phase | Tasks | Condition for the next phase |
|---|---|---|
| **A Basics** | A1 requirements · A2 signals and bus cycles at the socket at 4.9 MHz · A3 access of the KES to the RAM of the Raspberry Pi: times, rules against a deadlock, checked in `emu.c` with SCP and MUTOS · A4 table of ports: real, observed or emulated · A5 space and supply: [list of measurements](#to-be-measured-before-the-design) filled in by Jens, 1:1 print, model of the socket board · A6 image of the DOM, reference values of the machine | design, KES solution and connectors are fixed |
| **B Simulation** | B1 V30 core out of `emu.c`, tests with the recorded data of a V20 · B2 speed on a Pi 4 · B3 size and package of the MachXO2 · B4 pin list and protocol between Raspberry Pi and FPGA; pins are scarce, CPU, X1 and CF card must share lines · B5 read, write, READY, reset · B6 interrupts, HALT, NMI, minimum distances · B7 memory card for the KES, also together with CPU accesses · B8 FPGA design in the ZVE simulation · B9 IDE channel | self test ends with GO in the simulation |
| **C Test set-up** | C1 socket board and flat cable · C2 test card for slot 4 with FPGA, level shifters and measuring header · C3 ZVE back to 4.9 MHz by plugging, reference measurement at the socket · C4 first bus cycles · C5 CPU emulated with the SRAM card, self test · C6 RAM in the Raspberry Pi without the SRAM card, KES test, SCP and MUTOS from floppy · C7 DOM as a file · C8 CF card · C9 start time and jitter, Linux or bare metal | MUTOS runs for several hours; no board is ordered before |
| **D Board** | D1 schematic: supply and power-up order · D2 CM4 (own circuit or bought carrier), panel, recovery · D3 FPGA, level shifters, socket cable with [order of the wires](#cpu-cable-type-reflections-crosstalk) · D4 CF channel, LED, reset, reserve, measuring header · D5 independent check of the schematic · D6 mechanics, cable path, panel, 1:1 print fitted by Jens · D7 layout · D8 independent check of the layout · D9 production data, order by Jens · D10 start-up in steps | the board does everything the test set-up did |
| **E System** | E1 Linux: read-only, fast start, clean switching off, update with fallback · E2 configuration: ROM, RAM size, images · E3 clock switch and speeds · E4 web interface · E5 final soldering on the ZVE | – |

Possible later: emulation of PIT and PPI, network for MUTOS, floppies as files.
