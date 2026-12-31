# Front board of the A7100 (FBG, 031-1200): schematic, draft

Status 2026-12-31: **draft 6, some points measured** ([measured.txt](tracks/measured.txt)). Traced from photos of both sides of an unchanged board with the marking
`0311200/137162/06`, in the last step with the loudspeaker taken off and several parts bent aside. No original circuit diagram is known. The photos are not in the repository.

- **Schematic: [kicad/front-board.pdf](kicad/front-board.pdf)**, KiCad project `kicad/front-board.kicad_pro`
- [findings.md](findings.md): findings from the photos of the front board (parts, RESET key), and of the cards KES, KGS and AFS
- [tracks/nets.txt](tracks/nets.txt): all nets as text, and the pins without a visible connection

## What is reliable and what is not

| Drawn as | Meaning |
|---|---|
| green wire | track followed on the photos. Not checked with an ohmmeter, apart from the points in [measured.txt](tracks/measured.txt) |
| orange dashed wire | the net contains a track whose course is partly assumed |
| red `?` at a pin | connection not known: the track runs below a part, or no track was found |
| `nc` at a pin | measured: not connected |
| `GND` at D1.7, D9.1, D10.1 | not seen, taken from the pinout ([assumed.txt](tracks/assumed.txt)) |

86 nets with 336 pins are drawn, D9.7 is not connected, 37 of 374 pins are still open (before the photos of 2026-12-31: 155 of 384). Most of the open pins are inputs of the
gates and flip-flops, whose tracks run below the ICs.

- The board carries no reference numbers. The ones in the schematic were given for it, from top left to bottom right.
- The position of an IC (`8/22.1`) is pin 1, column/row in steps of 2.5 mm, seen from the component side with X4 at the top.
  All files in `tracks/` use the same coordinates.
- Transistors (Q), parts with two leads in transistor cases (V) and ten resistors could not be read. Pins of Q and V are only counted.
- Pins of the A302D as they fit the tracks: 1 supply, 2 input, 3 GND, 4 output (open collector). The A302 is the same as the
  TCA345 ([radiomuseum.org](https://radiomuseum.org/tubes/tube_a302.html), without a pinout).
- The E355D is a timer IC; its pinout has not been found on a readable page, so its pins only have numbers.

## Findings

- **Two supplies:** 5P (X4:B10, main supply) and 5PH (X4:A10, standby supply). 74LS74, 74LS00, 74LS04, 74LS08 and the 555 D9 are
  at 5PH, so they keep their state while the computer is switched off by remote. 74S10 and the threshold switches D11 to D13 are at 5P,
  the threshold switch D16 is at 5PH. X4:A09 is a second contact of 5P.
- **Logic can pull `/AUX-RESET`, too:** the node between the key and R19 also goes to the output of the threshold switch D16 (A302D, open collector,
  supply 5PH). Its input comes from the AND gate D6 (pin 11), one input of which (pin 13) is the output of the NAND gate D5 (pin 8).
  So the reset of the computer comes from D16 over the same 100 Ω as from the key. Both ends of D16 are measured (D6.11 to D16.2, D16.4 to the key).
- **Reset pulse (measured up to D5):** X4:A08, pulled up to 5P by R27, triggers the one-shot 2 of D10 (pin 10; time from R36 and C3). Its output `/Q` (pin 12) goes to the NAND gate
  D5 (pin 9), whose output goes over D6 and D16 to `/AUX-RESET`. So probably every rising edge at X4:A08 gives a reset, for example when 5P comes up.
  The second input D5.10 gets X4:A08, delayed by R26, C7 and C9 over D4 (pins 3-4 and 11-10). So D5.8 also asks for a reset as long as X4:A08 is low.
  The second input D6.12 is not known yet.
- **LEDs:** H1 (upper) is lit by D1.8 over R37 (130 Ω), H2 (middle) by D1.6 over R38 (1.1 kΩ), both from 5P. H3 (lower) has three leads: the common one gets
  its current over R21 (1.1 kΩ) from 5PH, the second (middle) goes to the output of the 555 D2 and to X4:A01 and X4:A05 (measured), the third to C5. D2 is wired as a free-running
  oscillator (R1 100 kΩ, R39, C40), so H3 flashes when D6.3 releases the reset input of D2.
- **Loudspeaker:** between 5P and the open collector output of the threshold switch D15, whose input is at X4:A13.
- **Fan monitoring:** output pin 10 of the E355D clears the second flip-flop of D7 (pin 13), the one-shot 1 of D10 (pin 3), and is joined with the output of the 555 D9.
- **`SET-DC-OFF`** (X4:A02) comes from the inverter D4 (pin 12), whose input pin 13 is also at D6.2.
- **Tone:** `TONE` triggers the one-shot 1 of D10; its output `/Q` (pin 4) goes to R23; the track goes on below D15, but not to its input (pin 2, measured). The other end is not known yet.
  The clock of the second flip-flop of D3 (pin 11) comes from the output Q of D7 (pin 5, measured).
- **Monitoring of 5P:** Q2 with V1 and R6 drives the line named `5P-GOOD` here (R12 to GND, R9 and C34 to the threshold switch D11).
  The outputs of D11 and D13 are joined. The open collector output of D12 (input X4:A07) has the pull-up R14 (1.5 kΩ to 5P) and goes over C2 (1.5 µF)
  and R7 to the joint of Q2 and V1.
- **X4:B08** goes over C26 to Q3.1 (C26 measured) and is neither 5PH nor GND (measured). Its track runs below C30, D16, C26 and D3 to the edge of C1 (1.5 µF), so probably over C1 to the joined outputs of D11 and D13.
- **RESET key:** contact between GND and R19 (100 Ω, beside the loudspeaker). The other end of R19 is `/AUX-RESET`, X4:B02. **Measured**, and it
  agrees with the block diagram of the operating manual. So the key pulls down `/AUX-RESET` directly, without logic in between.
  A continuity tester stays silent through R19, therefore the key first seemed to have no contact to X4.
  Resistance from the signal pin on the board without supply, key released:

  | To | Measured |
  |---|---|
  | GND | infinite |
  | R1 pin 1 (100 kΩ to 5PH) | 106 kΩ |
  | R25 pin 1 (5.1 kΩ to 5PH) | 11.4 kΩ |
  | R20 pin 1 (to 5PH) | 7.5 kΩ |
  | C5 pin 2 | 250 kΩ |

  R1 and R25 both leave about 6.2 kΩ between `/AUX-RESET` and 5PH: a pull-up that has not been found, or a path through an IC. The value 1.1 kΩ
  of R20 follows from this, it has the same print as R21. Now that D16.4 is known to be at this line, the unpowered D16 is a possible path. The older idea R7 in series with R22 is wrong, R7 is between C2 and Q2. R22 is the resistor between Q3.2 (measured) and Q3.3 at 5PH, so probably between base and emitter of Q3.
- The status signals `/S0L`, `/S1L` and `/S2L` of the ZVE go to the 74S10, which drives the LEDs (`/S1L` to D1.2 and D1.3, measured). X4:B05 goes to the output D7.9 (measured). `TONE` goes to the 74LS123.
- X4:A8 is joined with X4:B9 and has the resistor R27 to 5P. It goes to the trigger input D10.10 and to D4.3 (both measured); behind D4.4 follow R26 with C7 and C9 (a short delay) and D4.11; the output D4.10 goes to D5.10 (measured).
- **555 D9:** trigger and threshold (pins 2 and 6) are joined at C16 (to 5PH, measured) and R33 (100 kΩ to GND), the reset input (pin 4) comes from the output D5.6, the discharge pin 7 is not connected (all three measured). So D9 works as a delay with C16 and R33.

**Change levels:** the schematic shows the board of the level /06 as it is built, with its three enamelled wires on the solder side
([wires.txt](tracks/wires.txt)): D7.13 to D8.10, D7.4 (R29) to C12, D7.8 (R29) to C12. For them the tracks from D7.13 to C12.1 and from D8.10 to C12.2
are cut. So before the change C12 coupled the output of the E355D to the clear input of D7, afterwards the connection is direct and C12
is in parallel to R29. A board of level /07 has a different layout at this place.

## How to change it

1. Correct or add tracks in `tracks/solder-side.txt` and `tracks/component-side.txt`; a measured connection is a
   line with two pins in `tracks/measured.txt` (`nc` instead of the second pin: not connected), a wire a line in `tracks/wires.txt`. Parts are in `tracks/parts.txt`, holes without a part in `tracks/vias.txt`.
2. `python3 nets.py` calculates the nets.
3. `python3 gen_front_board.py` draws the KiCad project and the PDF (needs `kicad-cli`). The placement is in the page functions there.
   Never edit the `.kicad_sch` files.
4. `python3 gen_front_board.py --check` compares the netlist exported by KiCad with the traced nets. It must report 0 differences.
