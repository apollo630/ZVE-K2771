# Analysis of the scanned schematics ZVE K2771.10 (and comparison with K2771.30)

Date: 2026-12-21. Sources: `schematics/K2771.10/scan/*.TIF`, `schematics/K2771.30/scan/*.TIF`.
Part mappings marked "?" are assumptions and must be checked against the manual / the board.

## 1. Files and scan properties

| File | Size (px) | Content |
|---|---|---|
| ZVE10_1_li / _re | 5071×5883, 1 bit | sheet 1, left / right half |
| ZVE10_2_li / _re | 5071×5883, 1 bit | sheet 2, left / right half |
| ZVE10_3_li / _re | 5071×5883, 1 bit | sheet 3, left / right half |
| ZVE30_1_li / _re | 4791/5071×5883, 1 bit | K2771.30 sheet 1 (only sheet 1 available) |

- Every sheet was scanned in **two halves** overlapping by about 2–3 grid columns
  (left: columns 1–9, right: about 7–16). Stitched full sheets: `scan/stitched/` (made with `tools/stitch_scans.py`).
- The DPI tag (1270) is wrong; realistically ~300 dpi. Irrelevant for KiCad.
- Pure black/white scans (1 bit), so faint areas cannot be recovered from grey levels.

## 2. Title block

- **K2771.10:** "Leiterplatte (ZVE) K2771.10, Typ 031-0350, Stromlaufplan" (PCB, schematic), drawing no.
  **1.31.035010.1/104**, VEB Robotron-Elektronik Dresden, 1985, changes up to 6/87 (56AC186, 56AC63, P457).
  3 sheets.
- **K2771.30:** "ZVE-K2771.30, Typ 031-0350 30, Stromlaufplan", no. **1.31.035030.2/104**, 1987,
  change 56AC305 (8/87). Sheet 1 is almost identical to K2771.10 sheet 1 but its right edge
  (connector pin list) is **much more legible**. Good second source.

## 3. Drawing conventions (Robotron)

- Part symbols carry a **type code** (e.g. `T504`, `U288`, `Q330`) and a **position code**
  (e.g. `FNCW`, `AHDS`, `CWCL`) = location on the PCB. There are **no** sequential designators
  like D1, D2. In KiCad the ICs are numbered D1…, the position code is kept as a field.
- Pins are two-digit (`01`..`40`). `A` = +5 V, `B` = ground, `D` = +12 V.
- `H1`, `H2`, `H3` = constant-high signals from T504 inverters (sheet 3).
- Handwritten numbers on wires (e.g. 503, 250, 566) are **net numbers**.
- `X1:A07`, `X2:B04` … = connector X1..X5, row A/B/C, contact.
- `Q31(01)`, `G15(03)` … = **sheet crossings**: crossing number and target sheet.
- `X7xx`, `X8xx`, `X9xx` = wire-wrap / solder jumper pins.
- Buses are drawn as heavy lines, e.g. `AB(13:1)H`, `AD(13:0)H`, `DB(F:0)H` (suffix H = hex-numbered bits).

## 4. Sheet structure and functional blocks

### Sheet 1 — CPU and system bus interface
- **Q330** (40-pin) = CPU **K1810WM86 / 8086**, pos. AHDS (max mode, MN/MX tied to B).
- **U284** = clock generator **8284** (CTG), crystal/capacitor C601, ready logic.
- **U288** ×2 = bus controller **8288**: "SBC" (system bus) and "LBC" (local bus).
- **U289** = bus arbiter **8289** ("ARBITER", pos. FLDI).
- **U282** ×3 = address latch **8282** ("AR").
- **U287** ×2 + **U226** = inverting bus drivers **8287** and **8226** to the system bus (/ADR0../ADR13).
- **K175** = 74LS175 (WG, wait state generator), flip-flops **T574** (RDYFF1/2).
- **M125** = 74125 tri-state buffers.
- Many gates T500/T502/T504/T508/T510/T138/T302/T304/T551.
- Right edge: connector list X1/X2/X4 with address, control and status signals.

### Sheet 2 — memory and peripherals
- **Q212** ×4 = EPROM sockets 28-pin (2716/2732/2764), pos. CGCL, BOCL, AWCL, AHCL.
- **Y622** = bipolar PROM 74S571 (address decoder, pos. CWCL): /EN-EPROM, CS-EPROM, /ZPS-P, /ZPS.
- **M155** = 74155 decoder (/CS 8259, 8253, 8255, 8251).
- **Q335** = timer **8253** (PIT), **Q334** = USART **8251**, **Q337** = PPI **8255** (Centronics).
- **U286** = transceiver **8286** for the printer data (PDAT).
- Second **8284** (BTG, bus clock, crystal V6), **K193** ×2 = 74LS193 dividers for the PIT clocks.
- **P450** ×2 = line driver/receiver, optocouplers **V101, V102**, transistor V2, diodes V301/V302 →
  IFSS current-loop interface (X3: ED±, SD±).
- **N140** = 74S140 (50-ohm line driver NAND) for /BCLK and /CCLK.
- Bottom: table "BLP-Typ 1) 2) 3) 4)" = assembly variants.

### Sheet 3 — interrupts, data bus drivers, power, pinout legend
- **Q340** = interrupt controller **8259**, cascade drivers M125 for CAS0..2.
- 8 × T504 inverters for /INT0..7 with wire-wrap field X8xx.
- **U286** ×2 + **U287** ×3 = data bus drivers **8286/8287** (AD ↔ DB ↔ /DAT on X1).
- **K123** (74LS123 one-shot, time-out ≈ 10 ms).
- Power: connector pins 5P/12P/00 (X1..X5), decoupling C101..C105, C502..C551, C201/C202.
- **Pinout legend ("Draufsicht" = top view)**, package per type — important for footprints:
  - 14-pin: T138, T302, T304, T308, T330, T500, T502, T504, T508, T510, T520, T551, T574, M125, N140, P450
  - 16-pin: T123, K123, K175, K193, M155, U226, Y622
  - 18-pin: U284; 20-pin: U282, U286, U287, U288, U289
  - 24-pin: Q335; 28-pin: Q340, Q334, Q212; 40-pin: Q330, Q337

## 5. Legibility problems

1. **Sheet 1, right edge** (connector list, columns 15–16): very noisy → taken from K2771.30 sheet 1.
2. **Sheet 1 lower middle / right half**: grey noise over the data/address driver area;
   handwritten net numbers partly unclear.
3. **Sheet 2 right**: 8251/8255/printer area with later hand-drawn changes (TXD, RXD).
   Frequency labels of the clock dividers hard to read.
4. **Sheet 3 right**: data bus drivers and X1/X2 pin list noisy.
5. **Folds/creases** (e.g. horizontal crease on sheet 1 right at the /ADR lines).
6. **Overlap area** of the halves: parts at the seam appear twice in the raw halves.
7. Handwritten net numbers (3/8, 1/7, 5/6 easily confused).

## 6. KiCad capture approach

- One netlist per original sheet; the schematic is drawn from them on 15 pages by function, see `../kicad/README.md`.
- K2771.30 is the second source for illegible parts of sheet 1; the manual (`ZVEK2771.pdf`)
  provides connector pinouts, jumper tables and the part list.
