# 1 MiB SRAM card for the A7100, V1.1

Memory card by Jens for the system bus X1. It replaces the OPS K3571 cards in the machine with the [A7100_V30IDE](../README.md).
Received on 2026-12-22 as `A7100_SRAM_V1.1.zip`. The card is a design of its own and is **filed for information**; it is not part of the generated
schematic. It runs unchanged under MUTOS 1700. **SCP 1700 and CP/K do not boot with it**, see [below](#why-do-scp-1700-and-cpk-not-boot).

| Path | Content |
|---|---|
| `kicad/` | KiCad 5 project; [schematic as PDF](kicad/a7100_sram.pdf) |
| `gerbers/` | production data |
| `gal/` | source (`ctrl.pld`, GALasm) and fuse file of the GAL16V8 U1 |
| [`byteswap.txt`](byteswap.txt) | notes by Jens: why the byte swap is needed |
| [`act-with-1mib-emulator.txt`](act-with-1mib-emulator.txt) | notes by Jens: behaviour of the self test with different memory sizes, seen in an emulator |
| `pics/` | `IMG_20231022_172153_795`: card V1.1. `DSC02661`: card V1.0 (the date in the file is wrong). `IMG_20231022_174628_436`: MUTOS with 880k. `IMG_20231022_175204_079`: patched self test. `1M_RAM_*`: machine and emulator with 4 × OPS and the original ROM |

Left out of the repository, still in the zip file in the shared project folder: KiCad backup files and footprint cache, zipped copy of the Gerber files, the IDA database
of the ROM (may contain licence data), the ROM files (identical to [`../rom/`](../rom/)), duplicate photos and photos of the room.

## How it works

- Two BS62LV4006 (512K × 8), low byte U5, high byte U6. The address comes inverted over four 74LS04 (`/ADR1`–`/ADR13` hex, that is A1–A19).
- **No address decoding:** the card answers every memory read and write on the system bus, 00000–FFFFF. `/ADR14`–`/ADR17`, `/INH1` and `/INH2` are not connected.
- The GAL drives `/XACK` as soon as `/MRDC` or `/MWTC` is active, so the card itself never asks for wait states.
- Three 74LS245: low byte, high byte, and a swap buffer that puts `/DAT0`–`/DAT7` on the high byte for byte accesses to odd addresses (needed for the KES and the ZVE).
  The data are stored inverted, which does not matter.
- **No parity, no parity error register** (I/O 00, 02, 40, 42) and no interrupt, unlike the OPS. The self test therefore needs the [patched ROM](../rom/).
- `/BPRN` and `/BPRO` are joined on the card, so it does not interrupt the bus priority chain.
- There is no resistor on the card.
- The CPU sees 992 KByte: at F8000–FFFFF the ZVE selects its EPROM and starts no system bus cycle. Other bus masters (KES) do reach the RAM there.

Checked on 2026-12-22: the nets of the PCB file agree with the schematic drawing for address, data and control lines, and the fuse map `ctrl.jed` agrees with the
equations in `ctrl.pld` (both read by hand). Not measured on hardware.

Small difference: C11 and C12 are 47 µF in the schematic, but the silk screen says 4.7 µF.

## Why do SCP 1700 and CP/K not boot?

Guess by Jens (untested): the memory is completely fitted, so no memory time-out comes. **Status: plausible, not proven.** The code of SCP and CP/K has not been available
yet.

### What is certain

1. **Software cannot see a time-out directly.** The time-out signal of the ZVE ends on wire-wrap pin X844, which is not connected in the A7100
   ([a7100-system.md](../../original/docs/a7100-system.md#interrupts-145)). An access to missing memory ends after about 10 ms and simply returns wrong data. A program that measures the memory
   therefore writes and reads back, or it measures the time.
2. **The boot routine of the ROM is not the problem.** It puts the first record 6 KByte below the end of the RAM (F6800 with 992K), which is RAM. MUTOS starts over the same routine up to this point.
   After that the ways differ: for SCP (first byte 1) the monitor loads the system itself (`boot_scp` in `mon_boot.s`).
3. **992K is a size that no original A7100 has.** The maximum is 896K (E0000), so there has always been a gap between the RAM and the EPROM.
4. The ROM itself ends its search with an explicit comparison with F800 (`ram_fill_next` in `act_init.s`).

### Why the guess is plausible

A search that only tests the start of each block and has no upper limit depends on the gap:

| Step | RAM up to E0000 (896K) | RAM up to F8000 (this card, 4 × OPS) |
|---|---|---|
| 16K, 32K | ends at E0000 | ends at F8000, the EPROM does not take the test value |
| 64K, 128K | ends at E0000 | **never meets a missing block**: the next address after F0000 or E0000 wraps round to 00000, which is RAM again |
| 256K | wraps round, too | wraps round |

In the second case the program would search for ever or overwrite the interrupt pointers at 00000. That fits "does not boot", but whether SCP and CP/K search like this is not known.

The SCP manuals do not answer it. According to "Steuerprogramm SCPX 1700" the memory is described by a table in the BIOS, and up to 1 MByte is supported. How the BIOS fills the table was
not found in the part of the text that could be read.

### Other explanations that are still open

- SCP or CP/K reads the **parity error registers**. Without an OPS nothing answers there; the byte then reads as 00 instead of 0F, which looks like an error in both bytes (conclusion from the bus, not measured).
- The size 992K does not fit a **table or a RAM disk calculation** (SCP: 318K RAM disk from 512K on; CP/K offers one at the start, too).
- The cause is not the memory at all but the **modified ZVE** (V30, clock).

### Tests

1. **Without a soldering iron:** press `C` during the PIC test so that the machine ends in the monitor, insert the SCP disk and enter

   ```
   SW 0:6E2=E000
   B
   ```

   This changes the end of the RAM that the ROM has stored (`act_ram_end`) from 992K to 896K. If SCP boots now, it uses this value. If not, nothing is excluded, because SCP may
   search the memory itself. The first command was tried on the code of both ROMs in an instruction emulator (2026-12-22) and changes the word as intended; the boot was not tried.
2. **Boot the disks in the [simulation](../../original/sim/README.md)** with 1 MiB and with 896K and look at the code that hangs. Needs images of the boot disks. This is the way to a proof.
3. **SCP with 4 × OPS** (real or in an emulator): if it fails there, too, the missing parity registers are not the cause. With an original ZVE this also rules out the V30.
4. **Limit the card to 896K**, see below.

### Proposal: switch between 896K and 1 MiB

Not built, not compiled. The GAL has free inputs. Three wires from X1 and one switch are enough:

| GAL pin | Signal | From |
|---|---|---|
| 5 | `/ADR13` (A19) | X1:a23 |
| 6 | `/ADR12` (A18) | X1:c22 |
| 7 | `/ADR11` (A17) | X1:b22 over a switch; in the other position to +5 V |

```
; answers below E0000 only; pin 7 at +5 V = A17 reads as 0 = complete 1 MiB
ACT = MRDC * /ADR13 + MRDC * /ADR12 + MRDC * /ADR11
    + MWTC * /ADR13 + MWTC * /ADR12 + MWTC * /ADR11
```

- Pins 5 to 7 are declared as `/ADR13 /ADR12 /ADR11`. The equation needs 6 of the 7 product terms of this output; the logic was checked for all input combinations. All other equations depend on `ACT`, except `RAMWRITE`,
  which has no effect without a chip select.
- From E0000 to F7FFF the card then does not answer and the bus time-out comes, as in an original machine.
- 896K is a size that the self test knows. It then runs the parity test, which this card cannot pass, also with the patched ROM. The result is NOGO and the monitor prompt; `B` boots by hand. MUTOS would lose 96 KByte.
