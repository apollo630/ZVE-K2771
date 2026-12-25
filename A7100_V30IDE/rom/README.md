# Patched ROM of the A7100_V30IDE

**There is a [new ROM](v30ide/README.md) with 15 MHz, IDE boot and a test for the SRAM card.** It is fitted since 2026-12-25. This page describes the patched ROM used before, which stays as a fallback.

ROM V1.1 of the ZVE K2771.10 with patches by Jens, received on 2026-12-22. The patches let the self test (ACT) pass and the computer boot with the
1 MiB SRAM card. Everything else (monitor, disassembler, boot routine, KES driver) is byte for byte the original.

Sources of the statements: **[J]** Jens, **[S]** commented [sources](../../original/roms/ROM_A7100/src/README.md) of the original, **[R]** run of the image in the
[simulation](../../original/sim/README.md), **[P]** photo of the machine, **[C]** conclusion.

## Files

| File | Content |
|---|---|
| `ZVE-K2771.10.rom.patched` | complete image, 32 KByte |
| `ZVE-K2771.10-259.rom` … `-262.rom` | the same image for the four EPROMs. The contents of all four have changed |
| `applyIDAdif.py`, `fixChkSum.py`, `splitRom.py`, `patchRom.sh` | tools of Jens: apply an IDA difference file, correct the check sum, split the image. The last line of `patchRom.sh` copies to a folder on his computer |
| `ZVE-K2771.10_patched.dif` | difference file of IDA Pro, the original of Jens (from the data of the SRAM card) |
| `source-changes.patch` | the patches as changes of the commented as86 sources |
| `Makefile` | `make`: builds the image from the sources; `make dif`: builds it with the tools of Jens. Both results are identical to his image (checked 2026-12-22) |

## Overview

100 of 32768 bytes differ, in six places. Addresses are offsets in segment F800.

| No. | Address | Original | Patched | Purpose |
|---|---|---|---|---|
| 1 | 2D9C–2DC0 | text | text | title shows `(PATCHED)` |
| 2 | 2E6E–2E9F | text | text | new message instead of `Bad RAM …` |
| 3 | 4224–422E | `8F 06 E2 06 8F 06 E0 06 E9 62 EF` | `8B EC C7 46 06 E2 31 90 E9 D5 00` | RAM size not known to the ACT: skip the card and parity tests instead of aborting |
| 4 | 4B8A | `00` | `01` | GENERAL, 4th dot (time-out of a memory access): always GO |
| 5 | 4C6B | `00` | `01` | GENERAL, 9th dot (port C of the PPI): always GO |
| 6 | 7FFE–7FFF | `75 5B` | `3B B8` | check sum of the new contents |

Position in the EPROMs:

| No. | EPROM and address in it |
|---|---|
| 1 | 262 and 260, from 16CE |
| 2 | 262 and 260, up to 174F |
| 3 | 261 and 259, 0112–0117 |
| 4 | 261, 05C5 |
| 5 | 259, 0635 |
| 6 | 261 and 259, 1FFF |

## Why the original ROM does not start with this card

The ACT looks for RAM in steps of 16 KByte up to F8000, where the EPROMs begin. With 1 MiB on the system bus it finds 992 KByte. That is correct, but the ACT
knows only the memory cards of the A7100: one ZPS with 128 KByte and up to three OPS with 256 KByte, so at most 896 KByte. It prints
`Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) !`, aborts and goes to the monitor, although no cell is defective. There is no automatic boot after that. [S] [R]

## The patches in detail

### 1. Title

`A C T  -  A 7100 CONFIDENCE TEST,  V1.1` → `A 7100 CONFIDENCE TEST, V1.1 (PATCHED) `

- **Reason:** the screen shows which ROM is in the machine. [C] The new text has the same length, so nothing moves. `A C T  -` had to go to make room.
- **Side effect:** none.

### 2. Message about the RAM

`Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) !` → `BAD RAM OR UNEXPECTED RAM SIZE, SKIP PARITY TEST`

- **Reason:** belongs to patch 3. The test goes on, so the message now says what is left out. One of two line feeds in front of the text became a blank, therefore the message comes
  directly under `RAM-TEST` and is indented like the lines of the cards.
- **Side effect:** none. The message is used in one more place (`par_abort`), but that code is never reached. [S]

### 3. Skip the test of the memory cards and the parity test

Place: `ram_config_bad` in `act_ram.s`, directly behind the output of the message.

| Original | Patched |
|---|---|
| `pop [act_ram_end]` | `mov bp,sp` |
| `pop [act_bad_banks]` | `mov word [bp+6],31E2h` |
| `br main_abort` | `nop` |
| | `br ram_exit` (4304) |

- **Reason [J]:** the SRAM card has no parity test. An OPS stores a parity bit for every byte and has a parity error register (PER, ports 00, 02, 40, 42). The parity test
  switches the card to the wrong parity, reads a cell and expects an error in the PER and an NMI. A card without parity can do neither.
- **The skip is necessary for a second reason [S]:** the test never gets as far as the parity. The size check stops it before, because 992 KByte are not a multiple of 128 KByte.
- **What would happen without the skip [C]:** even with a size that fits, for example 768 KByte, the SRAM card would give `?` and NOGO in PARITY-TEST, because no PER answers and no NMI comes. After a
  NOGO the ACT does not boot, but goes to the monitor.
- **How it works:** the stack contains, from the top, the RAM size, the map of bad banks, BP and the return address of `ram_test`. The return address points to
  `call parity_test` (31DF). The patch overwrites it with 31E2, the instruction behind this call. `ram_exit` is the normal end of `ram_test`: it restores size, map and BP and returns, now to the test
  GENERAL. The patch has exactly the length of the old code.
- **Size of the RAM:** stays correct (992K). The boot routine needs it, its buffer is 6 KByte below the end of the RAM. [S]
- **With a normal set-up nothing changes:** the code is only reached if the size does not fit. With ZPS and two OPS (640K) the patched ROM runs all tests, with the
  same screen as the original except for the title. [R]
- **Side effects:** see [Defective RAM is not reported](#defective-ram-is-not-reported).

### 4. GENERAL, 4th dot: time-out of a memory access

Place: `gen_memory_bad` in `act_gen.s`, `mov byte [act_int_flag],0` → `1`. The flag decides between `.` and `?`.

- **What the test does:** it reads the first address behind the RAM. No card answers there, so the bus time-out of the ZVE (GLBO, about 10 ms) has to end the access. Counter 0 measures the time and must
  be between B800 and DFFF.
- **Reason:** with 992 KByte the first address behind the RAM is F8000, and there the EPROM answers at once. There is no free memory address left in the machine. In the simulation the counter shows
  FFFB instead of B800–DFFF. Without the patch the line is `. . . ?` with NOGO, and the computer does not boot. [S] [R]
- **Side effect:** the memory time-out is not checked any more, in no set-up. The 5th dot still checks the same one-shot with an I/O access to port FFFF. This test is unchanged. [S]

### 5. GENERAL, 9th dot: port C of the PPI

Place: `gen_port_c_bad` in `act_gen.s`, also `mov byte [act_int_flag],0` → `1`.

- **What the test does:** it reads port C and expects 00.
- **Reason:** this is a consequence of patch 3, not of the SRAM card. The reset routine sets PC4 = 1. Normally the parity test clears it by accident: its routine `nmi_enable` writes the mode word of the PPI
  again, and that clears the outputs of port C. Without the parity test PC4 stays 1, and the test reads 10 instead of 00. Without the patch the 9th dot is `?` with NOGO, and the computer does not boot. [S] [R]
- **Side effect:** port C is not checked any more, in no set-up. PC4 = 1 itself does no harm: the monitor sets this bit, too, and its pin X907 is not wired. [S]

### 6. Check sum

ROMCHECKSUM adds all even and all odd bytes and compares with the last two bytes of the ROM. `fixChkSum.py` calculates them again: 3B for the even and B8 for the odd bytes. Without it the ACT
shows `ROMCHECKSUM ? NOGO` and does not boot. [S] [R]

## Test of the image (2026-12-22)

Runs of `cosim.py`: the instructions run on the simulated **original** ZVE with an 8086 at 4.9 MHz. The V30, the piggyback board and the 15 MHz are not simulated.

| Image | Set-up | Result |
|---|---|---|
| original | 1 MiB on the system bus, KGS | 992K, `Bad RAM …`, `A C T  ABORTED` |
| patched | 1 MiB on the system bus, KGS | 992K, message no. 2, GENERAL with 9 dots and GO, KES GO, `A C T  COMPLETE...GO` |
| patched | ZPS and two OPS, ABS | all tests as with the original, GO |
| patched, but bytes 4B8A and 4C6B as in the original | 1 MiB on the system bus, KGS | GENERAL `. . . ? . . . . ?` NOGO: exactly the two patched dots fail |

The second run agrees with the [photo](../sram/pics/IMG_20231022_174628_436.jpg) of the real machine from `RAM-TEST` to `:F3:`, except for the drives without a diskette. [P]

```
cd original/sim
python3 cosim.py --progress --no-zps --ops 4 --terminal kgs --rom ../../A7100_V30IDE/rom/ZVE-K2771.10-
```

## Defective RAM is not reported

Found while checking the patches, both cases confirmed in the simulation with one stuck bit in the RAM (992K set-up):

| Defective cell | Behaviour |
|---|---|
| 30800 (`--fault ram`) | the RAM test finds the error and notes the bad bank, but **all tests show GO** and the computer would boot |
| E8800 (`--fault ram-top`) | the ACT hangs before the first line on the screen, without any message |

- **First case, caused by patch 3:** the ACT tests every RAM cell with A55A and 5AA5 right after the start and notes defective banks of 128 KByte in `act_bad_banks`. Only the lines `ZPS <=` and
  `OPS <=` print this result, and patch 3 skips them. The original ROM reports such a cell with `OPS <= … ? . NOGO`.
- **Second case, a weakness of the original ROM:** after an error the test goes on with the next bank. For the bank from E0000 on (`ram_bank7`) there is no next one, so it starts the same
  bank again, without end. No original set-up has RAM there, but the SRAM card does.
- Only an error in the first 4 KByte is still reported (fatal error 2, beeps).

## Possible improvements

Proposals, nothing of this is done:

1. Port C (no. 5): instead of "always GO" compare with 10 instead of 00, one byte at 4C5B (`00` → `10`) and 4C6B back to `00`. Then the test works again for this machine. A ZPS/OPS set-up would
   need the original value.
2. Bad banks: print `act_bad_banks` in patch 3 and set NOGO if it is not 0.
3. `ram_bank7`: note the error and end the test instead of starting the bank again.

All three are solved in the [new ROM](v30ide/README.md) (2026-12-23), which replaced this one on 2026-12-25.

## Not in this ROM

- **Floppy at 15 MHz:** the KES driver in this image (50D0–5616) is identical to the original. The ROM needs no patch, because it never runs at 15 MHz: after power-on the CPU
  has the slow clock (3.6864 MHz), and the floppy works. MUTOS switches to 15 MHz after its start, and its own floppy driver works at 15 MHz (Jens, 2026-12-22).
  Details in the [README of the piggyback board](../ide-board/README.md#clock-switching-and-the-reason-for-it).
- **ROM of the KGS:** `KGS-K7070-152.rom` came with the same data. It is not patched: size, CRC-32 (403F4235) and SHA-1 agree with the image that MAME uses for the KGS K7070. It is filed under
  [`original/roms/ROM_KGS_K7070/`](../../original/roms/ROM_KGS_K7070/KGS-K7070-152.rom).
