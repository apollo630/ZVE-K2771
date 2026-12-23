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

### Clock switching and the reason for it

Sources: Jens (2026-12-22) and his comments in [`clkctrl.pld`](gal/clkctrl.pld); the calculations are ours.

| Phase | Clock | Why |
|---|---|---|
| Reset, ACT, monitor, boot from floppy | slow, 3.6864 MHz | the timer tests of the ACT fail above 3.75 MHz; the floppy driver of the ROM fails at 15 MHz |
| After the start of MUTOS | fast, 15 MHz | MUTOS switches the clock. Its own floppy driver works at 15 MHz |

- **Reset selects the slow clock:** `RESET` presets `SLOWFF2`, and R3 (1.5 kΩ) feeds it back to `SELCLK`, because port A of the 8255 is an input after reset.
- **Switching:** make port A an output, write bit 4 (0 = fast, 1 = slow), make it an input again. R3 keeps the level, and a program can read bit 4 to find the present clock.
  The multiplexer for the two unrelated clocks is free of glitches; the source is linked in the file.
- **Why 3.75 MHz:** the ACT lets a timer (1.2288 MHz) run during 2000H turns of `LOOP` and allows 4E–6E for the high byte, nominal 5E. That is 3.69–4.53 µs per turn. The 8086 needs 4.11 µs at 4.9152 MHz (20.2 clocks).
  The limit of Jens means that the V30 needs about 13.8 clocks per turn. At 3.6864 MHz this gives about 3.75 µs, high byte 6C: inside the window, but close to its end.
  An 8086 at 3.6864 MHz would give 28 and fail. So the slow clock fits the V30 only. The clock count of the V30 has not been checked in its manual.
- **Why the ROM driver fails at 15 MHz (conclusion):** its time-outs are counted loops. `kes_reset` waits 200 turns (about 4.5 ms with the 8086 at 4.9 MHz) for the answer of the KES, `kes_command_to` 50,000 turns
  (about 1.1 s). At 15 MHz both are at least three times shorter.
- More than 10 MHz is outside the specification of the D71011C-10 [comment of Jens].
- With the original memory cards OPS a faster clock would bring little, because of their wait states [comment of Jens].

### Switching by hand from the monitor

Source: `Clock_Speed_Switch.txt` of Jens (2026-12-23), values seen on the machine. Compared with the GAL source, the netlist and the ROM. `I` and `O` are the monitor commands for input and output.

| Command | Result | Meaning |
|---|---|---|
| `I C8` | `DF` | bit 4 = 1: slow. Bit 5 = 0 because of the 1.5 kΩ of the [soft reset](../zve-changes.md#soft-reset-no-5) |
| `O CE,84` | | port A becomes an output. **The CPU runs at 15 MHz from here on**, because the 8255 clears its outputs with every mode word, so bit 4 = 0 |
| `I C8` | `00` | confirms it: all outputs are 0 |
| `O C8,0` or `O C8,10` | | 0 = fast, 10 = slow |
| `O CE,94` | | port A is an input again, R3 keeps the level |
| `I C8` | `CF` | bit 4 = 0: fast |

- The text calls the step `O C8,0` the switch to 15 MHz. It is harmless, but not needed: `O CE,84` and `O CE,94` alone are enough. To go back to the slow clock, all three steps are needed.
- The low digit is `F` only without a printer: bits 0–3 are its status lines.
- **Write only 0 or 10 to C8.** Bit 5 (20) starts the soft reset.
- The mode words also clear port C. In the monitor this changes nothing with the original jumpers: parity NMI is off there anyway, and the printer direction is fixed by a jumper, not by PC4.
- After switching, do not use `B`: the floppy driver of the ROM fails at 15 MHz.
- The text says 1.3 kΩ for the feedback resistor. Schematic, GAL source and netlist say 1.5 kΩ (R3) **[to be confirmed by Jens]**.

### Other explanations in the GAL sources

- `/IDEVALID` contains `/IORC` or `/AIOWC`, so the IDE part stays silent in memory and INTA cycles, whatever is on the address lines. An earlier version of the board used `/ADV-IO-ADR` instead and answered some
  INTA cycles, which gave a [divide error](../zve-changes.md#divide-error-solved) (Jens, 2026-12-23).
- `/LBADROUT` moves the IDE range from the system bus to the local bus. Otherwise the system bus drivers would work against the IDE data buffers during a read.
- Only AB12–AB15 are decoded, to keep it simple. The whole range E000–EFFF belongs to the IDE interface.
- `/IDERESET` is made from `RESET` of the clock generator, because `/RESIN` of the ZVE is too weak to drive the cable.
- `/CS1FX` and `/CS3FX` are AB5 and AB4 without a decoder, see the table.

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
