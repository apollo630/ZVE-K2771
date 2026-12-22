# A7100_V30IDE

Modification of a ZVE K2771 by Jens: NEC V30 at 15 MHz instead of the 8086, IDE interface on a piggyback board, separate 1 MiB SRAM
board (A7100_SRAM), patched ROM. The machine runs MUTOS 1700 with an own IDE driver. The unmodified card is in
[`../original/`](../original/README.md).

**Status (2026-12-22): waiting for the design data. The first goal is a complete schematic.**

## Folders

Folders are created when their data arrive.

| Folder | Content | Status |
|---|---|---|
| `ide-board/` | KiCad project of the piggyback board A7100_V30IDE, with production data, logic sources and parts list | missing |
| `sram-board/` | KiCad schematic of the A7100_SRAM board, for information | missing |
| `zve-changes/` | list of all changes on the ZVE: cut tracks, wires, replaced or removed parts, jumpers | missing |
| `rom/` | patched ROM images and what was changed | missing |
| `mutos-ide-driver/` | IDE driver for MUTOS 1700 | missing |
| `boot-floppy/` | adapted boot floppy, own as86 code | missing |
| `schematic/` | result: complete modified ZVE with the piggyback board, changes against the original marked | not started |
| `pics/` | `ZVE-K2771.10 - IDE.JPG`: photo of a K2771.10 with signal names (`DB0`–`DBF`, `AB1`–`ABF`) written into it. It still shows the 8086 and the original crystals | present |

## Plan

1. File the data as received, check that they are complete.
2. Write the changes on the ZVE as a machine-readable list relative to the original netlists
   (`../original/schematics/K2771.10/kicad/netlist/`), so that original and modification cannot drift apart.
3. Check the list against the piggyback board, the ROM and the photos.
4. Generate the schematic of the modified card and compare its netlist with the list.
5. Disassemble the ROM changes against the commented sources of V1.1.

## Open questions

1. Where does the 15 MHz clock come from, and which parts get it? In the original the 8284 (crystal 14.7456 MHz) divides by 3 and
   its 4.915 MHz go to the CPU, both 8288, the 8289, the wait generator and the `T4` logic. A 15 MHz clock from the
   divider would need 45 MHz. The undivided oscillator (`OSC`) would be 14.7456 MHz; this is only a guess.
2. How many wait states do EPROM, on-board I/O and system bus get? A clock at 15 MHz takes 67 ns instead of 203 ns, so the single
   wait state of the original is about three times shorter.
3. The V30 has to keep the `/BHE` level on pin 34 in T2–T4, because the card does not latch it
   ([simulation](../original/sim/README.md#findings-about-the-circuit)). Is there a change for this?
4. Where is the SRAM connected (X1, X2 or CPU socket), which addresses does it use, and does it replace the ZPS and the OPS? ROM V1.1 aborts the self test
   with 1 MiB on the system bus ([details](../original/docs/a7100-act-monitor.md#more-ram-than-the-act-allows)).
5. Which addresses and which interrupt does the IDE interface use?
6. Is the patched ROM based on V1.1, and are its sources available?
