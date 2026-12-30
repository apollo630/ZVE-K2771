# A7100_V30IDE - Modifications of the CPU card ZVE K2771

This document lists all changes of the A7100_V30IDE against the original card ZVE K2771.10. The [schematic](../schematic/README.md) shows the complete modified card, the
[placement plan](../../original/docs/K2771_placement_plan.pdf) explains position codes and pins. It designates the 8255 as `EODS`, netlists and schematic as `EDDS`.
Origin and checks of the statements: [verification record](../../docs/verification.md#4-modified-cpu-card-zve).

## Changed connections

| No. | Position | Change |
|---|---|---|
| 1 | AHDS | 8086 replaced by NEC D70116HCZ-16 (V30, 16 MHz) |
| 2 | DLBG | 8284 removed, the plug U1 of the [piggyback board](../ide-board/README.md) sits in its socket |
| 3 | GNCW | 74S08 replaced by 74F08 in a socket. Pin 8 is separated from the net `/LB-ADR` and goes to CN1.8 `/LBADDRIN`; CN1.7 `/LBADROUT` drives the net |
| 4 | FNCG | INTA glitch fix: a 74LS04 on top of the 74LS74. `LB-INTA` → two inverters → ENCO pin 12, which is separated from `LB-INTA`. ENCO pin 10 stays connected directly |
| 5 | GVEK | soft reset: a 74LS05 on top of the 74125. Input from the PPI pin 39 (PA5) with 1.5 kΩ to GND, open-collector output to `/AUX-RESET` (X4:B02) |
| 6 | CN1, CN3 | wires to the piggyback board, see [connection to the ZVE](../ide-board/README.md#connection-to-the-zve) |
| 7 | X1:C11 | output of the IDE LED signal (CN1.9) |
| 8 | CGCL | [repair](#repair-no-8) on the solder side, no change of the circuit |

The 74LS74 and the 74125 remain in use. Pins of the added inverters:

| Chip | Input | Output | Remark |
|---|---|---|---|
| 74LS04 on FNCG | pin 3 (on pin 3 of the 74LS74 = `LB-INTA`) | pin 6 | pins 4 and 5 bridged |
| 74LS05 on GVEK | pin 9, with 1.5 kΩ to pin 7 | pin 8 | |

The wire-wrap jumpers and the DIP switch S1 have the factory setting of the A7100. The EPROM sockets hold AT28C64-15PC (150 ns).

## Replaced capacitors

The original card has nine electrolytic capacitors: C101–C105 at +5 V, C201 and C202 at +12 V, C3 and C4. All of them have been replaced. The positions are the ones of the capacitor bodies, with a tolerance of about 2 units.

| Position | Value | Part of the drawing, function |
|---|---|---|
| `GSAK`, `EPAI`, `DBAL`, `AKAK`, `DCDT` | 47 µF 16 V | C101–C105, buffer of +5 V |
| `BAAS`, `ENEV` | 47 µF 25 V | C201, C202, buffer of +12 V |
| `EEEI` | 10 µF 50 V | C3, from `/AUX-RESET` to GND, with R15 and V401 |
| `HCCA` | 1 µF 50 V | C4, bus time-out of the 74LS123 GLBO, with R17 and V402 |
| `FFAU`, `FFBE`, `FFBM`, `FFBU`, `FFCE` | 100 nF 50 V, SMD | ceramic decoupling capacitors, low version for the piggyback board |

The drawing gives no positions, so the numbers inside the groups C101–C105 and C201/C202 are not assigned. The ceramic capacitor left of DNDI (`EHDM`, `EHDO`) is left out; its pads supply the piggyback board.

## Repair (no. 8)

A wire on the solder side connects **CGCL pin 10** (`CSDF`) with the **via at `DCDH`**, beside the wire-wrap pin X723 ([photo](../pics/zve-2026-12-24-repair-ab1.jpg)). It replaces a damaged track of the net `AB1`.

## INTA glitch fix (no. 4)

Figures: [circuit](../pics/sketch-inta-glitch-fix.jpg), [timing](../pics/sketch-inta-glitch-timing.jpg), [photo](../pics/zve-2026-12-24-inta-fix.jpg).

An interrupt acknowledge has two cycles. INTA-FF (FNCG) toggles with every `LB-INTA`, and the NAND ENCO makes `/F-INTA-ACK` = NOT (`LB-INTA` AND `INTA-FF`), which
ends the first cycle. In the second cycle `LB-INTA` rises 8–12 ns before INTA-FF falls. In this time `/F-INTA-ACK` goes Low. If CLK rises in this moment, RDYFF1
(GNBG) stores it, and the second cycle ends too early. The CPU then reads the interrupt type 0. The delay of two 74LS04 hides the race.

- The race also exists on the original card. With typical delays the vector is correct up to 15.4 MHz without the fix and up to 17 MHz with it. The limits depend on the delays of the single parts.
- A new design should take `/F-INTA-ACK` from a clocked register.

## Soft reset (no. 5)

Figures: [circuit](../pics/sketch-soft-reset.jpg), [photo](../pics/zve-2026-12-24-soft-reset.jpg). A program restarts the computer by writing 84 to port CE (port A = output), then 20 to port C8 (PA5 = 1). `/AUX-RESET` also creates `/INIT` on the bus, so the terminal
card ABS or KGS/ABG is reset, too. A reset of the CPU alone is not sufficient, because the ACT would stop with a fatal error of the terminal card.

- The reset ends by itself: it sets the PPI to input, and the resistor switches the inverter off. C3 at the same line stretches the pulse.
- While port A is an output, it also drives PA0–PA3 (printer status) and PA6, PA7 (`/HIGH`, `/LOW` of the ZPS) against the printer or the ZPS, if one is connected. The same is true when `SELCLK` (PA4)
  is changed. A new design should use a separate register.

## IDE LED (no. 7)

X1:C11 → front panel board A8 (its connection to B9 is cut) → driver transistor → HDD LED. The red HALT LED is replaced by a two-colour LED: red = HALT, orange = disk access. Both never light at the same time,
because the CPU runs during a disk access.

X1:C11 has no bus connection (operating manual p. 72). The neighbours are C10 = `/INIT` and C12 = +12 V.

## Interrupt cycles and the IDE decoder

An IDE decoder on this card must not respond to interrupt acknowledge cycles. The CPU drives no address in them, so the address lines can show any value. If the decoder responds, it pulls `/LB-ADR` Low, the PIC
misses one of its two pulses, and the CPU reads the interrupt type 0 (divide error).

- `/ADV-IO-ADR` is the stored CPU status `/S2`. It is Low for I/O read, I/O write, HALT and interrupt acknowledge, so it is not sufficient for the decoder.
- The [decoder](../ide-board/gal/decode.pld) of the piggyback board uses the strobes `/IORC` and `/AIOWC`, which stay High in these cycles.
- In a new design `/ADV-IO-ADR` can be used, because it is valid earlier, if it is combined with `/INTA-CYCLE` as in the I/O decoder DPBW of the original card.

## Limit at 15 MHz: slave PIC on the system bus

The address of a slave PIC (`CAS0`–`CAS2` → GVEK → AD8–ADA) can reach the address latch AEBO after the end of `ALE`. Then no slave answers, and the time-out ends the cycle after 10 ms. This affects only slave PICs on the system bus, that is the
ASP at IR3. With typical delays the vector is correct up to 16 MHz. With GVEK, FNCW and the 8288 near the slow end of their data (74125 ≥ 22 ns) it fails at 15 MHz. Remedy: 74F125 for GVEK and 74F04 for FNCW, or pull-ups on AD8 and AD9.
