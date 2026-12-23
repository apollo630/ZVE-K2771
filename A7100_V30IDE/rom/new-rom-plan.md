# New ROM for the A7100_V30IDE: investigation and proposals

Requested by Jens on 2026-12-23. **State: under discussion, nothing is implemented.** This page holds the findings behind the discussion.
Sources: **[S]** commented [ROM sources](../../original/roms/ROM_A7100/src/README.md), **[K]** KES manual, **[M]** kernel of MUTOS 1700 on the boot floppy of Jens (examined, not in the repository),
**[C]** calculation or conclusion, not measured. V30 clock counts are those of the MAME core (`MUL` 30, `LOOP` 13, `SHR r,CL` 7 + n), without wait states.

## Wishes of Jens

1. Well documented source.
2. Title `ACT - A7100 CONFIDENCE TEST, V1.1 V30IDE VERSION` without a line break.
3. Test for a V30 at the beginning, with the code of the [boot floppy](../boot-floppy/README.md); error and abort on an 8086.
4. Find out why the floppy driver of the ROM fails at 15 MHz; make it independent of the clock.
5. All tests should pass with the slow and with the fast clock.
6. A test for the SRAM card if no OPS is fitted. OPS stays supported.
7. IDE loader in the ROM as the last boot device, with 3 s (by timer) to cancel.
8. Further ideas.

## Findings

### Space and fixed addresses

- 10,642 bytes are free (5617–7FA8 in segment F800). The IDE loader needs 1,700.
- These places must not move, because programs use them: the entry points FFFB:0008 ff., the KES driver at FD0D:0000 with `kes_read` at FD0D:0381 (called by the MUTOS boot block and by the IDE boot floppy), and the stack that the
  boot routine hands over (unit number 8–11 and address of the read routine; SCP takes its drive from the unit number). New code therefore goes to the free area, and the old places jump there.
- The new title has 48 characters. It fits into one line of 80, but not into the old place (39), so the text moves to the free area.

### Floppy driver at 15 MHz

Two places in `kes.s` depend on the clock [S]:

| Place | 8086, 4.9 MHz | V30, 3.69 MHz | V30, 15 MHz | What it waits for |
|---|---|---|---|---|
| `kes_reset`: 200 turns, then "no controller" | 4.5 ms | about 3.2 ms | **about 0.8 ms** | the KES has to finish its start-up (check of its EPROMs, poll of the drives) and clear BUSY |
| `kes_command`: 30 `MUL` after the status semaphore | 0.55 ms | about 0.35 ms | **about 0.09 ms** | nothing is checked. The KES writes status, semaphore, BUSY = 0 and the interrupt in this order [K fig. 3.16] |

- **First suspect: `kes_reset`** [C]. It runs at every `kes_open`, so at every boot. If the time is too short, all drives count as not ready. The manual gives no time for the start-up.
- MUTOS does the same reset sequence, but then waits a fixed time of about 0.3 s at the slow clock and about 80 ms at 15 MHz before it looks at BUSY [M], about 100 times longer than the ROM. During operation it waits for the interrupt, the last
  step of the KES. It also initialises the KES before its IDE driver switches to 15 MHz.
- Second suspect: the ROM gives the next command after the semaphore, perhaps before BUSY is 0. The KES stores a start command in a flip-flop [K 3.5.3], so this should do no harm, but it is not clean.
- `kes_command` has no time-out at all. If the KES does not answer, the ROM hangs.
- **Not proven.** A hang would point to `kes_command`, the message `No device ready` to `kes_reset`.
- Proposal: wait for BUSY = 0 in both places, time-outs measured with the PIT (for example 1 s after a reset), a time-out also in `kes_command`.

### Places of the self test that depend on the clock

After a hardware reset the clock is always slow. The ACT meets 15 MHz only if the ROM switches the clock itself.

| Test | At 15 MHz [C] |
|---|---|
| timer 2 at the start, GENERAL timer 0 and 2 (window 4E–6E for 2000H turns of `LOOP`) | about DB. "Timer 2 bad" is fatal error 3 |
| GENERAL timer 1 (window E8–EE) | about FB |
| PIC, first dot: waits 10 × `SHR` by 120 for a timer interrupt after 0.42 ms | about 0.1 ms, so `?`. **At the slow clock it is about 0.40 ms plus wait states, so hardly any reserve today** |
| KEYBOARD, waits of 20 ms, 0.5 s, 1 s | about 3 to 4 times shorter than at the slow clock |
| terminal card: with 512K and more the ROM relies on the length of the RAM test; the KGS needs about 9 s | too early, fatal error 4 |
| USART, PIT, PIC: pauses between two accesses made with `MUL`, or none | possibly below the recovery times of the chips, to be checked |

The V30 does `SHR` by 120 in 127 clocks, the 8086 in 488. So the delays made with it are too short even at the slow clock: the 7 s for the operator's key are only about 3 s.

Proposal: one delay and time-out routine based on counter 1 (153.6 kHz), with a limit in case the timer is dead. The timer tests get a second window for 15 MHz; the ROM reads the present clock at PA4. The window needs a measurement.

### SRAM card

- Detection: an OPS answers with 0F at its PER (ports 00, 02, 40, 42) after writing 1, the SRAM card has no PER. **OPS and SRAM card can never be fitted together**, because the SRAM card answers every address.
- The RAM test at the start already checks all cells with A55A and 5AA5 and finds address faults, too. Only its result is not shown (patch 3), and an error from E0000 on hangs the ROM (`ram_bank7`).
- Not tested today: single bytes at even and odd addresses (own swap buffer on the card) and **RAM at 15 MHz**. The latter matters, because the card reports ready before its data are valid and works only thanks to the wait states
  ([memory-timing.md](../memory-timing.md#outside-the-data-sheets-at-15-mhz)).
- GENERAL dot 4 (memory time-out) cannot be tested with 992K, there is no free address. With OPS the original test can come back. Dot 9 (port C) can be tested again in both cases.
- The 32K behind the EPROM (F8000–FFFFF) cannot be tested by the CPU.

### Booting from IDE

- **Without a floppy the ACT never boots automatically** [S]: if no drive is ready, `storage_test` ends with NOGO. A bootable IDE device must count as a ready device.
- **"No bootable floppy" is not recognised today** [S]: the ROM calls whatever is in the first sector. Proposal: a sector with 128 equal bytes (00, E5, F6, FF …) counts as not bootable, everything else is started as before. A floppy with other
  data can still crash the computer.
- The loader changes variables inside its code, so it cannot run in the EPROM. Simplest way: the ROM copies it to the place where the floppy version runs, the highest 6 KByte of the RAM.
- The [known bugs](../boot-floppy/README.md#review-2026-12-22) of the loader have to be corrected first, above all the i-node limit of 2016 and the missing wait for BSY = 0: a bug in an EPROM is harder to replace than one on a floppy.
- The kernel must be started with the slow clock; MUTOS switches itself.
- Without the IDE board every access to E010 ff. ends with the bus time-out (10 ms), so the detection must give up after a few accesses.

### V30 test

- The test (`MUL` leaves the zero flag alone on NEC) needs no RAM and can be the first instruction after the reset. A message is only possible after the start of the terminal card, so the result is kept until then.
- The simulation runs an 8086 and would stop there. It needs a switch that imitates the flags of the V30.

## Proposed order of work

1. Measuring floppy: runs at the slow clock, copies the KES routines into the RAM, switches to 15 MHz and prints times (KES after a reset, semaphore to BUSY, turns of `LOOP` from the EPROM, IDE after a reset). Needs no new EPROM.
2. Extend the simulation: V30 flag, clock switch, model of the IDE interface, KES with realistic delays.
3. New ROM in own source files in this folder, built from the commented sources. The present patched ROM stays as it is.
4. Test in the simulation with SRAM card, with OPS, without floppy, with defective RAM; then on the machine.
