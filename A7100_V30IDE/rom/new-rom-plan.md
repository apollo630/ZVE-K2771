# New ROM for the A7100_V30IDE: investigation and proposals

Requested by Jens on 2026-12-23. **State: under discussion, nothing is implemented.** This page holds the findings behind the discussion.
Sources: **[S]** commented [ROM sources](../../original/roms/ROM_A7100/src/README.md), **[K]** KES manual, **[M]** MUTOS 1700: kernel on the boot floppy of Jens and its KES driver (examined, not in the repository),
**[R]** simulation, **[C]** calculation or conclusion, not measured. V30 clock counts are those of the MAME core (`MUL` 30, `LOOP` 13, `SHR r,CL` 7 + n), without wait states.

## Wishes of Jens

1. Well documented source.
2. Title `ACT - A7100 CONFIDENCE TEST, V1.1 V30IDE VERSION` without a line break.
3. Test for a V30 at the beginning, with the code of the [boot floppy](../boot-floppy/README.md); error and abort on an 8086.
4. Find out why the floppy driver of the ROM fails at 15 MHz; make it independent of the clock.
5. All tests should pass with the slow and with the fast clock.
6. A test for the SRAM card if no OPS is fitted. OPS stays supported.
7. IDE loader in the ROM as the last boot device, with 3 s (by timer) to cancel, if no bootable floppy is inserted.
8. Further ideas.
9. Does it make sense to keep the clock switching?

## Findings

### Space and fixed addresses

- 10,655 bytes are free (5617–7FB5 in segment F800). The IDE loader needs 1,700.
- These places must not move, because programs use them: the entry points FFFB:0008 ff., the KES driver at FD0D:0000 with `kes_read` at FD0D:0381 (called by the MUTOS boot block and by the IDE boot floppy), and the stack that the
  boot routine hands over (unit number 8–11 and address of the read routine; SCP takes its drive from the unit number). New code therefore goes to the free area, and the old places jump there.
- The new title has 48 characters. It fits into one line of 80, but not into the old place (39), so the text moves to the free area.

### Floppy driver at 15 MHz

Three places in `kes.s` depend on the clock [S], times [C]:

| Place | 8086, 4.9 MHz | V30, 3.69 MHz | V30, 15 MHz | What it waits for |
|---|---|---|---|---|
| `kes_reset`: 200 turns, then "no controller" | 4.5 ms | about 3.2 ms | **about 0.8 ms** | the KES has to finish its start-up and clear BUSY |
| `kes_command`: 30 `MUL` after the status semaphore | 0.55 ms | about 0.35 ms | about 0.09 ms | nothing is checked. The KES writes status, semaphore, BUSY = 0 and the interrupt in this order [K fig. 3.16] |
| `kes_reset`: time between reset on (`OUT` 02) and off (`OUT` 00) | | | about 1 µs | nothing. The processor of the KES runs at 3.69 MHz; a Z80 needs a reset of 3 clocks = 0.8 µs |

- **First suspect: the time-out in `kes_reset`** [C]. It runs at every `kes_open`, so at every boot. After a reset the KES initialises itself, checks its EPROMs and asks all drives, and only then looks at the start command [K
  fig. 3.12, 3.13]. The manual gives no time for this. If 0.8 ms are not enough, all drives count as not ready.
- Second suspect: the ROM gives the next command after the semaphore, perhaps before BUSY is 0. The KES stores a start command in a flip-flop [K 3.5.3], so this should do no harm, but it is not clean.
- Third suspect: the reset pulse. It is long enough by calculation, but with little reserve.
- Fourth suspect: the ROM chips, see [EPROMs at 15 MHz](#eproms-at-15-mhz). Less probable, because the monitor works at 15 MHz.
- `kes_command` has no time-out at all. If the KES does not answer, the ROM hangs.
- **Not proven.** The command `B` without a device name at 15 MHz tells the two apart: a hang points to `kes_command`, the message `No device ready` to `kes_reset`. `B :F3:` does not help, because with a device name the ROM repeats the search
  without end as long as the drive is not ready (`find_device` in `mon_dev.s`).

**Comparison with MUTOS** [M], which reads floppies at 15 MHz without problems:

| | ROM | MUTOS |
|---|---|---|
| Wait after a reset | at most 0.8 ms at 15 MHz | fixed delay, about 80 ms at 15 MHz and 0.3 s at the slow clock |
| KES still busy after that | "no controller" | the complete reset is repeated, without a limit |
| End of a command | polls the semaphore, then a counted delay | interrupt, the last step of the KES. No counted delays |
| Status "disk changed" without the end of the command | skipped | handled |

MUTOS initialises the KES before its IDE driver switches to 15 MHz. So MUTOS proves that commands work at 15 MHz, but not that the reset does.

**Proposal:** longer reset pulse, wait for BUSY = 0 in both places, all time-outs measured with the PIT (for example 1 s after a reset), a time-out also in `kes_command`.

### Places of the self test that depend on the clock

After a hardware reset the clock is always slow. The ACT meets 15 MHz only if the ROM switches the clock itself.

| Test | At 15 MHz [C] |
|---|---|
| timer 2 at the start, GENERAL timer 0 and 2 (window 4E–6E for 2000H turns of `LOOP`) | about DB. "Timer 2 bad" is fatal error 3 |
| GENERAL timer 1 (window E8–EE) | about FB |
| PIC, first dot: waits 10 × `SHR` by 120 for a timer interrupt after 0.42 ms | about 0.1 ms, so `?`. **At the slow clock it is about 0.40 ms plus wait states, so hardly any reserve today** |
| KEYBOARD, waits of 20 ms, 0.5 s, 1 s | about 3 to 4 times shorter than at the slow clock |
| KES, time-out of the four diagnostic commands (50,000 turns) | about 0.2 s instead of 1 s |
| terminal card: with 512K and more the ROM relies on the length of the RAM test; the KGS needs about 9 s | too early, fatal error 4 |
| USART, PIT, PIC: pauses between two accesses made with `MUL`, or none | possibly below the recovery times of the chips, to be checked |

The V30 does `SHR` by 120 in 127 clocks, the 8086 in 488. So the delays made with it are too short even at the slow clock: the 7 s for the operator's key are only about 3 s.

Not every failure at 15 MHz would be an error of the program. The [simulation](../sim/README.md#eprom-and-ports-of-the-board-run_localpy) gives one wait state for the ports of the board at every clock, so the strobes get very
short at 15 MHz: `/RD` 200 ns, `/WR` 133 ns. The data sheets ask for more: 8259A 235 and 290 ns, 82C55A-5 300 ns for both; 8253 and 8251A are similar (from memory). The chips work in Jens' machine, but without a guarantee.

**Proposal:** complete ACT at the slow clock, then a short second pass at 15 MHz (clock measurement, RAM, KES, IDE) with its own line, then back to the slow clock. One delay and time-out routine based on counter 1 (153.6
kHz), with a limit in case the timer is dead. The timer test gets a second window for 15 MHz; the window needs a measurement. The ROM reads the present clock at PA4.

### EPROMs at 15 MHz

The simulation gives one wait state for the EPROMs at every clock, too. So the longest access time is [R]:

| CPU clock | 3.69 MHz | 4.9 MHz | 10 MHz | 12 MHz | 15 MHz |
|---|---|---|---|---|---|
| Slowest EPROM | 510 ns | 375 ns | 165 ns | 135 ns | **100 ns** |

- `/CE` and `/OE` are joined and come from the address decoder, so the time from `/CE` decides. The manual allows 390 ns at 4.9 MHz, so the model is slightly strict.
- **The fitted chips are most probably too slow for 15 MHz.** Beside the labels the [photos](../pics/IMG_20240728_114432_119.jpg) show `A…4`, the lower edge of `15PU`, and `1909`: this fits AT28C64B-15PU, an EEPROM of 8 KByte with 150 ns. The monitor
  works with them at 15 MHz, because a chip is usually faster than its data sheet, but nothing guarantees this for every chip and temperature. This is another suspect for the floppy driver, which runs completely from the EPROM.
- The ROM can avoid it: code for 15 MHz runs from a copy in the RAM. Faster chips are the simpler way.

The sockets also take larger chips. Pins 1 and 27 of all four are at +5 V, pin 26 is at the wire-wrap pin X716, which is connected to X719 (+5 V) (netlist). So 27C128, 27C256 and 27C512 fit, too, with the data in their highest 16 KByte, because the
higher address pins are at +5 V. Pin 26 is A13 there: X716 at +5 V selects one half of these 16 KByte, X716 at GND the other. **So two ROM versions fit into one set**, and the present ROM can stay in the machine as a fallback for the new one.
Suitable types (data sheets, 2026-12-23): W27C512-45 (45 ns, erased electrically by the programmer), AT27C256R-45 or -70 (can be written once).

### SRAM card

- Detection: an OPS answers with 0F at its PER (ports 00, 02, 40, 42) after writing 1, the SRAM card has no PER. **OPS and SRAM card can never be fitted together**, because the SRAM card answers every address.
- The RAM test at the start already checks all cells with A55A and 5AA5 and finds address faults, too. Only its result is not shown (patch 3), and an error from E0000 on hangs the ROM (`ram_bank7`).
- Not tested today: single bytes at even and odd addresses (own swap buffer on the card) and **RAM at 15 MHz**. The latter matters, because the card reports ready before its data are valid and works only thanks to the wait states
  ([memory-timing.md](../memory-timing.md#outside-the-data-sheets-at-15-mhz)).
- GENERAL dot 4 (memory time-out) cannot be tested with 992K, there is no free address. With OPS the original test can come back. Dot 9 (port C) can be tested again in both cases.
- The 32K behind the EPROM (F8000–FFFFF) cannot be tested by the CPU.

### Booting from IDE

- **Without a floppy the ACT never boots automatically** [S] [R]: if no drive is ready, `storage_test` ends with NOGO, and the ACT exits to the monitor. A bootable IDE device must count as a ready device.
- **"No bootable floppy" is not recognised today** [S]: the ROM takes the first ready drive and calls whatever is in its first sector. A data floppy can crash the computer.
  Proposal for the automatic boot: a floppy counts as bootable only if its label is plausible, otherwise the ROM goes on to the next drive. The flags are at 0BH if the first byte is 01 (SCP, CP/K), else at 18AH: bit 0 = 1,
  bits 4–7 = 0, and the block size 12H bytes behind them is 128 or 256. The four known boot disks (SCP 1700, CP/K, MUTOS, IDE boot floppy) pass, a disk filled with E5 or 00 does not. `B :F3:` with a device name starts
  everything, as today.
- An SCP disk with a boot sector but without a system still stops the start with the message of its loader. The ROM cannot see this.
- The loader changes variables inside its code, so it cannot run in the EPROM. Simplest way: the ROM copies it to the place where the floppy version runs, the highest 6 KByte of the RAM.
- The [known bugs](../boot-floppy/README.md#review-2026-12-22) of the loader have to be corrected first, above all the i-node limit of 2016 and the missing wait for BSY = 0: a bug in an EPROM is harder to replace than one on a floppy.
- Alternative for later: the ROM only reads a small loader from the sectors behind the MBR. Then a new file system or kernel format needs no new EPROM, but somebody has to install the loader on every disk.
- The kernel should be started with the slow clock, as today; MUTOS switches itself.
- Without the IDE board every access to E010 ff. ends with the bus time-out (10 ms), so the detection must give up after a few accesses.

### V30 test

- The test (`MUL` leaves the zero flag alone on NEC) needs no RAM. It has to come before the test of timer 2: an 8086 at 3.69 MHz is outside its window and would end with fatal error 3 (beeps) without any message.
- A message is only possible after the start of the terminal card (KGS: about 9 s). All bits of the result cell 0:0401 are in use, so the test is simply repeated then. Everything up to there must be 8086 code.
- Proposal: beep at once, message as soon as the screen works, then the monitor, no boot.
- The simulation runs an 8086 and would stop there. It needs a switch that imitates the flags of the V30.

### Keep the clock switching?

The two reasons for it, the timer windows of the ACT and the floppy driver of the ROM, disappear with the new ROM. The question is what remains.

For keeping it:

- **The card runs outside the data sheets at 15 MHz:** D71011C-10 (10 MHz), 8288 (100 ns = 10 MHz), strobes of the port chips, ROM chips, READY of the SRAM card before its data. Only the CPU is made for it (D70116HCZ-16).
  A start with a safe clock shows which part fails, a start at 15 MHz would only show a dark screen.
- SCP 1700 and CP/K were made for 4.9 MHz. The KES driver of SCP 2.2 works with interrupts and has no counted delays, so it could run at 15 MHz, but nobody has tried.
- MUTOS switches by itself, and back at a restart. It exists and costs nothing.

Against it:

- Every program for the start has to be right at two clocks, which doubles the tests.
- Switching with port A of the PPI has side effects: every mode word clears port C (parity NMI off) and the outputs of port A, and bit 5 starts the soft reset.

**Is 15 MHz the right fast clock?** A read from the SRAM card [R]:

| Clock | Clocks per read | Time |
|---|---|---|
| 3.69 MHz | 5 | 1356 ns |
| 8 MHz | 6 | 750 ns |
| 10 MHz | 6 | 600 ns |
| **12 MHz** | 6 | **500 ns** |
| 13.3 MHz | 7 | 526 ns |
| **15 MHz** | 7 or 8 | **466 or 533 ns** |
| 16 MHz | 7 or 8 | 438 or 501 ns |

With the present wait logic 12 MHz is as fast as 15 MHz for memory accesses; only the work inside the CPU is faster at 15 MHz. 10 MHz loses a little more, but keeps the D71011, the 8288 and ROM chips with 150 ns inside their
specifications. A test is simple: another oscillator X2 on the piggyback board (24 or 20 MHz instead of 30 MHz).

**Recommendation:** keep the switch, but change its role: slow is the safe start, the fallback and the clock for old programs, no longer a need of the ROM. On a new board it should have its own latch instead of port A of the
PPI. If only one clock is wanted some day, then rather 10 to 12 MHz than 15 MHz, as long as memory accesses need wait states.

## Further ideas

- **Measuring floppy before the new ROM:** starts like every boot floppy at the slow clock, copies the KES routines into the RAM, switches to 15 MHz and prints times: KES after a reset, semaphore to BUSY, turns of `LOOP` from
  the EPROM, IDE after a reset. Needs no new EPROM and proves or disproves the suspicion about `kes_reset`.
- Two ROM versions in one EPROM set, see [above](#eproms-at-15-mhz).
- The ACT shows the measured CPU clock and the IDE devices with name and size. The monitor line shows the date of the ROM, so that the versions can be told apart.
- A monitor command for the clock instead of the [three steps by hand](../ide-board/README.md#switching-by-hand-from-the-monitor).

## Proposed order of work

1. Measuring floppy, see above.
2. Extend the simulation: V30 flag, clock switch, model of the IDE interface, KES with realistic delays.
3. New ROM in own source files in this folder, built from the commented sources. The present patched ROM stays as it is. Parts that do not change (monitor, disassembler) are compared byte for byte with the original.
4. Test in the simulation with SRAM card, with OPS, without floppy, with a data floppy, with defective RAM; then on the machine.
