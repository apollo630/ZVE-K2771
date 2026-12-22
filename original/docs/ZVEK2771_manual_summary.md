# ZVE K 2771 – Summary of the operating manual

Source: `ZVEK2771.pdf` in this repo (136 pages, 200 dpi scan, no text layer).
"Module MMS 16 – ZVE K 2771 – Betriebsdokumentation", VEB Robotron-Elektronik Dresden, © 1986, doc. no. 1.56.700591.6/97.
Read via OCR (tesseract, German) plus visual check of the table pages. Page numbers are PDF pages.
Values marked "(?)" could not be read reliably in the scan. Signal names are kept exactly as in the manual (German abbreviations).

## 1. What the module is

Central processing unit (ZVE = "Zentrale Verarbeitungseinheit", CPU board) of the MMS 16 microcomputer module system,
base CPU of the **A 7100** workstation computer and the **IGT** intelligent graphics terminal.
Double Eurocard 233.4 × 160 mm, 6-layer multilayer PCB (PCB type 031-0350), max. component height 13.5 mm, slot pitch 20.32 mm.
Power: +5 V approx. 3.0 A, +12 V approx. 0.05 A, approx. 16 W.

Variants (p. 19):

| Variant | Assembly no. | Population |
|---|---|---|
| 1 | 031-035010 | 4 × K573RF4 with A 7100 monitor (factory default) |
| 2 | 031-035020 | no EPROM (OEM) |
| 3 | 031-035050 | 4 × K573RF4 with IGT monitor |

## 2. Components (p. 21, 67) – Soviet/GDR parts with Intel equivalents

| Type | Function | Intel equivalent |
|---|---|---|
| K1810WM86 | 16-bit CPU, maximum mode (MN/MX = Low) | 8086 |
| K1810GF84 (2×) | CPU clock generator CTG (crystal 14.745 MHz) and bus clock generator BTG (crystal 9.832 MHz) | 8284 |
| KR580WG88 (2×) | local bus controller LBC and system bus controller SBC | 8288 |
| KR580WG89 | bus arbiter ARB | 8289 |
| KR580WN59A | PIC (master) | 8259A |
| KR580WI53 | PIT (timer / baud rate) | 8253 |
| KR580WW55A | PPI (Centronics + control bits) | 8255A |
| KR580WW51A | USART (IFSS) | 8251A |
| DS8282 | address register AR (latch) | 8282 |
| DS8286 | data transceiver CPU ↔ local data bus | 8286 |
| DS8287 | transceivers local ↔ system bus (address/data, inverting) | 8287 |
| 74S571 (Y622) | PROM 512×4: PROM/ZPS address decoder ("PZA decoder") | – |
| 74LS175 | WAIT generator | – |
| 74LS123 | timeout monoflop (approx. 10 ms) | – |
| K573RF2/RF3/RF4 | EPROM 2K×8 / 4K×8 / 8K×8 (2716/2732/2764), four DIL-28 sockets | – |
| optional K1810WM87 | arithmetic coprocessor (8087), prepared via a via/through-hole contact | 8087 |

Otherwise standard LS-TTL and S-TTL logic. Optocouplers for the IFSS current loops.

## 3. Block diagram (Fig. 3-1, p. 23)

CPU → AD(19:0) → **AR** (DS8282, latched by ALE from the LBC) → local address bus **AB(13:0)H** (hex numbering, i.e. A19..A0) → DS8287 → system address bus **/ADR(13:0)H** on X1.
CPU AD → DS8286 → local data bus **DB(F:0)H** → DS8287 (three devices: /DAT(7:0), /DAT(F:8), byte swap) → **/DAT(F:0)H** on X1.
On the local bus: PROM (max. 32 KB) with PROM/ZPS decoder 74S571, I/O address decoder, PIC, PIT, USART (with IFSS logic → X3), PPI (with jumper field → X5 Centronics), dual-port memory connector X2.
CPU status /S(2:0) → LBC (WG88), SBC (WG88) and ARB (WG89). SBC drives /INTA, /IOWC, /IORC, /MWTC, /MRDC; ARB drives /CBRQ, /BREQ, /BUSY, /BPRO, /BPRN.
CTG (GF84) with reset logic, RDY control (RDY1 local, RDY2 system bus via /XACK), WAIT generator WG.
BTG (GF84, 9.832 MHz) generates /BCLK and /CCLK.
Interrupt matrix (wire-wrap field) → PIC IRQ(7:0) → INTR; NMI OR-ing (CNMI) → NMI.

Notation: signals with suffix "H" are numbered in hex, e.g. AB(13:0)H = AB19..AB0, DB(F:0)H = DB15..DB0.
ZPS = "Zweiportspeicher" = dual-port memory (module ZPS K 2071).

## 4. Clocks, reset, ready (p. 25–30)

- CPU clock CLK 4.915 MHz (= 14.745 MHz / 3, duty cycle high:low 1:2), also feeds LBC/SBC/ARB. OSC (14.745 MHz) on X2:A05.
- PCLK 2.4575 MHz from the CTG for the USART.
- Bus clocks /BCLK and /CCLK 9.832 MHz from the BTG (OSC output), can be disconnected via wire-wrap jumpers; DIL switch S1 disables the BTG OSC for test purposes, external clock then via X2:C04.
- External clock: EFI (X4:B06), CSYN (X4:A06), /SEL-EFI (X4:A08, Low = external).
- Reset: RC network on /RES of the CTG, /AUX-RESET via X4:B02; /INIT via open collector on X1:C10 (≥ 5 ms). Execution starts at FFFF0H.
- RDY1 + /AEN1: local bus (/RDY1C via X4:A07). RDY2 + /AEN2: system bus, /XACK; /AEN2 from /SB-AEN of the arbiter, /RDY2C via X4:B05.
- WAIT generator (74LS175) produces T2, T4, /AENG; automatically inserts one wait state for PROM, ZPS and local I/O accesses.
- Timeout 74LS123 approx. 10 ms, started by every ALE, disabled by /CTIME = Low (X4:A05); TIME-OUT can raise an interrupt via the interrupt matrix (X844).

## 5. Memory (p. 41–46)

| Range | Use |
|---|---|
| 00000–1FFFF | ZPS (dual-port memory on X2, max. 128 KB), otherwise system bus |
| 20000–F7FFF | system bus |
| F8000–FDFFF | system bus or local EPROM (depending on population) |
| FE000–FFFFF | always local EPROM |

/ADR(17:14)H (A23..A20) of the system bus are not driven.

EPROM population (Tab. 3-6/7-9/7-10, p. 42, 75–76): 2×/4× K573RF2 = 4/8 KB, 2×/4× K573RF3 = 8/16 KB, 2×/4× K573RF4 = 16/32 KB (A 7100: 4 × K573RF4 = 32 KB, F8000–FFFFF).
Base address: FE000 (4×RF2), FC000 (4×RF3), F8000 (4×RF4). Two sockets high byte, two low byte; chip selects /PCS0, /PCS1 derived from CS-EPROM and /EN-EPROM.
24-pin EPROMs are inserted so that IC pin 12 sits on pin 14 of the 28-pin socket. Max. access time 390 ns.
PROM size jumpers: decoder X720–X723 (A8/A7), local PROM X715–X719 (Tables 7-9, 7-10).

PROM/ZPS decoder 74S571 (Y622): outputs O1 = /EN-EPROM, O2 = CS-EPROM, O3 = /ZPS-P (ZPS test), O4 = /ZPS. /ZPS ∧ AB(13) → /LB-ZPS-REQ. Contents (bit table) in Appendix 4, p. 133–135 (hard to read in the scan).

## 6. I/O (p. 46–49, Tab. 3-9 to 3-11)

Local I/O 00C0–00DF (not accessible from the system bus): the decoder responds when AB(F:8)=0, AB(7:6)=1, AB(5)=0 → /IO-AACK; CS decoder from AB(4:3). All local registers are 8 bit, even addresses.

| Address | Device | Function |
|---|---|---|
| 00C0 / 00C2 | PIC KR580WN59A | ICW1/OCW2/OCW3, status · ICW2-4/OCW1 |
| 00C8 / CA / CC / CE | PPI KR580WW55A | port A / B / C / control |
| 00D0 / D2 / D4 / D6 | PIT KR580WI53 | counter 0 / 1 / 2 / control |
| 00D8 / 00DA | USART KR580WW51A | data / mode-command-status |
| 0000, 0002, 0040, 0042 | OPS (memory module) | error registers (external, A 7100) |
| 0100 / 0101 | KES | wake-up channel 1/2 (A 7100) |
| 0200 / 0202 | ABS or KGS | status / data (A 7100) |

## 7. Interrupts (p. 50–57, 78–80)

- Master PIC, cascadable over the system bus up to 64 levels; non-bus-vectored (NBV) and bus-vectored (BV) interrupts. A 7100: PIC types 32–39.
- NMI sources: /PFIN (X1:A05, via X742–X743), /ZPS-NMI (X2:A08), more via X815/X816; maskable by PPI PC7 (X901–X923).
- PIT outputs: OUT0 = TMR0-INTR (X842, also X914 for cascading), OUT1 = TMR1-INTR (X841). USART BRK-INTR (X848), SI-RX-INTR, SI-TX-INTR.
- PPI PC1 → SB-INTR-OUT: software interrupt onto system bus /INT(7:0).
- Interrupt matrix wire-wrap pins: system bus /INT0..7 = X807, X808, X813, X826, X806, X812, X835, X827; PIC IRQ0..7 include X823, X843, X829, X810, X825, X828, X814, X811 (Tab. 7-15, p. 78).

A 7100 assignment (Appendix 5, p. 136): IR0 reserved, IR1 BRK-INTR (BREAK key), IR2 TMR0-INTR (timer), IR3 /INT3 (ASP or user), IR4 PB-INTR (printer, PPI), IR5 /INT5 (KES), IR6 SI-RX-INT (USART receive), IR7 /INT7 (ABS/KGS).

## 8. PPI port assignment (Tab. 3-16, p. 64)

- Port A (input): PA0 PBUSY, PA1 SELECT, PA2 /FAULT, PA3 PE, PA6 /HIGH, PA7 /LOW (parity errors from ZPS K 2071).
- Port B: PDAT1..8 to printer (can be an input via PI-T/R).
- Port C: PC0 PB-INTR, PC1 SB-INTR-OUT or /TEST or GATE0-CTL or /EXT-CLK, PC2 /ACK (input), PC3 /STROBE, PC4 /OVERRIDE or PI-T/R, PC5 SET-DC-OFF, PC6 TONE, PC7 NMI-MASK or /NMI-DIS.

## 9. PIT/USART

PIT input clocks selectable: 2458.0 / 1229.0 / 614.5 / 153.6 / 76.8 kHz (divided from the bus clock, jumper field X9xx). Counter 2 = baud clock TXC/RXC for the USART.
A 7100: C0 = 1.229 MHz, C1 = 153.6 kHz, C2 = 1.229 MHz; USART factor 16 → 9600 Bd.
IFSS: 20 mA current loops (TGL 42886), opto-isolated, active/passive via jumpers (Tab. 7-13), max. 9600 Bd at 500 m.

## 10. Connectors (Appendix 2, p. 119–127)

**X1 – MMS 16 system bus** (96-pin DIN 41612, rows a/b/c; only contacts 1–32 used):

| Pin | a | b | c |
|---|---|---|---|
| 1 | /MRDC | /BCLK | /IORC |
| 2 | /MWTC | GND | /IOWC |
| 3 | /BPRN | /BUSY | /INTA |
| 4 | /BPRO | /CBRQ | /BREQ |
| 5 | – | – | ALE |
| 6 | – | GND | – |
| 7 | /INT0 | /INT1 | /INT2 |
| 8 | /INT3 | /INT4 | /INT5 |
| 9 | /INT6 | GND | /INT7 |
| 10 | – | /XACK | /INIT |
| 11 | +5V | – | – |
| 12 | +5V | +12V | +12V |
| 13 | – | GND | – |
| 14 | +5V | – | – |
| 15 | +5V | – | – |
| 16 | /ADR0 | /ADR1 | /ADR2 |
| 17 | /ADR3 | GND | /ADR4 |
| 18 | /ADR5 | /ADR6 | /ADR7 |
| 19 | /ADR8 | /ADR9 | /ADRA |
| 20 | /ADRB | GND | /ADRC |
| 21 | /ADRD | /ADRE | /ADRF |
| 22 | /ADR10 | /ADR11 | /ADR12 |
| 23 | /ADR13 | GND | – |
| 24 | – | – | +5V |
| 25 | – | /BHEN | +5V |
| 26 | – | GND | /CCLK |
| 27 | /DAT0 | /DAT1 | /DAT2 |
| 28 | /DAT3 | /DAT4 | /DAT5 |
| 29 | /DAT6 | GND | /DAT7 |
| 30 | /DAT8 | /DAT9 | /DATA |
| 31 | /DATB | /DATC | /DATD |
| 32 | /DATE | GND | /DATF |

The text additionally names /PFIN on X1:A05, /BCLK output X1:B01, /CBRQ X1:B04, /BPRO X1:A04, /CCLK X1:C26, ALE X1:C05, /INIT X1:C10.
(Possible conflict with the table at A05/C26; check against the schematic.)

**X2 – ZPS (dual-port memory) connector** (96-pin DIN 41612):

| Pin | a | b | c |
|---|---|---|---|
| 1 | /MEM-RD | – | /ZPS-PR |
| 2 | /ADV-MEM-WRT | GND | /ALES |
| 3 | /PROM-LOCK | /ABENC | T4 |
| 4 | – | ZPS-LOCK | CLK-TEST |
| 5 | OSC | – | READY |
| 6 | /SB-RAM-RD | GND | /ALEC |
| 7 | /CSC-DB | /IO-RD | /LB-ZPS-ACK |
| 8 | /ZPS-NMI | /LOW | /SB-RAM-DATA-EN |
| 9 | ZPS-INTR | GND | /HIGH |
| 10 | – | /IO-WT | NMI-MASK |
| 11 | +5V | – | – |
| 12 | +5V | +12V | +12V |
| 13 | – | GND | /SB-AEN |
| 14 | +5V | – | – |
| 15 | +5V | /CSC-ADR | /MBHEN |
| 16 | AB0 | AB1 | AB2 |
| 17 | AB3 | GND | AB4 |
| 18 | AB5 | AB6 | AB7 |
| 19 | AB8 | AB9 | ABA |
| 20 | ABB | GND | ABC |
| 21 | ABD | ABE | ABF |
| 22 | AB10 | AB11 | AB12 |
| 23 | AB13 | GND | ZPS-DIR |
| 24 | /LB-ZPS-REQ | /SB-RAM-MODE | +5V |
| 25 | /ZPS-CS | /CLK-T4 | +5V |
| 26 | – | GND | – |
| 27 | DB0 | DB1 | DB2 |
| 28 | DB3 | DB4 | DB5 |
| 29 | DB6 | GND(?) | DB7 |
| 30 | DB8 | DB9 | DBA |
| 31 | DBB | DBC | DBD |
| 32 | DBE | GND | DBF |

**X3 – IFSS** (25-pin D-sub socket): 1 GND/shield (via X701–X702), 10 SD−, 13 ED−, 14 ED+, 19 SD+, others unused.

**X4 – front panel / test** (26-pin EFS-SK 102/26):

| Contact | A | B |
|---|---|---|
| 1 | GND | TONE |
| 2 | SET-DC-OFF | /AUX-RESET |
| 3 | /S2L | /S1L |
| 4 | /S0L | – |
| 5 | /CTIME | /RDY2C |
| 6 | CSYN | EFI |
| 7 | /RDY1C | – |
| 8 | /SEL-EFI | – |
| 9 | QS1 | /TEST |
| 10 | /S0 | QS0 |
| 11 | /S2 | /S1 |
| 12 | RQ/GT0 | /LOCK |
| 13 | GND | – |

**X5 – Centronics** (25-pin D-sub plug DB25P): 1 /STROBE, 2–9 PDAT1–8, 10 /ACK, 11 PBUSY, 12 PE, 13 SELECT, 14 reserved (/AUTOFEED), 15 /FAULT, 16 reserved (/INITIALIZE or +5V), 17 /SELECT-INPUT (indicates port B direction), 18–25 GND.

## 11. Configuration (chapter 7, p. 71–81)

DIL switch S1 (test only: BTG OSC off / external clock via X2:C04).
Control inputs (Tab. 7-3): /SEL-EFI X4:A08, /RDY1C X4:A07, /AUX-RESET X4:B02, /CTIME X4:A05, /RDY2C X4:B05, /ABENC X2:B03, /CSC-ADR X2:B15, /ALEC X2:C06, RQ/GT0 X4:A12, /PROM-LOCK X2:A03, ZPS-LOCK X2:B04, /ZPS-PR X2:C01.

Wire-wrap jumpers for A 7100 and IGT (Tab. 7-21, p. 81) – factory default:

| No. | Connection | Signal | Function |
|---|---|---|---|
| 1 | X726–X727 | CSYN = Low | no synchronisation |
| 2 | X902–X903 | PIT-C0 | 1.229 MHz for counter 0 |
| 3 | X926–X927 | PIT-C1 | 153.6 kHz for counter 1 |
| 4 | X904–X905 | PIT-C2 | 1.229 MHz for counter 2 |
| 5 | X836–X837 | /BCLK | bus clock to X1:B01 |
| 6 | X804–X820 | /CCLK | constant clock to X1:C26 |
| 7 | X720–X723 | A8 | 4 × K573RF4 |
| 8 | X722–X723 | A7 | 4 × K573RF4 |
| 9 | X717–X715 | ABC | A 7100 monitor |
| 10 | X734–X735 | /CBRQ | to X1:B04 |
| 11 | X738–X739 | ANYRQ = High | |
| 12 | X808–X824 | /BPRO | bus priority out to next arbiter |
| 13–17 | X703–X704, X706–X707, X709–X710, X712–X713, X701–X702 | EDD, EDE, SD−, SDD, shield | IFSS transmitter/receiver active |
| 18 | X928–X929 | PB-INTR | port B interrupt via PC0 |
| 19 | X910–X922 | GATE0-CTL | PIT gate 0 |
| 20 | X932–X933 | /ACK | Centronics |
| 21 | X917–X918 | /STROBE | Centronics |
| 22 | X730–X731 | PI-T/R | PPI driver direction |
| 23 | X930–X931 | SET-DC-OFF | |
| 24 | X919–X920 | TONE | beeper |
| 25 | X901–X923 | /NMI-DIS | NMI masking |
| 26 | X911–X925 | /TEST = Low | |
| 27 | X816–X832 | /NMIOR = High | |
| 28 | X807–X815 | /SBNMI | OPS parity error as NMI via /INT0 |
| 29 | X742–X743 | /PFIN = High | |
| 30 | X843–X848 | BRK-INTR | BREAK interrupt |
| 31 | X829–X842 | TMR0-INTR | interrupt from counter 0 |
| 32 | X810–X826 | /INT3 | level 3, ASP |
| 33 | X809–X825 | PB-INTR | level 4 |
| 34 | X812–X828 | /INT5 | level 5, KES |
| 35 | X814–X830 | SI-RX-INTR | USART receive |
| 36 | X811–X827 | /INT7 | level 7, ABS/KGS |
| 37 | X803–X823 | IRQ0 = Low | |
| 38 | X740–X741 | ALE | ALE to X1:C05 |

Further tables: CPU clock (7-4), timeout (7-5), PIT (7-6/7-7), bus clocks (7-8), arbiter mode X733–X739 (7-11), priority X736/X737, X808–X824 (7-12), IFSS (7-13), parallel port X729–X732 (7-14), interrupt matrix (7-15 to 7-20).

A 7100 initialisation (p. 82–85): bit diagrams for USART mode/command, PIT (counter 2 mode 3, binary, LSB then MSB → 9600 Bd), PPI control word and PIC ICW1–ICW4/OCW1 (single PIC, not cascaded, types 32–39). The bit diagrams are partly illegible in the scan and are not reproduced here.

## 12. What matters for the KiCad schematic (K2771.10)

1. The full logic parts list (section 2) and connector pinouts X1–X5 (section 10) are reliable.
2. The wire-wrap pin numbers X7xx/X8xx/X9xx and DIL switch S1 are parts in the schematic; Tab. 7-21 gives the default jumpers.
3. The signal names in Appendix 3 (p. 128–131) are the same ones used in the scanned schematic (e.g. /LB-ADR, /PROM-IO-EN, /SB-RAM-MODE, LBC-DT/R, /CSC-DB, /CSC-SW, /DIR-SB-DA).
4. Not in the manual: reference designators (D numbers) and exact gate-level wiring; these must come from the scans `schematics/K2771.10/scan/ZVE10_*.TIF`.

## 13. Limitations of this summary

- Appendix 1 (8086 instruction list, p. 89–118) only skimmed; not relevant for the schematic.
- Appendix 4 (74S571 PROM contents) is poorly legible in the scan; better taken from a PROM dump if available.
- Some bit diagrams in chapter 7.6 and tables with handwriting/noise are uncertain.
