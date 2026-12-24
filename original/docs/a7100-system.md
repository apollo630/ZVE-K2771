# A7100: system bus, interrupts, addresses and slots (operating manual, pages 24–37, 67–73, 84)

Extract of "Betriebsdokumentation A 7100, Band 1 (Rechner und Geräte)", doc. no. 1.56.702001.5/53, sections 1.4, 1.5.1, 1.7 and
1.8.1 and figure 1.9.-1. Source: photos of the book pages provided by Jens on 2026-12-22, in the shared project folder as
`handbuch/a7100-betriebsdokumentation-bd1/page024.jpg` … . The self test ACT and the memory layout (p. 99–111) are in
[a7100-act-monitor.md](a7100-act-monitor.md).

Additions from other sources, each with its mark:

- **[edv]** edv-aspekte 1/1987, p. 2–38, shared folder `handbuch/edv-aspekte-1987-1/page002.jpg` … `page038.jpg`. This is an early
  description. Where it differs, the operating manual has priority (Jens, 2026-12-22).
- **[A7150]** "Unterrichtsmaterial für Techniker-Lehrgänge, Arbeitsplatzcomputer A 7150", shared folder
  `A7150-Unterrichtsmaterial-Techniker.pdf` (418 pages, printed page = PDF page − 3 in the first chapters). It describes the successor. Used
  here only where the ROM, the drawing or another source supports it for the A7100.

**[check]** marks an apparent error in a source, **[net]** a comparison with the netlists of the K2771.10.

## Structure

- Masters of the system bus MMS 16 are the ZVE and the KES. OPS (1–3 cards), ABS, KGS, ASP and the system bus port of the ZPS
  are slaves.
- Subsystems with an own secondary bus on X2: ZVE + ZPS, KES + AFS (floppy) + AFP (hard disk), KGS + ABG.
- Bus: at most 44 cm long, 20 partners, 300 pF per line.
- Fig. 1.4.-1: keyboard K7637.9x or K7672 at the IFSS interface of the ZVE, printer at its Centronics interface, monitors
  K7229.22/.24, tablet K6405 at the KGS.
- The A7100 preferably works without a ZPS (p. 28).

## Bus cycles and arbitration (1.4.3, 1.4.4)

- A passive `/BHEN` means a byte transfer over `/DAT0`–`/DAT7`, for even and odd addresses. A word needs an even address and an
  active `/BHEN`. Eight-bit masters such as the KES only use `/DAT0`–`/DAT7`. The byte swap is on the OPS and on the ZVE; the ZPS
  uses that of the ZVE.
- OPS and ZPS respect `/INH1` and `/INH2`, but nothing in the A7100 drives them.
- Serial arbitration with KR580WG89 (8289) and `/CBRQ`. The KES has the higher priority, but works in the mode ANYRQST, so the
  ZVE gets at least every second bus cycle. The bus signal `/LOCK` is not needed in the A7100.
- **[edv]** Serial priority works for at most 3 arbiters in the chain at the bus clock of 9.832 MHz. The arbiter with the highest
  priority has `/BPRN` always active; the others get it from `/BPRO` of the next higher one. A master can get the bus at the
  earliest after the running bus cycle. Whether it releases the bus after each cycle is set by jumpers on every master; with
  `/CBRQ` a master with lower priority can ask for the bus, too.
- **[edv]** ZPS: accesses of the ZVE over the local bus have priority over accesses of other masters over the system bus; an
  access that is already running is finished first. The ZVE recognises by itself if a ZPS is fitted. Without one, accesses
  to the lower 128 KB go to the system bus.
- `/ADR14`–`/ADR17` are held inactive by resistors on the backplane.

## Interrupts (1.4.5)

Wire-wrap field of the ZVE as wired in the A7100 (tab. 1.4.5.-1). **[net]** All pins and signals agree with the netlist and with
[jumpers_K2771.10.txt](../sim/jumpers_K2771.10.txt).

| Source | Pin | Sink | Pin |
|---|---|---|---|
| ZPS parity error `/ZPS-NMI` | wired | NMI | |
| OPS parity error, bus `/INT0` | X838, inverted X807 | NMI logic `INTx` | X815 |
| Power fail `/PFINT` (not used) | X744 | NMI logic | X743 |
| 8087 `MINT` (prepared) | X834 | IR0 | X823 |
| BREAK key, `BRK-INTR` | X848 | IR1 | X843 |
| ZVE timer 0, `TMR0-INTR` | X842 | IR2 | X829 |
| ASP, bus `/INT3` | X818, inverted X826 | IR3 | X810 |
| Centronics, `PB-INTR` | X809 | IR4 | X825; **[check]** the book prints X829, the pin of IR2 |
| KES, bus `/INT5` | X846, inverted X812 | IR5 | X828 |
| Keyboard, `SI-RX-INTR` | X830 | IR6 | X814 |
| ABS or KGS, bus `/INT7` | X802, inverted X827 | IR7 | X811 |

- Not connected: `ZPS-INTR` X839, `TMR1-INTR` X841, `SI-TX-INTR` X840, time-out X844, bus `/INT1` X819/X803, `/INT2` X845/X813,
  `/INT4` X821/X806, `/INT6` X805/X835.
- Instead of X807–X815, X838–X816 (`/NMIOR`) is possible. Then `INTx` is free for another source.
- **Keyboard K7637.9x:** only the receiver interrupt at IR6, as in the table. **Flat keyboard K7672:** receiver and transmitter
  interrupt ORed over `FINTOR` X817 and `SINTOR` X833, and `INTOR` X801 to IR6.
- The open collector inverter X908 → X822 can send an interrupt of the ZVE to the system bus.
- PC7 of the PPI = 0 masks the NMI.

Interrupt codes (tab. 1.4.5.-3, -4): monitor 20H–27H for IR0–IR7, BOS 1810 38H–3FH. In BOS 1810 the ASP acts as a slave PIC at
IR3 and sends its own codes over the system bus, selected by the cascade address on `/ADR8`–`/ADRA` **[edv]**: 58H, 59H timer
channels 0 and 3; 5AH, 5BH IFSP status and data; 5CH, 5DH IFSS send and receive; 5EH, 5FH V.24 send and receive.

## Addresses (1.4.6)

| Memory range | Card |
|---|---|
| 00000–1FFFF | ZPS, from the ZVE and from the system bus; control byte at 00400 from both sides |
| 20000–5FFFF, 60000–9FFFF, A0000–DFFFF | 1st, 2nd, 3rd OPS with a ZPS |
| 00000–3FFFF, 40000–7FFFF, 80000–BFFFF | 1st, 2nd, 3rd OPS without a ZPS |
| F8000–FFFFF | EPROMs of the ZVE, not accessible from the system bus |

| I/O address | Register |
|---|---|
| 0000, 0002, 0040 | parity error register (PER) of the 1st, 2nd, 3rd OPS; 0042 reserved |
| 00C0, 00C2 | PIC of the ZVE |
| 00C8, 00CA, 00CC, 00CE | PPI ports A, B (Centronics data), C, control word (reading not allowed) |
| 00D0, 00D2, 00D4, 00D6 | PIT counters 0, 1, 2, control word (reading not allowed) |
| 00D8, 00DA | USART data; mode and command or status |
| 0100, 0101 | KES wake-up port, channel 1 and 2 (channel 2 is not supported by the firmware). Write 00 = clear interrupt, end of reset; 01 = start; 02 = begin of reset. **Reading leads to a time-out.** 2nd KES: 0102, 0103 |
| 0200, 0202 | ABS or KGS: status (writing clears the interrupt), data. The card occupies 0200–02FF, a 2nd one 0400–04FF |
| 0300 | ASP: write = enable its interrupts. They are off after `/INIT` and after each accepted interrupt |
| 0301 | ASP: writing without effect, reading gives 00 (for BOS 1810) |
| 0302 | ASP: write = RETI |
| 0304 | ASP test loops: D0 internal, D1 local (V.24, 140), D2 remote (V.24, 141) |
| 0306 | ASP: control signals of the IFSP, DAT1–DAT5 = `/S1`–`/S5` |
| 0308–030E | ASP: PIO U855 port A (IFSP status), port B (IFSP data), control A, control B |
| 0310–0316 | ASP: CTC U857 channels 0–3; 1 = baud rate V.24, 2 = baud rate IFSS |
| 0318–031E | ASP: SIO U856 data V.24, data IFSS, control A (V.24), control B |

A 2nd ASP is at 0320–033F.

- **[check]** **[edv]** table 10 has other addresses: KES 0080, ABS or KGS 0100. The ROM V1.1, the card manuals and this manual all have
  KES 0100 and ABS or KGS 0200. The A7150 uses KES 004A and PER 0000 **[A7150]**, so addresses must not be mixed between the computers.
- **[edv]** Word I/O at an even address of an 8 bit port is allowed. The high byte of an output is lost. On input it reads as 00
  from the system bus (passive lines are High, the bus is inverted) and as FF from the local bus. During I/O cycles
  `/ADR10`–`/ADR13` are inactive.
- **[edv]** Interrupt types 0–4 are defined by the CPU, 5–31 reserved, 32–39 belong to the PIC, 40–255 are free. SCP 1700 uses type
  224 for its system calls.
- **[edv]** Memory with SCP 1700: 00400–0103F work area of the monitor and tables of the KES, from 01040 CCP and BDOS, from 03840 BIOS, then
  programs; RAM disk of 318K from 512K of memory on.

## Slots (1.7)

Slot P5 has the highest bus priority, so the KES always comes before the ZVE.

| Slot | Bus priority | Pitch (mm) | a1: graphics | a2: characters | b: with ZPS |
|---|---|---|---|---|---|
| P7 | 4 | 20.32 | ABG | (3rd OPS) | (ZPS or 3rd OPS) |
| P6 | 2 | 20.32 | KGS | ABS | ZVE |
| P5 | 1 | 20.32 | KES | KES | KES |
| P4 | 5 | 20.32 | (2nd OPS) | (2nd OPS) | (2nd OPS) |
| P3 | 3 | 20.32 | ZVE | ZVE | ABS |
| P2 | 6 | **15.24** | 1st OPS | 1st OPS | 1st OPS |
| P1 | 7 | 20.32 | (ASP or 3rd OPS) | (ASP) | (ASP or 3rd OPS) |
| P10 | – | 15.24 | AFS | AFS | AFS |
| P9 | – | 15.24 | (AFP K5172) | (AFP K5172) | (AFP K5172) |
| P8 | – | 15.24 | – | – | – |

Tab. 1.7.-3 (p. 71) calls these placements recommended. Cards in brackets are optional, so set-up b also runs without a ZPS (then the OPS need other addresses, p. 70). The AFP for 5.25" hard disks was still in preparation.

- Secondary bus 1 connects P7 and P6, secondary bus 2 connects P5, P10, P9, P4 and P8 (tab. 1.7.-2). **[check]** The text on p. 70
  calls secondary bus 1 "P2 + P1" twice; the tables put the KGS and the ABG into P6 and P7.
- 896K of memory needs set-up b with three OPS and without an ASP. A machine with KGS and ABG has no ZPS.
- Cards with other firmware must not be used in the A7100. **[check]** p. 67 says that the cards for the A7100 have no type suffix; the KGS manual (section 2.3) calls its A7100 version K7070.10, the [table below](#cards-of-the-a7100-and-the-a7150) has `.10` for ZVE, KES, AFS and KGS.
- P1–P7 are plugged in from the rear (P1 at the bottom, component side up), P8–P10 from the front (P8 at the bottom, component side down). P8 has a pitch of 15.24 mm and the last priority on secondary bus 2. Card and slot must have the same
  pitch. P2 is the only narrow slot at the rear, the OPS exists in both widths for it (OPS manual, section 2.3).
- Priority chains (p. 68–69): the slots between KES and ZVE must hold cards with X1, cards that use interrupts in the KES system must follow the KES on secondary bus 2 without a gap (AFS: slot 10). In the machine of Jens the AFS works in slot 9 with slot 10 empty. Slots behind the last master may stay empty, closed with a blank panel.
- **[check]** **[edv]** table 6 gives 15.24 mm for P6 and 20.32 mm for P2. The operating manual is right, a real machine has the narrow panel in P2 and the [connectors](../pics/A7100-backplane-rear.jpg) of P2 and P3 closer together.

### Cards of the A7100 and the A7150

From the book "Die Arbeitsplatzcomputer A 7100 und A 7150", p. 15 with "Hardware-Übersicht 2" (photo and title from Jens, 2026-12-24):

| Card | only A7100 | only A7150 | both |
|---|---|---|---|
| ZVE (CPU) | K2771.10 | K2771.30 | |
| NDP (numeric data processor) | | K2075 | |
| OPS (256 KByte) | | | K3571 |
| KES | K5170.10 | K5170.20 | |
| AFS (floppy) | K5171.10 | K5171.20 | |
| AFP (hard disk) | | K5172 | |
| ABS | | | K7071 |
| KGS | K7070.10 | K7070.20 | |
| ABG | K7072 | K7075 | |
| ASP | | | K8071 |

- ZVE, KES and KGS of the two computers differ by their firmware. The ABG K7075 is a completely new design, 26 mm high, and needs slot P7, which has a pitch of 27.5 mm in the A7150.
- Cards are set with switches and wire-wrap jumpers. Some settings are reserved for the manufacturer or its service. Users may adapt the interfaces to their devices, for example IFSS active or passive.
- **V.24 of the ASP: set to synchronous at the factory**, because the test there and the test software (PSU) use it like this. Many devices work asynchronously; for them a switch on the ASP must be changed.
- **[check]** The training material of the A7150 calls its AFS K5171.30, this table K5171.20.

## Connector X1 (1.8.1)

**[net]** All 77 contacts that the K2771.10 uses with a bus function agree with table p. 72.

- The K2771 does not use `/ADR14`–`/ADR17` (c23, a24, b24, a25), `/LOCK` (a26), `/INH1`, `/INH2` (b15, c15) and −12 V (b14, c14).
- a5, b5, c5, a10, b11, c11 have no bus connection. The ZVE has `/PFIN` on a5 and ALE on c5, so these two do not reach other cards.
- a6, c6 are reserved; a13, c13 are reserved for a serial bus.
- Open collector: `/INTn`, `/INIT`, `/BUSY`, `/CBRQ`, `/INH1`, `/INH2`. One driver only: `/BCLK`, `/CCLK`. All other bus signals: tristate.
  This fits the drivers in the netlist.

## Keyboards

Both keyboards use 9600 Bd, 8 data bits, 2 stop bits, no parity, and get their supply over the interface cable. The ROM V1.1 finds out
which one is connected.

| | K7637.91, .92 **[edv]** | K7672 (flat keyboard) |
|---|---|---|
| Processor | Z80 (UB880), EPROM | single-chip computer U8820 (Z8) |
| Receiver | none: a 74LS193 counts the High-Low edges of a command, from 15 downwards (K7637 manual p. 7–14, circuit diagram) | serial receiver |
| Commands | few: 00 (reset, count 14), 20 (13), 44 (12), 52 = `R` (11), 55 00 (9), 55 20 … 55 55 (8 … 5) | control sequences like a VT100 **[A7150]** p. 63 |
| Acknowledge | a fixed character from the EPROM after every command | none, but 11H (XON) at the end of a self test |
| After power-on | one invalid character, then the fixed character | not described |
| Dialogue in the ROM | FF 11 arrives without a request by the ROM; `R` → FF `ESC [0n` | `ESC c` → 11; `ESC [5n` → `ESC [0n` |

- **K7672: documented.** `ESC c` = reset with self test, end shown by 11H. `ESC [5n` = status request, answer `ESC [0n` = keyboard
  good, `ESC [3n` = keyboard faulty (**[A7150]** table 1.5.5.1.3.-1, for the K7672.03 and .04). The ROM of the A7100 uses exactly this.
- **K7637.9x: concluded, not documented.** It is the other dialogue in the ROM, and `R` is one of its commands. Its manual (3rd edition
  1987) describes the standard versions only. FF 11 fits "one invalid character, then the fixed character", which every version
  can choose freely in its EPROM. The answer `ESC [0n` is known only from the ROM.
- **Why FF 11 arrives without a request (concluded).** The USART test runs directly before the keyboard test. Its command 37H
  switches the test loop on (DTR and RTS) and thereby the transmitter of the current loop off. The simulation of the netlist shows exactly one
  interruption of the loop current, about 1.3 ms long; the test character 55H stays on the card **[net]**. One High-Low edge is the
  command 00 = reset for a K7637. So the keyboard starts again and reports, after power-on as well as after a RESET with
  the keyboard still supplied. For the K7672 the pulse is the character NUL, which has no effect; it needs `ESC c`.
- `ESC c` has 6 edges, the same number as 55 00 (basic state), so it does no harm to a K7637.
- A dump of the EPROM (K573RF2, in a socket) of a K7637.91 or .92 would settle all of this.
- The ACT of the A7150 accepts only the K7672 **[A7150]** p. 369.

## The ZVE K2771.30 in the A7150 [A7150]

The material describes the same card for the successor. Comparison with the netlists of the K2771.10 **[net]**:

- All 124 wire-wrap pins in the drawing on p. 205 exist in the netlist, no more and no less. All names in the wiring list on p. 204 agree.
- The connectors agree: X1 (p. 169), X3 current loop (p. 172), X5 Centronics (p. 182). So do the port bits of the PPI (p. 180), the wire-wrap
  settings of the current loop (p. 173) and the block diagram (p. 103).
- **One difference:** on p. 22 `INTOR` X801 = `FINTOR` X817 OR `SINTOR` X833 OR `TINTOR` (X928, X809). In the A7150 the printer interrupt
  only reaches IR4 over this third input. The drawing of the K2771.10 has a gate with two inputs (FNBW pins 11, 12), and
  X928 and X809 are only connected with each other. In the A7100 this does not matter, because X809 is wired to IR4 directly. Whether the
  K2771.30 has an additional gate or the text is wrong can only be measured on a card.
- The A7150 wires the interrupts differently: IR4 to `INTOR`; with the graphics card ABG K7075 also IR1 to `/INT1` and IR6 to `/INT6`.

## Power supply and front panel (fig. 1.9.-1, p. 84)

- [Photo of the original front board](../pics/A7100-front-board.jpg) (LED block, RESET key, piezo loudspeaker, connector to the ZVE). A circuit diagram is not available.
- `TONE` of the ZVE goes to the loudspeaker. The status signals of the CPU light HALT (red) or RUN (green).
- `/AUX-RESET` comes from the RESET key, from AC-LOW of the power supplies with a delay of 10 ms, and while the supply is switched
  off.
- **[edv]** After power-on `/INIT` stays active for at least 5 ms. The supplies hold their voltages for 10 ms after the power fail signal.
- `SET-DC-OFF` of the ZVE switches the power supply off, `SET-DC-ON` switches it on again. A fan failure switches it off after
  7 s.

## Check of the simulation against these pages

| Statement | Simulation |
|---|---|
| Interrupt wire field, X1 pinout | same as the netlist, see above |
| Slave PIC on the system bus with cascade address on `/ADR8`–`/ADRA` | `tests.v`, all levels 1–7 |
| Local ZPS access has priority, a running access is finished first | `backplane.v` after the ZPS manual, tests with overlapping accesses |
| Lower 128 KB on the system bus without a ZPS | `tests.v`; `cosim.py --no-zps` |
| The ZVE gets the bus between the cycles of the KES | `tests.v`: at most 2 cycles of the KES during one cycle of the CPU |
| Reading the KES port 0100 leads to a time-out | `backplane.v` answers writes only |
| High byte of a word input from an 8 bit port: 00 (system bus), FF (local bus) | `tests.v` |
| Protocol of the KES: order of the end messages, status byte, status semaphore | `peripherals.py`, same as **[A7150]** p. 109–117 |
| Dialogue with both keyboards | `peripherals.py`, `cosim.py --keyboard k7637` or `k7672` |
