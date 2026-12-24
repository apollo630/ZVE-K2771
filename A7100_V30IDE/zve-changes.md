# Changes on the ZVE K2771

**Status (2026-12-24): described by Jens (text and sketches), compared with the netlist of the original and with the 34 photos of 2026-12-24 ([result](#check-with-the-photos-of-2026-12-24)). No contradiction found. Jens answered the [open questions](#answers-of-jens-2026-12-24).** Only `AB1` was measured (Jens). Position codes and
pins as in the [placement plan](../original/docs/K2771_placement_plan.pdf). It calls the 8255 `EODS`, the netlist `EDDS`.

Source: **[J]** Jens, **[P]** photo, **[N]** netlist of the original, **[C]** conclusion.

## Changed connections

| No. | Position | Change | Source |
|---|---|---|---|
| 1 | AHDS | 8086 replaced by NEC D70116HCZ-16 (V30, 16 MHz) | [J] [P] |
| 2 | DLBG | 8284 removed, the plug U1 of the [piggyback board](ide-board/README.md) sits in its socket | [J] [P] |
| 3 | GNCW | 74S08 replaced by 74F08 in a socket. Pin 8 is separated from the net `/LB-ADR` and goes to CN1.8 `/LBADDRIN`; CN1.7 `/LBADROUT` drives the net | [J] [P] |
| 4 | FNCG | INTA glitch fix: a 74LS04 soldered on top of the 74LS74. `LB-INTA` → two inverters → ENCO pin 12, which is separated from `LB-INTA`. ENCO pin 10 stays connected directly | [J], sketch, [P] |
| 5 | GVEK | soft reset: a 74LS05 soldered on top of the 74125. Input from the PPI pin 39 (PA5) with 1.5 kΩ to GND, open-collector output to `/AUX-RESET` (X4:B02) | [J], sketch, [P] |
| 6 | CN1, CN3 | wires to the piggyback board, see [its README](ide-board/README.md#connection-to-the-zve) | [J] [P] |
| 7 | X1:C11 | the IDE LED signal (CN1.9) leaves the card here | [J] [P] |
| 8 | CGCL | [repair](#repair-of-the-board-no-8): wire on the solder side from pin 10 to the via at `DCDH`. No change of the circuit | [J] [P] |

The 74LS74 and the 74125 are still there and work as before.

Pins of the added inverters, read from the photos [P]: 74LS04 in on pin 3 (soldered to pin 3 of the 74LS74 = `LB-INTA`), pins 4 and 5 bridged, out on pin 6.
74LS05 in on pin 9 (with the resistor to pin 7), out on pin 8.

Replaced by another version of the same type [P]: GJDI (8288, socketed, 1989), EDDS (8255AC-5 → AC-2), the four EPROMs (patched ROM).

## Check with the photos of 2026-12-24

34 photos of the card without the piggyback board, taken by Jens; a few of them show the front of the machine with the slots, the IDE cable and the CF adapter. They were compared with the photos of the original card, the netlist and the placement plan.
The full-size photos are in the shared project folder, not here. "Seen" means that both ends or the soldered pin can be recognised; it is no continuity check.

| Connection | Result |
|---|---|
| GNCW.8 / `/LB-ADR` | seen: the track to the via beside pin 8 is interrupted, one wire on pin 8 of the socket, one on the via ([photo](pics/zve-2026-12-24-gncw-pin8.jpg)). Which of them is CN1.7 and which CN1.8 cannot be followed through the bundle |
| INTA fix, FNCG/P 74LS04 | seen: pin 3 on the LS74 below, pins 4 and 5 bridged, pin 6 with a wire to ENCO.12 ([photo](pics/zve-2026-12-24-inta-fix.jpg)) |
| Soft reset, GVEK/P 74LS05 | seen: pin 9 with a wire and the resistor (brown, green, red = 1.5 kΩ) to GND, pin 8 with the wire to X4:B02, soldered to the lead of the connector ([photo](pics/zve-2026-12-24-soft-reset.jpg)) |
| PPI pin 39 (`SOFT-RESET`), pin 40 (`SELCLK`) | seen: two wires at the last two pins of the row |
| EODI.12 `/AIOWC`, EODI.13 `/IO-RD` | seen |
| X1:C11, IDE LED | seen: light blue wire on the 11th lead of row C |
| CN3 DB0–DB7 | BGAW pins 1–8, partly hidden by the plug |
| CN3 DB8–DBF | seen: AEBG pins 1–8 |
| CN3 ABC–ABF | seen: AEBO pins 15, 14, 13, 12 |
| CN3 AB4, AB5 | two wires at BGBW pins 15 and 14, the ends are partly hidden. New, was not marked before |
| CN3 AB1–AB3 | **not visible**, hidden by plug and wires (BGBW pins 18–16 according to Jens) |
| CN3 GND (pins 1–3) | seen: three blue wires at BGAO.10, BGAW.10 and BMBG.7, all of them GND |
| CN1 GND, +5 V | seen: three blue wires, one at EODI.10 (GND), two at the pads of a ceramic capacitor left of DNDI (`EHDM`, `EHDO`). Which of the two is +5 V cannot be seen |

Also seen, all without effect on the netlist:

- **Five capacitors replaced by SMD parts:** column `FF`, at rows `AU`, `BE`, `BM`, `BU`, `CE`, soldered on the pads of the old ones. The wired ones were too high, the piggyback board would not have fitted (Jens, 2026-12-24).
- **The ceramic capacitor left of DNDI is missing** on purpose, the blue supply wires of CN1 use its pads.
- The ceramic capacitor beside DLBG was replaced or turned, so that it lies flat beside the socket.
- **All nine electrolytic capacitors replaced**, see [below](#replaced-capacitors).
- **DIP switch S1 (DJCI) replaced** by a red one: 1 = ON (contacts 03–04), 2 = OFF. This is the factory setting.
- Sockets: CPU, GNCW, GJDI, DLBG, PPI and the four EPROMs.
- The wire-wrap jumpers that can be seen are the same as on the photo of the original card.
- **EEPROMs:** date code 1909 (2019). Under the label the lower edge of a line is visible that looks like `15P`. It is an AT28C64-15PC with 150 ns, not 120 ns as assumed before ([answer 3](#answers-of-jens-2026-12-24)).

### Answers of Jens (2026-12-24)

1. CGCL.10 has continuity to pin 10 of the other three EPROM sockets and to BGBW.18 (all `AB1`). The repair is complete.
2. The ceramic capacitor left of DNDI was left out on purpose. Its pads feed the piggyback board and above all the IDE drives. The piggyback board has many electrolytic capacitors in this area instead.
3. EEPROMs: AT28C64, `15PC`, date code 1909, read from chips with the same date code in his parts box. The labels were not removed. So 150 ns.
4. The values of the capacitors, see the next section.

### Replaced capacitors

All nine electrolytic capacitors of the original card were replaced. Values [J], places [P] (position code of the old body, about ±2 steps). The drawing names exactly nine: C101–C105 at +5 V, C201 and C202 at +12 V, C3 and C4.
**The function follows from the value, the voltage and the place [C]**; the drawing shows no places, so the numbers inside the two groups stay open.

| Place | New part | Part of the drawing, function |
|---|---|---|
| above GNAO, below X1 (`GSAK`) | black, 47 µF 16 V | C101–C105, buffer of +5 V |
| above ENAO, right end of X1 (`EPAI`) | black, 47 µF 16 V | C101–C105 |
| above CIAO, left end of X2 (`DBAL`) | black, 47 µF 16 V | C101–C105 |
| right above AEAO (`AKAK`) | black, 47 µF 16 V | C101–C105 |
| between the PROM CWCL and the USART (`DCDT`) | black, 47 µF 16 V | C101–C105 |
| left above AEAO (`BAAS`) | slim, dark blue, 47 µF 25 V | C201/C202, buffer of +12 V |
| left of X4 (`ENEV`), the old one marked `?7/25` | slim, dark blue, 47 µF 25 V | C201/C202 |
| above X4, beside ECEK (`EEEI`), the old one marked `10/40` | slim, blue, 10 µF 50 V | C3, from `/AUX-RESET` to GND, with R15 and V401 |
| at GNBW (`HCCA`) | yellow, 1 µF 50 V | C4, bus time-out of the 74LS123 GLBO, with R17 and V402 |
| `FFAU`, `FFBE`, `FFBM`, `FFBU`, `FFCE` | SMD, 100 nF 50 V | ceramic decoupling capacitors |

- Jens counted four black ones, the photos show five.
- **The values fit:** 16 V at +5 V and 25 V at +12 V leave enough reserve, and the two old markings that can be read name the same capacities.
- **C4 cannot be checked completely.** The marking of its predecessor and that of R17 cannot be read on the photos. 1 µF gives the usual time-out of about 10 ms if R17 has roughly 30 kΩ. Not measured on this card.

## Repair of the board (no. 8)

The pad or the via of an EPROM pin was damaged when the soldered EPROMs were replaced by sockets [J]. A short wire on the solder side repairs it ([photo](pics/zve-2026-12-24-repair-ab1.jpg)):

- From **CGCL pin 10** (`CSDF`) to the **via at `DCDH`**, beside the wire-wrap pin X723 [P].
- CGCL.10 is `AB1` [N]. Jens measured continuity to the other three sockets and to BGBW.18 (2026-12-24) [J]. On the solder side photo of a K2771.50 the shadow of an inner track runs from this pin to the same via [P]. So the wire replaces exactly this track, and the circuit is that of the original [C].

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
- The reset ends by itself: it sets the PPI to input, and the resistor switches the inverter off [C]. C3 (10 µF) at the same line stretches the pulse [C].
- While port A is an output, it also drives PA0–PA3 (printer status) and PA6, PA7 (`/HIGH`, `/LOW` of the ZPS) against the printer or the ZPS, if one is connected [N]. The same is true when `SELCLK` (PA4)
  is changed. Short, but a new design should use a separate register [C].
  In the machine of Jens (ZVE in slot 3, no secondary bus) `/HIGH` and `/LOW` reach no other card.

## IDE LED (no. 7)

X1:C11 → front panel board A8 (its connection to B9 was cut) → driver transistor → HDD LED. The red HALT LED was replaced by a two-colour LED: red = HALT, orange = disk access. Both never light at the same time,
because the CPU runs during a disk access. [J] The [original front board](../original/pics/A7100-front-board.jpg) before the change has a red LED only for HALT (Jens, 2026-12-24).

**X1:C11 is free** (checked 2026-12-22): the operating manual p. 72 lists it as "keine Busverbindung", and the netlist has no connection there. The neighbours are
C10 = `/INIT` and C12 = +12 V. The contacts of the front panel board cannot be checked, we have no circuit diagram of it.

## Divide error (solved)

**Cause, explained by Jens on 2026-12-23: the IDE decoder of an earlier version of the piggyback board.** The present board does not have the error any more.

| | Earlier version | Present version ([`decode.pld`](ide-board/gal/decode.pld)) |
|---|---|---|
| IDE address valid | `Exxx` and `/ADV-IO-ADR` | `Exxx` and one of the strobes `/IORC`, `/AIOWC` |
| Interrupt acknowledge (INTA cycle) | taken for an IDE access if the floating address lines happen to show `Exxx` | never, both strobes stay High |
| Remedy | 1.5 kΩ from AD14 to GND: bit 14 is 0, so `Exxx` (1110) cannot appear | none needed. The photos show no such resistor on the card [P] |

**Checked [N]:** the explanation fits the netlist.

- `/ADV-IO-ADR` is only the CPU status `/S2`, stored with the address in AEBW. `/S2` is Low for I/O read, I/O write, HALT **and** interrupt acknowledge.
- The CPU does not drive an address in an INTA cycle. The latch stores what is left on AD11–AD15 from the last transfer, so the error depends on the program and looks random. AD8–ADA carry the cascade address.
- The original card knows the problem: its own I/O decoder DPBW gets `/INTA-CYCLE` in addition to `ADV-IO-ADR`.
- **Why the vector is 0 and not random:** the false `/IDEVALID` pulls `/LB-ADR` Low. This disables the bus controller GJDI, and its `/INTA` is the source of `LB-INTA`. So the PIC misses one of the two pulses and never sends its vector.

| False IDE access in | What the CPU reads |
|---|---|
| the first INTA cycle | the PIC takes the second pulse for the first one. Nobody drives the inverted system bus: 00 = interrupt type 0 = divide error |
| the second INTA cycle | the idle data lines of the IDE cable. 00 if they are Low |

As long as the vector of type 0 points to the monitor, the ROM prints `*Division by 0 attempted*`.

**Simulated** (case C in [sim/](sim/README.md#interrupt-acknowledge-run_intapy)): earlier decoder with `E` on AD12–AD15 gives vector 00 at 3.69 and at 15 MHz. With the resistor, or with the present decoder, the vector is correct.
The error does not depend on the clock, so it also explains a divide error in the ACT, which runs with the slow clock. The other wiring of the earlier board is assumed to be the same as today.

**For a new design [C]:** `/ADV-IO-ADR` is valid earlier than the strobes, which is useful for READY and `/LB-ADR`. It can be used if INTA cycles are excluded, for example with `/INTA-CYCLE` like on the original card.

### Two other ways to a divide error at 15 MHz

Found on 2026-12-22 with the simulation, before the cause was known. They have nothing to do with the IDE decoder. A was seen by Jens on the hardware with the ASP and is fixed. B was never seen.
Jens first remembered a pull-up resistor on an address line; it was the pull-down at AD14.

| | A: the glitch of no. 4 | B: cascade address too late |
|---|---|---|
| What happens | `/F-INTA-ACK` ends the second INTA cycle before the PIC drives its vector | the address of the slave PIC (`CAS0`–`CAS2` → GVEK → AD8–ADA) reaches the address latch AEBO after the end of `ALE`; no slave answers, the time-out ends the cycle after 10 ms |
| Affects | every interrupt | only slave PICs on the system bus, so the ASP at IR3. Not the ACT, it uses the PIC alone |
| Clock | typical delays: vector 00 from 15.6 to 16.7 MHz, correct from 3.7 to 15.4 MHz | typical delays: correct up to 16 MHz. With GVEK, FNCW and the 8288 near the slow end of their data (74125 ≥ 22 ns): vector 00 at 15 MHz |
| Cure | the two inverters of no. 4: correct up to 17 MHz | pull-ups on AD8 and AD9 (address 3 = `011`), or faster parts |

- The limits in MHz depend on the delays of the single parts, so 15 MHz can be good on one card and bad on another. With the slow clock (3.69 MHz) neither of them can happen.
- Case B is a weak point at 15 MHz even if the machine runs now: 8288, 74LS04 and 74125 together may need 60 ns, `ALE` can end 37 ns after the start of T1 (data sheet limits from memory). A 74F125 for GVEK
  and a 74F04 for FNCW would be the clean solution [C]. If a divide error comes back at 15 MHz, start here.
