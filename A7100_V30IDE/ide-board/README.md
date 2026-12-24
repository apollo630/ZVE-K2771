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
| Reset, ACT, monitor, boot from floppy | slow, 3.6864 MHz | the ACT fails above 3.75 MHz; the floppy driver of the ROM fails at 15 MHz. Both are faults of the ROM, a [new ROM](../rom/new-rom-plan.md#15-mhz-only) would not need the slow clock |
| After the start of MUTOS | fast, 15 MHz | MUTOS switches the clock. Its own floppy driver works at 15 MHz |

- **Reset selects the slow clock:** `RESET` presets `SLOWFF2`, and R3 (1.5 kΩ) feeds it back to `SELCLK`, because port A of the 8255 is an input after reset.
- **Switching:** make port A an output, write bit 4 (0 = fast, 1 = slow), make it an input again. R3 keeps the level, and a program can read bit 4 to find the present clock.
  The multiplexer for the two unrelated clocks is free of glitches; the source is linked in the file.
- **Why 3.75 MHz** (simulated 2026-12-23 with [`emu.c`](../sim/README.md#fast-simulation-emuc), which uses measured times of the V30): the first test of the **PIC** waits for a timer interrupt after 0.42 ms, with a delay of 10 shifts by 120. The V30
  shifts almost four times faster than the 8086, so the delay is over too early if the clock is higher than 3.76 MHz. This agrees with the limit that Jens found by trying. At 3.6864 MHz the reserve is only 2 %.
- The timer tests of the ACT are not the reason. They let a timer (1.2288 MHz) run during 2000H turns of `LOOP` and allow 4E–6E for the high byte. The V30 needs 16.0 clocks per turn (measured in the RAM on 2026-12-23; one wait state as in the EPROM),
  which gives 55 at 3.6864 MHz and stays inside the window up to 4.3 MHz. At 15 MHz it gives D6, and the ROM stops with fatal error 3.
- **Why the ROM driver fails at 15 MHz** ([measured](../measure-floppy/README.md#results-on-the-machine) on 2026-12-23): after a reset the KES needs 1.10 ms, but `kes_reset` waits only 200 turns of a loop, 1.08 ms at 15 MHz. Everything else in the
  driver works at 15 MHz.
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
- After switching, `B` answers `No device ready` (Jens, 2026-12-23), because the floppy driver of the ROM fails at 15 MHz. The [start floppy](../measure-floppy/README.md#start-floppy-for-15-mhz) boots a system at 15 MHz.
- It also works from BASIC under SCP 1700 (Jens, 2026-12-23): `OUT 206,132` and `OUT 206,148` for 15 MHz; `OUT 206,132:OUT 200,16:OUT 206,148` for the slow clock. `PRINT INP(200)` shows 207 (fast) or 223 (slow).
  `FOR I=1 TO 20000:NEXT` takes 20 s with the slow clock and 6 s at 15 MHz. Reading and writing floppies works in SCP at 15 MHz.
- The feedback resistor R3 has 1.5 kΩ as in the schematic. The 1.3 kΩ in the text are wrong (Jens, 2026-12-23).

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
| AB4, AB5 | not marked; in the netlist BGBW pins 15, 14 and EPROM CGCL pins 7, 6. The photos of 2026-12-24 show two wires at BGBW pins 15 and 14 |

Checked again with the photos of 2026-12-24: [zve-changes.md](../zve-changes.md#check-with-the-photos-of-2026-12-24). GND of CN3 comes from BGAO.10, BGAW.10 and BMBG.7.

`CN1` (control connector), confirmed by Jens on 2026-12-22:

| Signal | Connection on the ZVE |
|---|---|
| `/LBADDRIN` | GNCW (now 74F08) pin 8, separated from the net `/LB-ADR` |
| `/LBADROUT` | the rest of the net `/LB-ADR` |
| `/IORC` | `/IO-RD`, EODI (8288) pin 13 |
| `/AIOWC` | EODI (8288) pin 12, unused in the original |
| `SELCLK` | EDDS (8255) pin 40, PA4 |
| `IDE_LED` | X1:C11, see [zve-changes.md](../zve-changes.md#ide-led-no-7) |
