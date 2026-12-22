# Piggyback board A7100_V30IDE, V1.1

IDE interface and clock generator for the V30, by Jens. Received on 2026-12-22 as `A7100_V30IDE_V1.1.zip`, described by Jens as the
current state. Drawing dated 2023-11-26.

| Path | Content |
|---|---|
| `kicad/` | KiCad 5 project; [schematic as PDF](kicad/a7100_v30ide.pdf) |
| `gerbers/` | production data |
| `gal/` | sources (`.pld`, GALasm) and fuse files of the two GALs. The descriptions in the sources explain the design |
| `next_revision_todos.txt` | wishes for the next revision |

Left out of the repository: KiCad backup files, the footprint cache and the zipped copy of the Gerber files.

## How it works

- The board plugs into the socket of the clock generator DLBG (8284) of the ZVE (U1), with U2 (NEC D71011) in its place. The D71011 divides by 2.
- **Clock:** the GAL U5 switches between 7.3728 MHz (CPU 3.6864 MHz) and 30 MHz (CPU 15 MHz). `SELCLK` High = slow, which is the
  state after reset. The self test ACT needs the slow clock, because it compares CPU and timer.
- `SELCLK` is connected to PA4 of the PPI (EDDS pin 40, unused in the original). R3 holds the last value.
- `CLK` of the D71011 feeds everything that the 8284 fed: CPU, both 8288, 8289, wait generator.
- **IDE:** GAL U4 decodes I/O `Exxx` with the strobes `/IORC` and `/AIOWC`. `/IDEVALID` enables the data buffers, makes READY active and pulls `/LB-ADR` (in through `/LBADDRIN`, out through `/LBADROUT`), so that the system bus drivers stay off.
- No interrupt, no DMA, no IORDY.
- **Two statements in the GAL sources and in the drawing are wrong** (Jens, 2026-12-22): the I/O range `Exxx` does not collide with the AMX P516, these are not I/O addresses of that card.
  And an IDE access does not finish in 4 clocks. Probable reason: `/IDEVALID` waits for `/IORC` or `/AIOWC` and passes two GALs, so READY comes too late for the end of T2 at 15 MHz (not simulated).
- U3 (NE555) stretches the pulses for the IDE LED.

IDE registers, derived from the GAL equations (`/CS1FX` = AB5, `/CS3FX` = AB4, DA0–DA2 = AB1–AB3), only even addresses:

| Address | Block |
|---|---|
| E010, E012 … E01E | command block (data, error/features, … status/command) |
| E02C | control block: alternate status, device control |
| E00x | selects both blocks at once, do not use |

## Built board compared with the files

From the photos of 2024-07-28: revision 1.1, with four SMD capacitors added on the solder side at the two GALs, the D71011 and the 8284 plug
(item 2 of the wish list). The debug connector J1 (item 3) is fitted. The GAL fuse files were not checked against their sources.

## Connection to the ZVE

`CN3` (bus connector). The solder points are marked by Jens in the photo [`ZVE-K2771.10 - IDE.JPG`](../pics/ZVE-K2771.10%20-%20IDE.JPG).
All of them agree with our netlist of the original:

| Signal | Marked at |
|---|---|
| DB0–DB7 | BGAW (8286) pins 1–8; also EPROM CGCL |
| DB8–DB15 (`DBF`) | AEBG (8286) pins 1–8 |
| AB1–AB3 | BGBW (8282) pins 18, 17, 16; also EPROM CGCL pins 10, 9, 8 |
| ABC–ABF | AEBO (8282) pins 15–12; also CIBG pins 5–8, CMBW pins 6, 5, 3, 2, CWCL pins 5, 6, 7, 4 |
| AB4, AB5 | not marked; in the netlist BGBW pins 15, 14 and EPROM CGCL pins 7, 6 |

`CN1` (control connector), confirmed by Jens on 2026-12-22:

| Signal | Connection on the ZVE |
|---|---|
| `/LBADDRIN` | GNCW (now 74F08) pin 8, separated from the net `/LB-ADR` |
| `/LBADROUT` | the rest of the net `/LB-ADR` |
| `/IORC` | `/IO-RD`, EODI (8288) pin 13 |
| `/AIOWC` | EODI (8288) pin 12, unused in the original |
| `SELCLK` | EDDS (8255) pin 40, PA4 |
| `IDE_LED` | X1:C11, see [zve-changes.md](../zve-changes.md#ide-led-no-7) |
