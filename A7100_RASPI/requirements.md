# Raspberry Pi card: requirements (task A1)

Status (2027-01-01): **first complete version, approved by Jens on 2026-12-30.** F2 changed by him on 2026-12-31 (defaults of the ROMs), M1, M9 and W5 adapted on 2027-01-01 (the card gets a [K2771.50](plan.md#the-zve-for-the-card-k277150)). Collected from the wishes and decisions of Jens since 2026-12-27 in the [plan](plan.md), sorted, and each one with a test. A change of a requirement is entered here first.
"Test" names the task of the [plan](plan.md#plan) in which it is proved.

## Function

| No. | Requirement | Fulfilled if | Test |
|---|---|---|---|
| F1 | The Raspberry Pi replaces the CPU. Emulated are a V30 and an 8086 | test data of a real V20 pass; ACT, SCP and MUTOS run | B1, F3–F5 |
| F2 | ROM: default is our V30IDE ROM (V2.7) as a file in the Raspberry Pi. The EPROMs of the ZVE hold the original V1.1, as on a ZVE without sockets. The ROM can be selected in the web interface: V2.7, EPROMs, another file | both pass the ACT; V1.1 with its [own values](interfaces.md#settings) | F3, G2, G5 |
| F3 | The clock switch stays: about 4.9 MHz and a fast clock, by program or fixed in the web interface | ROM V2.7 shows both clocks; MUTOS switches | F3, G3 |
| F4 | RAM of 128K to 896K or 992K, selectable, without the SRAM card | total memory in the ACT; KES reads and writes it | F2, F3, G2 |
| F5 | KES, AFS and the floppy station (Gotek) stay and work as today | ACT line `KES`, SCP starts from floppy, 400 KByte written and compared under MUTOS | F2–F5 |
| F6 | The DOM becomes a file. MUTOS starts from it without a change of its driver | login; image checked before and after | F5 |
| F7 | CF card in a USB reader is the second IDE drive, slow and fast types | the known cards are found, read and written | B5, F5 |
| F8 | The CF card can be changed during operation, after `umount` | change without a restart, also with an empty reader | B5, F5 |
| F9 | Serial interface, keyboard, printer port, screen and tone work as today | ACT, login over keyboard, test of the ASP | F3–F5 |
| F10 | [Ports](interfaces.md) as in the table; own functions at E130 | program that reads them all | B1, F3 |
| F11 | Time without a network: clock chip with battery, time port for MUTOS | right date after a night without voltage | F1, F5 |

## Operation

| No. | Requirement | Fulfilled if | Test |
|---|---|---|---|
| O1 | Start: the emulated CPU runs as early as possible, wish 5 s after switching on | measured in B3. No condition for going on, because no proof for the Pi 4B exists | B3 |
| O2 | Not slower than today: login of MUTOS 32 s after switching on, `dd` from the drive 1.8 MByte/s, shell loop 16–17 s | [reference values](../docs/project-notes.md) reached, except for the start time of Linux (O1) | F5, G3 |
| O3 | Web interface with the [settings](plan.md#settings-in-the-web-interface), password, only in the home network, over cable | every setting works; a wrong one can be corrected there | B4, G2, G4 |
| O4 | Switching off by `OFF`, MUTOS, web interface or button closes the images first | file system clean afterwards | B3, B4, F5 |
| O5 | The mains switch cannot damage Linux | 50 hard switch-offs in B3 without a fault of the system | B3 |
| O6 | The RESET key works as today; a reset also from the web interface, without a wire to the ZVE | self test starts again and is GO | D3, F2, G4 |
| O7 | Security updates run automatically, with a way back | an update that is broken on purpose leads back to the old area | G1 |
| O8 | Emulator, FPGA and images are changed without taking the card out | done once over the network | F1, G1 |
| O9 | Daily states of the image, can be switched, default off | going back to a state works | G1 |
| O10 | Console, debugger, bus record, voltages and temperature in the browser | used once each | G4 |

## Machine and card

| No. | Requirement | Fulfilled if | Test |
|---|---|---|---|
| M1 | The ZVE is in its original state, except the sockets for CPU and EPROMs. After the CPU socket nothing is soldered to it | no wires and cut tracks, original chips, EPROMs with V1.1 | G5 |
| M2 | One card in slot 4 with a cable to the CPU socket; supply over X1 | fits with all cards, housing closed | D3, F2 |
| M3 | `RUN` is as bright as today, green and red as today | compared on the machine, FPGA gives [HALT and fetch](plan.md#run-led-as-bright-as-today) | C3, F3 |
| M4 | IDE LED over X1:C11 of slot 4 | lights at an access | F4 |
| M5 | Panel with network, USB, boot button and 3 LEDs; the OPS panel stays original | cardboard pattern, then the panel | E5, F7 |
| M6 | Signals can be measured with all cards in place: header for 5 pods, 2 GND loops | leads fit with the machine open at the rear | D3 |
| M7 | All connectors that will be needed later are there; no line of X1 is missing | [list of lines](plan.md#lines-of-x1) checked contact by contact | E4 |
| M8 | Reserve for an emulated timer and PIC, and for the 8087 | possible with software only, see [interfaces](interfaces.md#timer-and-pic-emulated-later) | C1 |
| M9 | A fault of the Raspberry Pi or an empty FPGA never disturbs the bus | card in the machine without a configuration, SRAM card in slot 2 and the 8086 in the socket of the ZVE: ACT is GO | F2 |
| M10 | Temperature and supply are in their limits | several hours of operation, below 75 °C, +5 V at least 4.85 V | D3, F6 |

## Way of working

| No. | Requirement |
|---|---|
| W1 | Schematic and layout in the current KiCad, SMD parts are fitted by the manufacturer |
| W2 | No phase starts without the word of Jens. All orders are placed by him |
| W3 | Before the design and before the order everything is measured again |
| W4 | Cards are pulled as rarely as possible; the work of a pull is listed before |
| W5 | The machine stays usable during the project; the V30IDE card stays complete, so the present state can be restored by exchanging the ZVE (from F2 on also the SRAM card, from F5 on also the DOM) |
| W6 | Parts: in stock, short lead time, price checked before they are proposed |
| W7 | Cost and actual cost in one table outside of the repository |

## Not wanted

WLAN, display, switching on from the network, CF slot on the card, spare concept for a defective Raspberry Pi.

## Found while collecting

- **M9 had no test in the plan.** It is added to F2, as its first step.
- **O5 had no number.** 50 switch-offs are a proposal; they can be done by a timer without anybody present.
- **O1 and O2 are now separate:** the start time of Linux is added to today's 32 s and cannot be promised before B3.
