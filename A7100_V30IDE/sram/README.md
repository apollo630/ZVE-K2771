# A7100_SRAM - 1 MiB SRAM card V1.1

Memory card for the system bus X1 of the A7100. It replaces the memory cards OPS K3571 in a computer with the [A7100_V30IDE](../README.md) and needs a ROM that supports memory without parity.
MUTOS 1700 runs unchanged. SCP 1700 and CP/K need a [patched disk](#operation-with-scp-1700-and-cpk). Origin and checks of the statements: [verification record](../../docs/verification.md#6-sram-card).

| Path | Content |
|---|---|
| `kicad/` | KiCad 5 project; [schematic as PDF](kicad/a7100_sram.pdf) |
| `gerbers/` | production data |
| `gal/` | source (`ctrl.pld`, GALasm) and fuse file of the GAL16V8 U1 |
| [`byteswap.txt`](byteswap.txt) | note on the byte swap |
| [`act-with-1mib-emulator.txt`](act-with-1mib-emulator.txt) | behaviour of the self test with different memory sizes in an emulator |
| `pics/` | `IMG_20231022_172153_795`: card V1.1. `DSC02661`: card V1.0. `IMG_20231022_174628_436`: patched self test and MUTOS with 880k. `1M_RAM_4x_K5371`: machine with 4 × OPS and the original ROM. `1M_RAM_MUTOS`: MUTOS with 878k |

## Function

- Two BS62LV4006 (512K × 8), low byte U5, high byte U6. The address comes inverted over four 74LS04 (`/ADR1`–`/ADR13` hex, that is A1–A19).
- **No address decoding:** the card answers every memory read and write on the system bus, 00000–FFFFF. `/ADR14`–`/ADR17`, `/INH1` and `/INH2` are not connected.
- The GAL drives `/XACK` as soon as `/MRDC` or `/MWTC` is active, so the card itself never asks for wait states.
- Three 74LS245: low byte, high byte, and a swap buffer that puts `/DAT0`–`/DAT7` on the high byte for byte accesses to odd addresses (needed for the KES and the ZVE).
  The data are stored inverted, which does not matter.
- **No parity, no parity error register** (I/O 00, 02, 40, 42) and no interrupt, unlike the OPS. The self test therefore needs the [new ROM](../rom/v30ide/README.md).
- `/BPRN` and `/BPRO` are joined on the card, so it does not interrupt the bus priority chain.
- There is no resistor on the card.
- The CPU sees 992 KByte: at F8000–FFFFF the ZVE selects its EPROM and starts no system bus cycle. Other bus masters (KES) do reach the RAM there.

Capacitors: C11 and C12 are 47 µF in the schematic, but the silk screen says 4.7 µF.

## Operation with SCP 1700 and CP/K

Unchanged disks of SCP 1700 V2.2 and CP/K 86 V2.2 do not boot with 1 MiB. Both systems look for the end of the RAM in steps of 128K, without an upper limit. With 1 MiB there is no gap, so the search never ends.

### The search loop

The SCP disk contains the source of its BIOS. The CP/K disk has exactly the same 21 bytes of machine code.

```
LL1:    ADD  CX,2000H       ; next 128K, starts with 2000
        MOV  DS,CX
        MOV  DX,[BX]        ; save the word (BX = 0)
        MOV  AX,5555H
        MOV  [BX],AX
        CMP  [BX],AX        ; still there?
        JNE  LL6            ; no: end of the RAM
        MOV  [BX],DX        ; restore the word
        JMPS LL1
```

- With at most 896K the word at E0000 is missing, the bus time-out ends the access and the comparison fails: the search ends with CX = E000.
- With 1 MiB the word at E0000 is there. The next segment is E000 + 2000 = 0000 (16 bits), which is RAM, and so on for ever. The EPROM at F8000 is never tested, because the steps go from E0000 to 00000.
- Four OPS cards give the same picture. Neither parity nor the V30 is involved.
- **SCP has the loop twice:** in the loader on the first tracks and again in `SCP.SYS`. With 1 MiB the last thing on the screen is `SCP-Version 2.2` from the loader.
  CP/K hangs after the line `Drucker: Centronics`.
- Behind the loop both systems look up the text for the size in a list from 128 to 896 in steps of 128. So 896K is the most they know.
- The end of the RAM that the ROM has stored (`act_ram_end`, 0:06E2) is not used. Changing it in the monitor does not help.

### SCP 1700 V2.2 boots only from F0 and F1

The BIOS of this disk has a fixed format for every drive (disk parameter blocks, 26 bytes per drive): F0 and F1 are 5.25" double-sided with 2 reserved tracks, F2 and F3 single-sided with 3 reserved
tracks. The ROM boots from the first drive that is ready, and the loader goes on with this drive. From F3 it looks for the directory on cylinder 3, head 0 instead of cylinder 2, head 0.

- Set the drive to F0 or F1, or
- give F3 the block of F1. It is there three times: 181C (loader), 2BB64 (`SCP.SYS`), 8881C (another copy of the loader); copy the 26 bytes from 17E8, 2BB30, 887E8.
  F3 then no longer reads single-sided disks.

### Solutions

1. **Limit the card to 896K** with the switch described below. No change to any disk, works for every version that uses this loop.
2. **Patch the disks.** The loop fits into the same 21 bytes with a limit at E0000:

   | | Bytes |
   |---|---|
   | old | `81 C1 00 20 8E D9 8B 17 B8 55 55 89 07 39 07 75 04 89 17 EB EB` |
   | new | `80 C5 20 80 FD E0 74 0D 8E D9 8B 07 F7 17 39 07 F7 17 75 EC 90` |

   ```
   again:  add  ch,20h
           cmp  ch,0E0h        ; 896K: stop without a test
           je   end
           mov  ds,cx
           mov  ax,[bx]
           not  word ptr [bx]  ; RAM: the word changes
           cmp  [bx],ax
           not  word ptr [bx]  ; restore it, NOT does not change the flags
           jne  again
           nop
   end:
   ```

   Offsets in the examined images: SCP 187C (loader), 2C091 (`SCP.SYS`) and 8887C (another copy of the loader); CP/K 3C6E. Work on a copy of the disk.

Another version of a disk may have other offsets: search for the old 21 bytes.

In both cases SCP and CP/K use 896K, the last 96K stay unused.

### Proposal: switch between 896K and 1 MiB

This switch is a proposal and not part of the card. The GAL has free inputs. Three wires from X1 and one switch are enough:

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

- Pins 5 to 7 are declared as `/ADR13 /ADR12 /ADR11`. The equation needs 6 of the 7 product terms of this output. All other equations depend on `ACT`, except `RAMWRITE`,
  which has no effect without a chip select.
- From E0000 to F7FFF the card then does not answer and the bus time-out comes, as in an original machine.
- 896K is a size that the self test knows. It then runs the parity test, which this card cannot pass with the ROM V1.1. The result is NOGO and the monitor prompt; `B` boots by hand. MUTOS would lose 96 KByte.
