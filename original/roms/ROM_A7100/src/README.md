# Assembler sources of the A7100 ROM (as86)

Commented sources of the 32 KByte ROM of the CPU card ZVE K2771.10 in the
A7100: monitor V1.1 with the self test ACT ("A 7100 Confidence Test") and the
driver for the disk controller KES. Syntax: `as86` from the bin86 package.

The sources were made by disassembling
[`ZVE-K2771.10.rom`](../ZVE-K2771.10/ZVE-K2771.10.rom). All labels, variable
names and comments are new; the original sources (Intel ASM86/PLM86) are not
known. The result of `make` is identical to the original ROM in all 32768
bytes.

## Build

```sh
sudo apt install bin86 python3 make
make          # build, check the check sum, compare with the original ROM
make rom      # for changed sources: build without comparison, correct the check sum
make split    # write the images of the four EPROMs to build/
```

Results are in `build/`: `a7100.rom` and the listing `a7100.lst`.

`make` runs these steps:

1. `as86 -0 -b` translates `a7100.s`, which includes all other files.
2. `asm86_regreg.py` changes 420 register-to-register instructions from the
   as86 coding (`89 D8`) to the ASM86 coding (`8B C3`) of the same
   instruction. as86 has no option for that. Without this step the program is
   the same, but not the bytes and the check sum.
3. `rom_sum.py` checks the check sum in the last word of the ROM.

## Files

| File | Offset in F800 | Contents |
|---|---|---|
| `a7100.s` | | main file, macros for the unused area |
| `equ.s` | | segments, ports, variables in the RAM |
| `mon_cmd.s` | 0000 | command loop, exceptions, single step, load protocol |
| `mon_regs.s` | 06D0 | saving and restoring the registers of the user program |
| `mon_boot.s` | 0780 | command B, boot routine, device table |
| `mon_conf.s` | 08C0 | configuration of the hardware, messages |
| `mon_parse.s` | 0A58 | line input, expressions, addresses |
| `mon_comm.s` | 0DC0 | commands C M F I O P G T U V W X S D |
| `mon_init.s` | 1703 | hardware initialization |
| `mon_delay.s` | 1952 | delay in milliseconds |
| `mon_io.s` | 1970 | console, printer, host computer |
| `mon_dasm.s` | 1D0E | disassembler (8086 and 8087), service dispatcher |
| `mon_dev.s` | 2CD0 | search for the boot device |
| `act_main.s` | 2D99 | ACT: messages, main sequence, output, fatal errors |
| `act_init.s` | 3684 | ACT: reset entry, timer 2, USART, keyboard, RAM |
| `act_abs.s` | 3C46 | ACT: terminal card ABS or KGS/ABG |
| `act_pic.s` | 3D07 | ACT: interrupt controller |
| `act_rom.s` | 3FD1 | ACT: ROMCHECKSUM and CRCs of the EPROMs |
| `act_ram.s` | 4197 | ACT: recognition of the memory cards ZPS and OPS |
| `act_par.s` | 4453 | ACT: parity logic of the memory cards |
| `act_gen.s` | 4A29 | ACT: timers, time-out logic, parallel port |
| `act_dev.s` | 4CA0 | ACT: disk controller and drives |
| `kes.s` | 50D0 | driver for the disk controller KES, own segment FD0D |
| `vectors.s` | 5617 | unused area, entry points for programs, reset vector |
| `wide.s` | | constants for instructions with 16-bit operands |

## Memory map

| Physical address | Contents |
|---|---|
| 00000 - 003FF | interrupt vectors |
| 00400, 00401 | control byte of the ZPS card, early results of the ACT |
| 00428 - 009CF | variables and stack of monitor and ACT, see `equ.s` |
| 006F0 ff. | data segment 006F of the KES driver |
| 01000 ff. | wake-up block of the KES |
| 01040 - 03047 | buffers of the storage device test |
| F8000 - FFFFF | ROM: code segments F800 and FD0D |

## Notes on the notation

- `br` is always the near jump with 16-bit distance, `jmp` takes the short
  form if possible.
- `seg es` in its own line is the segment override for the next instruction.
- `w_xxx` symbols are defined in `wide.s` at the very end. as86 does not know
  their value yet and so takes the 16-bit form, like the original assembler.
- `label-KORG` is the offset of a label in the segment of the KES driver.
- `mul al,al` and `shr cl,cl` with CL = 78H are delays.
- Times in the comments are nominal values for a CPU clock of 4.9 MHz without
  wait states.

The monitor files are also used by the new ROM of the modified card,
[`A7100_V30IDE/rom/v30ide`](../../../../A7100_V30IDE/rom/v30ide/README.md).
It has its own versions of `mon_boot.s` and `mon_delay.s`.

## Changing the ROM

The entry points in `vectors.s` have fixed addresses and the KES driver must
start at offset 50D0. If a module gets longer or shorter, adapt the fill bytes
in front of `kes.s` (or `KESSEG` and `KORG`) and the `fill` macros at the start
of `vectors.s`. Then use `make rom`.

## Observations

- `usart_result` prints the dot for the USART first and the one for timer 2
  second. The operating manual describes the opposite order.
- `svc_uservec` (define user commands) returns with a wrong stack if AL is
  greater than 2: `pop ds` is missing on this path.
- `par_abort` and `fatal_unused` are never reached.
- `par_same_address` also reports "same address" if the parity registers of
  both cards are unknown.
- The CRCs calculated by `rom_test` are only stored (0:06C0 ff.), the ACT does
  not compare them. GO or NOGO depends only on the check sum.
- `abs_test` reads the data port instead of the status port in front of
  `abs_t8`. The byte is always 55H there, so the check of IBF never fails.
- If the interrupt of the KES does not come, `storage_test` stores 0 as error
  code, so only the "?" is printed and no text "INT:".
- `ram_bank7`: an error in the RAM from E0000 on restarts the test of this bank
  without end, before anything is on the screen. No set-up of the A7100 has
  RAM there (confirmed in the simulation with `--ops 4 --fault ram-top`).
- `keyb_test` tells two keyboards apart: the K7672 waits for a request, the
  K7637.9x sends FF and 11H first. The first is proven by the documentation of
  the K7672, the second is concluded. FF and 11H are probably the answer to
  `usart_test`: its test loop interrupts the current loop once, and the K7637
  counts this like its reset command 00H.

## References

The meaning of registers and status bits of the other cards was first
concluded from the code and then checked with these manuals (all VEB
Robotron-Elektronik Dresden, in German):

| Subject | Source |
|---|---|
| interrupts, memory and I/O addresses | A 7100 Betriebsdokumentation vol. 1, p. 27-37 and 67-71 |
| parity error register (PER) of the OPS | OPS K 3571, sections 2.2.4 and 3.7 |
| control byte 0:0400 of the ZPS | ZPS K 2071, sections 2.2.4 and 3.8 |
| control blocks, functions, error codes of the KES | KES K 5170, sections 3.1.3 and 3.2 |
| status register and start sequence of the ABS and KGS | KGS K 7070, sections 3.1.3 and 3.2.2; ABS K 7071, section 3.2.2.6 |
| control sequences of the keyboard K7672 | A 7150 teaching material for technicians, sections 1.5.5.1.6 and 1.5.5.1.7 (p. 62-64) and 6.3.2 |
| commands of the keyboard K7637 | K 7637 operating manual, 3rd edition 1987, sections 2.1 and 2.2.3 |

The I/O addresses of the KES and the ABS in edv-aspekte 1/1987, table 10, differ
from this ROM and from the operating manual and were not used.
