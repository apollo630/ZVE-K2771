# Front board of the A7100 (FBG, 031-1200): schematic, draft

Status 2026-12-28: **draft, only a few points measured.** Traced from photos of both sides of an unchanged board with the marking
`0311200/137162/06`. No original circuit diagram is known. The photos are not in the repository.

- **Schematic: [kicad/front-board.pdf](kicad/front-board.pdf)**, KiCad project `kicad/front-board.kicad_pro`
- [findings.md](findings.md): findings from the photos of the front board (parts, RESET key), and of the cards KES, KGS and AFS
- [tracks/nets.txt](tracks/nets.txt): all nets as text, and the pins without a visible connection

## What is reliable and what is not

| Drawn as | Meaning |
|---|---|
| green wire | track followed on the photos. Not checked with an ohmmeter, apart from the points below |
| orange dashed wire | the net contains a track whose course is partly assumed |
| red `?` at a pin | connection not known: the track runs below a part, or no track was found |
| `GND` at D1.7, D5.7, D9.1, D10.1, D10.8 | not seen, taken from the pinout ([assumed.txt](tracks/assumed.txt)) |

60 nets with 227 pins are drawn, 155 of 384 pins are still open. So the schematic shows the parts and many local connections,
but apart from the RESET key **not yet the complete path of any function** (fan monitoring, remote switch-on, other sources of `/AUX-RESET`).

- The board carries no reference numbers. The ones in the schematic were given for it, from top left to bottom right.
- The position of an IC (`8/22.1`) is pin 1, column/row in steps of 2.5 mm, seen from the component side with X4 at the top.
  All files in `tracks/` use the same coordinates.
- Transistors (Q), two-pin parts in transistor cases (V) and several resistors could not be read. Pins of Q and V are only counted.
- Pins of the A302D as they fit the tracks: 1 supply, 2 input, 3 GND, 4 output (open collector). The A302 is the same as the
  TCA345 ([radiomuseum.org](https://radiomuseum.org/tubes/tube_a302.html), without a pinout).
- The E355D is a timer IC; its pinout has not been found on a readable page, so its pins only have numbers.

## Findings

- **Two supplies:** 5P (X4:B10, main supply) and 5PH (X4:A10, standby supply). 74LS74, 74LS00, 74LS04, 74LS08 and the 555 D9 are
  at 5PH, so they keep their state while the computer is switched off by remote. 74S10 and the threshold switches D11 to D13 are at 5P.
- **Monitoring of 5P:** Q2 with V1 and R6 drives the line named `5P-GOOD` here (R12 to GND, R9 and C34 to the threshold switch D11).
  The outputs of D11 and D13 are joined.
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
  of R20 follows from this, it has the same print as R21. Idea, not measured: R7 (both ends unknown, print like 1.1 kΩ) in series with
  R22 (5.1 kΩ to 5PH) would be 6.2 kΩ. R22 is probably the resistor between base and emitter of Q3, whose emitter is at 5PH.
- The status signals `/S0L`, `/S1L` and `/S2L` of the ZVE go to the 74S10, which drives the LEDs. `TONE` goes to the 74LS123.
- X4:A8 is joined with X4:B9 and has the resistor R27 to 5P.

**Change levels:** the schematic shows the tracks of the level /06 without the three enamelled wires of that board: D7.13 to D8.10,
D7.4 to C12, D7.8 to D8.10/C12.2. The track from D7.13 to C12 is cut there. A board of level /07 has a different layout at this place.

## How to change it

1. Correct or add tracks in `tracks/solder-side.txt` and `tracks/component-side.txt`; a measured connection is a
   line with two pins in `tracks/measured.txt`. Parts are in `tracks/parts.txt`, holes without a part in `tracks/vias.txt`.
2. `python3 nets.py` calculates the nets.
3. `python3 gen_front_board.py` draws the KiCad project and the PDF (needs `kicad-cli`). The placement is in the page functions there.
   Never edit the `.kicad_sch` files.
4. `python3 gen_front_board.py --check` compares the netlist exported by KiCad with the traced nets. It must report 0 differences.
