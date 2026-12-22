# A7100: self test ACT, memory layout and monitor (operating manual, pages 99–111)

Extract of "Betriebsdokumentation A 7100, Band 1 (Rechner und Geräte)", doc. no. 1.56.702001.5/53, sections 2.6 to 2.8.1.
Source: photos of the book pages provided by Jens on 2026-12-22. They are not in the repository; they are in the shared
project folder, `handbuch/a7100-betriebsdokumentation-bd1/page099.jpg` … `page111.jpg`.

Notes marked **[ROM]** come from the disassembled ROM V1.1 ([sources](../roms/ROM_A7100/src/README.md)), notes marked
**[check]** are apparent errors in the book.

## Start

ACT ("A 7100 Confidence Test") is in the EPROMs of the ZVE. It runs after power-on and after RESET, takes about 15 s,
and leaves the programmable chips initialized. Power-on order: monitor, floppy unit (not later than the computer),
computer.

## Screen output (fig. 2.6.-1)

Example: no errors, key `C`, 1 × ZPS, 2 × OPS, bootable disks in all drives.

```
A C T - A 7100 CONFIDENCE TEST,  Vx.y
TEST:                                       STATUS:
USART/TIMER      . .                           GO
KEYBOARD         . . . . .                     GO
ABS or KGS/ABG   . . . . . . . .               GO
PIC              . .*.C.                       GO
ROMCHECKSUM      .                             GO
RAM-TEST             TOTAL MEMORY = 640K
   ZPS <= 128K   .                             GO
   OPS <= 384K   . .                           GO
   OPS <= 640K   . .                           GO
PARITY-TEST      . . . . .                     GO
   ZPS           . .                           GO
   OPS PER 00    . .                           GO
   OPS PER 02    . .                           GO
GENERAL          . . . . . . . . .             GO
STORAGE-DEVICES
   KES           . . . . . . .                 GO
   :F0:          .                             GO
   :F1:          .                             GO
   :F2:          .                             GO
   :F3:          .                             GO
A C T COMPLETE ... GO AND EXIT TO MONITOR
MONITOR A 7100 Va.b
```

A dot means that a step passed, `?` in its place that it failed. The line ends with GO or NOGO.

## Meaning of the dots

| Test | Dots |
|---|---|
| USART/TIMER | Book: 1 = timer 2 within tolerance, 2 = USART loop-back gives a valid status. **[ROM]** V1.1 prints them the other way round: 1 = USART, 2 = timer 2. So `? .` = USART bad, `. ?` = timer 2 bad. The training material of the A7150 (table 6.3.-3) has the order of the ROM. |
| KEYBOARD (K7637.9 or K7672) | 1 self test passed, 2 no undefined keyboard, 3 USART transmit buffer was free, 4 USART received characters, 5 sensible answers. The dialogue with each keyboard is in [a7100-system.md](a7100-system.md) |
| ABS or KGS/ABG | no error of this kind: 1 internal ABG, 2 ABS/KGS EPROM, 3 internal ABS/KGS, 4 data on the interface, 5 ERR, 6 INT, 7 IBF, 8 OBF. These are bits 7 to 0 of the error byte that the card sends (KGS manual, p. 23) |
| PIC | First the mask register is written and read back; a difference ends the test with `?`. 1 interrupt of timer 0 (IR2), 2 INT bit of ABS/KGS (status bit 2, polled), 3 interrupt IR7 after output of `*`, 4 key interrupt IR6. Without a key `?` appears, but the test is still GO. |
| ROMCHECKSUM | sum over F8000–FFFFF, compared with the word at F800:7FFE |
| RAM-TEST | pattern and inverse pattern, word by word from address 0; at most 896K (1 × ZPS, 3 × OPS). ZPS: 0–1FFFF without error. OPS: 1 = lower 128K, 2 = upper 128K of the card. An error in 0–0FFF is fatal. |
| PARITY-TEST | no parity error recorded so far in: the parity error registers (PER) 00, 02, 40, 42 of the OPS cards, and the ZPS (PPI port A bits 6, 7). NMI is masked until here. |
| – ZPS, OPS PER xx | write with odd, read with even parity: 1 = error is registered, 2 = NMI came and reached the right routine. The assignment of PER address to memory range is free and is found by the test; a PER address used twice is reported. |
| GENERAL | 1–3 timers 0, 1, 2 exact; 4 time-out when reading memory F0000 (**[ROM]** V1.1 reads the first address behind the RAM it has found, `gen_memory` in `act_gen.s`); 5 time-out when reading I/O FFFF (both must be unused); 6 PPI port A, 7 port B with 55H, 8 port B with AAH, 9 port C |
| KES | 1 RESET, start operation and BUSY cleared (failure ends the KES test), 2 ROM check sum, 3 SRAM, 4 CTC, 5 DMA, 6 interrupt over IR5, 7 data transfer to the SRAM of the KES and back (buffers from 01040, 2008H bytes) |
| :F0: … :F3: | `.` GO = bootable disk, `?` NOGO = unknown disk or drive error, `.` NOT READY = no disk, door open, drive off or missing |

### More RAM than the ACT allows

The ACT knows at most 896K (1 × ZPS, 3 × OPS). What it does with RAM up to FFFFF, from the ROM sources and confirmed in the simulation
(`cosim.py --ops 4`, 2026-12-22):

1. The CPU never sees RAM at F8000–FFFFF: the PROM decoder selects the EPROM there and no system bus cycle takes place.
2. `ram_init` stops at the ROM, so it finds 992K (end F800). The cells are tested and are good.
3. USART/TIMER to ROMCHECKSUM end with GO. **RAM-TEST fails:** `ram_test` wants a multiple of 128K and a set of ZPS and OPS cards that
   gives this size. 992K is neither. The screen shows

   ```
   RAM-TEST                    TOTAL MEMORY = 992K

   Bad RAM (SIZE,FREQUENCY) or bad CPU (FREQUENCY) !

   A C T  ABORTED...AND EXIT TO MONITOR
   ```

   There is no NOGO. PARITY-TEST, GENERAL and STORAGE-DEVICES do not run and nothing is booted; the monitor works.
4. GENERAL would fail, too, at dot 4: it would read F8000, where the EPROM answers and no time-out comes (checked in the simulation by
   setting the end of the RAM to F800 before this step: `GENERAL . . . ? . . . . .  NOGO`).

So a memory card has to give 256K, 512K or 768K without a gap, with a ZPS from 20000 on, without a ZPS from 00000 on. According to the ROM sources it
also needs a parity error register for every 256K, otherwise PARITY-TEST ends with NOGO (not simulated).

## Operator control

- **BREAK after TONE** (only after RESET, never after power-on): about 3 s after the start there is a tone longer than
  0.5 s. BREAK within 2 s skips the RAM initialization, so the memory can still be analysed. ACT then ends after the
  PIC test. Otherwise a 0.1 s tone marks the start and the end of the RAM initialization.
- **Key during the PIC test**, after `PIC . .*.`:

| Key | Effect |
|---|---|
| `A` | abort, go to the monitor (`ACT ABORTED ... AND EXIT TO MONITOR`) |
| `C` | complete all tests, then monitor |
| `T` | all tests, then boot the program named `TEST` from a disk in BOS 1810 / MUTOS 1700 format |
| `B`, any other key, or none within 6 s | all tests, then boot the operating system (SCP 1700, BOS 1810, MUTOS 1700) |
| space | keyboard test: characters are echoed until DEL, then A/C/T/B within 6 s |
| BREAK | stops ACT with an interrupt (IR1), monitor prompt; no return to ACT with `G` |

The overall result is positive if at least one of F0…F3 is GO and all other tests are GO. Booting takes the first drive
with GO, in the order 0, 1, 2, 3. If no fitting program is found, the computer goes to HALT (red LED); BREAK leads to the
monitor. With a negative result the message is `ACT COMPLETE ... NOGO AND EXIT TO MONITOR`.

## Fatal errors

| Error | Signal |
|---|---|
| 1. no memory, or cells 400H/401H cannot be written | endless fast beeps, RUN LED (green) on |
| 2. error in 0–0FFF (data and stack of ACT and monitor) | RUN (green) and HALT (red) alternate very fast, with endless fast beeps |
| 3. crystals of ZVE and/or memory far off | RUN/HALT alternate with about 3 Hz, no tone |
| 4. ABS or KGS/ABG dead (no screen) | series of 32 fast beeps, then RUN/HALT alternate with about 1 Hz. 1 series = IBF error, 2 = data error, 3 = both |

## Memory layout (tab. 2.7.-1)

| Range | Use |
|---|---|
| 00000–003FF | interrupt pointers (all point to monitor routines after the first run). **[ROM]** Only types 00–04 and 20–27 do |
| 00400–00FFF | data of monitor and ACT; not allowed for other programs |
| 01000–0103F | wake-up blocks for the KES. **[check]** the book says "64 Kbyte", the range is 64 bytes |
| 01040–XC7FF | user and system RAM |
| XC800–XFFFF | buffer during booting, in the topmost RAM. **[check]** the book says 6 Kbyte, the range is 14 Kbyte |
| Y0000–F7FFF | no memory (Y = X + 1) |
| F8000–FFFFF | EPROMs with monitor and ACT |

| RAM | 256K | 384K | 512K | 640K | 768K | 896K |
|---|---|---|---|---|---|---|
| X | 3 | 5 | 7 | 9 | B | D |

## State of the chips after ACT and monitor (2.7.2)

| Chip | Values |
|---|---|
| USART | mode CEH, command 17H |
| PPI | mode 94H |
| PIT | counter 0 mode 30H, counter 1 mode 70H, counter 2 mode B6H, baud rate count 8 (9600 Bd) |
| PIC | ICW1 17H, ICW2 20H, ICW4 1DH, mask FDH (only IR1 = BREAK enabled) |

## Monitor interrupt routines (2.7.3, 2.7.4)

- The monitor is a variant of the MMS 16 monitor. Its interrupt routines save all registers in the SAVE area, need 8
  places on the user stack, block external interrupts and NMI for a while, send a non-specific EOI for PIC interrupts,
  and show interrupt type, program counter and prompt. `G` or `N` returns to the program.
- INT1 (trap, command `N`): lowest priority. PIC interrupts must be blocked separately (Q argument of `N`). After
  operations on segment registers or SP several instructions run at once. After REP only 1-byte string instructions
  are handled correctly.
- INT2 (NMI, for example parity error): remove the cause before continuing, otherwise the NMI comes again inside the monitor.
- INT3: after a programmed INT3 the saved address is that of the next instruction. After a breakpoint set by `G` it
  is the address of the breakpoint, whose instruction has not been executed yet; the other breakpoints are deleted.
- BREAK works through IR1. It needs an unmasked IR1, enabled CPU interrupts and an intact pointer and routine.

The monitor commands themselves start in section 2.8 (page 111) and are not covered by the photos. See the
[ROM sources](../roms/ROM_A7100/src/README.md), files `mon_cmd.s` and `mon_comm.s`.
