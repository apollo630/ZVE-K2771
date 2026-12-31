# New ROM for the A7100_V30IDE: investigation, decisions and plan

Requested by Jens on 2026-12-23. **State (2026-12-31): V2.7 for V30 and 8086 is finished in the simulation, not yet on a machine ([changes](v30ide/README.md#changes-in-v27)). V2.6 is in the EPROMs of the machine, all tests GO, also after a cold start. It corrects the timer error of V2.3 after a cold start. Use, structure and tests: [v30ide/README.md](v30ide/README.md).** This page holds the findings and decisions behind it.
Sources: **[S]** commented [ROM sources](../../original/roms/ROM_A7100/src/README.md), **[K]** KES manual, **[H]** measured on the machine of Jens with the [measuring floppy](../../floppy-images/src/measure/README.md#results-on-the-machine),
**[M]** MUTOS 1700: kernel on the boot floppy of Jens and its KES driver (examined, not in the repository), **[R]** simulation, mostly [`emu.c`](../sim/README.md#fast-simulation-emuc), **[C]** calculation or conclusion.

## Wishes of Jens

1. Well documented source.
2. Title `ACT - A7100 CONFIDENCE TEST, V1.1 V30IDE VERSION` without a line break. (Changed on 2026-12-23 after the first run on the machine: `A C T` with blanks as in the original, new version number V2.0.)
3. Test for a V30 at the beginning, with the code of the [boot floppy](../../floppy-images/src/boot/README.md); error and abort on an 8086.
4. Find out why the floppy driver of the ROM fails at 15 MHz; make it independent of the clock.
5. All tests should pass with the slow and with the fast clock.
6. A test for the SRAM card if no OPS is fitted. OPS stays supported.
7. IDE loader in the ROM as the last boot device, with 3 s (by timer) to cancel, if no bootable floppy is inserted.
8. Further ideas.
9. Does it make sense to keep the clock switching?

## Answers and decisions of Jens (2026-12-23)

| Subject | Answer |
|---|---|
| Order of work | measuring floppy, then the simulation, then the ROM |
| `B` at 15 MHz with the present ROM | `No device ready` |
| ROM chips | AT28C64-15PC (150 ns), corrected on 2026-12-24; before "AT28C64B-12PC, I think" |
| ACT shows the CPU clock and the IDE devices | yes |
| Output | the ACT always prints what it is doing, also when it switches the clock. The title shows a date |
| Clocks in the ACT | 1. short basic test with the slow clock (CPU, check sum, some RAM, timers), 2. switch, complete ACT once at 15 MHz, 3. a test that fails is repeated with the slow clock, to see if the clock or the part is the reason, 4. ~~back to the slow clock for booting~~, replaced by the next line |
| Booting | **at 15 MHz**, decided after the question if the machine could [run at 15 MHz only](#15-mhz-only) and after SCP and MUTOS had started at 15 MHz on the machine |

## Findings

### Space and fixed addresses

- 10,655 bytes are free (5617–7FB5 in segment F800). The IDE loader needs 1,700.
- These places must not move, because programs use them: the entry points FFFB:0008 ff., the KES driver at FD0D:0000 with `kes_read` at FD0D:0381 (called by the MUTOS boot block and by the IDE boot floppy), and the stack that the
  boot routine hands over (unit number 8–11 and address of the read routine; SCP takes its drive from the unit number). New code therefore goes to the free area, and the old places jump there.
- The new title has 48 characters. It fits into one line of 80, but not into the old place (39), so the text moves to the free area.

### Floppy driver at 15 MHz

**Cause, proven on the machine [H]:** after every reset of the KES, so at every `kes_open`, the ROM waits 200 turns of a loop for `BUSY` = 0 (`kes_reset`). At 15 MHz this is over after 1.08 ms, but the KES needs 1.10 to 1.11 ms. So all drives
count as not ready. The same driver with a longer limit opens and reads the drive at 15 MHz, and the unchanged driver reads at 15 MHz if the drive was opened with the slow clock.

Places in `kes.s` that depend on the clock [S]:

| Place | 8086, 4.9 MHz [C] | V30, 3.69 MHz | V30, 15 MHz | What it waits for | Needed [H] |
|---|---|---|---|---|---|
| `kes_reset`: 200 turns, then "no controller" | 4.5 ms | about 4 ms | **1.08 ms** [H] | the KES has to finish its start-up and clear `BUSY` | **1.10–1.11 ms**. 0.48 ms if the KES was already running for 100 ms |
| `kes_command`: 30 `MUL` after the status semaphore | 0.55 ms | about 0.35 ms | about 0.09 ms | nothing is checked. The KES writes status, semaphore, `BUSY` = 0 and the interrupt in this order [K fig. 3.16] | `BUSY` = 0 after 15–17 µs. A start command that comes at once is not lost |
| `kes_reset`: time between reset on (`OUT` 02) and off (`OUT` 00) | | | about 1 µs | nothing. The processor of the KES runs at 3.69 MHz; a Z80 needs a reset of 3 clocks = 0.8 µs | 1 µs is enough, 2 ms change nothing |

- `kes_command` has no time-out at all. If the KES does not answer, the ROM hangs.
- With a device name (`B :F3:`) the ROM repeats the search without end as long as the drive is not ready (`find_device` in `mon_dev.s`).
- 16 commands for one sector each take 1.22 s for 4 KByte, one command for all of them 0.73–0.79 s [H], with a Gotek.

**Comparison with MUTOS** [M], which reads floppies at 15 MHz without problems:

| | ROM | MUTOS |
|---|---|---|
| Wait after a reset | at most 1.08 ms at 15 MHz | fixed delay, about 80 ms at 15 MHz and 0.3 s at the slow clock |
| KES still busy after that | "no controller" | the complete reset is repeated, without a limit |
| End of a command | polls the semaphore, then a counted delay | interrupt, the last step of the KES. No counted delays |
| Status "disk changed" without the end of the command | skipped | handled |

**Plan:** longer reset pulse, wait for `BUSY` = 0 in both places, all time-outs measured with the PIT (for example 1 s after a reset), a time-out also in `kes_command`.

### Places of the self test that depend on the clock

After a hardware reset the clock is always slow. The ACT meets 15 MHz only if the ROM switches the clock itself.

| Test | V30, 3.69 MHz [R] | V30, 15 MHz [R] |
|---|---|---|
| timer 2 at the start, GENERAL timer 0 and 2 (window 4E–6E for 2000H turns of `LOOP`) | 55 | D6. "Timer 2 bad" is fatal error 3 |
| GENERAL timer 1 (window E8–EE) | EA | FA |
| PIC, first dot: waits 10 × `SHR` by 120 for a timer interrupt after 0.42 ms | passes with a reserve of only 2 %. **This is the reason for the limit of 3.75 MHz** that Jens found, see [ide-board](../ide-board/README.md#clock-switching-and-the-reason-for-it) | about 0.1 ms, so `?` |
| KEYBOARD, waits of 20 ms, 0.5 s, 1 s | 20 ms are 33 ms [H] | 20 ms are 8.2 ms [H] |
| KES, time-out of the four diagnostic commands (50,000 turns) | about 1 s | about 0.25 s |
| terminal card: with 512K and more the ROM relies on the length of the RAM test; the KGS needs about 9 s | enough | too early, fatal error 4 |
| USART, PIT, PIC: pauses between two accesses made with `MUL`, or none | enough | enough: with short pauses 2000 accesses to each chip without an error [H] |

The V30 does `SHR` by 120 in 127 clocks, the 8086 in 488. So the delays made with it are too short even at the slow clock: the 7 s for the operator's key are only about 3 s.

The strobes for the port chips are shorter at 15 MHz than the data sheets ask for, see [15 MHz only](#15-mhz-only). The chips in Jens' machine work with them [H].

**Plan:** one delay and time-out routine based on counter 1 (153.6 kHz), with a limit in case the timer is dead. The timer tests get windows for both clocks. The ROM reads the present clock at PA4.

**Output:** the terminal card needs about 9 s after a reset. Before that only beeps are possible. So messages about the first tests and the clock switch are stored and printed as soon as the card is ready. With 512K and more the ROM has to
wait for the card with the timer, because the RAM test is shorter at 15 MHz.

### EPROMs at 15 MHz

The simulation gives one wait state for the EPROMs at every clock, too. So the longest access time is [R]:

| CPU clock | 3.69 MHz | 4.9 MHz | 10 MHz | 12 MHz | 15 MHz |
|---|---|---|---|---|---|
| Slowest EPROM | 510 ns | 375 ns | 165 ns | 135 ns | **100 ns** |

- `/CE` and `/OE` are joined and come from the address decoder, so the time from `/CE` decides. The manual allows 390 ns at 4.9 MHz, so the model is slightly strict.
- **The fitted chips are slower than that by their data sheet, but fast enough in reality.** They are AT28C64-15PC (EEPROM of 8 KByte, 150 ns; [Jens, 2026-12-24](../../docs/verification.md#answers-of-jens-2026-12-24)). 25 comparisons of all four chips at 15 MHz gave no error [H]. Nothing guarantees
  this for every chip and temperature.
- The ROM can check it at every start, see the [recommendation](#recommendation). Faster chips are the simpler way.

**Larger chips (27C128, 27C256, 27C512) need an additional wire on the board, an AT28C64B or 27C64 does not.** Pins 1 and 27 of all four sockets are at +5 V, pin 26 only leads to the wire-wrap pin X716 (netlist). In a chip of 8 KByte pin 26 has no function. In the larger ones it is A13:

- **X716 is not connected in the factory wiring.** Table 7-21 of the manual (page 81) does not list it, and on the [photo of the ROM section](../../original/pics/ZVE-K2771.10_ROM_section.JPG) only X715 and X717 are joined by a wire, X716, X718 and X719 are bare. That is another
  card; the photos of the V30IDE card do not show this place clearly. Without a wire A13 is open, and a larger chip gives random data.
- **X718, directly beside X716, carries +12 V.** A wire on the wrong pin destroys modern chips. Table 7-10 (page 76) even prescribes X716-X718 for the K573RF4; never do this with an EPROM or EEPROM for 5 V.
- The names X715 to X719 are not printed on the board. Seen from the component side as on the photo, the upper row (CC) is X719, X717, X715 from left to right, the lower row (CE) X718, X716. Measure before connecting anything: X719 = +5 V, X718 = +12 V, X716 = pin 26 of the sockets.

With a wire from X716 to X719 (+5 V) a larger chip works with the data in its highest 8 KByte. With X716 at GND the 8 KByte below are used, so two ROM versions would fit into one set. There is no GND pin in this group. This is a change of the board, not a jumper setting, and it has not been tried.

Without a wire, a larger chip can only work if the same 8 KByte are programmed into all its parts (eight times in a 27C512), because then the level of A13 does not matter. The open input is still not clean: if it changes during a read, the access time starts again, which can be too
long at 15 MHz. In all cases four chips are needed, one for each socket, because every EPROM holds one byte of the 16 bit words of one half of the ROM. The simple way is to stay with chips of 8 KByte.
Suitable types (2026-12-23): AT27C256R-45PU or -70PU (45 or 70 ns, can be written once, still made), W27C512-45 (45 ns, erased electrically by the programmer, only from old stock). The fast EEPROMs AT28HC64B-70
and AT28HC256-70 (70 ns) were only found in SOIC and PLCC housings, the DIP version AT28HC64B-70PC is obsolete.

### SRAM card

- Detection: an OPS answers with 0F at its PER (ports 00, 02, 40, 42) after writing 1, the SRAM card has no PER. **OPS and SRAM card can never be fitted together**, because the SRAM card answers every address.
- The RAM test at the start already checks all cells with A55A and 5AA5 and finds address faults, too. Only its result is not shown (patch 3), and an error from E0000 on hangs the ROM (`ram_bank7`).
- Not tested today: single bytes at even and odd addresses (own swap buffer on the card) and **RAM at 15 MHz**. The latter matters, because the card reports ready before its data are valid and works only thanks to the wait states
  ([memory-timing.md](../docs/memory-timing.md#outside-the-data-sheets-at-15-mhz)).
- GENERAL dot 4 (memory time-out) cannot be tested with 992K, there is no free address. With OPS the original test can come back. Dot 9 (port C) can be tested again in both cases.
- The 32K behind the EPROM (F8000–FFFFF) cannot be tested by the CPU.

### Booting from IDE

- **Without a floppy the ACT never boots automatically** [S] [R]: if no drive is ready, `storage_test` ends with NOGO, and the ACT exits to the monitor. A bootable IDE device must count as a ready device.
- **"No bootable floppy" is not recognised today** [S]: the ROM takes the first ready drive and calls whatever is in its first sector. A data floppy can crash the computer.
  Automatic boot of the new ROM: a floppy counts as bootable only if its label is plausible, otherwise the ROM goes on to the next drive. The flags are at 0BH if the first byte is 01 (SCP, CP/K), else at 18AH: bit 0 = 1,
  bits 4–7 = 0, and the block size 12H bytes behind them is 128 or 256. The four known boot disks (SCP 1700, CP/K, MUTOS, IDE boot floppy) pass, a disk filled with E5 or 00 does not. `B :F3:` with a device name starts
  everything, as today.
- An SCP disk with a boot sector but without a system still stops the start with the message of its loader. The ROM cannot see this.
- The loader of the floppy changes variables inside its code, so it cannot run in the EPROM. The ROM therefore got an own one (`loader.s`), which uses the RAM only for variables and buffers.
- It does not have the [known bugs](../../floppy-images/src/boot/README.md#review-2026-12-22) of the floppy version, above all the i-node limit of 2016 and the missing wait for BSY = 0: a bug in an EPROM is harder to replace than one on a floppy.
- Alternative for later: the ROM only reads a small loader from the sectors behind the MBR. Then a new file system or kernel format needs no new EPROM, but somebody has to install the loader on every disk.
- The kernel starts at 15 MHz, see the [decisions](#answers-and-decisions-of-jens-2026-12-23).
- Without the IDE board every access to E010 ff. ends with the bus time-out (10 ms), so the detection must give up after a few accesses.

### V30 test

- The test (`MUL` leaves the zero flag alone on NEC) needs no RAM. It has to come before the test of timer 2: an 8086 at 3.69 MHz is outside its window and would end with fatal error 3 (beeps) without any message.
- A message is only possible after the start of the terminal card (KGS: about 9 s). All bits of the result cell 0:0401 are in use, so the test is simply repeated then. Everything up to there must be 8086 code.
- The new ROM gives a long tone at once and a message as soon as the screen works, then it goes to the monitor without booting.
- The simulation runs an 8086 and would stop there. It needs a switch that imitates the flags of the V30.

### 15 MHz only

Question of Jens (2026-12-23): can the machine run at 15 MHz only, above all with a view to a later clean reimplementation? **Yes. Only the present ROM needs the slow clock.**

#### Software

| Program | At 15 MHz from the first instruction on |
|---|---|
| ROM V1.1 | no. It stops in the first test of timer 2 (fatal error 3) [R] |
| the same ROM with 20 changed constants, see below | complete ACT GO, monitor and boot routine work [R] |
| SCP 1700 V2.2 | starts, `DIR`, `PIP` with writing, BASIC [R]. On the machine it read and wrote floppies at 15 MHz after a start with the slow clock (Jens). It has its own KES driver, only its loader uses the ROM driver |
| CP/K 86 V2.2 | starts, `DIR` [R] |
| IDE boot loader | works [R] |
| MUTOS 1700 | runs at 15 MHz on the machine every day. The kernel also starts at 15 MHz, with the first reset of the KES [R] |

**Confirmed on the machine (Jens, 2026-12-23):** SCP and MUTOS both start at 15 MHz with the present ROM and a [start floppy](../../floppy-images/src/measure/README.md#start-floppy-for-15-mhz). MUTOS has run at 15 MHz for several hours, also with floppies, without errors.

The 20 constants, as an experiment with the ROM V1.1, patched for the RAM (addresses in segment F800):

| Address | Change |
|---|---|
| 34D5, 352B, 364D, 365F, 36E6, 370E, 3786, 3BC1, 3BE0, 3BFE, 3C1B | delay of 0.1 ms: 29 → 116 turns |
| 3978, 4A8B, 4B23; 4AD7 | upper ends of the timer windows: 6E → E6; EE → FE |
| 3EAF | PIC, first dot: 10 → 120 turns |
| 39D0 | USART, time-out of the test character: 256 → 1024 turns |
| 3764 | always wait for the terminal card: two `NOP` instead of the jump |
| 527B, 5530 | `kes_reset` 200 → 65535 turns, `kes_command_to` 50000 → 65535 turns |

This only shows how little depends on the clock. The new ROM gets no such constants, but times from the PIT, and is then right at every clock.

#### Hardware of the present card

**No change is needed.** After a reset the clock is slow, the first instructions of the ROM can switch it (`OUT CE,84`, `OUT CE,94`). `SELCLK` at GND instead of PA4 would do it in hardware: by the equations of the GAL it changes to the fast clock
as soon as the reset ends. But then there is no way back if a part fails.

**Several parts run outside their data sheets.** The machine had no error in the measurement [H], and MUTOS uses all of them at 15 MHz every day, except for the ROM chips:

| Part | At 15 MHz | Data sheet |
|---|---|---|
| D71011C-10 (clock generator) | 15 MHz | 10 MHz |
| 8288, two pieces | period 67 ns | 100 ns |
| 8259A, 8255A, 8253, 8251A | `/RD` 200 ns, `/WR` 133 ns [R] | 8259A 235 and 290 ns, 8255A-5 300 ns for both (from memory), 8253-5 300 ns for both (data sheet), 8251A similar (from memory) |
| 8251A, clock input | 7.5 MHz | about 3 MHz (from memory) |
| ROM chips | 100 ns needed [R] | 150 ns |
| SRAM card | reports ready before its data are valid | works because of the wait states, see [memory-timing.md](../docs/memory-timing.md#outside-the-data-sheets-at-15-mhz) |

**What the clock brings today,** BASIC under SCP 1700 [R]. The first loop took 20 and 6 s on the machine, stopped by hand:

| CPU clock | Read from the SRAM card | `FOR I=1 TO 20000:NEXT` | 2000 × `SIN` |
|---|---|---|---|
| 3.69 MHz | 5 clocks, 1356 ns | 19.9 s | 27.8 s |
| 10 MHz | 6, 600 ns | 8.6 s | 11.8 s |
| **12 MHz** | 6, 500 ns | **7.2 s** | **9.9 s** |
| 13.3 MHz | 7, 526 ns | 7.4 s | 10.0 s |
| **15 MHz** | 7 or 8, 466 or 533 ns | **7.0 s** | **9.4 s** |
| 15 MHz, memory without wait states | 4, 267 ns | 4.3 s | 6.1 s |

With the present wait logic 15 MHz is only 3 to 4 % faster than 12 MHz. If the card ever becomes unstable, an oscillator of 24 MHz instead of 30 MHz is a way out almost without a loss. The fitted ROM chips (150 ns) would still be outside their data sheet, 135 ns are needed at 12 MHz; chips with 120 ns would be inside.
A ROM without counted delays does not care.

#### A new board

One clock is the better design: no second oscillator, no switch, no port bit with side effects (every mode word of the PPI clears port C and the clock bit, bit 5 is the soft reset), and every program has to be tested only once. Conditions:

- **Port chips and ROM get their own number of wait states** from the logic of the board. Then all of them stay inside their data sheets, also old ones, and nothing is lost, because port accesses are rare. Without that, only some CMOS types are fast
  enough (`/RD`, `/WR`): 82C54 95 and 95 ns, 82C55A 150 and 100 ns, MSM82C51A-2 130 and 100 ns (clock at most 6.25 MHz), but MSM82C59A-2 needs 160 and 190 ns (data sheets, 2026-12-23).
- The functions of 8284/D71011, 8288 and 8289 go into programmable logic; the original parts are made for 8 to 10 MHz.
- Bus clock and timers have their own crystal (9.832 MHz) and do not depend on the CPU clock. An idea: one oscillator of 29.4912 MHz gives 14.7456 MHz for the CPU, 9.8304 MHz for the bus and the exact clocks for the timers. All edges then have a
  fixed relation, which saves the synchronisation between CPU and bus [C].
- The high clock pays off only with a faster memory access, see the last line of the table above.
- If a Raspberry Pi replaces the CPU, its speed is a setting of the program. A slow mode for old programs costs nothing there.

#### Recommendation

Accepted by Jens on 2026-12-23 for the new ROM (point 2).

1. **New board: one clock, 15 MHz.**
2. **Present card: the new ROM switches to 15 MHz at once and stays there, also for booting.** The slow clock is no longer needed, but it stays as a safety net, because it is there anyway:
   - Before the switch a small program in the RAM reads the ROM chips and some RAM at 15 MHz (about 0.1 s). If it finds an error, the machine stays at the slow clock and says so, instead of crashing with a dark screen.
   - If a test of the ACT fails at 15 MHz, it is repeated with the slow clock (step 3 above).
3. Steps 1 and 4 of the agreed plan change: the basic test becomes the short check before the switch, and the way back to the slow clock before booting is dropped.
4. All times in the ROM come from the PIT, so that it also works at 12 MHz.

## Further ideas

- Two ROM versions in one EPROM set: only with an additional wire on the board, beside a pin with +12 V, see [above](#eproms-at-15-mhz).
- The ACT shows the measured CPU clock and the IDE devices with name and size (accepted). The monitor line shows the date of the ROM, so that the versions can be told apart.
- A monitor command for the clock instead of the [three steps by hand](../ide-board/README.md#switching-by-hand-from-the-monitor). Done: `Q`, `QS`, `QF` (V2.2).

## Order of work

1. [Measuring floppy](../../floppy-images/src/measure/README.md). Done, the cause of the floppy problem is proven.
2. Simulation of the V30 with clock switch, IDE interface and KES: [`emu.c`](../sim/README.md#fast-simulation-emuc). Done, adjusted to the measurements.
3. New ROM in own source files in [`v30ide/`](v30ide/README.md), with the monitor from the commented sources. Done. The patched ROM used before was removed from the repository on 2026-12-27. `make` compares the monitor byte for byte with the original.
4. Tests in the simulation: 128 cases (V2.7; V2.6: 112), among them SRAM card, OPS, 8086, ZVE without the V30IDE board, no floppy, data floppy, defective RAM, and starts with random delays. Done.
5. Test on the machine: from the test floppy in the RAM done from 2026-12-23 to 26, the last time with V2.6, [all tests GO](v30ide/README.md#results-on-the-machine). In the EPROMs V2.3 since 2026-12-25 and V2.6 since 2026-12-26, [results](v30ide/README.md#results-with-the-eproms). **Open:** the remaining [steps with the EPROMs](v30ide/README.md#first-test-on-the-machine), and the [first test of V2.7](v30ide/README.md#first-test-of-v27) on a second ZVE with an 8086.

## Differences from the plan

- The way back to the slow clock for the timer tests is not needed: the clock is measured against all three timers at once, so one of them can be recognised as bad at every clock.
- The check at 15 MHz also covers the ports of PIC and PPI and reads the EPROMs four times (0.2 s).
- The ZPS and the Winchester disks of the original ROM are not supported any more. The machine has neither, and with a graphics terminal there is no slot for a ZPS.
- `B` with a name of a floppy starts everything, as planned; the automatic start and `B` alone only take floppies with a plausible label.
