# Raspberry Pi in the 8086 socket: assessment and draft plan

Status (2027-01-02): **plan accepted by Jens on 2026-12-30.** Changed by him on 2026-12-31: [the EPROMs of the ZVE get the original ROM V1.1, our V30IDE ROM (now V2.7) is a file in the Raspberry Pi](#speed-and-rom-files) (default setting; the choice in the web interface stays). **Decided by him on 2027-01-02: the card gets a [full right side behind the CPU socket](#full-right-side-behind-the-cpu-socket).** **Decided by him on 2027-01-01: the card gets a ZVE of its own, a [K2771.50](#the-zve-for-the-card-k277150), and the V30IDE card of today stays complete as fallback.** The [critical review (phase R)](review.md) is finished; none of its 11 findings overturns the plan, all are worked in here. **Phase A is complete** (released on 2026-12-30): A6 (reference values) is done except the RESET key, A3 (KES) is done, A1 ([requirements](requirements.md)), A2 ([signals and bus cycles](bus-cycles.md), 2027-01-01) and A4 ([ports, memory, interrupts](interfaces.md)) are approved by him; of the [measurements](#to-be-measured-before-the-design) all rows for now are done, only rows 11, 12, 15, 16 and 21 come later, and rows 4, 5, 7, 19 and 20 are measured again on the K2771.50; A7 is dropped. **Released and done on 2027-01-01: C1 to C5 (FPGA in the simulation, [result](#result-of-c1-to-c5-the-fpga-in-the-simulation)), B1 ([emulator](emulator/README.md) as software on a PC) and C6 ([trial layout](#result-of-c6-the-trial-layout): the card is feasible).** **Released on 2027-01-02: B2 with its purchases (Raspberry Pi 4B 2 GB and accessories); the [measuring programs](emulator/bench/README.md) are ready, Jens orders the parts.** Not released: B3 to B6, D and all other purchases. Nothing of the card is ordered or built yet. New on the same day: [concept of tools to tune MUTOS](profiling.md), built only after F5, and a list of [later wishes](#later-wishes). Answers to the questions of Jens of 2026-12-28 are included: [reset without a wire](#reset-over-init-no-wire-to-the-zve), [measuring header](#measuring-with-all-cards-in-place), [panel](#making-the-panel), [switching off and updates](#switching-off-write-protection-updates), [more ports](#more-ports-later), [RUN LED](#run-led-as-bright-as-today), and to his 20 points of the afternoon: [ports](#ports), [settings](#settings-in-the-web-interface), [counter board](#counter-board), [contacts](#contacts-in-series-and-ground), [measurements](#to-be-measured-before-the-design). In the evening the whole plan was [checked critically a second time](#second-review-of-2026-12-28-the-expensive-card), above all the decisions about the expensive card. New on 2026-12-30: [CPU for the tests](#cpu-for-the-tests-8086-with-rom-v27), two [block diagrams](#block-diagrams), a cost estimate as a table for comparison with the real costs, and the [critical review](review.md) before the first phase. Jens has decided for possibility B of [comparison.md](comparison.md). Way since the evening of 2026-12-27: **one card** with a Raspberry Pi 4B, no separate test card, CF card over USB. What he has confirmed is listed under [open questions](#open-questions); the rest are proposals until these questions are answered.
Marks: **[M]** measured on the machine, **[D]** data sheet or manual, **[C]** conclusion or estimate, not tested.

## Requirements of Jens (2026-12-27)

1. The clock switch stays available in the emulation.
2. The ZVE goes back to its original state (4.9 MHz at the CPU socket, no INTA glitch fix). Fulfilled since 2027-01-01 by [another ZVE](#the-zve-for-the-card-k277150), which was never modified. Reset, clock switch and IDE LED are wired from the adapter.
3. The V30IDE functions first use the ports of the ZVE, or a partial emulation of them.
4. ROM: the EPROMs of the card or files in Linux, selectable. Defaults changed by Jens on 2026-12-31: the original V1.1 is in the EPROMs of the ZVE, our V30IDE ROM is a file in the Raspberry Pi and is the ROM that runs (decided on 2026-12-27: the other way round).
5. IDE drive 0 (DOM) becomes a file. The CF card stays usable: first planned with flat cable and supply from the adapter, since the evening of 2026-12-27 in a USB card reader, without a CF connector on the card.
6. Slot 4 above the ZVE is free for the height; its panel can hold connectors. Supply over the socket or by an extra cable?
7. Programming without taking the card out.
8. Choice of the Raspberry Pi model.
9. Web interface for the configuration.
10. Bare metal, Linux or both; not much more than 5 s until the emulated CPU starts.
11. Schematic and layout in the current KiCad, if possible without SMD parts, or SMD parts fitted by the manufacturer.
12. The adapter board must be right the first time and have all connectors that will be needed later.
13. Added in the evening: reserve for an emulation of more parts of the ZVE (timer, PIC), and no line of X1 may be missing in the end.
14. Added on 2026-12-28: the `RUN` LED stays [as bright as today](#run-led-as-bright-as-today).

## Recommendations

- **An FPGA between Raspberry Pi and socket.** The socket has 34 used signals at 5 V, the Raspberry Pi 28 pins at 3.3 V. The FPGA makes the bus cycles, so delays of the Raspberry Pi only make a cycle later, not wrong.
- **FPGA: Lattice MachXO2, TQFP-144** (accepted by Jens, 2026-12-27; successor MachXO4). **Confirmed by Jens on 2026-12-28** after a comparison with the Gowin GW1N-9, see [delivery of the FPGA](#delivery-of-the-fpga). It lies between CPLD and FPGA: the configuration is in the internal flash, no extra memory is needed, and the Raspberry Pi can program it. Jens asked for a CPLD as an alternative (2026-12-27): the
  [ATF1508AS](https://www.microchip.com/en-us/product/atf1508as) (5 V, 128 macrocells, in production) would need two or three chips [C] and leaves no room for recording bus cycles. It stays the fallback.
- **The card is also the memory card on the system bus** (idea of Jens, 2026-12-27) and answers the KES out of the RAM in the Raspberry Pi. The SRAM card is no longer needed, see [KES](#access-of-the-kes-to-the-memory).
- **Own card in slot 4, short cable to the socket**, see [shape of the card](#shape-of-the-card-panel-and-socket-cable). +5 V and GND come from X1, the card has its own panel. The FPGA must be beside the Raspberry Pi: according to the [PiStorm FAQ](https://pistorm.github.io/faq/hardware/) extension cables fail there. Only the slow 5 V side uses the cable.
- **RAM in the Raspberry Pi belongs to the basic function.** At 4.9 MHz an access to the SRAM card takes about 1000 ns (5 clocks) [C], today 468 ns [M]. An emulated CPU without own RAM would be slower at memory accesses than the present V30. The limit is the bus, not the Raspberry Pi, see [speed](#speed-and-origin-of-the-cpu-emulation).
- **Raspberry Pi 4B, upside down in a cut-out of the card**, see [Raspberry Pi 4B on the final card](#raspberry-pi-4b-on-the-final-card). GPIO directly at the processor. HDMI, USB, Ethernet and the supplies of the processor are ready on it, so the own card has no fast pairs.
  The first plan was a Compute Module 4 on the final card, with a separate test card before it. It costs about twice as much and needs a layout for the fast pairs; it is dropped (last version in commit bcc9ed1).
  Pi 5 and CM5 are unsuitable: the RP1 adds typically 1 µs per access, reads at least twice that ([RP1 data sheet](https://pip-assets.raspberrypi.com/categories/892-raspberry-pi-5/documents/RP-008370-DS-1-rp1-peripherals.pdf)).
- **Linux first, bare metal only if measurements ask for it.** The emulator runs on a reserved core and is written without dependence on Linux.
- **Start time:** 5 s are not proven. Raspberry Pi documents about 6.8 s until the start of Linux on a CM5 without tuning ([white paper](https://pip-assets.raspberrypi.com/categories/685-app-notes-guides-whitepapers/documents/RP-010196-WP-1-Optimising%20boot%20time%20on%20Raspberry%20Pi%20single-board%20computers.pdf)); no reliable value for the Pi 4B was found. It hardly matters, because the self test of the KGS takes about 9 s after every reset. **So the card must not hold `/INIT` while Linux starts** (review of 2026-12-28): the KGS would only begin its 9 s afterwards. After power-on the other cards start at once, only the CPU side stays passive until the emulator is ready. The start time is a sum (review, point 11): the ACT needs its 9.5 s (tone, BREAK, RAM test) even if the KGS has long been ready, so the 18.6 s of today begin only when the emulator is ready. An own ROM file could skip parts of the ACT later. RESET restarts only the emulated CPU, Linux keeps running.
- **Supply not through the CPU socket.** The 5 V supply of the A7100 gives 40 A (operating manual p. 84).
- **SMD parts fitted by the manufacturer**, only connectors and pin headers soldered by hand.
- **One card, tested in steps.** The first piece is the test card and stays in the machine if it works. The [check of this way](#one-card-without-a-test-card-critical-check) names what replaces the test card, the [second review](#second-review-of-2026-12-28-the-expensive-card) what was still too weak. This is the main protection for requirement 12, which nobody can guarantee. The only new part that these steps do not test before the order is the link between Raspberry Pi and FPGA, therefore the [link test](#review-of-2026-12-28) in B6.

## Findings for the design

- **No wire for the clock switch:** the emulator sees every write to C8 and CE. It must also return bit 4 when port A is read, because R3 of the piggyback board is gone. No wire to the ZVE is left except the CPU cable and a plugged [GND wire](#contacts-in-series-and-ground), see [reset](#reset-over-init-no-wire-to-the-zve). The IDE LED is driven by the new card at X1:C11 of slot 4; Jens moves the wire at the backplane from slot 3 to slot 4 (2026-12-27).
- **Nothing to undo at the ZVE** (since 2027-01-01): the [K2771.50](#the-zve-for-the-card-k277150) is unmodified, its 8284 is in place. It only gets a CPU socket.
- **CF card over USB, as second drive of the emulated IDE controller.** The DOM cannot [cover its status](../A7100_V30IDE/docs/cf-hotplug.md#cisco-and-no-name-cards) any more, because both drives exist only in the emulator.
- The V30 must be emulated, not only the 8086: the boot loader of the V30IDE uses `INSW`.
- A fast CPU needs minimum distances between two accesses to PIT, PIC and USART, and a slow mode for delay loops. Status reads of a busy IDE device are slowed down, too, see [changing the card](#changing-the-card-under-mutos).
- Until the Raspberry Pi is ready, pull-ups keep `/S0`–`/S2` High (passive). Without 3.3 V no current may flow into FPGA or Raspberry Pi.
- The 28 GPIOs hardly leave room for a serial console and the programming of the FPGA: the pin list comes before the schematic.
- **Switching off by program** (idea of Jens, 2026-12-27): the emulator sees the write that sets PC5 = `SET-DC-OFF` (`OFF` of the monitor, `O CC,20`, power off of MUTOS; also the single-bit command at CE). It holds it back, closes and syncs the images, and only then does
  the real write. The web interface uses the same way. It does not cover the mains switch, a power failure or the switch-off after a fan failure, see [switching off](#switching-off-write-protection-updates). MUTOS must write its own buffers before, as today.
- **Programming:** over the network (Linux, emulator, and the FPGA from the Raspberry Pi). The SD card is written on a PC before it is fitted; for the rescue a USB stick and the boot button at the panel.
- With a RAM size of 896K unpatched SCP 1700 and CP/K disks should pass their [RAM search](../A7100_V30IDE/sram/README.md#the-search-loop) [C].
- Already present: [`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc) as the base of the CPU core, and the [simulation of the ZVE](../original/sim/README.md), in which the FPGA design can replace the CPU model.
- KiCad: current release 10.0.9 (December 2026).

### Reset over `/INIT`, no wire to the ZVE

Jens does not want to solder anything to the ZVE after it is back in its original state and asked for a clip at X4 (2026-12-28). The CPU socket of the K2771.50 is soldered before. **Neither is needed.**

- The ZVE makes its own `RESET` out of the bus line: the 8284 drives `/INIT` through an open-collector gate (FNAW), and the inverters FNCW make `RESET` and `/RESET` for the CPU socket, PPI, USART, bus arbiter and INTA flip-flop **from the line `/INIT`** (netlist, sheet 1). `/INIT` is on X1:C10 in every slot.
- So the card pulls `/INIT` Low for at least 10 ms, with a small transistor that is off until the FPGA is ready. This resets the ZVE and all other cards, as the soft reset at `/AUX-RESET` does today. Checked in the [simulation of the ZVE](../original/sim/README.md) on 2026-12-28: with `/INIT` held Low from outside, `RESET` is active; it goes back when the line is released. On the machine it is tested in step 5 of the [tests](#tests-in-steps-instead-of-a-test-card): the self test must start again and end without an error of the terminal card.
- **KGS, ABG and ABS get the same reset as after power-on** (question of Jens, 2026-12-28; checked in the manuals of the cards). It is no reset by software:
  - KGS (manual p. 16, 3.1.12): the card makes no reset signal of its own at power-on. Its first reset comes from `/INIT` on X1 and goes to CPU, SIO, CTC, MSEL register and the interface to the system bus. The KGS passes it on to X2 as `/RESET`.
  - ABG (manual, annex 1): the card is not connected to the system bus. Its `/RESET` is X2:C10, so it comes from the KGS.
  - ABS (manual p. 21 and 31): its reset for CPU, DMA and status register is made out of `/INIT`, about 5 ms long at power-on; after it the CPU starts at 0000.
  - The soft reset of today takes the same way: `/AUX-RESET` goes only to the 8284 of the ZVE, which then makes `/INIT`.
  - A reset of the CPU alone or the software reset of the terminal card (`ESC c`) would not be enough.
- **Compared with the operating manual** (p. 83–87, photos of Jens, 2026-12-28; summary in [a7100-system.md](../original/docs/a7100-system.md#power-supply-and-front-panel-191-192-p-8387)): RESET key, power-on, mains failure, fan failure and `OFF` all go over `/AUX-RESET` to the ZVE only, and the ZVE makes `/INIT`. So the RESET key resets the other cards in the same way, with the supply running.
  The manual does not say that the ZVE resets itself when another card pulls `/INIT`. The scan of the schematic does: the CPU reset (pin 21) comes from FNCW pin 4, and its input is the line `/INIT`.
- **Two differences to `/AUX-RESET`, both uncritical:** the dividers of the baud rate clock (DNCW, ELCW) are not cleared and simply run on; and the RC network of the ZVE (at least 5 ms) does not work, so the card has to keep the time itself.
- **The card sees every reset at `/INIT`**, also a mains failure, a fan failure and `OFF`, a moment before the 5 V fall. This is much too short to stop Linux, but the emulator stops writing to the images at once.
- The emulator sees the write to PA5 with which the IDE driver of MUTOS [restarts the machine](../A7100_V30IDE/docs/zve-changes.md#soft-reset-no-5) today, and pulls the line then.
- The RESET key works as before: the card sees `/INIT` and `RESET`.
- **Reserve:** one wire of the CPU cable is free. It ends at a pad on the socket board and on the new card. It could be connected to `/AUX-RESET` with a clip at X4:B02, for example [MICRO-KLEPS](https://www.voelkner.de/products/13413/SKS-Hirschmann-MICRO-KLEPS-sw-Krokodilklemme-Steckanschluss-0.64mm-CAT-I-Schwarz.html?group=3) (0.64 mm pin, for a pitch of 1.27 mm, 5.50 EUR, in stock on 2026-12-28).
  The clip is not recommended: if it slips, it can touch `SET-DC-OFF` beside it, and the machine switches off.

### Switching off, write protection, updates

Questions of Jens, 2026-12-28.

- **`OFF` is a convenience, not a condition.** Caught by the emulator it closes the images and stops Linux. If it is not possible (mains switch, crash, fan failure), the read-only system cannot be damaged, because it is never written in operation. That is the reason for the write protection, it is not a protection against attacks.
- **Images** lie on a partition of their own. The emulator reports a written sector or a flush only when the data are on the card, and nothing stays in a buffer of Linux for longer than about 1 s. A hard switch-off is then about as risky as today with the DOM: what MUTOS has not written yet is lost. SD cards can lose more at a power failure than the block that is being written [C], so daily states can be switched on, and the image can be downloaded in the web interface (G1).
- **Two more ways to stop cleanly:** the web interface, and the boot button pressed for 3 s in operation. Both switch off the whole machine like `OFF`, see [switching on, off and reset](#switching-on-off-and-reset).
- **Security updates:** the write protection does not have to be removed for them. There are **two system areas, A and B**: the update is written into the area that is not running, and the next start tries it. The bootloader of the Raspberry Pi has this built in ([`autoboot.txt`, `tryboot_a_b`](https://www.raspberrypi.com/documentation/computers/config_txt.html)) [D]. A power failure during the update does no harm. An UNLOCK/LOCK port, as Jens proposed, is possible, too, but then the running system is open for writing for minutes.
- **Decided by Jens on 2026-12-28: security updates run automatically.** Planned (B3, G1):

| Area | Content |
|---|---|
| Start | FAT, only `autoboot.txt`: which area is started, which one is tried |
| A and B | each a complete Linux: boot partition with its own kernel, root partition, read-only |
| Data | shared by both: images, settings, passwords, SSH keys, logs. So everything is set only once |

  1. Some minutes after switching on Linux looks for updates, if there is a network. It copies the running area to the idle one and updates it there (for example with [unattended-upgrades](https://github.com/mvo5/unattended-upgrades)), with low priority and not on the core of the emulator. If the machine is switched off meanwhile, it starts again next time.
  2. At the next switch-on the running area sees that the other one is ready and restarts once into it (`tryboot`), before the emulated CPU starts. The other cards are not held in reset. This start takes about 10–20 s longer [C, to be measured in B3].
  3. The new area tests itself: emulator, link to the FPGA, timing on the core of the emulator. Only then it becomes the standard. Otherwise the next start, warm or cold, uses the old area; the flag is valid for one start only ([explanation](https://ubuntu.com/hardware/docs/boards/explanations/piboot-ab/)) [D]. A hardware watchdog covers a kernel that hangs.
  - **The start after an update is signalled at the front** (question of Jens, 2026-12-28): the FPGA lets the `RUN` LED flash. It keeps its configuration and its supply while Linux restarts, so it does not need the Raspberry Pi for this. It uses the [latched status](#run-led-as-bright-as-today): half a second green (one fetch), half a second red (one HALT status). Slow flashing (1 per second) = Linux is starting, fast flashing (4 per second) = an update is being taken over, please wait. READY at the rear flashes in the same way.
    After 2 minutes without a sign of life the fast flashing ends and READY shows the fault. A loudspeaker tone is possible, too: one short tone before the restart, default off; since C1 Linux makes it itself over the real port 00CC before it signs off, the FPGA has no logic for it. As soon as the KGS has finished its self test (about 9 s), a line of text on the screen is possible. All this is logic only, no part on the card. Tested in C3.
  - In everyday use this is almost invisible. The web interface shows the state and has two switches: automatic updates off, and back to the previous area.
  - Kernel and firmware come from the archive of Raspberry Pi, probably without a separate mark for security updates; so they are included and the timing test decides [C, to be checked in B3].
  - Not automatic: emulator, FPGA, bootloader in the EEPROM of the Raspberry Pi, and a new Debian version. Debian 13 has support until August 2028 and long-term support until June 2030 ([Debian](https://www.debian.org/releases/trixie/)) [D].
- Against attacks: only the web interface (with a password) and SSH (with a key) are open, only for the home network, no port forwarding in the router.

### Ports

**The complete table is in [interfaces.md](interfaces.md)** (task A4, 2026-12-30): all ports with their kind (real, observed or emulated), the own functions at E130–E13F, minimum distances between two accesses, memory ranges, interrupts, and the values of "ROM V1.1". Soft reset, switching off and clock switch need no own ports, they keep their places at 00C8 and 00CC.

### More ports later

Question of Jens, 2026-12-28: can logical ports be added later (clock, network, unlocking of Linux)? **Yes** [C, checked against the address and interrupt tables]:

- The emulator sees every `IN` and `OUT` and decides whether it goes to the bus or is answered in software. A new port is a change of the program, nothing on the card.
- **Addresses:** used are 0000–0042, 00C0–00DE, 0100–0103, 0200–02FF, 0300–033F, 0400–04FF and E000–EFFF, see [ports](#ports). Proposal for own functions: E130–E13F. The software answers before anything reaches the bus, so incomplete address decoding of the cards does not matter.
- **Interrupts:** `/INT1`, `/INT2`, `/INT4` and `/INT6` are not connected to the PIC in the A7100, all eight lines are connected to the FPGA. With an emulated PIC any vector is possible.
- **Clock:** the Raspberry Pi 4B has no battery clock. A clock chip with a battery is now part of the card (E3), not only a header; without network the time would be wrong otherwise.
  Linux corrects it over the network, and the emulator offers the time at a port as seconds since 1970, in the word order that MUTOS uses for a `long`. A small program at the start of MUTOS reads it and sets the clock. The 8086 has no protection of the ports, so no driver is needed; whether the C compiler has a function for port access is checked in F4. Everything that uses the V.24 port of the ASP keeps working, because the ASP stays.
- **The scarce resource are the 28 GPIO pins:** about 23 for the FPGA, 2 for the console, 1 for the boot button, 2 for I²C. That is all of them, C1 has to confirm it. The I²C pins serve the clock chip, a port expander and the programming of the FPGA (see [FPGA pins](#fpga-pins-and-level-shifters)). Later hardware uses USB or free pins of the FPGA.
- **Network:** the hardware is there, but MUTOS and SCP need own programs or a driver for it. The simplest start is a port for exchanging files.

## Block diagrams

Asked for by Jens on 2026-12-30, drawn with [`gen_block_diagrams.py`](tools/gen_block_diagrams.py). They are drafts: part numbers and numbers of lines are final after C1 and E1 to E3.

Where the chips of the ZVE, the FPGA and the Raspberry Pi take part in each bus access: [Bus-Access.md](docs/Bus-Access.md).

**[Link test](#link-test-accessories) with the small FPGA board (B6):**

![Block diagram of the link test](pics/block-linktest.svg)

**Final card:**

![Block diagram of the final card](pics/block-card.svg)

## Shape of the card, panel and socket cable

![The card with the Raspberry Pi 4B: section, view from above, panel](pics/pi4-on-card.svg)

Drawn with [`gen_slot4_panel.py`](tools/gen_slot4_panel.py). The panel measures 262 × 20 mm, the screws are about 255 mm apart (Jens, 2026-12-27, first coarse measurement) [M]. This fits the standard for a panel of 6 U: 261.9 mm, holes 255.85 mm apart, board 233.35 mm
([HEITEC](https://elektronik.heitec.de/04-elektronik/03-gehaeusetechnik/Technology-Expertise.pdf)) [D]; 20 mm is the width of 4 HP. So standard panels, screws and brackets should fit [C]. The handles are taken from photos (about 13–31 mm from each end), the connectors have typical sizes [C]; all this is measured again [before the design](#to-be-measured-before-the-design).

Positions along the panel, in mm from its left end, seen from the rear, taken from photos of the machine (about ±3 mm) [C]:

| Position | What |
|---|---|
| 40–111 | opening of the closed housing at slot 4 (71 mm, measured on 2026-12-30). Only connectors in this range can be reached from outside |
| 114–124 | **flat cable of the front board** (white, about 10 mm wide): it comes out above the ABG, runs down over the panels of slots 7 to 4 and ends at X4 of the ZVE. Nothing on the panel of slot 4 may be covered by it or press on it. Missing in the plan until 2026-12-30 (hint of Jens) |
| 125–210 | behind the housing cover, in its upper part the CF card. Free in the new panel, used for the slot with the measuring header (127–209 mm; before, it began at 113 mm, below the flat cable) |
| 180–233 | connectors TABL of the KGS (slot 6) and keyboard of the ZVE (slot 3) |
| 190–242 | CPU socket of the ZVE, 28–45 mm behind the panel |

- **Card 233.35 × 160 mm, only X1, with a notch above the CPU socket** (decided by Jens on 2027-01-02, [reasons](#full-right-side-behind-the-cpu-socket)). The notch reaches from about 168 mm to the right edge and from 16 to about 85 mm behind the panel, so the space above the socket stays free up to the KES in slot 5. Until then the card ended at about 168 mm over its whole depth (154 mm wide). Directly behind the panel a strip about 16 mm deep reaches to the right corner (about 247 mm), for the measuring header, the brackets and the right handle. The socket board begins 28 mm behind the panel; when the ZVE is pulled out first by about 1 cm, 2 mm of distance to the strip remain. An earlier version had a part 25 mm deep up to 179 mm, which would have overlapped the socket board in this movement.
- **Socket board:** a small board that stays on the ZVE and carries the plug for the CPU cable, see [socket board](#socket-board).
- **CPU cable:** flat cable, 50 wires, about 20 cm: 31 signals of the CPU, one spare wire, the rest GND. Pressed connectors with strain relief, no soldered single wires, because Jens fears broken cables. Jens can press the plugs himself in a vice with smooth jaws, with a flat piece of wood on both sides; afterwards every wire is checked with a multimeter, also against its neighbours. It leaves the socket board towards the inside of the machine (idea of Jens, 2026-12-27), makes a loop and ends, without a fold, at a header behind the notch of the new card. Its final length (20 cm until now, probably shorter) is found with the cardboard model.
  Harting specifies at least 50 or 250 mating cycles, depending on the performance level ([catalogue](https://b2b.harting.com/files/livebooks/en/PRD0200000100166/downloads/livebook.pdf#page=11), p. 08.05) [D]; the better one is chosen. About 78 mm are free for the plug: a 50-pin header of 73 mm fits, one with ejector levers (83 mm and more, same catalogue p. 08.07) does not.
- **Fitting:** ZVE and new card are connected on the table and go into slots 3 and 4 together. In the machine no plug of the CPU cable is touched. Taking out in reverse order, always both cards.

![Fitting both cards together in four steps, seen from the side](pics/slot4-fitting.svg)

- **Panel in one piece** over the whole width with both original screws and both handles: boot button, LEDs, RJ45, two USB ports, and a slot of about 82 × 7 mm in which the measuring header and two GND loops can be reached. The earlier version with a removable cover is not needed any more, because nothing has to be plugged in through slot 4.
- **Fastening of the panel** (question of Jens, 2026-12-28):
  - **In the original** each handle has a foot that goes through an opening of the panel and lies on the corner of the card. It is screwed on from the solder side (photos of the ZVE). So the handles clamp the panel to the card.
  - **The new card does the same** at both corners, which is why it has the strip on the right. The ordered panel gets the same openings as the OPS panel.
  - **Two metal brackets in addition:** between USB and measuring header (about 120 mm; until the trial layout of 2027-01-01 about 108 mm, where it would have been in the way of the LEDs), and to the right of the measuring header (about 216 mm). Example: [Schroff 60807-181](https://origin-nvent.nvent.com/sites/default/files/acquiadam_assets/2023-04/7_4_schroff_cat_pcb_acc_de.pdf), die-cast zinc, two M2.5 threads [D]; dimensions, price and shop are checked in E5.
  - **Why the strip is needed:** without it the right handle would hang on the panel alone, about 70 mm beside the end of the card. X1 needs up to [90 N](https://hallaweb.jlab.org/tech/Detectors/public_html/manuals/data_sheets-manuals/G-I/H/harting/e_din_04.pdf) [D]. With half of it at the right handle, a flat aluminium panel of 2 mm would have a bending stress of about 240 MPa and could stay bent; the strip of 16 mm has about 50 MPa on its own and bends by about 0.5 mm [C].
  - **Cost of the strip** (concern of Jens, 2026-12-28): manufacturers usually charge the enclosing rectangle, 233 × 160 instead of 154 × 160 mm, about 0.06 m² more for 5 boards. With 4 layers that is about 5–11 USD ([71 USD/m²](https://jlcpcb.com/news/discount-on-quality-4-layer-pcbs) in 2024; about 170 USD/m² out of the [comparison](https://deltaproto.com/pcb-assembly-netherlands-compared) of October 2026), estimated at first at 10–30 EUR. **Looked up by Jens at JLCPCB on 2026-12-28: 64.40 instead of 55.62 EUR for 5 bare boards, so 8.78 EUR**, shipping the same. Whether the assembly costs more for the larger board is seen with the Gerber data (C6).
  - **Alternative without the strip:** an aluminium angle 15 × 15 × 2 mm, about 7 cm long, behind the panel, screwed to panel and card, carries the right handle (about 30 MPa, 0.1 mm of bending at 45 N [C]). The card is then about 176 mm wide. It needs sawing and exact drilling. It was to be taken above 40 EUR of difference. **Settled on 2026-12-28: the difference is about 9 EUR, the strip stays, the angle is not needed.**
  - **Forces at the plugs:** the Raspberry Pi is screwed to the card with its own spacers. Push and pull at LAN and USB go into the card, and from there over handles and brackets to the two outer screws of the panel, not to the thin metal at the openings.
- To be checked with the socket board and the 1:1 print: height of the stack on the socket, loop and length of the CPU cable between ZVE and KES while both cards are pushed in.

### Full right side behind the CPU socket

Question of Jens, 2027-01-02: fill the right side of the card and leave only a small hole for the CPU plug? Expected: firm seat in the right guide rail over the whole depth, no fold in the CPU cable, hardly any extra cost. **Decided by Jens on the same day: yes, with a large notch instead of a small hole.** All values [C] from the positions above, to be tried with the cardboard model.

![Former and new outline, seen from above, and section at the CPU socket](pics/card-outline.svg)

Drawn with [`gen_card_outline.py`](tools/gen_card_outline.py).

- **Why no small hole:** the socket board (73 × 40 mm) with its plug reaches from about 16 to 28 mm above the ZVE, the card lies at 18.7–20.3 mm, so the board goes through the plane of the card. Up to 40 N are needed to plug and pull it, straight and with a view of the pins. In addition the cards are about 10 mm apart in depth while they are pushed in and taken out.
- **Notch:** from the strip (16 mm behind the panel) to about 85 mm, from the left end of today's card edge (about 168 mm) to the right edge, open there. A bridge at the right edge would be only about 2–4 mm wide and would break.
- **Guiding:** behind the notch about 75 mm of the card run in the right guide rail, from the first centimetres on. So far the right side is without guidance until the strip reaches the rail in the last 16 mm. Not the whole depth, but the first point of Jens is right. The right rail of slot 4 has to stay in.
- **CPU cable:** the header on the card stands parallel to the panel, the cable runs straight and the fold is gone. A loop for the 10 mm of movement is still needed; above it about 15 mm are free up to the solder pins of the KES, above the plug less. The cable can probably be shorter than 20 cm, which also helps the signals. To be tried: shape and force of the loop. If it is too stiff or too high, the notch is made deeper, up to about 100 mm, so that the loop can hang down into it; then about 60 mm of the card still run in the rail. Two spare sockets are needed for it, with one the cable would leave at the height of the card edge.
- **Fitting and taking out:** the order stays the same: connect on the table, push in both cards together, the new one slightly ahead; out in reverse order. The socket board can be pressed in and pulled out from above through the notch. Closing the notch further would take this away.
- **Cost:** practically none. The manufacturer asks for length and width; the price of 241.88 EUR was already for 233.35 × 160 mm.
- **Still to be checked:** parts of the ZVE below the new area (at most 13.5 mm high), connector X2 of slot 4 on the backplane, which must not touch the edge of the card (the card has no X2).
- **ZIF socket: not recommended.** A 40-pin [3M Textool 240-1280](https://uk.rs-online.com/p/dil-sockets/1010727) measures about 78 × 23 × 12 mm [D] and costs about 19 GBP without VAT.
  - In place of one spare socket it makes the stack about 8 mm higher, the plug would then be at about 35 mm, only 1 mm below the solder pins of the KES. In place of both it is still about 3 mm higher, and the contacts of the CPU socket are no longer protected.
  - The CPU socket ends about 9 mm before the right edge of the ZVE, so the body with the lever has to point to the left. There the lever lies below the socket board and cannot be swung up.
  - Soldered directly into the ZVE it would be fixed for ever, in place of the planned precision socket.
  - The gain is small: the socket board stays on the ZVE and is plugged only a few times, wear goes into the spare sockets.

The [counter board](#counter-board) gets the same outline. The [trial layout](trial-layout/README.md) keeps the former one: it stays valid as proof that the card can be routed, because the new outline only adds area. In the final layout the CPU header and its level shifters move behind the notch (E5, E6).

### Making the panel

Questions of Jens, 2026-12-28: manufacturer, material, print, handles, use of an existing panel.

- **Decided by Jens on 2026-12-28: a new panel, ordered.** Jens is not sure how well he can file and drill (2026-12-28), and the openings are difficult: only about 1.5 mm of metal remain above RJ45 and USB and about 2 mm below RJ45. The panel of slot 4 stays original, and the lettering is made with the panel.
  - [Schaeffer AG](https://www.schaeffer-ag.de/en/industries/avid-hobbyists), Berlin, from one piece, no minimum order, usually [5–8 working days](https://www.schaeffer-ag.de/en/support/price-and-shipping), engraved or UV printed, tolerance [0.05–0.10 mm](https://www.schaeffer-ag.de/en/support/faq) [D].
  - **About 60–90 EUR plus shipping** [C], from [their examples](https://www.schaeffer-ag.de/produkte/produktgalerie): 165 × 49 mm, 2 mm, engraved 57.94 EUR; 320 × 100 mm, 1.5 mm, printed 79.63 EUR [D, 2026-12-28]. Their free program shows the exact price.
  - Proposal: aluminium 2 mm, natural anodized, black lettering, like the panels of ZVE, KES and OPS. Black with white lettering would match ABG and KGS.
  - It is flat. The bent edges of the original panels are missing, so the card holds it at both handles and with [two brackets](#shape-of-the-card-panel-and-socket-cable) beside the openings. On the other hand no bent edge comes near the sockets.
  - **It is ordered last,** when the finished card with the Raspberry Pi is in the slot and a pattern of cardboard fits. Until then the tests run without a panel.
- **The OPS panel in slot 4** (blank, wide version 20.32 mm, no. 1.56.700595.7/01; [present cards](../A7100_V30IDE/docs/machine-configuration.md)) is the pattern for measuring and lends its two handles and screws. It is not changed.
- **Reserve: file the OPS panel** (first idea of Jens). It has the right size and bent edges that make it stiff, and no opening except a hole of a few millimetres in the middle. Work: openings for RJ45 (17 × 16 mm), USB (35 × 12 mm) and the measuring header (82 × 7 mm), five small holes; drill and file with the 1:1 print glued on. The openings are larger than the plugs, so 0.5 mm of error is acceptable. By calculation its bent edges have at least 0.5 mm of distance to the sockets [C]. Its print (OPS K 3571, 256 k) would stay.
- **Handles from a shop:** the present ones are a Robotron part. voelkner and Conrad were searched on 2026-12-28 and have nothing that fits, only handles for 2 or 3 U. A complete set with grey handles for 6 U and 4 HP exists ([Schroff 20818-025](https://de.farnell.com/schroff/20818-025/card-frame-plug-in-6u-4hp/dp/1455899), 21.28 EUR without VAT, 4 weeks), but looks different, and its screws would have to be compared.
- In earlier drawings the two handles had different heights. This was an error of the drawing, the photos show equal handles.

## CPU cable: type, reflections, crosstalk

Question of Jens, 2026-12-27.

- **Type:** ordinary flat cable with 50 wires, 1.27 mm pitch, stranded 28 AWG, about 20 cm, two pressed plugs with 2.54 mm pitch and strain relief. An internal 50-wire SCSI flat cable has the same pitch and plugs ([SCSI-2, chapter 5](https://www.staff.uni-mainz.de/tacke/scsi/SCSI2-05.html)), but often it is too long and has more plugs. Round external SCSI cables are too stiff.
- **Values:** 102 ohm between two GND wires, 4.86 ns/m, 47.5 pF/m ([3M 3365](https://www.farnell.com/datasheets/190363.pdf)) [D]. So 20 cm are 1 ns and about 10 pF.
- **Calculated with [cable-noise.py](tools/cable-noise.py) [C]:** 20 bus lines switch together, 35 signals and 15 GND wires (three signals are left out since then, so the real cable has 18 GND wires). Simplified model, good for comparing, not for exact values.

| Order of the wires | Series resistors | Largest noise on a quiet line | Noise on `CLK` | Bus settled |
|---|---|---|---|---|
| as the pins of the 8086, GND at the end | 47 ohm | 1.4–1.8 V, at `NMI` | 0.8–1.0 V | after more than 70 ns |
| **groups between GND wires** | none | 0.4–0.9 V | 0.1 V | 35–66 ns |
| **groups between GND wires** | **47 ohm** | **0.2–0.4 V** | below 0.1 V | 14–18 ns |

- **Consequences for the design (D1, E2):** the order of the wires is chosen by us, not taken from the socket. `CLK` lies between two GND wires; `NMI` and the other control lines are separated from the bus; bus lines in groups of two or three between GND wires. Series resistors of 47 to 100 ohm (larger ones because of the [GND pins of the socket](#contacts-in-series-and-ground)), **only at the end that drives the line**: on the card for `/S0`–`/S2`, `A16`–`A19`, `/BHE` and `/LOCK`, on the socket board for `CLK`, `READY`, `RESET`, `INTR`, `NMI` and `/TEST`, at both ends 47 ohm for `AD0`–`AD15`. Level shifters with 3.3 V outputs and without needlessly fast edges.
- Reflections are not critical: one clock lasts 203 ns. Only edges of `CLK` and `NMI` matter at every moment. `CLK` and `NMI` are checked with the oscilloscope with a real CPU at the end of the cable (D3), before the card is ordered.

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
- **Room below [C]:** the ZVE allows parts up to 13.5 mm (manual, 1.2). The lower side of the board is at 16.5 mm: CPU socket about 4.5 mm, two spare sockets of 4.2 mm each, pin strip about 3.6 mm. So no part of the ZVE that keeps to this limit can touch it, whatever stands there. With only one spare socket it would be 12.3 mm. According to the measurements of 2026-12-30 nothing below the board is higher than about 10 mm (EPROMs 9 mm, wire-wrap pins about 8 mm), so one spare socket is enough by about 2 mm [C]; to be tried with the counter board.
  Below the board are parts of the EPROMs, the wire-wrap pins beside the CPU, some resistors and two capacitors, and one end of the 8251. The keyboard connector is no longer covered. The wires at the wire-wrap pins must be pressed down.
- **Room above and beside [C]:** highest point about 28 mm, the KES begins at about 36 mm. The cable no longer runs back over the board. On the right the board ends about 2 mm before the guide rail of slot 4. Since 2027-01-02 the new card uses this rail, so it has to stay.
- **Only round pins of about 0.5 mm:** the turned contacts take 0.40 to 0.56 mm [D]. Square pins of 0.64 mm would destroy them.
- **Pitch: 2.54 mm, settled** (Jens, 2026-12-28). The original ZVE has no sockets at all, neither for the CPU nor for the EPROMs; the CPU was soldered in, with pads at 2.5 mm. On the V30IDE card Jens fitted a socket with 2.54 mm, which was hard to solder in; the K2771.50 gets the same kind ([fitting](cpu-socket.md)). So usual spare sockets and pin strips fit. So every solder joint of this socket gets a continuity test (row 4).

- **Plugging, on the table:** plug the CPU cable into both boards, support the ZVE right below the socket, press the socket board straight down. Then push both cards in together, the new card a little ahead: first the new card home, then the ZVE. With the Raspberry Pi 4B on the card this order is necessary, because its sockets are behind the bent upper edge of the ZVE panel.
- **Taking out:** loosen both panels, pull the ZVE out of the backplane by about 1 cm, then the new card, then both together. The slack of the cable must allow at least 1.5 cm of difference (to be tried in D2). Hold both cards while carrying them; a card hanging from the cable would pull the board out of the socket.
- **Pulling the board, on the table:** straight up with the pull strap, or lift both ends in turn by about 1 mm with a flat plastic tool. Only then pull the plug if necessary. The spare sockets stay in the CPU socket. The original socket so sees very few mating cycles (specified: at least 100 [D]).
- **Check before the order:** Jens fills in the [list of measurements](#to-be-measured-before-the-design), then a model of cardboard or from a 3D printer with the same outline and height is fitted in the machine. The model shows collisions that no drawing from photos can exclude.

**Pull strap:** a strip of strong polyester tape or webbing, about 10 mm wide, goes through the two holes at the ends of the board and forms a flat loop above it. In the machine it lies flat on the board, at most 1–2 mm thick. On the table: hold the ZVE down, first lift both ends of the board in turn by about 1 mm with a flat plastic tool, then pull the loop straight up with one finger. The force (up to about 40 N) goes into both ends of the board, not into the cable or the plug. It is not conductive and can be renewed.

### Contacts in series and ground

Question of Jens, 2026-12-28: can the many sockets (CPU socket and two spare sockets) make problems?

- **Contact resistance: no.** Each contact adds about 10 milliohm, the signals carry a few milliamperes. The extra length is about 12 mm, compared with 200 mm of cable.
- **Reliability: a small risk.** Four contacts per line instead of one (CPU socket, two spare sockets, plug), so about 160 instead of 40. Rules: only turned, gold-plated contacts; the board is plugged and pulled rarely; the pins are cleaned before; after plugging, all 40 lines are checked with the ohmmeter between the board and the ZVE (D3). The self test finds a missing address or data line.
- **Ground: a real point, found with this question [C].** The 8086 has only two GND pins (1 and 20). The return current of all lines flows through them, and every socket makes this path longer. If 20 bus lines switch at once, the GND of the socket board moves against the GND of the ZVE for a few nanoseconds (estimate, `cable-noise.py`):

| Edge of the drivers | CPU socket only | with two spare sockets | with two spare sockets and an additional GND wire |
|---|---|---|---|
| 2 ns | 1.0 V | 1.6 V | 1.2 V |
| 5 ns | 0.4 V | 0.7 V | 0.5 V |
| 10 ns | 0.2 V | 0.35 V | 0.25 V |

  Address and data are only taken over about 100 ns later, so they do not suffer. `CLK`, `NMI`, `READY` and `/S0`–`/S2` must not see a false edge. Therefore:
  1. The edges at the bus lines are made slow, at least 5 ns: larger series resistors (about 100 ohm) or slow drivers (D1, E2). There is enough time, one clock lasts 203 ns.
  2. The FPGA filters `CLK` and `NMI`: a level only counts after about 20 ns.
  3. The socket board gets a pin for one additional GND wire. It is plugged onto a wire-wrap pin of the ZVE that carries GND, nothing is soldered. GND pins according to the netlist: X701, X703, X709, X723, X725, X726, X729, X733, X736, X831, X925. Which one is near and long enough: row 20 of the measurements.
  4. If the heights allow it, only one spare socket is used.
  5. D3 measures it with the oscilloscope: GND of the ZVE against GND of the socket board.

### Counter board

**Decided by Jens on 2026-12-28: the counter board is a sample of the card.** It has the outline of the card and is plugged into slot 4.

![Cable test with the counter board, counter board from above, pull strap](pics/counter-board.svg)

- **Purpose:** it takes the place of the new card before the expensive card is ordered (D3). The 8086 of the ZVE sits on it, at the far end of the CPU cable, and the machine must run ([CPU for the tests](#cpu-for-the-tests-8086-with-rom-v27)). This proves socket board, sockets and cable. At the same time it shows whether the mechanics of the card are right.
- **Look:** a board with 2 layers in the exact outline of the later card (233 × 160 mm with strip and notch), with cut-out, holes for handles and brackets, X1, the 40-pin header of the Raspberry Pi and the plug of the CPU cable, all at their final positions. The CPU sits in a 40-pin socket near the plug, where the level shifters of the card will be, so the lines have about the same length as later. Besides that series resistors as on the later card, capacitors, test points for `CLK`, `NMI`, `READY`, `RESET` and +5 V with GND beside them, a GND loop. The [measuring header](#measuring-with-all-cards-in-place) is fitted, too, without any function, because its pins reach towards the panel of the ZVE (review, point 8). No FPGA, no level shifters, no SMD parts, soldered by hand.
- **X1:** it uses only +5 V, GND, the bridge `/BPRN`–`/BPRO` and `/INIT` for the push button, so it cannot disturb the bus. c10, c11, a3 and a4 also go to test points at the front, for row 21 of the [measurements](#to-be-measured-before-the-design).
- **Protection of the Raspberry Pi** ([review](review.md), point 5): a fuse and a suppressor diode in +5 V, both as through-hole parts. +5 V is measured at the header before the Raspberry Pi is plugged.
- **Push button for the reset** (review, point 6): from `/INIT` (X1:C10) to GND over at most 47 ohm. So the [reset over `/INIT`](#reset-over-init-no-wire-to-the-zve) is proved in D3 with the real machine, before the card is ordered. Cost of button, fuse and diode: about 2–3 EUR [C], contained in the estimate of the counter board.
- **+5 V for the CPU** (an 8086 needs up to 340 mA at pin 40) comes from X1. The wire for +5 V in the CPU cable and its jumper, planned for the small counter board, are dropped. So no wire of the cable carries a supply, and nothing can be plugged wrongly.
- `MN/MX` (pin 33) is connected to GND on the board. `QS0`, `QS1`, `/RD` and `RQ/GT1` stay open. `RQ/GT0` stays open, too: in the ZVE it only goes to the test connector X4, and the CPU runs there with it.
- **Measuring:** in slot 4 the KES lies above the test points. They get angled pins, so that a lead can be plugged on before the KES is fitted. Whether the space is enough is checked in E5.
- **It is not the test card that was dropped.** It tests only what cannot be repaired on the expensive card:

| Tested in the machine, before the card is ordered | Without the sample first known |
|---|---|
| Outline, cut-out, header, height of the Raspberry Pi between ZVE and KES (about 2 mm each) | with the finished card |
| Position and footprint of X1 | with the finished card |
| Fitting ZVE and card together, loop of the real CPU cable | with the finished card |
| **+5 V at slot 4 under load:** the real Raspberry Pi runs there from X1 | with the finished card |
| **Temperature of the Raspberry Pi in the air flow** between ZVE and KES, for hours | only in F6 |
| Right handle on the strip, network and USB plugs, pattern of the panel | with the finished card |

- **Order:** together with the socket board, in one order, in task D2, so after the trial layout (C6). The mechanics (E5) come before D1, and the Raspberry Pi 4B must be there (B2). Order of the tasks: C1, C6, E5, D1, D2, D3.
- **Cost:** about 35–55 EUR [C]. The five bare boards cost 20.63 EUR (looked up by Jens at JLCPCB, 2026-12-28), the rest is one more X1 connector, headers and small parts. The shipping (28 EUR) is shared with the socket board. A second production run of the card costs 280–380 EUR.
- **Afterwards** it is kept as a tool: with it the original CPU can run at the cable at any time, to find out whether a fault lies in the card or in the ZVE.

## Measuring with all cards in place

- **The measuring header sits at the rear edge of the card, behind a slot in the panel** (2026-12-28): right-angle, 2 × 25 pins, 2.54 mm pitch. The leads of the logic analyser (25 cm, female ends) are plugged onto it directly, without clips. Jens had asked how the 40 signals and the GND connections reach the analyser and whether an extra board is needed.
  **The long flat cable and the pin strip outside of the earlier plan are dropped**, no extra board is needed. In normal operation the housing cover protects the pins; it is taken off for measuring.
- 40 channels cover all signals at the same time: 31 CPU signals, 6 of X1, 3 for debugging.
- **The header follows the logic analyser** (Jens, 2026-12-27): it has 5 pods with 8 inputs each (0 to 7), followed by a GND connection that is required. So each pod gets a block of 2 × 5 pins: 8 signals and 2 GND.
- **Order of the pins, fixed requirement for E3** (Jens, 2026-12-28: GND must follow the 8 data lines, otherwise the leads get tangled). Each block, seen from the rear:

  | | Column 1 | 2 | 3 | 4 | 5 |
  |---|---|---|---|---|---|
  | upper row | 0 | 2 | 4 | 6 | GND |
  | lower row | 1 | 3 | 5 | 7 | GND |

  All five blocks are the same and lie in the order pod 1, 2, 3, 4, 5 from left to right. So the leads keep the order that they have at the pod, and one or two GND leads can be used. Number of the pod, "0" and "GND" are printed on the panel and the card.

  ![Measuring header seen from the rear, with the signals of all pods](pics/measuring-header.svg)

  Drawn with [`gen_measuring_header.py`](tools/gen_measuring_header.py).
- **Fit of the leads** (question of Jens, 2026-12-28: do they fit, and not too loosely?):
  - The manufacturer of the analyser specifies its leads for standard square pins of 0.025" (0.64 mm) [D]. The opening is just under 1 mm (estimate of Jens); a photo shows a second sheet inside it, probably the spring that clamps the pin [C].
  - So the header must have **square pins of 0.64 mm, gold plated, with a mating length of about 6 mm**, for example [Samtec TSW-125-08-G-D-RA](https://www.digikey.co.uk/en/products/detail/samtec-inc/TSW-125-08-G-D-RA/1101699) (5.84 mm, active on 2026-12-28 [D]). Thinner pins, as in headers with a pitch of 2 mm, are not allowed. The BKL 10120178 has only [4 mm](https://www.bkl-electronic.de/stiftleiste-2-x-25-polig-abgewinkelt-vergolde-raster-2-54mm-10120178), too short.
  - **Tight is only the space side by side:** the sleeves are about 2.3 mm thick (photos, ± 0.3 mm), the pitch is 2.54 mm. **Tested by Jens on 2026-12-28: 10 leads as a block of 2 × 5 fit side by side on an IDE header.** In the slot of 82 × 7 mm two rows of sleeves need about 64 × 5.1 mm.
- **Buffers and series resistors** (question of Jens, 2026-12-28: reflections and ringing?). Calculated with [probe-noise.py](tools/probe-noise.py) for leads of 25 cm, 3 pF per input (data sheet of the analyser [D]) and two GND leads per pod, as delivered [C]:

| Series resistor | One line switches, for example `CLK` | Three lines switch | Seven lines switch |
|---|---|---|---|
| none | 0.5 V on a quiet line, rings for 20 ns | 1.5 V, about 140 ns | 3.6 V, more than 140 ns |
| 47 ohm | 0.4 V, 5 ns | 1.3 V, 105 ns | 2.9 V, more than 140 ns |
| 220 ohm | 0.3 V, 5 ns | 0.8 V, 20 ns | 1.9 V, 90 ns |
| **330 ohm** | **0.25 V, 5 ns** | **0.7 V, 20 ns** | **1.7 V, 60 ns** |

  - The weak point are the GND leads of a pod, which all 8 inputs share, not the reflection. The second GND lead helps only a little, but both are plugged. At 4.9 MHz (203 ns per clock) it is uncritical with 330 ohm. Shortly after an edge of the address and data bus a quiet line of the same pod can show a false pulse; the bus is only read much later.
  - So `CLK` and the control lines share no pod with the bus, as in the table below.
  - **Three buffers of the type [SN74LVC16244A](https://www.ti.com/product/SN74LVC16244A)** (48 lines, 5 V tolerant inputs at 3.3 V, delay at most 4.1 ns [D]) drive the header. It would also work with resistors only, but with buffers the machine runs the same with and without the analyser, and a short circuit while plugging does no harm. The buffers can be switched off with a jumper.
  - The analyser sees clean logic levels then. Real levels and edges are measured with the oscilloscope at the socket board and the counter board (D3).
- **GND loops for the oscilloscope** (idea of Jens, 2026-12-28): two at the rear edge beside the measuring header, one per channel of the oscilloscope, reachable in the slot of the panel with all cards in place. They are side by side at a pitch of about 10 mm; one above the other is too tight in a slot of 7 mm. The width of the clips is estimated and has to be measured. Three more are on the card (supply, FPGA, CPU cable); one each on the socket board and the counter board, where `CLK` and `NMI` are measured (D3). A GND pad directly beside the test points of `CLK`, +5 V and 3.3 V for a short ground spring, because a long ground lead makes fast edges ring.
  The ground clip of an oscilloscope is normally connected to protective earth. It goes only to GND, never to a supply or a signal.
- **Not all pods are equally fast:** 40 channels with 10 ns steps, 24 channels with 4 ns (pods 1, 2 and 5), 16 channels with 2 ns (pods 1 and 5). So the signals whose edges matter go to pods 1 and 5. Proposal, fixed in task E3:

| Pod | Finest step | Signals |
|---|---|---|
| 1 | 2 ns | `CLK`, `READY`, `RESET`, `/S0`, `/S1`, `/S2`, `/BHE`, `/LOCK` |
| 5 | 2 ns | 3 free signals of the FPGA, and from X1 `/XACK`, `/MRDC`, `/MWTC`, `/IORC`, `/IOWC` |
| 2 | 4 ns | `AD0`–`AD7` |
| 3 | 10 ns | `AD8`–`AD15` |
| 4 | 10 ns | `A16`–`A19`, `/BUSY` from X1, `INTR`, `NMI`, `/TEST` |

- **The 3 FPGA signals are on fast pod 5** (idea of Jens, 2026-12-28; before that they were on pod 4 with 10 ns). The FPGA can put any signal that it sees or makes on them, also `/CBRQ`, `/BCLK`, `NMI` or internal states. A selector in the FPGA, set from the web interface, does this during operation; new kinds of signals need a new configuration. The other 37 channels are wired to their signals.
  A signal that goes through the FPGA arrives a few nanoseconds later than a wired one [C]. FPGA 3 also drives the LED READY, which has no meaning while this channel is used for measuring.
- The FPGA can record bus cycles in addition.

Is the present equipment sufficient (logic analyser with 40 channels, 2-channel oscilloscope with 100 MHz, function generator)? **Yes** for all signals at the CPU socket and on X1:

| Task | Judgement |
|---|---|
| Bus cycles at 4.9 MHz | One clock is 203 ns. 100 MSa/s on all 40 channels gives 10 ns steps, about 20 samples per clock. The control signals alone can be recorded with 2 ns |
| Long recordings | 128K samples are 1.3 ms at 100 MSa/s, or about 26 ms with the CPU clock as external clock |
| Levels, edges, supplies at power-on | oscilloscope, two signals at a time, the rest with the logic analyser |
| Raspberry Pi to FPGA (3.3 V, fast) | leads of 25 cm are too long for this. The FPGA records these signals itself |
| HDMI, USB, Ethernet | only on the Raspberry Pi itself, not on the own card |

Needed in addition, if not there: calliper, multimeter, USB-to-serial adapter with 3.3 V levels for the console, bench supply with current limit for the first power-on of a new card outside of the machine.

## Access of the KES to the memory

The KES is a bus master: it reads its commands from the memory on the system bus and transfers the sectors itself, in byte cycles. RAM in the Raspberry Pi does not see that by itself. Jens does not want to keep the SRAM card for it (2026-12-27).

**Solution: the card in slot 4 takes the place of the memory card.** It takes address, `/MRDC` and `/MWTC` from X1, reads or writes the byte in the RAM of the Raspberry Pi and answers with `/XACK`. Emulated CPU and KES then use the same memory, no area needs a special treatment.

- **Time:** the KES waits as long as `/XACK` is missing (KES manual, 3.3.5) and calculates with 600 ns for the memory, about 2 µs per byte (3.1.8) [D]. Its program has no time limit for the system bus (EPROMs read in A3) [M]. But the time-out of the ZVE sets one, see [result of A3](#result-of-a3-times-and-rules).
- **Danger of a deadlock [C]:** the KES keeps the bus while it waits for `/XACK`, with every wiring. If the emulated CPU waits for the same bus at this moment and the Raspberry Pi serves nothing else, both wait for each other. Example: the KES has the bus and wants to write a byte of a sector into the memory, so into the Raspberry Pi. At the same moment the emulated CPU wants to write a character to the KGS and waits until the bus is free. If the emulator only waits for its own cycle, nobody answers the KES, the KES does not release the bus. Only the time-out of the ZVE after about 10 ms ends the CPU cycle, and this access is lost. If the card repeats it without serving the KES first, nothing goes on at all. So the interface between Raspberry Pi and FPGA must never block; the KES is also served while a CPU cycle is waiting. Rules: [result of A3](#result-of-a3-times-and-rules); tested in B6 (real link) and C4 (simulation).
- **EPROMs of the KES:** Jens has uploaded their contents (2026-12-28), they are in the project files and not in the repository. P854 is firmware PROM 1 (address 0000), P855 is PROM 2 (0800), both version 1.0; the CRC described in the KES manual (3.4.2) is right for both, so they are read without an error. Task A3 has read them: no time limit.
- **Slow answers cannot damage floppy data [D].** The bytes of the floppy go from the AFS by DMA into the buffer in the SRAM of the KES (AFS manual K5171.20, p. 10 and 14), and only then from there into the system memory (KES manual, sections "Daten lesen" and 3.5). The part that has to keep pace with the turning floppy never touches X1.
- **EPROMs of the AFS: not needed.** The program in them runs on the UA 880 of the KES, but it only knows the AFS and the SRAM of the KES, never the system memory (same places). For the time limits at X1 the EPROMs of the KES are enough. Jens has no file of them (2026-12-28). The EPROMs of the ABS are not needed either.
  If they are wanted later: the KES could copy them out without removing a chip [C, not tried]. Function 0C starts a UA 880 program in the buffer of the KES that copies them (4000–4FFF) into the buffer, function 0E moves the buffer to the system. The ROM of the ABS is not needed either, the machine has KGS and ABG.
- **The SRAM card must be out when this function is on**, because it answers every address. The function can be switched off in the FPGA, then the SRAM card works as before.
- Fallback if it does not work: SRAM card in slot 2, and the areas of the running KES command are accessed over the bus.
- Pins: the KES needs 20 address lines, 8 data lines and about 5 control signals. `/DAT8`–`/DATF` and `/BHEN` are connected, too, so that the card can also serve the original CPU with words, see [lines of X1](#lines-of-x1).

### Result of A3: times and rules

Done on 2026-12-30: the program of the KES was read (up to 40 bytes are moved by its CPU, more by DMA in blocks of at most 4096 bytes), and SCP and MUTOS were run in [`emu.c`](../A7100_V30IDE/sim/README.md#fast-simulation-emuc) with `--kes-bus`. **The solution works; the SRAM card is not needed.**

**Who gets the bus (corrected on 2026-12-30 after a question of Jens):** ZVE and KES each have an arbiter 8289. The KES has the higher priority, and the bus changes hands at the earliest after the running cycle. Whether the ZVE gets it during a DMA block is set by a wire on the KES (field X10, KES manual, section 7, fig. 7.1):

| Wire on the KES | During a DMA block | Source |
|---|---|---|
| X1009–X1010 (`/S1` to `/DMA16Z`) | the KES keeps the bus for the whole block | delivery state in the KES manual |
| X1010–X1011 (`/S1` to H) | the KES gives the bus away on request, at worst after every byte | KES manual, 3.3.4; fits the operating manual of the A7100 (vol. 1, 1.4.4, p. 28) and the description of the bus of the A7150, same text: the ZVE gets at least every second cycle |

On a photo of the KES of Jens the wire is X1010–X1011 [read from the photo, orientation checked with the placement plan of the KES, not measured]; this KES (EPROMs P854 and P855) is the one in the machine (Jens, 2026-12-30). Then a port access waits only for single bytes, and the limit below does not apply. **The simulation and the table below assume X1009–X1010, the worst case.** The card is designed for both, so the rules stay. Even with X1010–X1011 every single byte holds the bus until `/XACK`, so rule 1 stays necessary. Check the wire when the KES is out for another reason, or at the bus in B6/D3 or later; no pull only for this.

**The limit with X1009–X1010:** the KES keeps the bus for a whole DMA block. A cycle of the CPU to a port on the system bus (KGS, KES, ASP) waits for its end, but the ZVE ends every cycle after about 10 ms (74LS123, value not exact). Then a character for the screen is lost without a message.

| Memory answers the KES after | 4096 bytes take | MUTOS: 400 KByte written to a floppy, read back and compared, with text output at the same time |
|---|---|---|
| 200 ns | 5.6 ms | good |
| **600 ns** | **7.8 ms** | good |
| 1000 ns | 8.9 ms | good |
| 1300 ns | 11.1 ms | **fails**, 4 accesses to ports end by the time-out, characters are lost |
| 3000 ns | 17.8 ms | **fails**, 7 accesses |
| 1300 and 5000 ns, cycle repeated by the card (rule 3) | 11.1 and 25.6 ms | good |

SCP is good in all cases (copying with PIP and verifying): it never uses a port during a transfer. With a CPU of 60 and 150 MHz both systems are good, too. **With such a fast CPU 470 to 600 accesses to ports hit a transfer of the KES in this test, with today's CPU only 4 to 7.** So a card that does not serve the KES while a CPU cycle waits would lose hundreds of accesses, each after a pause of about 10 ms (time-out of the ZVE), and would stop for ever if it repeated the cycle without serving the KES first [C].

**Rules for the FPGA and the emulator** (basis for C1, C2, C4 and B1):

1. **The KES is served independently of the CPU.** The link must be able to answer a request of the KES while a CPU cycle is still open. The emulator serves the KES in a thread of its own that never waits for a cycle.
2. **Time: on average at most 600 ns per byte over a block, never above 1 µs on average** (a hard limit only with the wire X1009–X1010, otherwise a target)**.** Single answers may be much slower, for example when Linux interrupts: only the sum per block counts (4096 bytes in less than 8 ms).
3. **A cycle that ended without the bus is repeated.** If a cycle to a port takes longer than about 8 ms and neither `/IORC` nor `/IOWC` appeared at X1, the ZVE has ended it before it got the bus. The FPGA reports this and the emulator repeats it. If the strobe did appear, the card is missing or does not answer, and the cycle is not repeated. So nothing is lost even if rule 2 is missed.
4. **Writes of the KES may be stored in the FPGA and acknowledged at once** (short queue), if the order is kept: everything in the queue is in the memory before the emulator sees `INTR`, the result of an INTA cycle or of a port. Otherwise the interrupt of the KES overtakes its data.
5. **Reading ahead only in a DMA block:** at the earliest after 40 bytes in ascending order without a gap, discarded at every other address, after every write and when the KES releases the bus. The KES reads its status semaphore again and again and must always get the present value.
6. **Order on the side of the emulator:** all writes of the emulated CPU are visible to the thread of the KES before a cycle to a port begins (memory barrier), because the CPU first writes the command and then the port 0100.
7. **Program code loaded by the KES:** if the emulator keeps decoded instructions, a write of the KES must make them invalid.
8. **Reset:** `/INIT` and the loss of the emulator end an open answer (`/XACK` off). Writes already acknowledged are completed first. If the emulator does not answer any more, the KES would hold the bus for ever; the card then resets the machine.

Rules 1, 2, 4 and 5 are measured on the real link in B6 and simulated in C4; rules 3 and 8 are simulated in C2 to C4. Not covered by `emu.c`: the arbitration of the bus itself and the exact time of the 74LS123.

## Lines of X1

Question of Jens, 2026-12-27: which lines of X1 could still be needed, so that the card does not fail because of one? All 96 contacts were compared with the operating manual (p. 72), the netlist of the ZVE and the SRAM card.

| Lines | Contacts | What for | In the card |
|---|---|---|---|
| `/ADR0`–`/ADR13`, `/DAT0`–`/DATF`, `/BHEN`, `/MRDC`, `/MWTC`, `/XACK` | a/b/c 16–23, 27–32, b25, a1, a2, b10 | memory card for the KES, and for the original CPU | to the FPGA |
| `/INIT` | c10 | reset by the ZVE, and [reset by the card](#reset-over-init-no-wire-to-the-zve) | to the FPGA, both directions: input, and a transistor that pulls it Low |
| no bus line | c11 | IDE LED | from the FPGA; +12 V is at the neighbour c12 |
| **`/BPRN`, `/BPRO`** | a3, a4 | priority chain of the bus masters | **bridge on the card. It was missing in the plan.** Every slave must close the chain (operating manual p. 68), the SRAM card does it, too |
| **`/IORC`, `/IOWC`** | c1, c2 | the card can answer I/O addresses itself | **new, to the FPGA** |
| **`/INT0`–`/INT7`** | a/b/c 7–9 (b9 is GND) | emulated PIC sees the interrupts of the other cards; emulated devices can raise interrupts in the real PIC | to the FPGA, **both directions**, over the [shared lines](#fpga-pins-and-level-shifters) |
| **`/BUSY`, `/INTA`** | b3, c3 | shows who uses the bus, debugging; reserve for an emulated slave PIC | **new, to the FPGA** |
| **`/CBRQ`, `/BCLK`** | b4, b1 | with `/BUSY` they show the arbitration between ZVE and KES (p. 28): which master waits for the bus | **to the FPGA since 2026-12-28**, read only. `/BCLK` is the clock of all arbiters, so it gets a series resistor directly at X1 |
| `/BREQ` | c4 | belongs to a parallel arbiter (p. 73), the A7100 works with the serial chain | read only, over the shared lines |
| `/CCLK` | c26 | no use | reserve pad |
| `/LOCK`, `/INH1`, `/INH2` | a26, b15, c15 | not used by any card of the A7100 | read only, over the shared lines |
| `/ADR14`–`/ADR17` | c23, a24, b24, a25 | held inactive on the backplane | read only, over the shared lines |
| +5 V, GND | a11, a12, a14, a15, c24, c25; b2, b6, b9, b13, b17, b20, b23, b26, b29, b32 | supply | all contacts connected |
| +12 V | b12, c12 | [supply monitoring](#gaps-and-ideas); reserve: a step-down module for the Raspberry Pi, if +5 V is too low at slot 4 | divider, reserve pads |
| −12 V | b14, c14 | [supply monitoring](#gaps-and-ideas) | divider with high resistance |
| reserved lines | a6, c6, a13, c13 | – | not connected |
| `/PFIN`, ALE | a5, c5 | exist only on the ZVE, no line on the backplane | not available in slot 4. A power fail can still arrive as `NMI` at the CPU socket |

- **Checked again contact by contact on 2026-12-28** (question of Jens): table p. 72, board file of the SRAM card and netlist of the ZVE agree in all contacts that they use. 64 contacts go to the FPGA (56 before the second review), 32 do not: bridge a3–a4; 1 reserve pad (c26); +12 V, −12 V (2 each); +5 V (6); GND (10); reserved (a6, c6, a13, c13); no bus connection (a5, b5, c5, a10, b11).
  The SRAM card uses 58 contacts. **24 contacts at the FPGA are not proved by the SRAM card in the machine:** `/INT0`–`/INT7`, `/INIT`, `/IORC`, `/IOWC`, `/BUSY`, `/INTA`, `/CBRQ`, `/BCLK` (manual and netlist of the ZVE agree), c11 (free in both) and the 8 lines without a use that are only read since the second review (`/LOCK`, `/INH1`, `/INH2`, `/BREQ`, `/ADR14`–`/ADR17`). They are checked one by one in E4.
- **Fixed connection or pad?** (question of Jens, 2026-12-28) Since the second review all lines of X1 that carry a signal in slot 4 are connected, except `/CCLK`. `/CBRQ` and `/BCLK` keep pins of their own, because they show the case that is the largest risk in the logic, KES and emulated CPU waiting for each other. If C1 needs more pins, `/BCLK` goes back to a pad first.
- **Series resistors at X1:** about 33 ohm in every line that the card drives (`/DAT0`–`/DATF`, `/XACK`), because the edges of the 74LVC types are much faster than those of the 74LS245 on the SRAM card [C].
- **`/IORC` and `/IOWC` open a way out:** if the emulation of the CPU failed, the card could still serve a real V30 in the socket as RAM and as IDE controller with images and CF reader.
- **An own bus master in slot 4 is not possible without a change of the backplane [C].** The priority chain runs KES (slot 5), KGS (6), ZVE (3), slot 7, slot 4. The ABG in slot 7 has no X1, so the chain is open there. It is not needed: all accesses of the emulated CPU go through the ZVE, which is a bus master already.
- **X2 of slot 4** is the secondary bus of the KES with the floppy controller. It would only be needed to imitate the floppy station behind the real KES. Not planned, because floppies as files are emulated in Linux without any bus.
- **RUN LED of the machine:** needs no line of X1, see [RUN LED as bright as today](#run-led-as-bright-as-today).
- **Compared with two descriptions of the system bus MMS 16 from Jens** (2026-12-30): all 96 contacts agree with this table. Limits: at most 300 pF per line, 20 cards, 44 cm of bus length including the stubs. The new card takes the place of the SRAM card, so the load hardly changes [C].
- **Reserve pads:** every line of X1 ends at least at a labelled hole, and so do the free pins of the FPGA behind a spare 5 V tolerant switch. A line that was forgotten then costs a wire, not a new card. The connector itself has through-hole pins that can be reached, too.
- **After power-on all drivers are off** (pull-ups of at most 2.2 kohm at their enable inputs, see [second review](#second-review-of-2026-12-28-the-expensive-card)) until the FPGA is configured, so that the card never disturbs the bus.

**Emulating timer and PIC later** (question of Jens, 2026-12-27) needs no more hardware than these lines. The emulator works in software: it answers the ports of the timer itself, masks its input in the real PIC and makes the tick on its own, without cycles on the slow bus. The real PIC can stay as the collector for the sources that exist only on the ZVE (keyboard, BREAK, printer).
An interrupt under MUTOS now needs about six bus accesses, roughly 10 µs [C, estimate]; the gain is small, but the preparation costs nothing.

## RUN LED as bright as today

Requirement of Jens, 2026-12-28: `RUN` must not become darker. **It needs no wire and no change of the ZVE, only logic in the FPGA.**

**Changed on 2026-12-30: the LED does not show the share of bus cycles.** The plan before counted the time in which `/S0`–`/S2` are active and wanted to fill the pauses with dummy cycles all the time. That was wrong.

- **How the LED works:** the front panel does not get `/S0`–`/S2` themselves but `/S0L`, `/S1L` and `/S2L` (X4:A03, A04, B03): the status as latched with `ALE` in AEBW (8282) at the start of each bus cycle [netlist]. The latch holds the last code until the next cycle. HALT is red, all other codes are green. The dark passive state of the operating manual (p. 87) is not latched, because `ALE` comes only with a status code.
- **So `RUN` is fully green from the first bus cycle until the next HALT, however few cycles follow.** Simulation of the ZVE ([led_status.v](../original/sim/led_status.v)):

| Case | `/S0`–`/S2` active | LED |
|---|---|---|
| Fetches, RAM or port cycles with 20 idle clocks between them | 14–18 % of the time | green 100 % |
| No cycle at all after a port write or a fetch | 0 % | green 100 % |
| No cycle at all after one HALT status | 0 % | red 100 % |

- **Measured on the machine (2026-12-30, MUTOS at rest, V30 at 15 MHz, logic analyser with 1 MSa/s over 131 ms, [evaluation](tools/status-shares.py)):** passive 99.66 %, bus cycles 0.34 %, in three groups of 0.2 ms at a distance of 50.0 ms (timer interrupt, 20 Hz). A second capture (100 MSa/s, trigger on HALT) shows the HALT status **once, for 90 ns = 1.35 clocks at 15.0 MHz**, 170 ns after the last bus cycle; after that `/S0`–`/S2` stay High, as the user's manual of the V30 says (table 9-1). During the 0.2 ms of the interrupt the status is active for 76 % of the time (simulation under load: 77–79 %). The LED is red for about 99 % of the time all the same: this only fits with the latch.
- **What the FPGA has to do:** it gives out the HALT status once, for about 1.5 clocks as in the simulation of the ZVE (`cpu_bfm.v`, task `halt`), when the emulated CPU halts, like the V30, and **one fetch from the EPROMs of the ZVE** (F8000–FFFFF, thrown away) when the CPU goes on and no real access comes by itself. Then the LED looks as today, without a continuous load on the bus.
- **The LED stays honest:** the emulator gives the FPGA a sign of life. If it stops, the FPGA gives out one HALT status, and the LED becomes red.
- **Never write in a dummy cycle:** a write to F8000–FFFFF would let EPROM and CPU drive the data bus against each other.
- **Checked before in the simulation, still valid:** RAM, PIC mask and interrupt acknowledge directly between dummy cycles: 200 values and 20 vectors correct, every second vector after HALT (4 idle clocks before the acknowledge). A dummy cycle takes about 1 µs and never requests the system bus.
- **No setting of the brightness is needed.** A6 needs no shares under load for this.

## Review of 2026-12-28

The whole plan was checked again at the request of Jens. Everything found is corrected in the sections named here.

| Found | Correction |
|---|---|
| The card would have held the A7100 in reset until Linux runs. The KGS begins its self test of 9 s only after the reset, so both times would have added up | [Start](#recommendations): `/INIT` is not held, only the emulated CPU waits. Exception: test step 5 with a real CPU in the socket |
| **The link between Raspberry Pi and FPGA would have been tried for the first time on the finished card (250–350 EUR)** | New task B6: Raspberry Pi 4B and a small FPGA board (for example a Tang Nano 9K with 3.3 V pins, about 20–30 EUR [C]) with short wires on the table. Tested: protocol, speed, delays under load, KES requests while a CPU cycle waits. The breakout board with the final chip has all pins, but costs [about 111 GBP](https://uk.farnell.com/lattice-semiconductor/lcmxo2-7000he-b-evn/breakout-board-machxo2-fpga/dp/3770326) without VAT. Pin numbers and programming over I²C are only tested with the final chip (for I²C see the [second review](#second-review-of-2026-12-28-the-expensive-card)) |
| 9 pins were missing in the count of the FPGA, 4 GPIO pins for its programming | [FPGA pins](#fpga-pins-and-level-shifters): port expander and programming over I²C |
| The slow clock was only planned for G3, but the self test in F3 needs it: ROM V1.1 waits for the KGS by the length of its RAM test and stops with fatal error 4 on a fast CPU. V2.6 starts SCP in `emu.c` at 200 MHz | the brake is part of B1. The emulator starts with the slow clock after every reset |
| In test step 5 the CPU starts before the memory in the Raspberry Pi answers | [step 5](#tests-in-steps-instead-of-a-test-card): the card holds `/INIT` until then |
| "No board before the list is complete" contradicted the free order of the phases | [list](#to-be-measured-before-the-design): rows named for each board |

Checked without a finding: wires of the CPU cable (31 signals, 1 spare, 18 GND), the 40 channels of the measuring header, the table of heights, reset over `/INIT`, fill cycles for the RUN LED (since 2026-12-30 no longer needed), sum of the costs.

The largest risks that remained here: the 2 mm of space above and below the Raspberry Pi, its temperature, and the +5 V at slot 4. With the [sample of the card](#counter-board) all three are tried in the machine before the card is ordered.

## Second review of 2026-12-28: the expensive card

Jens asked for another critical check of the whole plan, above all of the decisions about the card (250–350 EUR). **Result: the way stays, one card with the MachXO2, fitted by the manufacturer. But some points were too weak and are changed.** Nothing has been designed or ordered, so the corrections cost nothing.

| No. | Found | Change |
|---|---|---|
| 1 | **The FPGA was completely full.** Counted with the pin list of the chip, 106 pins can be used for signals, and exactly 106 were needed. A single forgotten signal would have ended the plan during the schematic | `/INT0`–`/INT7` share the pins for address and data of X1. **8 pins stay free**, and 8 more lines of X1 can be read, see [FPGA pins](#fpga-pins-and-level-shifters) |
| 2 | **An empty FPGA pulls all its pins weakly to Low** ([data sheet](https://www.latticesemi.com/api/document/download?id=38834), 2.12.1) [D]. The enable inputs of the level shifters are active at Low, so ordinary pull-ups of 10 kohm might not have kept the drivers off X1 | pull-ups of at most 2.2 kohm at every enable input, checked before the card sees X1 for the first time |
| 3 | **Mechanics, heat and +5 V would have been tried for the first time with the finished card.** These are the faults that cannot be repaired | the counter board becomes a [sample of the card](#counter-board), about 30–45 EUR more. **Decided by Jens on 2026-12-28** |
| 4 | The FPGA is the only part without a replacement. On 2026-12-28 [Digi-Key](https://www.digikey.com/en/products/detail/lattice-semiconductor-corporation/LCMXO2-7000HC-4TG144C/2785707) has 739 pieces (27.12 USD, "active"), but Mouser and TME have [none](https://www.findchips.com/search/LCMXO2-7000HC-4TG144C), and the lead time is 40 weeks [D] | the design must also fit into the LCMXO2-4000HC (22.72 USD). It has the same pins, bank by bank (compared in the database of the free tools). Stock is checked in C1; Jens orders the FPGA through the parts service of the manufacturer before the layout is finished, see [delivery of the FPGA](#delivery-of-the-fpga) |
| 5 | **Read data could be gone when the FPGA sees the clock edge.** The 8086 takes the data at the falling edge of `CLK` and needs them for only 10 ns after it; the 8288 ends the command [5–35 ns](https://users.ece.northwestern.edu/~ypa448/Microp/80c86.pdf) after the same edge [D]. Because of cable, level shifter and filter the FPGA sees the edge about 30–50 ns late [C] | the FPGA stores the bus every 10 ns and uses the value from before the edge, see [bus cycle](#how-the-emulation-becomes-a-bus-cycle) |
| 6 | Series resistors of about 100 ohm on the card and on the socket board, 200 ohm together, are too much for `/S0`–`/S2`. On the ZVE these lines feed two 8288, the 8289, a latch and a gate, about 3 mA together [C]. Low would have been about 0.7 V, 0.8 V is allowed | one resistor of at most 100 ohm, at the end that drives the line. For X1 about 33 ohm were missing completely; the 74LVC types have much faster edges than the 74LS245 of the SRAM card |
| 7 | Fuse, overvoltage protection and slow start of the +5 V were three open points | one chip can do all three, for example the [TPS25947](https://www.ti.com/product/TPS25947): 5.5 A, 28 mohm, limits the voltage to 5.7 V within about 5 µs, adjustable start, no current back into the bus [D]. Beside it the pads of an ordinary fuse as a bypass |
| 8 | Programming a blank FPGA over I²C was open | **settled: a blank MachXO2 has JTAG, SPI and I²C switched on** ([Lattice, 5.14](https://0x04.net/~mwk/doc/lattice/machxo2/FPGA-TN-02155-4-6-MachXO2-Programming-and-Configuration-User-Guide.pdf)) [D]. It then also reacts to `SN` and `PROGRAMN`: both get a pull-up and no other signal. It uses the I²C address 40 hex, which no other chip on the card may have |
| 9 | No tool for the JTAG header was in the plan or in the cost table | the Raspberry Pi 1B of Jens has 3.3 V pins and could do it with free programs, 0 EUR [C, tried in B6]; otherwise a USB adapter for about 15 EUR |
| 10 | The text about the RESET key was out of date | corrected: the key pulls `/AUX-RESET` to GND over 100 ohm, [measured on the spare board](../front-board/findings.md#reset-key-of-the-machine) |

### Delivery of the FPGA

**Decided by Jens on 2026-12-28: the Lattice MachXO2 stays, the Gowin GW1N-9 is the reserve.** A lead time of 40 weeks is not acceptable for him. It is the time from the factory when no dealer has stock. For a short time the Gowin chip was chosen for this reason; then Jens looked up both in the parts service of JLCPCB, and the lead time turned out to be no obstacle there:

| Parts service of JLCPCB, 2026-12-28 | MachXO2 LCMXO2-7000HC-4TG144C | Gowin GW1N-UV9LQ144C6/I5 |
|---|---|---|
| Price for one | **35.87 EUR** | 66.00 EUR |
| Stock | 923 (Digi-Key), 120 (Verical, 39.12 EUR) | 47 (Mouser) |
| Delivery to the warehouse | 8–18 working days | 10–20 working days |

**On 2027-01-01 the MachXO2 was in stock at JLCPCB itself:** 27.86 EUR each, seen by Jens in the [price for the trial layout](trial-layout/README.md#a-price-at-jlcpcb).

**The Gowin stays noted as an option** (Jens, 2026-12-30). Looked up again by him on that day: 66.44 EUR for one, 53.79 EUR each from ten pieces, stock 47, 10–20 working days, so nothing has changed. Three pieces cost about 92 EUR more than the MachXO2. A change is cheap only until the pin list of C1 is final; stock and price of both chips are compared again there.

Comparison of the chips:

| | Lattice LCMXO2-7000HC, TQFP-144 | Gowin GW1N-UV9LQ144C6/I5, LQFP-144 |
|---|---|---|
| Stock on 2026-12-28 [D] | [Digi-Key](https://www.digikey.com/en/products/detail/lattice-semiconductor-corporation/LCMXO2-7000HC-4TG144C/2785707) 739; [other dealers](https://www.findchips.com/search/LCMXO2-7000HC-4TG144C) 120 (Arrow), 9 (Newark), Mouser and TME none. LCSC had [27](https://lcsc.com/product-detail/Programmable-Logic-Device-CPLDs-FPGAs_Lattice-LCMXO2-7000HC-4TG144C_C7296622.html) in November | [Mouser](https://www.mouser.com/ProductDetail/GOWIN-Semiconductor/GW1N-UV9LQ144C6-I5?qs=wnTfsH77Xs6ZjqbxJ7rkAw%3D%3D) 47, the only authorized dealer found |
| Lead time of the factory [D] | 40 weeks | **4 weeks** |
| Price for one [D] | 27.12 USD | 41.09 USD, about 28 USD more for two cards |
| Pins for signals | 115, of these 106 usable | [121](https://www.mouser.com/datasheet/2/1033/DS100E-3364107.pdf) [D], without JTAG, `JTAGSEL_N`, `RECONFIG_N`, `DONE`, `READY` and the two `MODE` pins 111; 115 if the bus of the Raspberry Pi shares the 4 JTAG pins |
| Free with the present pin list (about 100) | 6 | **11 to 15** |
| Pins of an empty chip | weakly Low, needs strong pull-ups at the enable inputs | high-impedance with weak pull-ups [D], which already keeps the drivers off |
| Logic, memory | 6,864 LUT, 240 kbit | 8,640 LUT, 468 kbit [D] |
| Configuration | internal flash | internal flash |
| Supply | 3.3 V | 3.3 V (type UV; the type LV needs 1.2 V) [D] |
| Free tools under Linux | own build needed for this type | **the ready packages work.** Trial on 2026-12-28 with 105 pins and a trace memory: through to the bitstream, estimated 173 MHz, 50–100 MHz are needed |
| Tools of the manufacturer | Diamond, Ubuntu 22.04, license for one year | [Education edition](https://en.wiki.sipeed.com/hardware/en/tang/common-doc/install-the-ide.html) without license, runs under Linux [D]; whether it contains this package is checked in C1 |
| Same type on the board for B6 | no | **yes**, the Tang Nano 9K has the GW1NR-9, so the link is tested with the same logic |
| Programming by the Raspberry Pi | over I²C, settled | over JTAG. No GPIO pins are free, so four lines of the bus have to serve as JTAG, switched with `JTAGSEL_N` [C]; to be tried in B6. I²C is not confirmed for this chip |

- **Order:** three chips, two for the cards and one as a reserve, as soon as the simulation passes (end of phase C), before the layout is finished. With the reserve a later gap in the delivery does no harm.
- **If the Gowin chip is needed after all:** it needs another pin list and layout. Points found for it: an empty chip pulls weakly to High (up to 150 µA), so lines active at High, such as the driver of `/INIT`, and the clear input of the interrupt latch need a pull-down of at most 2.2 kohm; the 3.3 V core supply must rise evenly in 0.55–5.5 ms ([data sheet](https://www.mouser.com/datasheet/2/1033/DS100E-3364107.pdf)) [D]; it is programmed over JTAG on four lines shared with the bus of the Raspberry Pi, switched with `JTAGSEL_N`, not tried yet, and the A7100 stands still meanwhile.
- **Way to the manufacturer** (question of Jens, 2026-12-28): JLCPCB buys the chip, Jens does not send anything. He searches the exact type under [Global Sourcing](https://jlcpcb.com/help/article/How-to-use-JLCPCB-Global-Sourcing-Parts-Service) in his account, chooses a supplier and pays; the chip lies in the warehouse free of charge until the cards are ordered. Review 1–3 and purchase 9–20 working days [D], beside the layout.
  A paid order [cannot be cancelled](https://jlcpcb.com/help/article/global-sourcing-parts-order-terms-conditions) [D], so it is placed after the simulation; three chips instead of two as a reserve. Checked by Jens in his account: the chip is offered, see the table above. Fallback: [send the chips in](https://jlcpcb.com/help/article/How-to-consign-parts-to-JLCPCB), 2 % of the value, at least 10 USD, plus shipping and customs [D].
- **Not better:** Altera MAX 10 [10M08SAE144](https://www.digikey.com/en/products/detail/10M08SAE144C8G/544-3132-ND/5284856), 101 pins and 59 weeks [D]. Types without internal flash need a second chip, see the next point.
- **FPGA without internal flash** (question of Jens, 2026-12-30): possible, with an SPI flash beside it and mostly an additional core voltage. Loading it only from the Raspberry Pi is not enough, because the FPGA has to work while Linux starts.
  The best candidate is the **ICE40HX4K-TQ144** (proposal: third option in the comparison of C1): 107 signals according to its data sheet, loaded in 70–230 ms, pins of an empty chip high-impedance with weak pull-ups, ready free tools [D]. Price over Global Sourcing of JLCPCB, looked up by Jens on 2026-12-30: **12.73 EUR** from one piece (RS Components, stock 21, 8–16 working days); Mouser 21.59 EUR, stock 12, 10–20 working days, at least two pieces [D]. Three pieces cost 38.18 EUR instead of 107.61 EUR for the MachXO2, so about 69 EUR less for the chips alone; flash and additional voltages come on top.
  Against it: more parts, the way for the Raspberry Pi to program it over shared bus pins is not worked out, and the small stock (21 and 12 pieces, see above; Digi-Key none, Arrow 40 weeks according to trustedparts.com, 2026-12-28). The version in BGA-121 is in better supply (Digi-Key 15.61 EUR, stock 358), but has only 93 signals, too few, and cannot be repaired by hand. The ECP5 has only 98 signals in TQFP-144, and its BGA version with 197 cannot be repaired by hand. The proposal stays MachXO2.
- **Other chips, three samples at Digi-Key [D]:** level shifter SN74LVC16245A 149 pieces, switch SN74CB3T3245 5,954, protection TPS259474 40,775. The factory names 26 weeks for all three, which shows how little this number says when there is stock. The LVC16245A is also made by Nexperia with the same pins. All parts are checked again in C1 and before the order.

### Are there cheaper or safer ways?

| Way | Judgement |
|---|---|
| **As planned: one card, 2 of 5 fitted by the manufacturer** | **stays.** Cost calculated from single prices: circuit boards about 35 USD, [set-up, stencil, 30 types of parts, solder joints](https://jlcpcb.com/help/article/pcb-assembly-price) 84 USD, parts for two cards about 125 USD, shipping about 35 USD, so with 19 % VAT about 285 EUR [C]. With three FPGAs at the real price of 35.87 EUR about 340 EUR [C]; if VAT comes on top of this price, 20 EUR more. The estimate is now 280–380 EUR. **Confirmed on 2027-01-01 by the [price at JLCPCB](trial-layout/README.md#a-price-at-jlcpcb) for the trial layout:** 241.88 EUR without shipping and third FPGA, in total about 300–380 EUR |
| FPGA as a bought plug-in module | rejected. The board of Lattice with this chip costs [147.50 USD](https://www.digikey.com/en/products/detail/lattice-semiconductor-corporation/LCMXO2-7000HE-B-EVN/3906092), another module with enough pins [72 USD](https://www.waveshare.com/product/coreep4ce10.htm), but with other tools and another way of programming. Both need more than 100 additional contacts and height that is not there |
| Own small FPGA board on a large simple card | rejected. Two orders with set-up and shipping instead of one, about 100 EUR more [C], and again more than 100 contacts |
| Card only at X1, without the cable to the CPU socket (looked at on 2026-12-30) | no way to replace the CPU: keyboard, timer, PIC and EPROMs are local to the ZVE and not reachable over X1, and without a CPU in the socket the ZVE makes no bus cycles. It would only be a memory and IDE card for the V30 |
| Without the memory card function, the SRAM card stays | saves only 3 level shifters. It is the fallback if the function fails, without any change of the card |
| Solder the SMD parts at home | saves about 100 EUR [C], but the FPGA has 144 pins at a pitch of 0.5 mm. Only a reserve for the 3 bare boards that are left over |
| Second fitted card dropped | not possible at this manufacturer; it is the spare card |

### Rules for a card that can be repaired

They cost almost nothing and turn many faults that would need new boards into a wire or a new configuration. Binding for E1 to E3, checked in E4.

1. **Every line that leaves the card has a series resistor**, at least size 0603, with a readable label. It slows the edges down, and it is the place where a line can be cut or a wire can be soldered on.
2. **Every group of 8 lines has its own enable and direction**, with a pull-up of at most 2.2 kohm. A wrong grouping can then be repaired with wires.
3. **The supplies can be separated** by bridges: +5 V behind the fuse, 3.3 V of the FPGA, 3.3 V of the level shifters, Raspberry Pi. They are switched on one after the other.
4. **Free FPGA pins end at labelled pads**, 8 at least after C1.
5. **Contact test on the table (F1), before the card sees the machine:** the web interface shows the level of every line. Each contact of X1 and of the CPU cable is touched with a wire that leads to GND over 1 kohm; exactly this line must react. About 100 contacts, a quarter of an hour [C]. It finds missing and exchanged lines and solder bridges, on both fitted cards.

### Also settled

- **Raspberry Pi 4B with 2 GB** (offer found by Jens on 2026-12-30: BerryBase, item `RPI4B-2GB`, 71.90 EUR with VAT plus shipping, more than 100 in stock, 1–3 days). The version with 1 GB cannot be bought at present. It is bought in B2 (released on 2027-01-02).
  - **New board revision 1.5:** it can carry [a second memory chip on the underside](https://pip-assets.raspberrypi.com/categories/560-pcn/documents/RP-009677-PC-1-PCN%2045_%20Raspberry%20Pi%204%20Dual%20RAM%20variant.pdf) [D]. Every memory size can be delivered in either form, and the buyer does not see which before the delivery. Some small parts have moved. In this card the underside points to the KES.
    The height of the chip is not given; about 1 mm is assumed [C], less than the 1.5 mm of the microSD socket, so about 2 mm to the KES remain. It is measured in row 11, and the insulating foil covers it.
  - It needs new firmware (first source: [boot loader of 2026-01-09](https://www.cnx-software.com/2026/02/05/raspberry-pi-4-dual-ram-variant-introduced-to-mitigate-ram-price-increases-and-supply-challenges/); the manufacturer: firmware of 2026-05-17 or later) [D], so B2 starts with a current image of Raspberry Pi OS.
- **1 GB would be enough**: the images of about 125 MiB fit into its memory [C]. It has cost [35 USD since 2019](https://raspberry.tips/en/raspberrypi-infos/raspberry-pi-prices-lifecycle), while the price of the version with 2 GB has risen to 67.50 USD because of the memory prices [D].
- **Space on the card is sufficient [C]:** about 19,000 mm² are free beside the Raspberry Pi and the cut-out, FPGA, 10 to 11 bus chips, connectors, supply and resistors need about 8,500 mm². **Confirmed by the [trial layout](#result-of-c6-the-trial-layout) on 2027-01-01.**
- **A narrower card saves nothing** as long as the strip to the right corner is there, because the enclosing rectangle is paid. For the same reason the [full right side](#full-right-side-behind-the-cpu-socket) costs nothing more (2027-01-02).
- **Voltage at the Raspberry Pi:** from +5 V at slot 4 about 0.14 V are lost at 3 A in contacts, protection and header [C]. So 4.85 V at the slot leave 4.71 V, and the limit is 4.63 V. The required value of row 15 is right, but there is little reserve.

**Estimate after these changes** (gut feeling, not calculated): the first card runs with at most small wire corrections in about 70–80 % instead of 60–70 %, thanks to the sample of the card. The largest remaining risks are the routing of GND and supply on the card, and the program in the Raspberry Pi that has to answer the KES at any moment.

## Gaps and ideas

Jens asked on 2026-12-28 whether something important was forgotten and which ideas should be taken into account now. His answers of the same day:

| Topic | State | Solution | Where |
|---|---|---|---|
| Supply voltages and temperature | **accepted** | a small ADC at the I²C bus for +5 V, +12 V (X1:B12, C12) and −12 V (X1:B14, C14, only over a divider with high resistance), and a temperature sensor near the Raspberry Pi; shown in the web interface with a warning | E1, E3, G4 |
| Free I²C connector | **accepted** | 4 pins, 3.3 V, for a small display or other extension | E3 |
| Console in the browser | **accepted** | the emulator sees every character that goes to the KGS (ports 0200, 0202) and answers the USART of the keyboard itself, so the text can be shown and keys can be sent. Graphics of the ABG are left out at first. The screen of the A7100 works as before. Full access to the operating system, so only behind the password | B1, G4 |
| Debugger and logic analyser in the browser | **accepted** | breakpoints, single step, memory, record of the last bus cycles from the FPGA; interface in the core from the beginning, also useful in phase F | B1, C2, G4 |
| 8087 | **accepted, for later** | in the emulator; its interrupt has a place at IR0 of the PIC. Nothing on the card | after G |
| Small FPGA board for the link test | **accepted** | see [accessories](#link-test-accessories) | B6 |
| Switching on from the network | dropped | Jens already does it with a PC over the V.24 interface (`SET-DC-ON`, circuit 125, [manual](../original/docs/a7100-system.md#power-supply-and-front-panel-191-192-p-8387)); it keeps working | – |
| Spare concept if the Raspberry Pi fails (stick that refreshes itself, way back to the 8086) | **rejected** | the boot button and a rescue stick made by hand stay, as planned before | – |
| Switching on, off, reset; waking a halted Raspberry Pi | **decided** | [table](#switching-on-off-and-reset) | C1, C2, B4, G4 |
| Daily states of the disk image | **decided**, default off | [states](#daily-states-of-the-disk-image) | B3, G1 |

Cost on the card: about 5–10 EUR [C].

### Settings in the web interface

Question of Jens, 2026-12-28. Everything is stored in the data area, so it survives updates. "Reset" = the emulated computer starts again after the change, "at once" = during operation.

| Group | Setting | Choice | Default | Takes effect |
|---|---|---|---|---|
| **Computer** | processor | V30 or 8086 | V30 | reset |
| | clock, slow | 4.9 MHz, adjustable | 4.9 MHz | at once |
| | clock, fast | up to 400 MHz, always with counted clocks ([reason](#speed-and-rom-files)) | 15 MHz as today; final value in G3 | at once |
| | clock switch | by the program (PA4), always slow, always fast | by the program | at once |
| | **RAM size** | 128K to 896K in steps of 128K, or 992K (everything below the EPROMs) | 992K, as today | reset |
| | parity registers of the OPS cards | off, emulated | off | reset |
| | ROM | file V30IDE ROM (V2.7), EPROMs of the ZVE (original V1.1), another file. If the chosen ROM is V1.1, processor, clock, RAM and parity registers are set together ([values](#speed-and-rom-files)) | **file V30IDE ROM (V2.7)** | reset |
| **Drives** | master (was the DOM) | image file, none | image of the DOM | reset |
| | slave | CF reader, image file, none | CF reader | reset; the card itself can be changed at any time |
| | write protection, for each drive | on, off | off | reset |
| | minimum time of a status read while busy | 0–1 ms | 0.1 ms | at once |
| | **daily states** | on, off; number of days and months | **off**; 14 and 12 | next start |
| | `RUN` flashes while Linux starts or an update is taken over | on, off | on | next start |
| | tone before the restart of an update | on, off | off | next start |
| **Measuring** | FPGA 1, 2, 3 at pod 5 | any signal that the FPGA knows | FPGA 3 = LED READY | at once |
| | record of the bus cycles | off, on, start condition | off | at once |
| **Card** | memory for KES and CPU at X1 | on; off = SRAM card | on | reset |
| | CPU emulation | on; off = only memory card, original CPU in the socket | on | reset |
| **System** | automatic security updates | on, off | on | at once |
| | back to the previous system area | – | – | restart of Linux |
| | time zone, time server, time port as local time or UTC | | Germany, on, local time | at once |
| | network: name, automatic or fixed address | | `a7100`, automatic | restart of Linux |
| | password of the web interface, SSH key | | set at the first start | at once |
| | limits of the warnings for voltages and temperature | | 4.75 V, 75 °C | at once |

**Buttons:** switch off, reset, restart Linux, save the image now, go back to a state, download or upload an image or a ROM, update emulator or FPGA and back to the previous version, save and load all settings.

**Only shown:** state of the machine, clock, voltages, temperature, CF card, version of all parts, last updates, log.

- **RAM size:** above the limit the emulated CPU gets the time-out as in an original machine; the KES gets FF, so that it never blocks the bus ([memory](interfaces.md#memory)). At 896K unpatched SCP and CP/K disks should pass their [RAM search](../A7100_V30IDE/sram/README.md#the-search-loop) [C].

#### Speed and ROM files

From the [critical review](review.md), points 9 and 10:

- **No setting "without a brake".** ROM V2.6 measures the clock with shift instructions. An emulator that does them in constant time gives 0.00 MHz, NOGO and no automatic start. With counted clocks 50 to 480 MHz are good, 520 MHz is NOGO [S]. So the emulator always counts clocks, and 400 MHz is the largest setting.
- **"Slow" is the clock of the selected processor,** default 4.9 MHz, not a fixed speed. A V30 is somewhat faster than an 8086 with the same clock, so slow delay loops are shorter with it. ROM V2.6 passes with the V30 at 3.69 and at 4.9 MHz. ROM V1.1 waits for the KGS only as long as its RAM test takes: it passes with an 8086 at 4.9 MHz and a V30 at 3.69 and 3.9 MHz, not with a V30 at 4.9 MHz [S, 2026-12-30].
- **Defaults (Jens, 2026-12-31): the EPROMs of the ZVE hold the original ROM V1.1, our V30IDE ROM is a file in the Raspberry Pi and runs after every start.** The file is [V2.7](../A7100_V30IDE/rom/v30ide/README.md#changes-in-v27), which runs with the V30 and the 8086. Reason: the EPROMs of an original ZVE are normally soldered in, not in sockets, and the card keeps its original state this way. Only the defaults change, every ROM can still be chosen in the web interface.
  - Consequences: a new version of our ROM needs no EPROM programmer and no pull of the ZVE. The start does not depend on the contents of the EPROMs. The [dummy fetch](#run-led-as-bright-as-today) works with any contents, because the data are thrown away.
  - The file is in the read-only system area and is checked with a checksum at every start. If a file chosen by the user is missing or damaged, the emulator takes this one and reports it (LED ATTENTION and web interface) [C].
  - **What V2.7 needs from the emulator:** port E02C must answer from the first access after RESET. At a slow clock of 4.30–5.40 MHz the ROM recognises the IDE interface and the clock switch only by this; without an answer it shows both as `NOT FITTED` and starts only from floppy. So the emulated IDE controller answers before its image files are open.
  - It measures the clock with shift instructions, so their clocks must be right for the chosen processor: 8086 8 + 4n, V30 7 + n. With an emulated 8086 the clock stays slow, `QS` and `QF` give `Bad Command`, and MUTOS does not run from IDE, because the IDE driver asks for a V30. MUTOS 1700 itself has no IDE support; the driver was written by Jens together with the piggyback board, so this check could be changed by him.
  - The EPROMs of the [K2771.50](#the-zve-for-the-card-k277150) hold V2.7 for D3 and F2, because V1.1 does not accept the 992K of the SRAM card ([CPU for the tests](#cpu-for-the-tests-8086-with-rom-v27)). In G5 they are changed to V1.1. **For that four EPROMs with V1.1 are needed**; Jens can program them himself ([contents](../original/roms/ROM_A7100)). The EPROMs of the V30IDE card (V2.6) are not touched.
- **If "EPROMs of the ZVE" is chosen, they are copied once into the RAM of the Raspberry Pi and executed there.** If every fetch went over the bus of the ZVE, 100 MHz would be good and 150 MHz already NOGO [S].
- **ROM V1.1 does not start with the default values, neither from the EPROMs nor as a file:** a V30 at 4.9 MHz gives a dark screen, 992K or 896K without parity gives `Bad RAM`. It passes with 768K, emulated parity registers and an 8086 at 4.9 MHz (or a V30 at 3.69 MHz) [S]. The emulator recognises V1.1 by its checksum and sets these values together; back to V2.6 they are restored. With unknown contents of the EPROMs the settings stay as they are and the web interface says so. Tested in G2 with V1.1 as a file and in G5 with the EPROMs.

#### If a setting prevents the start

- The web interface runs in Linux and does not depend on the emulator, so a wrong RAM size or a bad ROM file can always be corrected there. Only a wrong network address could lock the user out; then the rescue stick resets the settings.
- The web interface is part of B4 (first version), G2 and G4.

### LEDs and display

Questions of Jens, 2026-12-28. **Both decided by him on the same day.**

| LED at the panel | Off | On | Flashing |
|---|---|---|---|
| READY (green), from the FPGA | no voltage, or FPGA not configured | the emulated CPU runs | waiting for Linux or the emulator |
| CF (yellow), over the port expander | no access | reading or writing, do not pull the card | – |
| ATTENTION (red), over the port expander | all right | fault, for example SD card or emulator | warning: voltage too low, temperature too high |

- READY uses the sign of life of the emulator, so it also works when Linux hangs. It shares one of the 3 debugging signals of the measuring header, no further FPGA pin is needed.
- CF off does not replace `umount`: the emulator does not know if MUTOS still has the card mounted.
- **No display:** a module costs only about 7 USD ([0.91 inch](https://www.waveshare.com/0.91inch-oled-module.htm), 36 × 12.5 mm [D]), but in the visible part of the panel (39–112 mm) only about 10 mm are free, the panel is at the rear, and the web interface shows the same. The I²C connector stays for it. The Raspberry Pi gets a fixed name in the home network (mDNS), so its address need not be shown.

### Link test: accessories

- A board such as the Tang Nano 9K has the programmer on it ([maker](https://en.wiki.sipeed.com/hardware/en/tang/Tang-Nano-9K/Nano-9K.html)) [D]. Needed in addition: a USB-C cable, pin strips (often delivered unsoldered, about 48 pins to solder), about 30 short wires with female ends; together about 5 EUR [C]. The Raspberry Pi programs it over USB, the supply is separate (next point); the tools (Yosys, nextpnr, openFPGALoader) are free.
- **Separate supply** ([review](review.md), point 4): the design is loaded into the flash memory of the board over USB from the Raspberry Pi. For the test the same cable is then plugged into an ordinary USB charger, so no second supply can be connected by mistake, and it costs nothing. GND goes over the short wires. The FPGA drives its lines to the Raspberry Pi only while the sign of life is there. Supplied from the Raspberry Pi it could lose its supply at the restart of Linux, and the test "the FPGA keeps running" would show nothing.
- **Pins 79–86 have 1.8 V** and must not be connected to the Raspberry Pi ([guide](https://learn.lushaylabs.com/getting-setup-with-the-tang-nano-9k/)) [D]. Before buying: check the pin list for about 25 free pins with 3.3 V, and that the board is still sold.
- It tests protocol, speed and delays. It does not find faults in the layout or the pin numbers of the card; E4 and E7 are there for that.
- **What the board is used for** (question of Jens, 2026-12-28): only task B6, on the table, connected to the Raspberry Pi and to nothing else. In detail: the protocol of C1, the speed and the longest delay while Linux is under load, KES requests while a CPU cycle waits (the FPGA board plays the KES), the sign of life with the flashing LED, and the restart of Linux while the FPGA keeps running.
  Never at the ZVE or at X1: its pins do not stand 5 V. Later it is a tool: a fault of the link in F1 can be compared with it. It is a chip of another manufacturer (Gowin), so programming over I²C and the final pins are tested only on the card.

### Switching on, off and reset

| Action | What happens |
|---|---|
| Mains switch on, or `SET-DC-ON` at the V.24 interface | +5 V appears, the Raspberry Pi starts by itself |
| Standby after `OFF` or `O CC,20` (LED `REMOTE` green) | the card has no +5 V, so Raspberry Pi and web interface are off. Only `SET-DC-ON` or the mains switch start the machine |
| `OFF` of the monitor or power off of MUTOS (PC5) | the emulator closes the images, then does the real write, the machine switches off. The normal way |
| Web interface "switch off", or boot button for 3 s | the same as `OFF` |
| RESET key of the front board | as before: `/INIT` for all cards, the emulated CPU starts again, Linux keeps running. After a remote switch-on the key has no effect on the present machine, see below |
| Web interface "reset" | the card pulls `/INIT`, same effect as the RESET key. Works without the front board, so also after a remote switch-on |
| Web interface "restart Linux" | images closed, Linux starts again, then a reset of the A7100 |
| Linux is halted (only for maintenance) | RESET wakes it: `GPIO3` = SCL Low starts a halted Raspberry Pi 4 ([`WAKE_ON_GPIO`](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/raspberry-pi/eeprom-bootloader.adoc), default 1) [D]. The FPGA pulls the line for a moment when `/INIT` comes from outside and the sign of life is missing. It has its own pin for this |
| Mains switch off without `OFF` | no danger for Linux (read-only). The images lose what MUTOS has not written yet, as with the DOM today. A small risk remains if the SD card is just writing [C]; the download of the image and, if switched on, the daily states are the protection |

MUTOS has to write its buffers before every way of switching off or restarting, as today; the emulator cannot do this for it.

**Remote switch-on, checked for side effects** (question of Jens, 2026-12-28): one, and it exists today, too.

- **After a remote switch-on the RESET key does nothing** (tried by Jens, 2026-12-28). In normal operation it sometimes needs two or three short presses or one long press. The cause is on the front board: the soft reset of the ZVE pulls the same line `/AUX-RESET` and works in this state. The key pulls it to GND over 100 ohm, without any logic, and its rubber contact is worn (1.5–10 kohm at the spare board, well below 1 kohm would be needed; measured by Jens on 2026-12-28). Details and tests are in [front-board/findings.md](../front-board/findings.md#reset-key-of-the-machine).
- **Effect on the new card:** the reset by key is missing after such a start, as today. The reset of the web interface replaces it. A Linux that was halted for maintenance cannot be woken by RESET then, only by the mains switch.
- The reset of the web interface does not use the key or the front board, it pulls `/INIT` at X1. So it works after every kind of start.
- **Two rules for the emulator:** a switch-off that has begun is finished even if RESET is pressed meanwhile; and the write to PC5 is the very last step, because the voltage falls right after it.
- The web interface cannot switch the machine on from standby. This stays with the V.24 interface, as decided.

### Daily states of the disk image

**Can be switched on and off in the web interface, default: off** (Jens, 2026-12-28). "Save now" and the download work in both cases.

- **What:** the image that replaces the DOM (125 MiB). The CF card is saved as an image only on request in the web interface.
- **When:** if switched on, at the first start of a day, before the emulated CPU starts. The image is at rest then, and it also works after a hard switch-off. In addition a button "save now".
- **How many:** proposal 14 daily and 12 monthly states, at most 3.3 GB even as full copies. With a file system that shares unchanged blocks a copy takes no noticeable time; it is chosen in B3.
- Going back restarts the emulated CPU. The states lie on the same SD card, so they protect against mistakes, not against a defect. For that the image can be downloaded in the web interface.

## One card without a test card: critical check

Question of Jens, 2026-12-27. **Result: yes, the separate test card can be dropped.** With it the final layout would again be a second, untested board; with one card exactly that is tested which is used later. Conditions:

1. **The Raspberry Pi 4B is there and measured before the layout** (row 11). Only about 2 mm are free above and below, and all its heights come from lists.
2. **Socket board and cable are tested before the card is ordered:** the 8086 of the ZVE runs at the far end of the cable, see [tests in steps](#tests-in-steps-instead-of-a-test-card).
3. **The FPGA design runs in the simulation of the ZVE** and the pin list is final before the schematic.
4. **A second production run is accepted as a risk** (about 250–350 EUR; accepted by Jens on 2026-12-27). A test card with the FPGA would cost about the same in any case. The [sample of the card](#counter-board) (about 35–55 EUR) has to catch the faults that cannot be repaired.

| Fault | Can it be repaired? |
|---|---|
| Logic, timing, two signals exchanged at the FPGA | yes, by configuration |
| A line of X1 forgotten | yes, with a wire, see [lines of X1](#lines-of-x1) |
| Direction grouping of a level shifter | with wires, because every group of 8 lines has its own enable and direction. Checked with the pin list (C1, E4) |
| Order of the contacts at X1, footprint | no. Connector and footprint are taken from the [SRAM card](../A7100_V30IDE/sram/README.md), which runs in the machine; also tried with the [sample of the card](#counter-board) |
| Supply, GND | hardly. First power-on on the table with current limit, without Raspberry Pi |
| Outline, cut-out, position of the header | no. Print 1:1 with the real Raspberry Pi, then the sample of the card in the machine (D3) |

### Result of C1 to C5: the FPGA in the simulation

Released by Jens and done on 2027-01-01. Design, tests and all numbers: [`fpga/README.md`](fpga/README.md); protocol: [`protocol.md`](protocol.md); pins: [`fpga/pins.md`](fpga/pins.md).

- **The self test of the original ROM V1.1 ends with GO in the simulation**, with the card in place of the CPU and as the memory for the KES.
- **The FPGA is large enough:** 23 % of the MachXO2-7000, 37 % of the MachXO2-4000. The 100 MHz are reached by the -7000, but without reserve (by the -4000 with the pins of the trial layout only in speed grade -6); the check with Diamond before the order stays necessary.
- **The KES is fast enough:** 142 ns for a write, 424 ns for a read on average, limit 600 ns (rule 2). This assumes 150 ns for a read of the GPIO registers; B2 and B6 measure it.
- **New rules from C1:** the emulator signs off before every restart of Linux, and every order contains a check pattern, because the lines are undefined while bank 1 has no supply.
- **Changes to the plan:** one request line instead of three, `/TEST` at the port expander, the short tone before a restart comes from Linux over the real port and needs nothing in the FPGA.

**Parts looked up again on 2027-01-01 [D]:** LCMXO2-7000HC-4TG144C 739 pieces at Digi-Key (27.12 USD, active, 40 weeks from the factory), 120 at Arrow and Verical, 40 at Newark, none at Mouser and TME. ICE40HX4K-TQ144 12 at Mouser (13.35 USD) and 16 at Newark. Gowin GW1N-UV9LQ144C6/I5 47 at Mouser (41.09 USD), unchanged. SN74LVC16245A 149 at Digi-Key and 1,741 at LCSC, SN74LVC16244A 14,130 at Digi-Key. The MachXO2 stays: the design fits, free tools and the one of the manufacturer exist, and it holds its configuration itself. The prices of "Global Sourcing" at JLCPCB need a login and were not checked.

**Proposal of 2027-01-01, not decided: LCMXO2-7000HC-6TG144C**, the fastest speed grade of the same chip with the same pins. All four placements tried reach 100 MHz (112 to 131 MHz), with the -4 only two of four, with the pins of the trial layout 4 of 4 against 3 of 4 ([numbers](fpga/README.md#size-and-speed)). [Digi-Key](https://www.digikey.de/en/products/detail/lattice-semiconductor-corporation/LCMXO2-7000HC-6TG144C/2785727) has 76 pieces at 30.07 EUR without VAT, the -4 costs 24.92 EUR there, so about 15 EUR more for three. Lead time without stock 40 weeks for both. The -5 is not in stock there. The price in the parts service of JLCPCB has to be looked up by Jens. The choice does not change the card, so it is only needed with the order of the chips.

### Result of C6: the trial layout

Released by Jens and done on 2027-01-01 with KiCad 10. Pictures, numbers, files for a price: [`trial-layout/README.md`](trial-layout/README.md).

- **The card is feasible.** All parts fit on the planned outline, every line is routed on two signal layers with GND and supplies between them, and the rule check of KiCad finds no electrical error.
- **The cut-out becomes smaller, 54.4 × 22.5 mm,** because 58 × 28 mm would have reached the fixing holes of the Raspberry Pi.
- **The left bracket moves to about 120 mm,** because LEDs and bracket were planned in the same place.
- **The pins of the FPGA are exchanged inside the banks** ([pin list](fpga/pins.md)); the clock reached is the same as before.
- **`NMI` gets its own buffer** beside the plug of the CPU cable, and **six lines of the measuring header are taken behind the level shifters**. Both avoid tracks of more than 20 cm.
- **The trial is no schematic.** E1 to E4 start from the data sheets again.

### FPGA pins and level shifters

**Counted again in the [second review](#second-review-of-2026-12-28-the-expensive-card)** with the pin list of the chip in the database of the free tools (Project Trellis). The MachXO2-7000 in TQFP-144 has 115 pins for signals; the data sheet counts 114, without `JTAGENB`. Nine of them are not available: JTAG (4), `JTAGENB`, `PROGRAMN`, `SN`, `SDA` and `SCL`. **106 remain.**

| Group | Pins |
|---|---|
| CPU socket: `AD0`–`AD15`, `A16`–`A19`, `/BHE`, `/S0`–`/S2`, `CLK`, `READY`, `RESET`, `INTR`, `NMI`, `/TEST`, `/LOCK` | 31 |
| X1: 20 shared lines, one after the other for address, data and slow lines | 20 |
| X1: `/BHEN`, `/MRDC`, `/MWTC`, `/XACK`, `/INIT`, LED | 6 |
| X1: `/IORC`, `/IOWC`, `/BUSY`, `/INTA`, `/CBRQ`, `/BCLK` | 6 |
| Control of the level shifters | about 6 |
| Slow lines of X1: one enable, one clock for the outputs | 2 |
| Raspberry Pi, bus | about 23 |
| Raspberry Pi, wake-up at `SCL` (own pin, because `SCL` itself belongs to the programming) | 1 |
| Driver of `/INIT`, oscillator | 2 |
| Debugging signals for the measuring header | 3 |
| **Sum** | **about 100 of 106** |

- **Final since C1 (2027-01-01): 97 signals, 8 pins free, see the [pin list](fpga/pins.md).** The table above is the estimate before. One error in it: the 106 pins already contain `INITN` and `DONE`, so "6 free, 8 with `INITN` and `DONE`" was wrong. The link needs 21 pins instead of 23 (one request line instead of three), and `/TEST`, which is always Low on the ZVE, goes to the port expander. `DONE` keeps the interrupt latch cleared until the FPGA works, `INITN` is free.
- The earlier plan had `/INT0`–`/INT7` directly at the FPGA and needed 106 of 106, so nothing was free.
- **Slow lines of X1:** `/INT0`–`/INT7`, `/LOCK`, `/INH1`, `/INH2`, `/ADR14`–`/ADR17` and `/BREQ` are 16 lines, one SN74LVC16244A as input buffer. The FPGA reads them about once per microsecond when it does not need the 20 shared lines. For the way back (emulated devices raise `/INT0`–`/INT7`) a latch with clear input and open-collector drivers are used, for example 74LVC273 and 74LVC06A.
  After power-on the latch is cleared (the empty MachXO2 pulls its clear input to Low, a pull-down makes sure of it), so no interrupt is raised; this matters because `/INT0` is `NMI`. About 3–4 EUR more per card [C].
- **Same pins for two chips:** the MachXO2-4000 and the MachXO2-7000 in TQFP-144 have the same pins, functions and banks. The successor MachXO4 has [at most 112 I/O](https://www.latticesemi.com/products/fpgaandcpld/machxo4) in this package; whether it fits the same pads is not known.
- **Banks:** the whole bus of the Raspberry Pi fits into bank 1 (29 pins), which gets its 3.3 V from the Raspberry Pi. **These 3.3 V are switched off for a moment at every restart of Linux** ([source](https://lectronz.com/products/-3v3-sustain-for-raspberry-pi-4)) [D]. So the FPGA ignores bank 1 until the emulator has registered with a fixed sequence, and gives up the link when the sign of life is missing. What a MachXO2 bank without supply does: nothing is damaged and the FPGA goes on, but the levels that its logic sees are not specified ([C1](fpga/pins.md#bank-1-without-supply)) [D].
- **Pins of the Raspberry Pi, final since C1:** data at `GPIO8`–`GPIO23`, read and write strobe at `GPIO6` and `GPIO7`, two address lines at `GPIO4` and `GPIO5`, one request line at `GPIO24`, `GPIO25` and `GPIO26` as a reserve to free pins of the FPGA, I²C at `GPIO2` and `GPIO3`, serial console at `GPIO0` and `GPIO1`, boot button at `GPIO27`. These are all 28 pins. `GPIO0` and `GPIO1` are reserved for the identification EEPROM of add-on boards (HAT), and the firmware reads there at the start. Both accesses can be switched off in `config.txt`: `force_eeprom_read=0` and `disable_poe_fan=1` ([documentation](https://www.raspberrypi.com/documentation/computers/config_txt.html)) [D]. In this order the [parallel interface of the processor](https://iosoft.blog/2020/07/16/raspberry-pi-smi/) (SMI) can be used later, if the simple way over the GPIO registers is too slow.
- **Found in the first review of 2026-12-28:** the 3 debugging signals, the 3 LEDs of the panel and the 3 spare inputs were missing in the count. So two of the LEDs and the spare inputs go to a port expander at the I²C bus of the Raspberry Pi (they are slow), only the debugging signals stay at the FPGA; one of them also drives the LED READY, see [LEDs](#leds-and-display).
- **Programming by the Raspberry Pi:** JTAG would need 4 more GPIO pins, which are not there. The MachXO2 can also be programmed over I²C ([reference design of Lattice](https://www.latticesemi.com/products/designsoftwareandip/intellectualproperty/referencedesigns/referencedesign04/machxo2i2cembeddedprogrammingaccessfirmware)) [D], on the bus that the clock chip needs anyway. An empty chip accepts this, too: it has JTAG, SPI and I²C switched on. The design must keep I²C switched on (`I2C_PORT=ENABLE`), and an update never erases the row with these settings. The JTAG header stays as a rescue.
- `QS0`, `QS1` and `RQ/GT0` of the CPU are left out: on the ZVE they only go to the test connector X4.
- A larger package (BGA) cannot be inspected or repaired by hand and is avoided.
- **Level shifters:** 74LVC16245A with 3.3 V supply for the bus lines with a common direction (5 V tolerant, TTL levels, 24 mA, no current into an unsupplied chip). Their enable inputs get pull-ups of at most 2.2 kohm, because an empty FPGA pulls its pins weakly to Low. Not 74LVC16T245 with 5 V on the bus side: it expects 3.5 V for High, the bus only guarantees 2.4 V.
  For single lines and open-drain lines such as `/INTn` a switch like the [SN74CB3T3245](https://www.ti.com/product/SN74CB3T3245): 5 V in, 3.3 V out, both directions without a direction line [D]. About 6–7 chips, and 3–4 small ones for the slow lines of X1.

### Signals of the 8086 socket, checked pin by pin

Details, loads and rules since 2026-12-30: [bus-cycles.md](bus-cycles.md).

Question of Jens, 2026-12-28. Compared with the data sheet of the 8086 and the netlist of the ZVE (Q330): **no signal is missing.**

| Pins | Signal | Cable |
|---|---|---|
| 2–16, 39 | `AD0`–`AD15` | 16 lines |
| 35–38 | `A16`–`A19` (status `S3`–`S6` later in the cycle) | 4 lines |
| 26, 27, 28 | `/S0`, `/S1`, `/S2` | 3 lines |
| 34, 29 | `/BHE`, `/LOCK` | 2 lines |
| 19, 21, 22, 23 | `CLK`, `RESET`, `READY`, `/TEST` | 4 lines |
| 17, 18 | `NMI`, `INTR` | 2 lines |
| 1, 20 | GND | 18 wires |
| 40 | +5 V | not to the card, because it is supplied by X1, like the [counter board](#counter-board) |
| 24, 25 | `QS1`, `QS0` | no. On the ZVE they only go to the test connector X4 (A9, B10); pads on the socket board |
| 31 | `RQ/GT0` | no. Only at X4 (A12), nobody requests the bus there; pad on the socket board |
| 30, 32 | `RQ/GT1`, `/RD` | not connected on the ZVE |
| 33 | `MN/MX` | fixed to GND on the ZVE |

Sum: 31 signals. `QS0`, `QS1` and `RQ/GT0` would matter for a real 8087. The 8087 is emulated later, so they are not needed.

### How the emulation becomes a bus cycle

Question of Jens, 2026-12-28. Two different clocks have to be kept apart:

1. **The emulator calculates, without the bus.** It executes the program with the RAM of the Raspberry Pi. Only for a real port, a read of the EPROMs or an interrupt it gives the FPGA an order: "write the byte 41 to port 0202".
2. **The FPGA makes the cycle, tied to `CLK` of the ZVE.** It sees each edge of the real 4.9 MHz clock and works through the states of the 8086: status `/S0`–`/S2`, T1 address, T2 change of direction, T3 data and check of `READY`, wait states `Tw` as long as `READY` is Low, T4 end. The delays after each edge are fixed in its logic, in steps of about 10 ns, and lie within the limits of the data sheet of the 8086. For the ZVE this looks like an original 8086.
3. **The result goes back**, the emulator continues.

- **Times of the FPGA, checked in the second review [C]:** from an edge of `CLK` at the socket to the answer at the socket about 50–70 ns pass: cable and resistor 6, level shifter 5, filter and synchronising 20–40, output 5, level shifter 4, resistor and cable 10. The 8086 may take up to 110 ns for status and address and 130 ns for the end of the status ([data sheet](https://users.ece.northwestern.edu/~ypa448/Microp/80c86.pdf)) [D]. So about 40 ns remain. **Since A2 (2026-12-30) the limits come from the chips of the ZVE:** 83 ns for the address, 138 ns for the status, 153 ns for its end; the card needs 50–60 ns, in the slow case 80 ns ([table](bus-cycles.md#times)).
- **Before an interrupt acknowledge AD must be free,** because the ZVE itself drives `AD8`–`AD10` in T1 ([A2](bus-cycles.md#interrupt-acknowledge)).
- **`/BHE` stays Low until the end of the cycle** ([review](review.md), point 3). The ZVE does not latch it ([findings about the circuit](../original/sim/README.md#findings-about-the-circuit)). The data sheet of the 8086 shows the status S7 at this pin after the address. An FPGA that takes `/BHE` away with the address made 99 of 200 test accesses wrong [S]. So the FPGA holds it from T1 to the end of T4, with its own test in C2.
- **Read data come from the past.** The FPGA stores `AD0`–`AD15` every 10 ns and, when it has recognised the edge, takes the value from about 10–20 ns before it. **`READY` is different** (corrected in A2): it is evaluated 30–60 ns after the falling edge, because the 8284 changes it there and the end of the status must follow in the same T state. Without this the data could already be gone. Tested in C2 with the earliest end of the command.
- If Linux is late, the order comes later. The ZVE only sees a longer pause between two complete cycles, as with an 8086 that is calculating. A cycle that has begun never waits for the Raspberry Pi, because the FPGA has address and data before it starts.
- The opposite direction is different: if the KES reads from the RAM in the Raspberry Pi, the bus waits for `/XACK`, see [KES](#access-of-the-kes-to-the-memory).
- **The speed of programs** has nothing to do with the FPGA. In the slow mode the emulator counts the clocks of every instruction (`emu.c` has the tables of 8086 and V30) and brakes itself with the timer of the Raspberry Pi. This is right on average over some microseconds, not for every single instruction.

### Reprogramming the FPGA

Question of Jens, 2026-12-28: **yes, the card stays in the slot and the housing stays closed.** Planned:

1. Upload the new file in the web interface. MUTOS is shut down before, the emulator closes the images.
2. Linux writes the file over I²C into the internal flash and reads it back. The FPGA still works with the old configuration meanwhile, because it runs out of its RAM. Duration: less than about a minute [C].
3. The FPGA loads the new configuration, a few milliseconds. All its pins are off during this time: pull-ups keep the CPU lines passive and the drivers of X1 are switched off, so nothing is driven.
4. The card resets the whole machine over `/INIT`. A KES that wanted to use the memory in these milliseconds starts again, too.

- If the voltage fails in step 2, the FPGA is empty. It can then be programmed over I²C again, because its port settings are stored separately and an empty chip has I²C switched on [D]. Reserve: the JTAG header, but for it the card must be taken out.
- The old file is kept, "back to the previous version" is one click.
- Emulator and web interface are updated in the same way, without touching the FPGA.

### Development tools for the FPGA

Question of Jens, 2026-12-28: does it work under Linux? **Yes.**

- **Lattice Diamond 3.14** supports Ubuntu 20.04 and 22.04, Red Hat 7.9 and 8.8, needs about 10 GB ([installation notice](https://www.latticesemi.com/api/document/download?id=54426)) [D]. The [free license](https://www.latticesemi.com/latticediamond) covers the MachXO2 and is valid for one year [D].
- **Free tools** (Yosys, nextpnr, Project Trellis): tried on 2026-12-28 with a small design (122 logic cells, one memory block). For the MachXO2-1200 in TQFP-144 it went through up to the bitstream, estimated 187 MHz; about 50–100 MHz are needed. Not tested on hardware.
  The ready package (`yowasp-nextpnr-machxo2`) does not support the MachXO2-7000. Its database contains the chip in TQFP-144, so an own build of nextpnr should do it. **Done in C1 (2027-01-01):** the present nextpnr supports the MachXO2-4000 and -7000, the real design was placed and routed for both, [how](fpga/README.md#use).
- **Proposal:** development with the free tools; before the order the timing is checked with Diamond on a Linux PC of Jens as a second opinion.
  His PC runs Ubuntu 26.04 LTS (since 2027-01-01, before 24.04), which is not on the list of Lattice. So Diamond is to run in a container with Ubuntu 22.04, prepared as a script; the reserve is a virtual machine with 22.04 [C, to be tried in C1]. The license is requested only then, because it is valid for one year.

### Supply, heat, headers

- **+5 V:** the Raspberry Pi 4B needs up to 3 A at the peak, about 3–4 W idle; below about 4.63 V it reports under-voltage and slows down [D]. Six contacts of X1 carry it. +5 V is measured before the design (row 15). The 40-pin header bypasses the protection of the Raspberry Pi, so the card gets a fuse, an overvoltage protection and enough capacitors. One chip such as the [TPS25947](https://www.ti.com/product/TPS25947) can be fuse, overvoltage protection and slow start together (second review). The supply module delivers up to 40 A; its own protection against overvoltage only works at 110–130 %, so at 5.5–6.5 V, too late for the Raspberry Pi. Below 60–90 % it switches off and tries again every 3 s, so the capacitors of the card must not load it too fast (operating manual, p. 85); the slow start takes care of this. About 0.14 V are lost between X1 and the Raspberry Pi at 3 A [C].
- **3.3 V:** own regulator for the level shifters. The FPGA bank towards the Raspberry Pi is supplied from its 3.3 V, so that no current flows into an unsupplied processor.
- **Heat:** the processor faces the card with about 11 mm in between and slows down at 80–85 °C. Two large mains fans in series blow through the machine from left to right without a break (Jens, 2026-12-27), so along the cards. But the 40-pin header stands across this air flow and shields the gap at the processor partly [C].
  Planned: a heatsink of about 6 mm and openings in the card near the processor (E5). The temperature is measured on the table (B2) and in the machine (F6).
- **The lines between Raspberry Pi and FPGA cannot be probed**; the FPGA records them itself.
- **The cut-out weakens the card:** the panel is held on both sides of it, on the left by the handle, on the right by a bracket.
- **Headers and pads for later:** JTAG, serial console (3.3 V), 5 V input for the bench test, a clock chip with battery at I²C, three spare 5 V tolerant inputs with wire pins at the port expander. They are pins on the card where nothing is connected at first (question of Jens, 2026-12-28): if a signal of the ZVE is needed later that is neither at the CPU socket nor on X1, for example a jumper pin or the tone, a single wire with a plug can be led there and Linux can read its level. Only for slow signals, because they are read over I²C, [measuring header](#measuring-with-all-cards-in-place) with buffers, the reserve pads of X1.

## Raspberry Pi 4B on the final card

Proposal of 2026-12-27, after Jens asked what exactly is too high and found the cost high. In the evening he asked to start with it directly, without a test card, if a [critical check](#one-card-without-a-test-card-critical-check) allows it. Drawing: [shape of the card](#shape-of-the-card-panel-and-socket-cable).

- **Only two parts are too high [D]:** USB 16.0 mm and RJ45 13.5 mm (just at the limit). All others are low: pin header 8.5 mm, audio 6.0 mm, camera and display connectors 5.5 mm, USB-C 3.2 mm, HDMI 3.0 mm, processor 2.4 mm ([list](https://xemstudio.com/objects/raspberry-pi-4-b/)).
- **Solution: a cut-out in the card** at the rear edge, 54.4 mm wide and 22.5 mm deep (Jens had suggested a cut-out in the card before). *Corrected by the [trial layout](#result-of-c6-the-trial-layout) on 2027-01-01: 58 × 28 mm of the earlier plan would have reached the fixing holes of the Raspberry Pi.* The Raspberry Pi is plugged upside down onto the card with its normal 40-pin header; USB and RJ45 reach down into the cut-out and stand a few millimetres behind the panel.
- **Heights above the ZVE [C]**, with the measured panel of the ZVE:

| Part | From | To |
|---|---|---|
| Parts of the ZVE | 0 | at most 13.5 |
| Panel of the ZVE (slot 3) | −3.8 | 16.0–16.5, measured |
| Panel of the new card (slot 4) | about 16.5 | 36.5 |
| USB sockets, reaching down | 31.3 | 15.3 |
| RJ45, reaching down | 31.3 | 17.8 |
| New card, upper side | | 20.3 |
| New card, lower side (1.6 mm thick) | 18.7 | |
| Solder pins and screw heads below it, 1–2.5 mm | 18.7 | 16.2–17.7 |
| Header: socket 8.5, pins of the Raspberry Pi 2.5 | 20.3 | 31.3 |
| Board of the Raspberry Pi | 31.3 | 32.9 |
| Its solder pins, shortened from about 2 to 1 mm | 32.9 | 33.9 |
| Its microSD socket on the back, estimated | 32.9 | 34.4 |
| Second memory chip on the back, only on some boards of revision 1.5, estimated | 32.9 | 33.9 |
| Solder pins of the KES (measured: below 3 mm) | 36 | |

  So there are **1.8 mm to the parts of the ZVE** and **2.1 mm to the KES**, only about 1.6 mm at the microSD socket. A foil between Raspberry Pi and KES is planned in any case.
- **Lower side of the new card** ([review](review.md), point 8) [C]: the bent edge of the ZVE panel is connected to GND and ends at 16.0–16.5 mm, so solder pins of the usual length at the rear edge could touch it. Therefore: no pins below in the first 5 mm behind the panel, all other pins near the panel cut to 1 mm (measuring header, handle feet, brackets) or covered with an insulating foil. The counter board shows it in D3.
- **Measurements of Jens (2026-12-27) [M], accuracy 0.5 mm:** upper edge of the ZVE panel 16.0 mm above the board on the left and 16.5 mm on the right (the middle cannot be measured); white resistor network 3 mm below this edge, so 13.0–13.5 mm high; metal collar of the Centronics connector 4.5 mm below the edge; solder pins of the ZVE at most 3 mm.
  The KES has solder pins below 3 mm, too (measured on 2026-12-30, row 8), which gives the 36 mm of the table.
- **Panel closed at the bottom, two USB ports (proposal).** The bent upper edge of the ZVE panel reaches 5.0 mm inwards, measured from its outer side (Jens, 2026-12-30 [M]). The sockets stand behind it, so about 5.5 mm behind the outer side of the panel. This is true for RJ45, too: it is high enough above the edge, but its front is in one line with the USB sockets.
  Only RJ45 and the two USB ports on the side of the KES get openings, larger than the plugs: about 17 × 16 mm for RJ45 and 35 × 12 mm for USB. Below the USB opening 6.5 mm of the panel remain, below RJ45 about 2 mm, above both 1.5 mm. A printer plug on the Centronics connector does not touch the USB plugs.
- **RJ45 plug behind the panel** (question of Jens, 2026-12-27). The latch of a plug reaches [12.0–13.2 mm](https://www.ieee802.org/3/minutes/jul03/2003-066a_IEEE802-3_Liaison_rev1_att2.pdf) behind the edge where it locks in the socket. About 9–11 mm of it should stick out of the socket [C, estimate], so about 5 mm out of the panel. A user of a case with [about 3 mm](https://forums.pimoroni.com/t/considering-the-coupe-for-pi3-issues-with-ethernet-spring-clip/2147) has no problem with it.
  Sockets of this type are made with the [latch towards the board](https://www.taoglas.com/datasheets/TMJG4926HENL.pdf). If this is true for the Raspberry Pi 4B, the latch points up to the KES, whose panel has no connectors. To be checked: the network cable that will be used, plugged into any device; at least 8 mm of the latch must stick out, and the boot may be 16 × 15 mm at most (row 12).
- **The panel of the ZVE is not filed.** Jens has offered this. The bent edge would have to be removed completely on a width of about 40 mm, which changes an original part for good, and the measurements do not need it.
- **Open at the bottom, four USB ports (alternative):** the sockets stand flush with the outer side of the panel and must be above the edge of the ZVE panel. Between this edge (16.5) and the KES (36) are 19.5 mm, the Raspberry Pi needs 18.6 mm. With the best spacer only about 0.5 mm remain on each side.
  That is as much as the error of the measurement, and cards bend and have some play in the guide rails. Therefore this variant is not recommended any more. The choice stays open (question 1).
- **Consequence for fitting and removing:** the USB sockets end 0.7–1.2 mm below the upper edge of the ZVE panel. So the new card goes in first and comes out last; it cannot be pulled out alone while the ZVE is in its slot. ZVE and new card leave the machine together anyway.

![Sockets of the Raspberry Pi with plugs, between the panels of slots 3 and 5](pics/pi4-plugs.svg)

- **A lower header is not needed:** low sockets exist (such as the [Samtec SLW series](https://uk.rs-online.com/web/p/pcb-sockets/7679451P)), but the Raspberry Pi hangs upside down. Every millimetre less brings the USB sockets one millimetre closer to the ZVE, where only 1.8 mm are free. A lower header would only make sense without the USB sockets, for example with a Zero 2 W.
- **Programming and rescue without USB-C** (question of Jens, 2026-12-27). The SD card is written on a PC before it is fitted. After that Linux, emulator and FPGA are updated over the network (RJ45).
  For the rescue a USB stick at the panel starts a second system, which can write the SD card again ([USB boot](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/raspberry-pi/boot-msd.adoc)). As a last way the Raspberry Pi can also start from a server in the network.
  Writing the card directly from a PC with a USB cable works only at the [USB-C socket](https://pip-assets.raspberrypi.com/categories/685-app-notes-guides-whitepapers/documents/RP-009276-WP-1-Using%20OTG%20mode%20on%20Raspberry%20Pi%20SBCs.pdf), and only after a [permanent setting](https://github.com/raspberrypi/usbboot) of the chip. It is not needed.
- **A small boot button at the panel stays.** An earlier version of this plan searched for a USB stick first at every start (`BOOT_ORDER=0xf14`). Without a stick this costs [up to 20 s, at least 5 s](https://github.com/raspberrypi/documentation/blob/master/documentation/asciidoc/computers/raspberry-pi/eeprom-bootloader.adoc), which does not fit the wanted start time. So the normal order is the SD card first (`0xf41`), and the button on one GPIO with pull-up selects USB first (condition `[gpioN=0]` in the settings of the bootloader).
  Without the button the stick would only start if the SD card cannot be read at all, not if its Linux is damaged. The GPIO is chosen in C1.
- **Supply** over the 40-pin header; the [product brief](https://pip-assets.raspberrypi.com/categories/545-raspberry-pi-4-model-b/documents/RP-008344-DS-2-raspberry-pi-4-product-brief.pdf) allows this (5 V, at least 3 A) and names production until at least January 2034.
- **The 40-pin header keeps other ways open:** a Zero 2 W (flat, no Ethernet), or a CM4 on a bought carrier with the same header, as fallback if the Pi 4B does not fit.

Disadvantages:

- HDMI (micro) is inside the machine, reachable only with the housing open or with a short extension. It is only needed for debugging, the normal way is the web interface. Accepted by Jens (2026-12-27).
- No antenna socket. WLAN in the closed metal housing is not reliable; Ethernet or a USB WLAN stick at the panel instead.
- USB-C is inside and stays free; two USB-A sockets are at the panel instead. It must not be connected to a supply or a PC while the card supplies the Raspberry Pi over the header.
- The SD card can only be changed with the card out. Alternative: start from a USB stick.
- Only two of the four USB ports can be used if the panel is closed at the bottom. One is used by the card reader, one stays free for a rescue stick or a WLAN stick.
- The sockets are about 5.5 mm behind the outer side of the panel. Plugs are tried with the 1:1 print. The panel is fastened to the card by both handles and [two brackets](#shape-of-the-card-panel-and-socket-cable).
- The solder pins on the back of the Raspberry Pi must be shortened with a side cutter.

| Item | EUR, estimated |
|---|---|
| Socket board, connectors, cable | 40–60 |
| [Counter board](#counter-board), sample of the card with its outline | 35–55 |
| Card with cut-out, 2 of 5 fitted, 3 FPGAs | 280–380 |
| Strip of the card for the right handle (looked up) | about 9 |
| Raspberry Pi 4B with 2 GB, BerryBase 71.90 EUR (2026-12-30), with estimated shipping. The version with 1 GB (list price about 44 EUR) cannot be bought at present | 72–78 |
| Connectors, cables, small parts | 50–70 |
| Panel, [ordered](#making-the-panel) | 60–90 |
| Small FPGA board for the [link test](#link-test-accessories), with wires | 25–35 |
| Supply for the Raspberry Pi on the table, microSD card, USB stick | 25–40 |
| Supply monitoring, I²C connector | 5–10 |
| Card reader and extension | about 21 |
| Shipping of small orders (missing before 2026-12-30) | 15–30 |
| **Everything** | **about 640–880** |

The estimate with the basis of every price and the columns for the real costs is in a cost table outside of the repository. The sums here are rounded.

The first plan with test card and CM4 card would have cost about 845–1160 EUR. If the card has a fault that cannot be repaired by hand, a second run costs about 280–380 EUR. This is the risk that takes the place of the test card.

## CF card over USB instead of IDE

**Decided by Jens on 2026-12-27:** no CF slot and no IDE connector on the card, the CF card is used over USB. It began with his question whether the CF adapter makes the card larger and more expensive.

- **Principle:** the emulator must imitate the IDE controller anyway, because the DOM becomes a file. The CF card becomes the second drive of the same imitation: a block device or an image file in Linux. MUTOS sees no difference, and existing CF cards stay readable.
- **What is no longer needed on the card [C]:** about 26 lines, 2–3 level shifters, the 44-pin connector, the switched supply, and all changes at the present CF adapter.
- **FPGA pins:** with 26 more lines for the CF card the 114 pins of the FPGA would not be enough, see [FPGA pins](#fpga-pins-and-level-shifters).
- **Size and cost [C]:** the CPU connector can move to the left, so the card could be about 120 instead of 154 mm wide. For two fitted cards this saves about 30–60 EUR. The main advantage is a simpler card with fewer sources of errors.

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
- **To be checked (B5):** time for a write that is really finished on the card, and whether Linux notices every change of the card in the reader. The second test needs only the reader and any Linux computer, also an old Raspberry Pi.

### Changing the card under MUTOS

Question of Jens, 2026-12-27: can the card be changed during operation with the present driver? **Yes, the driver can stay unchanged** [C, from the [driver review](../A7100_V30IDE/docs/mutos-ide-driver.md), not tested].

- The driver still sees a DOM as master and a CF card as slave. It identifies the card again at every open, so a new card is noticed there.
- The card has no electrical connection to the DOM any more, and the emulator always gives a defined status, also without a card. The [read errors of the master](../A7100_V30IDE/docs/cf-hotplug.md#problem-2-read-errors-of-the-master) should not appear again, whatever their cause is.
- **`umount` before the card is pulled.** `hdclose` flushes the cache of the card. The emulator reports the end of this command only after the data are on the card (`fsync`).
- **Old blocks in the buffer cache** of MUTOS after a change (review, point 3) cannot be seen by the emulator. Workaround: before the next `mount`, read more blocks from the block device of the master than the cache holds. A small change in the driver would solve it.
- `/dev/cf` must not be opened while the card is mounted (review, point 2).
- **Requirement for the emulator: the time-outs of the driver are counted loops** (65535 turns, about 0.5 s at 15 MHz). On a CPU 10 to 20 times faster they end after 25–50 ms, too early for a busy card. So a status read while BSY is set must take a minimum time, for example 0.1 ms (then about 6.5 s). The driver stays unchanged.
- **How the emulator knows that the card is busy** (question of Jens, 2026-12-28): it does not ask the card. The IDE controller that MUTOS sees is a part of the emulator, so the emulator sets BSY itself when the driver writes a command, and hands the job to Linux. It clears BSY when Linux reports the job as finished. Linux gets this from the USB reader, and only the reader asks the card itself.
  - **Condition:** "finished" must mean finished on the card. So the emulator writes past the write buffer of Linux (`O_DIRECT` and `O_DSYNC`) [C]. With the buffer every write would be finished at once, and the whole waiting time would come at the end, when `hdclose` flushes the cache, perhaps longer than the time-out of the driver. B5 measures the time per write.
- **Why this still matters with a card at USB, and slow and fast cards** (Jens, 2026-12-28): the loop is in the driver of MUTOS and runs on the emulated CPU, it knows nothing of USB. What it waits for is the emulated BSY bit. This bit is set until the reader has really finished. A fast card finishes after a few polls and loses nothing. A slow card may take up to about 6.5 s instead of 25–50 ms. The same holds for the image of the DOM, if the SD card is just busy.
  The minimum time can be changed in the [settings](#settings-in-the-web-interface). B5 tests a slow and a fast card, F5 repeats it with MUTOS.

### Reader behind the housing cover

Question of Jens, 2026-12-27: does a reader fit mechanically, also with the cards in the slots, and are there angled USB plugs? **Yes, a reader with a fixed cable opposite the CF slot fits**, as far as photos can show it. A reader with a USB socket on its short side does not fit with a plug. Positions are accurate to about 3 mm; the depth is calculated from the perspective of one photo [C, estimate].

![USB card reader behind the housing cover, from the rear and in section](pics/cf-reader.svg)

- **When:** in task B5 of the [plan](#plan) Jens is reminded of the reader (his wish): first measure rows 13 and 14, check that reader and extension are still sold, then buy them.
- **Reader (recommended):** [ICY BOX IB-CR301-U3](https://www.alternate.de/ICY-BOX/IB-CR301-U3-Kartenleser/html/product/1513920), 55 × 44 × 12 mm, CF I, SD and microSD, one card at a time, aluminium housing, USB 3.0, 14.90 EUR on 2026-12-27 [D]. The product pictures show [D; sizes estimated]:
  - The fixed cable leaves opposite the CF slot, near the middle. Built in, it points downwards.
  - The CF slot is near the underside, middle of the card about 4 mm above it. With the underside towards the rear wall of the cover and thin foam tape this matches the present slit. The slots for SD and microSD are behind the cover and cannot be used.
  - A card sticks out of the reader by about 25 mm, so about 23 mm above the cover; today it is about 16 mm according to a photo. To be checked with the reader.
  - The present slit (50 × 7 mm, measured on 2026-12-30) is large enough for a card of 42.8 × 3.3 mm. With foam tape of 1 mm the card lies about 3–7 mm from the inner side of the rear wall, so the slit must be open there. The reader is pushed against the slit from the inside.
  - Not given: length of the cable. It is short, so an extension is planned, see below. CF II is stated by one shop and not by others; count on CF I only. The present cards are suitable (Jens, 2026-12-27).
- **Second choice:** [Delock 91007](https://geizhals.at/delock-multi-slot-cardreader-91007-a3552929.html), 56.6 × 43.5 × 13.2 mm, CF I and II. Its USB socket is a Mini-B on the short side. The bent edge of the large opening stands only about 2–5 mm beside it, an angled plug needs about 10 mm or more [C]. The cable would have to be soldered to its board and led out at the lower side.
- **Not suitable:** Delock 91500 is flatter (10.3 mm), but has a fixed cable of 8 cm and takes only CF I; [Transcend RDF8](https://cdn.transcend-info.com/products/images/modelpic/331/EN_RDF8_PS_1905.pdf) has 67.6 × 45 × 15.2 mm, too wide; Delock 91005 has 69 × 64 × 14 mm, too large.
- **Width:** about 62–64 mm between the bent edge of the large opening and the opening for TABL, which has no bent edge. **Height:** the reader ends about 45 mm below the upper edge of the cover, today's adapter is about 80 mm long.
- **Depth:** 19–20 mm from the rear wall of the cover to the panels (measured on 2026-12-30). The reader needs about 13 mm with foam tape; today's adapter with plug, cable and DOM needs about 18–20 mm.
- **Cards in the slots:** the reader is in front of ABG and KGS, whose panels are flat there (VIDEO and PRINT end at about 103 mm, TABL begins at about 188 mm). The KES panel has a screw at about 111 mm, below the reader.
- **Fastening:** foam tape as today, or a small holder at the two present screws of the adapter (about 118 mm / 40 mm and 176 mm / 9 mm below the upper edge). The lower screw is behind the reader and needs a flat head or is left out. Foam of the right thickness brings the CF slot in line with the slit.
- **USB plug at the Raspberry Pi: extension with a plug angled upwards.** The plug lies in front of the flat panel of the KES, and the second USB port and the network plug stay free. Example: [extension of 1 m, type A angled up/down, to type A socket](https://www.berrybase.de/easy-usb-2.0-kabel-a-stecker-900-oben-unten-gewinkelt-a-buchse-schwarz/laenge-1-00-m), 4.5 mm thick, 5.80 EUR; Delock 85185 is the same with 0.5 m. The plug of the reader and the rest of the cable stay behind the cover, in front of the flat panels of slots 3 to 5.
  The straight plug of the reader directly in the port is possible if its cable is long enough, but it sticks out about 5 cm with the bend of the cable. An angled adapter does not fit: with the plug of the reader in it, it would reach up to the plug at PRINT. A plug angled to the side would cover the second port or touch the edge of the cover.
  Soldering a cable with an angled plug into the reader is possible, but not needed: 4 wires (+5 V, D−, D+, GND) are enough for USB 2.0. Whether the aluminium housing can be opened without damage is not known.
- **Cable:** through the gap between the edge of the large opening and the panels. **The gap is only about 5 mm (±1, measured on 2026-12-30)**, the extension named above is 4.5 mm thick. So a thinner or flat extension is chosen in B5, otherwise the edge needs a notch. The plug is pulled before the cover is taken off.
- **Alternative to be tested with a Raspberry Pi 4B:** its USB-C socket inside the machine as a host ([setting](https://techoverflow.net/2021/09/14/how-to-set-raspberry-pi-4-usb-c-to-host-mode), USB 2.0), cable through an opening of the panel behind the cover. Then both ports stay free. Not verified: whether the socket supplies the reader if the Raspberry Pi is supplied over the 40-pin header.

## Tests in steps instead of a test card

Each step only starts when the one before is good. This order replaces the test card.

| Step | What is tested | What is needed |
|---|---|---|
| 1 | Speed of the emulation, start time, web interface, card reader | Raspberry Pi 4B alone on the table |
| 2 | FPGA design together with the ZVE: self test of the ROM ends with GO | simulation only |
| 3 | **Socket board and cable: the 8086 of the K2771.50 runs at the far end of the 20 cm cable, clock 4.9 MHz, ROM V2.7, SRAM card still in slot 2.** [Expected screen](#cpu-for-the-tests-8086-with-rom-v27), with the self test and SCP, not with MUTOS. Reset over `/INIT` with the push button. Levels and edges at `CLK` and `NMI`, mechanics, fitting and removing. Also outline, heights, +5 V and temperature of the Raspberry Pi in slot 4 | socket board, cable and [**counter board**](#counter-board) as a sample of the card, Raspberry Pi 4B |
| 4 | New card on the table: supplies one after the other, enable inputs High with an empty FPGA, programming of the FPGA, lines to the Raspberry Pi, [contact test](#rules-for-a-card-that-can-be-repaired) of every line | card, bench supply with current limit |
| 5 | **Card only as memory card:** the 8086 works in the CPU socket of the ZVE, at 4.9 MHz as in step 3, the SRAM card is out. Checks X1, `/XACK`, byte and word accesses, the KES, and the [reset over `/INIT`](#reset-over-init-no-wire-to-the-zve). The CPU starts before Linux is ready and finds no memory then, so in this step the card holds `/INIT` until the memory answers. Every answer must come within 10 ms, otherwise the time-out of the ZVE ends the cycle with wrong data | card in slot 4 |
| 6 | CPU emulated, self test of the ROM | CPU cable |
| 7 | SCP from floppy, then MUTOS together with the DOM as a file, then the CF card | image of the DOM (A6), card reader |

Step 1 also contains the [link test](#review-of-2026-12-28) with a small FPGA board. Step 5 separates faults of the bus from faults of the emulated CPU. The function can be switched off in the FPGA at any time, then the SRAM card and a real CPU work as before (8086 with V2.7 in the EPROMs; with V1.1 only together with the original memory cards).

### Pull the cards as rarely as possible

**Rule of Jens, 2026-12-30:** the number of times a card is pulled and plugged is kept as small as possible. The ZVE already sits rather loosely in its slot, and nobody knows how often its connectors were used. Connectors of this type (DIN 41612) are specified for about 50 to 500 cycles, depending on the class [C]; the class of these is not known. So every step that needs the ZVE outside collects all the work that can be done then. Everything at the K2771.50 (soldering, measuring, fitting of the socket board) is done on the table and needs no pull:

| Pull of the ZVE | When | Everything done in this one pull |
|---|---|---|
| before D1 | test of the CPU socket | V30IDE card out, K2771.50 with the 8086 in its [new socket](cpu-socket.md) in, test with V2.7 and the SRAM card; afterwards the V30IDE card back |
| 1 | D3 | V30IDE card out; K2771.50 with socket board and cable in, counter board with the 8086 into slot 4. Start **directly with the 8086 at the end of the cable** |
| 2 | after D3 | V30IDE card back, so that the machine can be used until the card is there |
| 3 | F2 | V30IDE card out for good; K2771.50 with the 8086 in its own socket in, new card into slot 4 |
| 4 | F3 | 8086 out, socket board and cable in |
| 5 | F7 and G5 | the new panel is mounted, for this ZVE and card come out together; in the same pull EPROMs with V2.7 out and with V1.1 in. Afterwards one start with the setting "EPROMs of the ZVE" |

- If D3 does not run, no additional pull is needed to rule out the ZVE: the same card with the same 8086 has run in its own socket before (test of the CPU socket).
- The bus cycles are recorded with the 8086 at the end of the cable, at the test points of the counter board.
- Other cards: the KES and the SRAM card are only pulled when a step needs it. X1 of slot 4 is not touched before D3.
- To use the V30IDE card again after F2, the SRAM card goes back, too, and from F5 on also the DOM.
- Before each pull Claude gives a list of everything that has to be done and measured in it.

### The ZVE for the card: K2771.50

**Decided by Jens on 2027-01-01** (his idea of 2026-12-31): the Raspberry Pi card gets a ZVE of its own, a K2771.50 out of a K8918. It has sockets for the EPROMs and is otherwise unmodified. The V30IDE card with its piggyback board, V30 and ROM V2.6 stays complete as it is and is the fallback. The hardware of K2771.10 and K2771.50 is identical, only jumpers and firmware differ ([placement](../original/schematics/K2771.10/analysis/chip-placement.md)). New card, FPGA and socket board do not change.

| Topic | With the K2771.50 |
|---|---|
| Original state | nothing to undo. Only a CPU socket is soldered in, before D1. After that nothing is soldered any more |
| EPROMs | V2.7 until F6, V1.1 from G5 on |
| CPU in D3 and F2 | the original 8086 with ROM V2.7. Exactly this combination ran on 2026-12-31, still in its own place [M] |
| 8284, CN1 | the 8284 is in place, no bridge and no resistor at CN1 |
| Way back during the project | exchange the ZVE. From F2 on also the SRAM card, from F5 on also the DOM |
| Measuring and fitting | on the table, at any time |

**State and next steps**

1. **Card tested unchanged, passed** [M]: in slot 3 with its original 8086, V2.7 and the SRAM card all lines of the ACT are GO (4.91 MHz, 992K), SCP starts (2026-12-31); also with one and three OPS cards and the ABS (2027-01-01). Its jumpers are the factory setting of the A7100, only X701–X702 (shield of the current loop) is missing.
2. **CPU socket: fitted on 2027-01-02, all 40 contacts have continuity, [all tests in the machine are good](cpu-socket.md#test-in-the-machine).** Jens replaced the soldered 8086 (AMD P8086-2) by a precision socket with round contacts and a pitch of 2.54 mm, the same kind as on the V30IDE card, with a Siemens SAB 8086-P in it, and tested again with V2.7. [Steps, continuity of all 40 contacts, measurements](cpu-socket.md). This was the largest risk of this way, because the board has inner layers and pads at 2.5 mm. If it fails, the [V30IDE card](#if-the-v30ide-card-must-be-used-after-all) can still be used.
3. **Electrolytic capacitors** (1988): replaced on the V30IDE card. If they are replaced here, then in the same soldering session.
4. **Measure this card before D1:** rows 4, 5, 7, 19 and 20 of the [list](#to-be-measured-before-the-design) were measured on the V30IDE card. On the photos the electrolytic capacitors are larger and lie or stand differently, so the heights below the Raspberry Pi and on the way of the cable can differ.
5. **IDE LED:** the wire at X1:C11 of slot 3 is needed by the V30IDE card, the one of slot 4 by the new card. Proposal: connect C11 of both slots, then no wire has to be moved when the ZVE is exchanged [C]. An unmodified ZVE has no connection there.

### CPU for the tests: 8086 with ROM V2.7

D3 and F2 use the 8086 of the K2771.50 and ROM V2.7 in its EPROMs, at 4.9 MHz, with 992K.

- **Expected screen:** the same as in the [first test of V2.7](../A7100_V30IDE/rom/v30ide/README.md#first-test-of-v27): all lines GO, CPU `8086` with 4.91 or 4.92 MHz, RAM 992K, `CLOCK SWITCH` and `IDE` show `-` and `NOT FITTED` without a NOGO. `NO DEVICE IS READY` is a NOGO only if no floppy is ready.
- SCP starts from the patched disk; the unpatched one hangs with 992K, as known.
- **No MUTOS in D3 and F2.** Its root and swap are on the DOM, and there is no IDE interface. MUTOS comes back in F5, together with the image of the DOM.
- **Other combinations do not work** [S]: V1.1 does not accept 992K (`Bad RAM`), V2.6 stops with an 8086, and V1.1 with a V30 leaves the screen dark at 4.9 MHz, because the first test of the PIC only passes below 3.76 MHz.
- **The 8086 is the harder test for the cable** than the V30: it is an NMOS chip with weaker outputs, and it needs at least 3.9 V High at `CLK`, of which the 8284 guarantees 4.0 V [D]. Every 8086 is made for at least 5 MHz. The levels at the end of the cable are measured in D3.
- After G5 the ZVE without the new card is an original one: 8086, V1.1 and the original memory cards (at most 768K with parity registers). V1.1 reports an error with the SRAM card at 992K.

### If the V30IDE card must be used after all

Only if the CPU socket of the K2771.50 fails and no other ZVE is there. Condensed from the plan of 2026-12-30:

- V30, because ROM V2.6 needs it. Piggyback board out, 8284 into DLBG, pins 7 and 8 of CN1 (`/LBADROUT`, `/LBADDRIN`) bridged, 10 kohm from pin 4 (`SELCLK`) to pin 3 (+5 V), because PA4 of the 8255 is open without the board. Expected: everything GO except the second CPU line (`? ? . . .`, `STAYING AT 4.92 MHz`) and `IDE`, both NOGO.
- The V30 with the 8284 was never tried. It gets [at least 69.8 ns High](https://faculty.kfupm.edu.sa/COE/shazli/coe305/8284.pdf) at `CLK` [D] and should run [C]. If not: a D71011 with its own crystal of 9.8304 MHz on an adapter socket in DLBG (divides by 2; same pins and functions as the 8284A, crystal from 8 to 20 MHz [D]).
- At the end the modification is undone by soldering ([list of changes](../A7100_V30IDE/docs/zve-changes.md)), and the EPROMs are changed.

### Image of the DOM

Found by the [critical review](review.md), point 7: the plan did not say how the DOM (125 MiB) becomes a file. **Jens already has a copy of the DOM (2026-12-30), so nothing has to be built or bought for it.** The copy floppy proposed at first and the USB adapter for 44-pin IDE are dropped.

It is an image of the whole drive (Jens, 2026-12-30), as needed for the image file: 131,072,000 bytes, 256,000 sectors, with a partition table of three partitions. **MUTOS starts from it in the simulation** at 15 MHz, and its programs work (2026-12-30). The copy was made on 2025-12-23, so everything newer on the DOM is missing in it: good for A3, but not for F4.

The image contains MUTOS, so it stays out of the repository. It is needed for A3 (`emu.c` with MUTOS) and for F4. Before F4, after the last start of MUTOS from the DOM, the copy is made once more, so that no newer data are missing.

## Layers, layout and cost

- **Socket board and counter board: 2 layers. Card: 4 layers** (signal, GND, supply, signal). The original ZVE has 6.
- **Can Claude design it? With limits.** Schematic, pin lists and FPGA logic can be checked by program and in the simulation of the ZVE. The card has no fast pairs, because HDMI, Ethernet and USB stay on the Raspberry Pi.
  Not verifiable without hardware: noise, heat and the mechanical fit. So nobody can promise that the first board is right. Protection: the tests in steps, 1:1 model, two independent checks (E4, E7), a **trial layout** directly after C1 (accepted by Jens on 2026-12-28), and a review before the order by a colleague of Jens with experience in analog RF design. The card is not ordered without this review.
- **What the simulation covers** (question of Jens, 2026-12-28): the simulation of phase C contains the logic of the ZVE, of the other cards and of the FPGA, with the delays of the chips. **It contains no board layout.** Lengths of tracks, crosstalk, GND and supply do not appear in it. The layout is made afterwards in KiCad (C6 provisional, E6 final). How it is covered:
  - **Wiring:** in E4 and E7 the netlist is exported from KiCad and put into the simulation, as it was done with the ZVE ([`gen_verilog.py`](../original/sim/README.md)). Exchanged or missing lines of the real schematic then show up in the self test. New since this question, not planned before.
  - **Lengths:** a track of 100 mm delays by about 0.7 ns. That does not matter for the bus with 203 ns per clock. For the link to the Raspberry Pi the lengths are taken from the finished layout and added in the timing check.
  - **Noise, GND, heat:** calculated roughly (`cable-noise.py`, `probe-noise.py`), then review by the colleague with RF experience and measurements in D3 and F1.
- **Honest estimate** (question of Jens, 2026-12-28, gut feeling, not calculated): FPGA logic and timing about 90 %, if the link test succeeds; first card runs with at most small wire corrections: about 60–70 %, with the changes of the [second review](#second-review-of-2026-12-28-the-expensive-card) about 70–80 %. Weak points are placement, routing of GND, noise and heat.
- **Number of boards** (question of Jens, 2026-12-27: a single, partly fitted board at a low price?). One fitted card is possible at [AISLER](https://aisler.net/products/assembly) (bare boards: sets of 3) and [Eurocircuits](https://www.eurocircuits.com/services/pcb-assembly-capabilities/). JLCPCB makes 5 boards and fits [at least 2 of them](https://deltaproto.com/pcb-assembly-netherlands-compared).
  Bare boards for comparison (4 layers, 100 × 80 mm, same source, October 2026): JLCPCB 25.50 USD for 5, AISLER 45.26 EUR without VAT for 3, Eurocircuits 168.08 EUR for 2. Parts and set-up cost more than the boards, so one card is probably not cheaper than two of five [C].
  Proposal: JLCPCB, 2 of 5 fitted, SMD parts only, which also gives a spare card. Compared again with the parts list (E8).
- **Cost:** see the table under [Raspberry Pi 4B on the final card](#raspberry-pi-4b-on-the-final-card). Basis for the fitted card: a manufacturer names [281 USD](https://jlcpcb.com/blog/reduce-pcb-assembly-cost-prototype) for two fitted boards of 140 × 75 mm with 4 layers and 75 types of parts, without shipping. The card here is larger and has fewer types of parts, but an expensive FPGA (35.87 EUR in the [parts service](#delivery-of-the-fpga), 2026-12-28). The calculation from single prices in the [second review](#are-there-cheaper-or-safer-ways) gives about 340 EUR with VAT and a third FPGA as a reserve. Exact prices need the parts list.
- **Prices of the bare boards, looked up by Jens at JLCPCB on 2026-12-28** (5 pieces, 160 × 234 mm, 1.6 mm): sample of the card with 2 layers, OSP 20.63 EUR; card with 4 layers, ENIG 64.40 EUR (of this ENIG 19.51 and engineering fee 23.33); shipping by UPS 28.18 EUR each. Whether VAT is included is not known.
  The card with strip, parts and assembly is now about 370–380 EUR [C], inside the 290–390 EUR of the table for card and strip together. The sample costs 35–55 EUR only if it is ordered together with the socket board; alone 60–70 EUR [C]. The price of the assembly needs Gerber data, so it is asked for with the files of the trial layout (C6, done on 2027-01-01): [what to upload](trial-layout/README.md#a-price-at-jlcpcb).
- **Small SMD parts** (question of Jens, 2026-12-28: can JLCPCB also supply and solder them, and is that expensive?): yes, this is planned and in the estimate. JLCPCB charges mainly for the number of different parts, 1.53 USD each, and only 0.0016 USD per solder joint; set-up and stencil are about 34 USD once ([price list](https://jlcpcb.com/help/article/pcb-assembly-price)) [D]. Resistors and capacitors are about 25–30 USD of the 84 USD for two cards [C]. Rule for E1 to E3: as few different values as possible, from the stock of basic parts.

## To be measured before the design

**No board is designed or ordered before its rows of this list are complete** (Jens, 2026-12-27: measure everything again exactly before building): rows 4, 5, 7, 8, 17, 19 and 20 for the socket board (**4, 5, 7, 19 and 20 again on the K2771.50**, on the table, together with the [CPU socket](cpu-socket.md); the values below are from the V30IDE card), all rows except 13 and 14 for the card. **Checked again for completeness on 2026-12-28** (Jens wants no late surprise): rows 17–21 are new, rows 4, 11 and 12 have more points. Rows 13 and 14 belong to the card reader (B5), row 11 needs the Raspberry Pi (B2). All positions in this document come from photos and have an error of about 2–3 mm. Tool: calliper; result to 0.1 mm where possible.

| No. | What | Used for | Value from photos or data sheets |
|---|---|---|---|
| 1 | Panel, at the OPS panel of slot 4: length, height, distance and diameter of the screws, thickness, material (magnet), depth of the bent edges, position of the hole in the middle, openings for the feet of the handles, position and diameter of their screws, distance to the board | panel | **Measured on 2026-12-30:** 262 × 19.9 mm, 0.95 mm thick, not magnetic (so probably aluminium), screws 255 mm apart, M2.5 (2.42 mm at the thread, 2.0 mm behind it), captive; bent edges 4.6 mm (bottom) and 4.8 mm (top), measured from the outer side, only about 2.5 mm on the last 12 mm at both ends. From photos, ±0.5 mm: screws 3.5 mm from the end and 7.4 mm above the lower edge; openings for the feet of the handles with their centre 18 mm from the end and 7.7 mm above the lower edge, about 12 mm across; hole of 2.7 mm, 110 mm from the left end and 7 mm above the lower edge; hole in the foot of the handle about 21 mm from the end and 8.5 mm behind the outer side. A contact spring at each screw connects the panel to the frame |
| 2 | Opening of the closed housing at slot 4: left and right edge, height | connectors | 39–112 mm. **Measured on 2026-12-30:** 71 mm wide; its right edge is about 1.5 mm to the right of the hole in the OPS panel, so about 40–111 mm from the left end (position from a photo, ±1 mm). RJ45 and USB (48–102 mm) fit |
| 4 | CPU socket: first to last contact of one row, distance of the rows, height above the board, distance to the right edge of the card and to the panel. **Kind of contact: round (turned) or flat springs.** Continuity of all 40 contacts to the ZVE | socket board | pitch 2.54 mm (Jens), so 48.3 mm; 4.5 mm high, last pin 8.9 mm from the edge, rows 31 and 46 mm behind the panel. **Measured on 2026-12-30:** last pin 9 mm from the edge; front row 35 mm behind the outer side of the panel, so the rear row about 50 mm (board edge 5.5 mm behind the outer side, as at the KES); top of the V30 in its socket 10 mm above the board. **Again on the K2771.50**, where the socket will be one with round contacts: all of it, height of the socket alone, [continuity](cpu-socket.md#continuity) **Measured on the K2771.50 on 2027-01-02:** middle of contact 1 to the right edge 8.3 mm (corrected value, [compared](#result-of-the-measurements-at-the-k277150)); front row 35.5 mm behind the outer side of the panel; empty socket 4.5 mm, top of the 8086 in it 9.7 mm; all 40 contacts have continuity |
| 5 | Heights around the CPU socket: keyboard connector, wire-wrap pins with wires, optocouplers, capacitors, EPROMs in their sockets. Also the highest part between 40 and 105 mm from the left edge, up to 90 mm behind the panel (body of the Centronics connector, the white upright resistor networks beside it and what follows) | socket board, Raspberry Pi 4B | at most 13.5 mm; measured at the resistor network: 13.0–13.5 mm. **Measured on 2026-12-30:** plastic body of the keyboard connector at most 10 mm, Centronics connector the same by eye; wire-wrap pins with wires about 8 mm (estimated); EPROM Q259 in its socket 9 mm. **Again on the K2771.50:** its electrolytic capacitors are larger and lie differently **Measured on the K2771.50 on 2027-01-02:** keyboard connector 13.1 mm (plastic directly at the panel), its bare pins at most 9 mm; area 40–105 mm: 12 mm (electrolytic capacitor) |
| 6 | Panel of the ZVE: upper edge above the component side of the board, and how far its bent upper edge reaches into the machine, from the outer side | Raspberry Pi 4B | measured: 16.0 mm on the left, 16.5 mm on the right (±0.5); bent edge about 4 mm (roughly). **Measured on 2026-12-30:** bent edge 5.0 mm from the outer side. So the sockets of the Raspberry Pi begin about 5.5 mm behind the outer side, 1 mm more than before (drawings corrected) |
| 7 | Guide rails of slot 4: inner edge left and right, height | socket board, card | right rail begins 2–3 mm inside of the card edge. **Measured on 2026-12-30:** about 235 mm between the rails (±2 mm, hard to reach), fits a standard board of 233.35 mm. **Again on the K2771.50:** only the width of the board **2027-01-02:** width unchanged |
| 8 | Longest solder pin or wire on the solder side of the KES, measured from its board; same area as in row 5 and above the CPU socket. With the closed panel up to about 4.5 mm fit | plug, card | at most 3 mm; measured at the ZVE: at most 3 mm. **Measured on 2026-12-30 at the KES:** everything below 3 mm, the longest are the legs of the crystal with 2.5 mm |
| 9 | X1: position to the left edge of the card and to the panel; depth of the card | card | 160 mm. **Measured on 2026-12-30 at the KES** (ruler): width 233 mm; outer side of the panel to the board edge behind it 5.5 mm; X1 begins 3 mm from the left board edge (flange), its body 6 mm; X1 reaches 7 mm over the rear board edge. Depth of the board 160 mm |
| 11 | Raspberry Pi 4B, as soon as one is there (task B2, before the card is designed): height of the USB sockets above the board, position of the two ports, longest solder pin, microSD socket and, if fitted, second memory chip on the back, side of the latch of the RJ45 socket, front of the RJ45 and USB sockets in front of the board; height and position of the processor, mounting holes | Raspberry Pi 4B, heatsink | 16.0 mm, about 2 mm |
| 12 | Network cable, plugged into any device: how far the latch sticks out of the socket, size of the boot. Thickness of the USB plugs that are used, at most 8 mm fit | Raspberry Pi 4B, panel | at least 8 mm needed; boot at most 16 × 15 mm |
| 13 | Slit for the CF card: width, height, distance from the rear wall of the cover; inside of the cover: distance from the bent edge of the large opening to the opening for TABL and to the left end of the slit | USB card reader | slit about 53 mm wide, 1–8 mm from the wall, at least 3–7 mm needed; 62–64 mm between edge and opening. **Measured on 2026-12-30:** slit 50 × 7 mm, begins 2–3 mm from the wall (hard to measure), so it is open from about 2.5 to 9.5 mm and need not be changed; about 61–62 mm between edge and opening (from a photo with a ruler, ±2 mm) |
| 14 | Free depth behind the cover: put a ball of modelling clay on the panel of the KGS and one on the edge of the large opening, screw the cover on, measure the thickness. Easier (2026-12-30): with the cover closed measure with the depth gauge through the openings for TABL and for the keyboard to the panel, minus the thickness of the cover | USB card reader and its cable | at the KGS at least 16 mm, at the edge at least 5 mm. **Measured on 2026-12-30:** 21 mm from the outer side of the cover to the panel of the KGS, cover 0.9 mm thick, so 20 mm free. The edge of the large opening is bent inwards by 15.2 mm (from the outer side), so **only about 5 mm (±1) remain between it and the panels**. The reader fits (about 13 mm, also over the flat cable of the front board), but the extension of 4.5 mm is almost too thick |
| 15 | +5 V on X1 (a11 against b13) with all cards running, at a card beside slot 4, best also at slot 4 itself; with the oscilloscope during a floppy access | supply of the Raspberry Pi | 5.0 V; at least 4.85 V needed |
| 16 | Ground clips of the oscilloscope probes: width and thickness with insulation | pitch of the two GND loops, length of the slot in the panel | 10 mm pitch planned, estimated |
| 17 | **Distance of the slots:** component side of the ZVE to component side of the KES, front and rear; thickness of the boards | all heights in this plan are calculated with it | 2 × 20.32 = 40.64 mm. **Measured on 2026-12-30** between the screws of the panels of ZVE and KES, with a ruler: 40 mm left, 41 mm right, so it fits; boards 1.60 mm thick |
| 18 | **Free depth behind the housing cover at slot 4**, between 112 and 205 mm from the left edge (modelling clay as in row 14) | pins of the measuring header, GND loops, screws of the bracket: they must not touch the closed cover | 20–23 mm estimated at the KGS. **Measured on 2026-12-30** at slot 4, beside the edge of the large opening: 20 mm from the outer side, so 19 mm free |
| 19 | **Way of the CPU cable:** highest part of the ZVE between the CPU socket and the backplane, free room beside slot 4 there, distance from the socket to the plug of the backplane | length and loop of the cable, position of its connector on the card | **Measured on 2026-12-30:** EPROMs 9 mm, electrolytic capacitor at the rear corner beside X1 6 mm, so nothing above 10 mm on this way. The distance follows from the depth of the board (160 mm) and the position of the rows (row 4). **Again on the K2771.50:** electrolytic capacitors, and all parts below the [new right area of the card](#full-right-side-behind-the-cpu-socket) (at most 13.5 mm). In addition, when the cards are out anyway: how far the connector X2 of slot 4 on the backplane reaches forward, compared with X1 **Measured on the K2771.50 on 2027-01-02:** EPROMs 9 mm, electrolytic capacitor at the rear right 11 mm. The same capacitor is the highest part below the new right area (confirmed by Jens) |
| 20 | **GND pin near the CPU:** which of the wire-wrap pins with GND (X725, X726, X733, X736, X925, X723) is nearest, its free length and thickness; check with the ohmmeter | additional GND wire of the socket board | at least 5 mm free, 0.6–1 mm thick. **Measured on 2026-12-30:** X701, X703 and X709 have continuity to GND. They are in the row directly in front of the CPU (X701, X703, X706, X709, X712 counted from the right card edge), so number 1, 2 and 4. **X701 carries no wire, so its full length is free**: this pin is used. The pins are rectangular, about 0.4 × 0.6 mm; a wrapped wire fits, a plug for 0.64 mm square pins could be loose [C]. **Again on the K2771.50:** X701–X702 is not connected there, so X701 should be free, too **Measured on the K2771.50 on 2027-01-02:** X701 is GND and carries no wire |
| 21 | **X1 at slot 4, machine switched off, ohmmeter:** c11 is free, c10 (`/INIT`) and the GND and +5 V contacts are connected to slot 3, a3 and a4 (priority chain) | card, IDE LED | as in the manual. **Not possible by hand** (2026-12-30: the sockets of the backplane cannot be reached). Moved to D3: the counter board sits in slot 4 and brings the contacts to the front; this is before the card is ordered |

Rows 3 and 10 (CF cable, CF adapter) are dropped since the CF card is used over USB. The leads of the logic analyser on a 2.54 mm header are tried, they fit.

Afterwards the outlines are printed 1:1 and fitted, and the model of the socket board is tried in the machine.

### Result of the measurements at the K2771.50

Measured by Jens on 2027-01-02 (rows 4, 5, 7, 19 and 20 above), compared with the plan and with photos of the card. **Everything fits. The pins of the socket board move by about 0.6 mm to the right and 1 mm towards the panel compared with the drawings.**

| Place | Measured | Limit or plan | Result |
|---|---|---|---|
| Keyboard connector | 13.1 mm | 13.5 mm; lower side of the card 18.7 mm, its solder pins and screws down to about 16.2 mm | fits, about 3 mm free. The socket board does not reach over it [C] |
| Capacitor beside the Centronics connector, about 85–97 mm from the left edge of the board (photo) | 12 mm | lower side of the USB sockets 15.3 mm | fits, 3.3 mm free |
| White resistor networks | not measured again | 13.0–13.5 mm on the V30IDE card | about 2–28 mm from the left edge of the board (photo), so not below the Raspberry Pi and outside of the asked area. Above them is only the card, about 2.5 mm free below its solder pins |
| Capacitor at the rear right | 11 mm | 13.5 mm | fits, about 5 mm below the solder pins of the card |
| Empty socket, 8086 in it | 4.5 and 9.7 mm | 4.5 and 10 mm | as planned, so the heights of the socket board stay |
| Front row to the outer side of the panel | 35.5 mm | 35 mm on the V30IDE card | with 5.5 mm from the outer side to the edge of the board the row is 30 mm behind this edge; the drawings have 31 mm |
| Contact 1 to the right edge | 8.3 mm (corrected by Jens, before 7 and 8 mm) | 7.9–8.3 mm expected from a photo, 9 mm on the V30IDE card | fits; the drawings have 8.9 mm |

- **Contact 1:** both cards have the same board. The solder side photo of a K2771.50 (`original/pics`) gives about 8.3 mm for the pad of pin 1. The socket with 2.54 mm pitch is 0.76 mm longer than the row of pads, so contact 1 lies between 0 and 0.4 mm further out (flush with pad 1 or centred): **7.9–8.3 mm expected [C]**. The final value of 8.3 mm fits to this, the first one of 7 mm did not.
- **Effect:** only about 2 mm are free between socket board and guide rail. The outline of the socket board and the notch stay where they are, the pins of the socket board move: about 0.6 mm to the right and about 1 mm towards the panel. The hole for the pull strap near contact 1 has to be placed again. This is done in D1; the cardboard model (D2) checks it in the machine.
- **CPU:** the soldered AMD P8086-2 (8 MHz) was destroyed when it was taken out, as planned. Now a Siemens SAB 8086-P is in the socket, the type for 5 MHz. The machine runs at 4.91 MHz, which is inside the limit.
- **Test in the machine: good** ([results](cpu-socket.md#test-in-the-machine)). So the K2771.50 is ready for the socket board.

## Open questions

Answered by Jens on 2026-12-27: the card goes into slot 4. KES and Gotek stay in use. The CF card must be changeable during operation and is used over USB, without a CF slot on the card. The DOM is removed. The SRAM card shall go. MachXO2 instead of a classic CPLD. One card with the Raspberry Pi 4B and no test card; a second production run is accepted as the risk. A network cable is enough, no WLAN. ROM V2.6 stays in the sockets, V1.1 is a file in Linux (changed on 2026-12-31). On 2026-12-28: security updates run automatically; `RUN` stays as bright as today; the panel is ordered, the OPS panel stays original; the card has the strip for the right handle, which costs only about 9 EUR (looked up on 2026-12-28), so the aluminium angle is not needed; the counter board is a [sample of the card](#counter-board). The Raspberry Pi 4B is bought after the rough planning is finished, not before. 8284, 74S08, V30, 8086 and a logic analyser with 40 channels are there. On 2027-01-01: the card gets the [K2771.50](#the-zve-for-the-card-k277150) as its ZVE.

No question is open for the rough planning. The [measurements](#to-be-measured-before-the-design) are part of phase A.

| No. | Question | Proposal |
|---|---|---|
| 1 | For later, in task E5 (Jens, 2026-12-27): lower edge of the panel [open below the USB sockets](#raspberry-pi-4b-on-the-final-card) with four USB ports, or closed with two? | closed with two ports; open leaves only about 0.5 mm on each side |

## Plan

Each task fits into one thread. After each phase Jens decides about the next one. FPGA, schematic, layout and debugging: high effort; documentation and small programs: medium. **No phase is started without the word of Jens.** Plan accepted on 2026-12-30, phase R finished on the same day; phase A released by Jens on the same day (without any purchase). **On 2027-01-01 he approved A2 and released C1 to C5 and B1, later also C6**, all done on the same day. **On 2027-01-02 he released B2 with the purchase of the Raspberry Pi 4B and its accessories;** B3 to B6, phase D and all other purchases are not released. **All orders are placed by Jens himself** (rule of 2026-12-28); Claude only prepares parts lists and production data. Estimate and actual costs are kept in one table outside of the repository, where Jens enters his purchases.

| Phase | Tasks | Condition for the next phase |
|---|---|---|
| **R Critical review** (wish of Jens, 2026-12-30), before anything begins | R1 requirements: every requirement and every decision has a task and a test · R2 **every state of the machine during the project as a complete machine**: which CPU, clock, ROM, memory, IDE, jumpers and cards, and what the self test must show; simulated where possible · R3 electrical: signals, levels, supplies, power-up order, with the data sheet of every chip open · R4 mechanics and list of measurements · R5 parts: in stock, lead time, price, compared with the cost table · R6 order of the tasks, what can be repaired, way back at every point | **finished on 2026-12-30**, [11 findings](review.md), all worked in; phase A released by Jens on the same day |
| **A Basics** | A1 **(approved on 2026-12-30)** [requirements](requirements.md) · A2 **(approved on 2027-01-01)** [signals and bus cycles](bus-cycles.md) at the socket at 4.9 MHz · A3 **(done on 2026-12-30, [result](#result-of-a3-times-and-rules))** access of the KES to the RAM of the Raspberry Pi: times, rules against a deadlock, checked in `emu.c` with SCP and MUTOS (`emu.c` can write to IDE devices since 2026-12-30, MUTOS runs from the image of the DOM), and with the program in the EPROMs of the KES · A4 **(approved on 2026-12-30)** [ports, memory and interrupts](interfaces.md), [settings](#settings-in-the-web-interface) with the choice "ROM V1.1"; also timer and PIC · A5 [list of measurements](#to-be-measured-before-the-design) filled in by Jens · A6 **(done on 2026-12-30, only the RESET key is open)** [image of the DOM](#image-of-the-dom) (copy exists); reference values of the machine as it is today, at 15 MHz: RUN LED, times, voltages · A7 dropped on 2027-01-01 (it was the V30 with the 8284) | design, KES solution and connectors are fixed |
| **B Raspberry Pi alone** | B1 **(released and done on 2027-01-01, [result](emulator/README.md#tests))** V30 core out of `emu.c` with counted clocks and a brake and an interface for debugger and console, tests with the recorded data of a V20 · B2 **(released on 2027-01-02, [programs and procedure](emulator/bench/README.md) ready)** Raspberry Pi 4B bought and measured (row 11), speed, pauses of Linux, GPIO registers and temperature · B3 Linux: read-only with two system areas, start time, clean and hard switching off (50 times) · B4 web interface, first version, with [switching off and reset](#switching-on-off-and-reset) · B5 IDE controller with images; **reminder: measure rows 13 and 14, buy the [card reader](#reader-behind-the-housing-cover) with extension**, test of changing cards · B6 [link test](#link-test-accessories) between Raspberry Pi and a small FPGA board with its own supply, protocol from C1, also what happens to the lines while Linux restarts; Raspberry Pi 1B as JTAG tool | it is fast enough and fits, the link works |
| **C FPGA in the simulation** | C1 to C5 **(released and done on 2027-01-01, [result](#result-of-c1-to-c5-the-fpga-in-the-simulation))** · C1 final pin list with at least 8 free pins, protocol between Raspberry Pi and FPGA with registration of the emulator, behaviour of bank 1 without supply, stock of FPGA and level shifters · C2 read, write, READY, reset, data from before the clock edge, `/BHE` Low to the end of the cycle · C3 interrupts, HALT, NMI, minimum distances, [HALT status and dummy fetch for the RUN LED](#run-led-as-bright-as-today) · C4 memory card on X1 with bytes and words, I/O answers, `/INT` lines, KES together with CPU accesses · C5 everything in the ZVE simulation, design also tried in the MachXO2-4000 · C6 **(released and done on 2027-01-01, [result](#result-of-c6-the-trial-layout))** trial layout of the card, placed and routed provisionally, to see whether it is feasible, before the socket board is ordered; its Gerber data give the first real price of the assembly (looked up by Jens) | self test ends with GO in the simulation |
| **D Socket board** | D1 schematic and layout of socket board and [counter board](#counter-board) (sample of the card, with the mechanics of E5, protection of the Raspberry Pi, push button for `/INIT`, measuring header), [order of the wires](#cpu-cable-type-reflections-crosstalk) · D2 model of cardboard or from a 3D printer, independent check, order by Jens · D3 [K2771.50](#the-zve-for-the-card-k277150) in place of the V30IDE card, everything in [one pull](#pull-the-cards-as-rarely-as-possible), its [8086 at the end of the cable](#cpu-for-the-tests-8086-with-rom-v27); bus cycles recorded with the logic analyser, ROM V2.7 and SRAM card, self test and SCP, reset with the push button, reference measurement of levels and edges, mechanics, +5 V and temperature of the Raspberry Pi in slot 4 | the machine runs with the CPU at the end of the cable |
| **E Card** | E1 to E3 follow the [rules for a card that can be repaired](#rules-for-a-card-that-can-be-repaired) · E1 schematic: supply, fuse, power-up order, supply of bank 1 · E2 schematic: FPGA, level shifters, X1 with bridge `/BPRN`–`/BPRO`, slow lines and reserve pads, CPU cable · E3 schematic: Raspberry Pi, LED, reset over `/INIT`, clock chip, supply monitoring, I²C connector, headers, measuring header with buffers · E4 independent check of the schematic against the pin list and the SRAM card, netlist from KiCad in the simulation · E5 mechanics: outline, cut-out, panel, brackets, heatsink and air openings, pins on the lower side near the panel, 1:1 print fitted by Jens with the real Raspberry Pi (**before D1**, corrected after D3) · E6 layout · E7 independent check of the layout, netlist and lengths of the tracks in the simulation · E8 production data, comparison of manufacturers, order by Jens | order only if A to D are complete |
| **F Start-up** | F1 on the table: supplies, programming, lines to the Raspberry Pi, contact test of every line · F2 first the card without a configuration, with SRAM card and the 8086: it must not disturb the bus; then memory card for the 8086 in the socket of the ZVE, then for the KES, SRAM card out, self test and SCP · F3 CPU emulated, self test, RUN LED green and red as today · F4 SCP from floppy, DOM as a file · F5 MUTOS, CF card in the reader · F6 several hours of operation, temperature, measurements compared with D3 · F7 panel: pattern of cardboard at the finished card, then order by Jens | MUTOS runs for several hours |
| **G System** | G1 automatic security updates with two system areas, self-test and fallback, rescue stick, [daily states](#daily-states-of-the-disk-image) of the image · G2 [configuration](#settings-in-the-web-interface): ROM (default V2.7 as a file, also V1.1 with its values), RAM size, images, time port with the program for MUTOS · G3 clock switch and speeds, final setting · G4 web interface complete: console, debugger, bus record, voltages and temperature · G5 EPROMs with the original ROM V1.1 in, in the pull for the panel (F7), and a start with the EPROMs selected; final state of the ZVE recorded. No soldering · G6 manual | – |
| **H Tools for MUTOS** (wish of Jens, 2027-01-01) | H1 hooks in the emulator, before F3 · H2 tools for the shell, flame graphs · H3 web page with memory map and heat map in real time, after G4 · H4 fixed set of tasks, first changes of MUTOS; all in the [concept](profiling.md). **Only after F5, except H1. Not released** | – |

**Phase R** was done by a separate review with the question why the plan would fail, not whether it is right. Result: [review.md](review.md), 11 findings with their weight. Reason for it: two earlier reviews missed that ROM V2.6 stops with an 8086 (found by Jens on 2026-12-30), because they checked the parts of the plan but not each state of the machine as a whole.

The [CPU socket of the K2771.50](cpu-socket.md) and its measurements come before D1. Phases B, C and D can be done in any order, with these exceptions: B6 needs the protocol of C1, and the socket board (D2) is ordered only after the trial layout C6. B2 and E5 also come before D1, because the counter board has the outline of the card, so the order is C1, C6, E5, D1, D2, D3. The card (E) needs all of them. Possible later: 8087, emulation of timer, PIC and PPI, network for MUTOS, floppies as files.

### Later wishes

Agreed with Jens on 2027-01-01: **the core comes first** (card, emulated CPU, memory, MUTOS from the CF card). Extras are built only when MUTOS runs stable on the card (after F5). New wishes are collected here until then; nothing in this list is released. The [CPU socket](cpu-socket.md) is finished since 2027-01-02. Next step is the [measurement on a real Raspberry Pi 4B](emulator/bench/README.md) (B2), released by Jens on 2027-01-02.

| Wish | From | What has to be prepared now | When |
|---|---|---|---|
| web page with the memory map of MUTOS, heat map, in real time | 2027-01-01 | [hooks](profiling.md#hooks-the-emulator-has-to-provide-now) 1 to 5 and 7 | H3 |
| tools like `perf`, flame graphs | 2027-01-01 | the same hooks | H2 |
| [improvements of MUTOS](../A7100_V30IDE/docs/mutos-improvements.md), kernel and IDE driver | 2027-01-01 | nothing | H4 |
| [interrupt of the IDE devices](interfaces.md#interrupt-of-the-ide-devices-possible-later), whole image in the RAM of the Raspberry Pi | 2027-01-01 | hook 6; image in the RAM is checked in B5 | decision after B5, driver after F5 |
| mask of the PIC read from a copy in the emulator, for high speeds | 2027-01-01, proposal of Claude | nothing | G3 |
| 8087 | 2026-12-28 | nothing | after G |
| timer, PIC and PPI in the emulator | 2026-12-28 | [lines of X1](#lines-of-x1) and reserve pads are planned | after G |
| network for MUTOS, floppies as files | 2026-12-28 | nothing | after G |
