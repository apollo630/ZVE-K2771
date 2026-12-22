# Changes on the ZVE K2771

**Status (2026-12-22): described by Jens (text and sketches), compared with the netlist of the original and with the photos.** Not measured. Position codes and
pins as in the [placement plan](../original/docs/K2771_placement_plan.pdf). It calls the 8255 `EODS`, the netlist `EDDS`.

Source: **[J]** Jens, **[P]** photo, **[N]** netlist of the original, **[C]** conclusion.

## Changed connections

| No. | Position | Change | Source |
|---|---|---|---|
| 1 | AHDS | 8086 replaced by NEC D70116HCZ-16 (V30, 16 MHz) | [J] [P] |
| 2 | DLBG | 8284 removed, the plug U1 of the [piggyback board](ide-board/README.md) sits in its socket | [J] [P] |
| 3 | GNCW | 74S08 replaced by 74F08 in a socket. Pin 8 is separated from the net `/LB-ADR` and goes to CN1.8 `/LBADDRIN`; CN1.7 `/LBADROUT` drives the net | [J] [P] |
| 4 | FNCG | INTA glitch fix: a 74LS04 soldered on top of the 74LS74. `LB-INTA` → two inverters → ENCO pin 12, which is separated from `LB-INTA`. ENCO pin 10 stays connected directly | [J], sketch |
| 5 | GVEK | soft reset: a 74LS05 soldered on top of the 74125. Input from the PPI pin 39 (PA5) with 1.5 kΩ to GND, open-collector output to `/AUX-RESET` (X4:B02) | [J], sketch |
| 6 | CN1, CN3 | wires to the piggyback board, see [its README](ide-board/README.md#connection-to-the-zve) | [J] [P] |
| 7 | X1:C11 | the IDE LED signal (CN1.9) leaves the card here | [J] |

The 74LS74 and the 74125 are still there and work as before.

Pins of the added inverters, read from the photos [P]: 74LS04 in on pin 3 (soldered to pin 3 of the 74LS74 = `LB-INTA`), pins 4 and 5 bridged, out on pin 6.
74LS05 in on pin 9 (with the resistor to pin 7), out on pin 8.

Replaced by another version of the same type [P]: GJDI (8288, socketed, 1989), EDDS (8255AC-5 → AC-2), the four EPROMs (patched ROM).

## INTA glitch fix (no. 4)

Sketches of 2023-05-29 and 2023-05-31: [circuit](pics/sketch-inta-glitch-fix.jpg), [timing](pics/sketch-inta-glitch-timing.jpg).

An interrupt acknowledge has two cycles. INTA-FF (FNCG) toggles with every `LB-INTA`, and the NAND ENCO makes `/F-INTA-ACK` = NOT (`LB-INTA` AND `INTA-FF`), which
ends the first cycle. In the second cycle `LB-INTA` rises 8–12 ns before INTA-FF falls. In this time `/F-INTA-ACK` goes Low. If CLK rises in this moment, RDYFF1
(GNBG) stores it, and the second cycle ends too early. This happened with the ASP at 15 MHz. The delay of two 74LS04 hides the race.

- The circuit in the sketch agrees with the netlist pin by pin [N].
- The race also exists in the original [N]. At 4.9 MHz the clock edge apparently does not hit it.
- The fix depends on the delays of single parts. A new design should take `/F-INTA-ACK` from a clocked register [C].

## Soft reset (no. 5)

[Sketch](pics/sketch-soft-reset.jpg) of 2024-07-27. MUTOS can restart the computer: write 84H to CE (port A = output), then 20H to C8 (PA5 = 1). A reset of the CPU alone is not enough,
because ABS or KGS/ABG would not be reset and the ACT would stop with a fatal error; `/AUX-RESET` also creates `/INIT` on the bus.

- The text of Jens names "X4 pin 32"; the sketch, the manual and the netlist say **X4:B02**.
- The reset ends by itself: it sets the PPI to input, and the resistor switches the inverter off [C].
- While port A is an output, it also drives PA0–PA3 (printer status) and PA6, PA7 (`/HIGH`, `/LOW` of the ZPS) against the printer or the ZPS, if one is connected [N]. The same is true when `SELCLK` (PA4)
  is changed. Short, but a new design should use a separate register [C].
  In the machine of Jens (ZVE in slot 3, no secondary bus) `/HIGH` and `/LOW` reach no other card.

## IDE LED (no. 7)

X1:C11 → front panel board A8 (its connection to B9 was cut) → driver transistor → HDD LED. The red HALT LED was replaced by a two-colour LED: red = HALT, orange = disk access. Both never light at the same time,
because the CPU runs during a disk access. [J]

**X1:C11 is free** (checked 2026-12-22): the operating manual p. 72 lists it as "keine Busverbindung", and the netlist has no connection there. The neighbours are
C10 = `/INIT` and C12 = +12 V. The contacts of the front panel board cannot be checked, we have no circuit diagram of it.
