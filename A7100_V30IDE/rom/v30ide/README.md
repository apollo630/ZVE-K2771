# New ROM for the A7100_V30IDE

ROM for the ZVE K2771 with V30 or 8086, with or without the V30IDE board, requested by Jens on 2026-12-23. The monitor is the one of the original ROM V1.1 with three changed parts, now called V1.5; self test (ACT), disk drivers and boot routines are new.

**State (2027-01-01): V2.7 runs on a machine with an 8086, with the SRAM card and with one and three OPS, all tests GO. The files here are the edition of 2027-01-01, which only differs in the [names of the CPUs](#changes-in-v27). V2.6 is in the EPROMs of the V30IDE card and stays there.** V2.7 also supports the 8086 and a ZVE without the V30IDE board, see [changes in V2.7](#changes-in-v27). Its first test is on a second card, a ZVE K2771.50 with its original 8086 ([steps and results](#first-test-of-v27)). With V30, 15 MHz and IDE it only ran in the simulation.
V2.6: all tests GO, also after a cold start; the timer error of V2.3 is gone ([results with the EPROMs](#results-with-the-eproms)). Before that it ran from the [test floppy](#test-floppy-the-rom-in-the-ram) without an error, like V2.0 and V2.2 to V2.4 ([results](#results-on-the-machine)): start from IDE, clock commands, BREAK and `OFF` work; SCP and MUTOS start from F3 (V2.0).
V2.6 reads the timers in the right order, see [changes in V2.4 to V2.6](#changes-in-v24-to-v26). V2.3 was in the EPROMs on 2026-12-25 and 26; V2.4 and V2.5 never were. The remaining steps are in [first test on the machine](#first-test-on-the-machine).
Some CF cards (Cisco, no-name) stay `NOT READY`: the DOM covers their status, no ROM can change this ([test floppy](../../../floppy-images/src/cf-test/README.md#results-on-the-machine-version-11)).

**Every step of the self test, every symbol and message, and the new monitor commands: [doc/ACT-Monitor.md](doc/ACT-Monitor.md)**, also as [PDF](doc/ACT-Monitor-V2.7.pdf).

Why it is made this way: [new-rom-plan.md](../new-rom-plan.md). The ROM used before (V1.1 with patches of Jens for the 1 MiB card) was removed from the repository on 2026-12-27; it is still in the history.

## What is new

| Wish of Jens | Solution |
|---|---|
| Documented source | one file for each subject, every routine with its inputs and outputs, see [source files](#source-files) |
| Title in one line, with a date, `A C T` as in the original | `A C T - A7100 CONFIDENCE TEST, V2.7 V30IDE VERSION, 2027-01-01` (in `title.s`). V1.1 is the version of the original. The monitor has three changed parts (command list, boot command, delay), so it prints `V1.5` |
| V30 test at the beginning | with the code of the boot floppy. Up to V2.6 the ROM ended in the monitor with an 8086; since V2.7 it runs with both |
| Floppy driver independent of the clock | all waits are measured with a timer. The cause of the trouble at 15 MHz was a wait of 1.08 ms where the KES needs 1.10 ms |
| All tests pass at both clocks | the same: no counted loops, except in the signals for fatal errors |
| Test for the SRAM card, OPS still supported | both kinds of cards are recognised, see [RAM-TEST](#meaning-of-the-dots) |
| IDE loader as last boot device, 5 s to cancel | see [booting](#booting) |
| Clock | short test with the slow clock, then **15 MHz, also for booting**. A test that fails is repeated with the slow clock. The screen says what happens |
| CPU clock and IDE devices are shown | measured clock; name and size of the devices |

New ideas that came with it: check of EPROMs, RAM and ports at 15 MHz before they are needed, monitor command `Q` for the clock, name of a bad EPROM, address of the first RAM error, error codes of the KES, name of the floppy.

### Changes in V2.7

One ROM for the V30 and the 8086, for the card with the V30IDE board, for an unmodified ZVE and later for the Raspberry Pi card. Wish of Jens, released by him on 2026-12-31. The CPU detection, the name V30IDE and the clock switch stay.

There are two editions of V2.7. They can be told apart by the date in the title:

| Date in the title | Names of the CPU on the screen | Where |
|---|---|---|
| 2026-12-31 | `INTEL 8086`, `NEC V30` | in the EPROMs of the ZVE K2771.50 until its CPU socket is fitted |
| 2027-01-01 | `8086`, `V30` | files of this repository |

The ROM can only recognise the type of the CPU, not its manufacturer: an 8086 can also come from another company or be a Soviet clone, and the V30 was not only made by NEC (Jens, 2027-01-01). Nothing else was changed, all tests were repeated in the simulation.

| Subject | V2.6 | V2.7 |
|---|---|---|
| 8086 | long tone, message, monitor | all tests, automatic boot. The clock always stays slow, `QS` and `QF` give `Bad Command` |
| Reading of IDE sectors | `INSW`, an instruction of the V30 | `IN`, `STOSW`, `LOOP`. The test kernel needs 0.24 instead of 0.17 s at 15 MHz (simulation) |
| Clock measurement | only V30 | also 8086: the same formula, other numbers of shifts |
| ZVE without the V30IDE board | NOGO for the clock and for IDE, no automatic boot | `CLOCK SWITCH` and `IDE` show `NOT FITTED`, no error, boots from floppy |
| Port A of the PPI (clock switch, status of the printer) without the board | output for some microseconds: drives against the printer | always an input |
| Missing terminal card | no signal in the simulation, the ROM runs on without a screen | 32 beeps after 20 s |
| Monitor | V1.4, `Q` unknown with an 8086 | V1.5, `Q` shows the clock with every CPU |

**How the board is found** (`board_find` in `clock.s`): it is there if the slow clock is outside 4.30–5.40 MHz (the board has 3.69, the original ZVE 4.92 MHz), or if the IDE interface answers twice. So the Raspberry Pi card with 4.9 MHz is recognised by its IDE addresses, and a defective IDE interface of the V30IDE board still gives NOGO. If timer 0 is defective and the clock is 4.92 MHz, the ROM assumes no board, because then nothing can be driven by mistake.

With the V30IDE board and a V30 nothing changes: port A is an output for about 4 µs at the switch to 15 MHz, as in V2.6 and MUTOS.

**MUTOS from the IDE device does not run with an 8086, whatever the ROM does:** the IDE driver in its kernel looks for a V30. The original MUTOS floppy runs with an 8086 (2026-12-31) ([details](../../../docs/project-notes.md)).

### Changes in V2.4 to V2.6

Reason: the timer error at cold starts with V2.3, see [results with the EPROMs](#results-with-the-eproms). Asked for by Jens on 2026-12-25. The monitor is unchanged (V1.4).

**V2.6 removes the cause.** The PIT on the card holds only one latched value at a time. Up to V2.5 the ROM latched all three timers and then read them, so the timers 1 and 2 were read while they counted, and a value could be wrong by 256 ticks. V2.6 latches and reads one timer after the other (`clock_run` in `clock.s`). [Measurements and proof](../../../floppy-images/src/timer-test/README.md#cause).

Starts in the simulation with 200 different mixtures of 3 and 4 wait states of the SRAM card (`emu.c --ram-mix`), which move the moment of every access a little:

| ROM | NOGO | Good, with the message `TIMERS DISAGREED` | Good, no message |
|---|---|---|---|
| V2.3 | 17 | - | 183 |
| V2.5 | 0 | 14 | 186 |
| **V2.6** | **0** | **0** | **200** |

**V2.4 and V2.5 made the ROM tolerant** before the cause was known. They assumed that single accesses to the PIT fail at 15 MHz. This has never been seen on the machine, but the PIT works outside its data sheet there, so V2.6 keeps all of it as a reserve:

- **Measurements are repeated.** If the timers disagree, the clock is measured again, up to 99 times at 15 MHz (`TIMER_REPEAT`; V2.4: 9 times) and 9 times with the slow clock (`TIMER_REPEAT_SLOW`), with a pause of 12 ms (`CLOCK_PAUSE`). The first good measurement counts, the line is GO, and a message shows the counts of the three timers: `TIMERS DISAGREED (9830 1229 14023), REPETITIONS: 1`. So the next error of this kind also tells which timer was wrong and by how much. The interrupt of timer 0 (`PIC` 1) and the time-outs (`GENERAL` 4 and 5) are repeated in the same way.
- **Extra wait of 0.1 s** after the switch to 15 MHz (`CLOCK_SETTLE`). Nothing measured so far shows that it is needed; it only costs 0.1 s.
- **Waits survive a bad access** (`time.s`). Found in the simulation while looking for the cause: V2.3 can hang for ever if one single load of timer 1 is lost, and one wrong read can end a time limit 427 ms too early. V2.4 checks that the timer counts, rejects impossible values and starts the timer again.
- **Texts:** `TIMERS DISAGREE` instead of `EXPECTED AT LEAST 7.50 MHz` if the clock is right. If the clock switch has no effect, the ACT goes on with the slow setting and no longer prints that the slow clock is too fast.

Comparison in the simulation (`emu.c --pit-noise`): 40 starts for each row, at 15 MHz every access to the PIT fails with the given probability.

| Accesses that fail | V2.3 | V2.4 |
|---|---|---|
| 1 of 1000 | 16 NOGO, 24 hang, end with a fatal error or do not finish | 40 GO |
| 1 of 200 | 39 NOGO, 1 hangs or ends with a fatal error | 40 GO |
| 1 of 50 | 40 NOGO | 40 GO |

Also 864 starts with exactly one bad access, at each place in turn: V2.4 always starts the system, in 292 of them with a message. V2.5: the same with 1620 places, including the loading of the baud rate.

**V2.5** was made on the same day, before V2.4 was put into EPROMs, because the error came back at the second cold start. More repetitions cost nothing if there is no error, at most 5 s for a line if a timer is dead.
V2.5 also checks timer 2 after it has been loaded for the baud rate of the keyboard; in V2.4 one lost access left the keyboard dead until RESET.

| Accesses that fail | V2.4 | V2.5 |
|---|---|---|
| 3 of 100 | 40 GO | 40 GO |
| 5 of 100 | 39 GO, 1 NOGO | 40 GO |
| 8 of 100 | 30 GO, 10 NOGO | 38 GO, 2 NOGO |
| 10 of 100 | 10 GO, 30 NOGO | 39 GO, 1 NOGO |

**A remedy in the hardware:** the PIT is soldered (photos of the card, 2026-12-24). The [82C54-2](https://flint.cs.yale.edu/cs422/readings/hardware/82C54.pdf) has the same pins, is a superset of the 8253 and needs strobes of only 95 ns for reading and writing; the card gives 200 and 133 ns at 15 MHz. It can also hold the values of all three timers at once. Not necessary for V2.6.

## Use

### EPROMs

`make` writes four images with 8 KByte each to `build/`. The names are the ones of the original set:

| File | Replaces | Socket | Contents |
|---|---|---|---|
| `v30ide-262.rom` | `ZVE-K2771.10-262.rom` | CGCL | F8000–FBFFF, even addresses |
| `v30ide-260.rom` | `ZVE-K2771.10-260.rom` | AWCL | F8000–FBFFF, odd addresses |
| `v30ide-261.rom` | `ZVE-K2771.10-261.rom` | BOCL | FC000–FFFFF, even addresses |
| `v30ide-259.rom` | `ZVE-K2771.10-259.rom` | AHCL | FC000–FFFFF, odd addresses |

Always change all four. `v30ide.rom` is the complete image for the simulation. At 15 MHz the EPROMs should have 100 ns or less; the AT28C64-15PC in the machine have 150 ns and work there, see [EPROMs at 15 MHz](../new-rom-plan.md#eproms-at-15-mhz).

### What the screen shows

Start without a floppy, times from the simulation, IDE devices as on the machine. The times are seconds after RESET; before 9 s the terminal card runs its own self test, so the first lines are stored and come together. The machine is slower: `A C T  SUCCESSFUL` comes 23.6 s and `BOOTING FROM :I0:` 28.8 s after RESET (measured on 2026-12-30), see the [simulation](../../sim/README.md) for the reasons.

```
 2.9  long tone. BREAK is possible until 6.5
 6.6  beep: start of the RAM test, 9.4 beep: end
 9.5  A C T - A7100 CONFIDENCE TEST, V2.7 V30IDE VERSION, 2027-01-01
       TEST:                                                        STATUS:
      CPU 3.69 MHz   . . . .      V30                                 GO
      CPU 15.00 MHz  . . . . .    CLOCK SWITCHED                      GO
      USART/TIMER    . .                                              GO
      KEYBOARD       . . . . .                                        GO
      RAM-TEST                    TOTAL MEMORY = 992K
        RAM <= 992K  . . . . . . . .                                  GO
      ABS or KGS/ABG . . . . . . . .                                  GO
12.8  PIC            . . *. ?.                                        GO         3 s for a key: A, C or T
12.9  ROMCHECKSUM    .                                                GO
12.9  GENERAL        . . . - . . . . .                                GO
12.9  STORAGE-DEVICES
13.1    KES          . . . . . . .                                    GO
13.1    :F0:         .                                             NOT READY
13.1    :F1:         .                                             NOT READY
13.1    :F2:         .                                             NOT READY
13.1    :F3:         .                                             NOT READY
13.2    IDE          . .                                              GO
13.2    :I0:         .   PQI IDE DiskOnModule, 125 MiB                GO
13.3    :I1:         .   SanDisk SDCFH-128, 122 MiB                   GO
13.5  A C T  SUCCESSFUL...NOW BOOTING SYSTEM
      NO BOOT FLOPPY. BOOTING FROM IDE, ANY KEY = MONITOR: 5             counts down
18.6  BOOTING FROM :I0: /mutos ... OK
```

`.` = good, `?` = bad, `-` = not possible here. The ACT is positive if all lines are GO and at least one floppy drive or IDE device is ready.

If a test fails at 15 MHz, a line with `AT 3.69 MHz` shows the same test with the slow clock. If it passes now, `15.00 MHz IS TOO FAST FOR THIS TEST, STAYING AT 3.69 MHz` follows. Otherwise the clock is not the reason, and the computer goes back to 15 MHz.
In both cases the ACT ends with NOGO in the monitor. The checks of the timers are repeated at 15 MHz first; if a repetition is good, the line is GO with a message below it.

### Meaning of the dots

| Line | Dots and messages |
|---|---|
| CPU 3.69 MHz | with the type of the CPU, `V30` or `8086`. 1 always good, 2 RAM 00000–00FFF, 3 clock and timer 0, 4 check sum of the EPROMs |
| CPU 15.00 MHz | check by a program in the RAM: 1 clock has changed, 2 frequency and timers, 3 EPROMs, read four times, 4 copying from EPROM to RAM, 5 ports of PIC and PPI. An error in 1, 3, 4 or 5: `STAYING AT 3.69 MHz`; only a clock that is too slow: `EXPECTED AT LEAST 7.50 MHz`; only timers that never agree: `TIMERS DISAGREE`. Every faster clock is right, the value on the screen is always measured |
| CLOCK SWITCH | instead of the line for 15 MHz, always `-`: `NOT FITTED` without the V30IDE board, `15 MHz ONLY WITH A V30`, `NOT USED` for an 8086 on this board |
| USART/TIMER | 1 USART, 2 timer 2 |
| KEYBOARD | 1 self test, 2 ready code 11H, 3 transmitter, 4 all characters have come, 5 all characters are right. K7637.9x and K7672 |
| RAM-TEST | `RAM`: memory without parity, for example the SRAM card (the ROM cannot see which card it is), one dot for 128 KByte (the last one for 96). OPS: a line for each card, one dot for each half. `FIRST ERROR AT 2000:3456: A55A WRITTEN, A55B READ`: a difference in the two right digits is in the low byte (chip U5 of the SRAM card), in the left ones in the high byte (U6) |
| PARITY-TEST | only with OPS: no parity error so far in the parity error registers (PER) 00, 02, 40, 42; then for each card 1 the error is registered, 2 the NMI comes |
| ABS or KGS/ABG | no error of this kind: 1 graphics card, 2 EPROMs of the card, 3 self test of the card, 4 data, 5 ERR, 6 INT, 7 IBF, 8 OBF |
| PIC | 1 mask register and interrupt of timer 0, 2 INT of the terminal card, 3 its interrupt after `*`, 4 the key |
| ROMCHECKSUM | in an error the names of the bad EPROMs, for example `EPROM 262` |
| GENERAL | 1–3 timers 0–2 (1 also the clock), 4 time-out of a memory access (`-` with 992 KByte, there is no free address), 5 time-out of an I/O access, 6 port A, 7 and 8 port B, 9 port C |
| KES | 1 answers after a reset, 2 ROM, 3 RAM, 4 CTC, 5 DMA, 6 interrupt, 7 transfer of 4 KByte to the KES and back. Behind an error the codes: `ROM`, `RAM`, `CTC`, `DMA` see KES manual, section 3.2.3; `INT`, `TRF` operation status; `FF` = no code, no interrupt or wrong data |
| `:F0:` … `:F3:` | name in the label, `SCP OR CP/K` for a disk with a program file, or `NO BOOT LABEL`. A disk that cannot be read gives NOGO in its line, but does not count for the result |
| IDE | 1 the interface answers, 2 the devices are ready after a reset. `-` and `NOT FITTED` without the V30IDE board |

### Keys

| When | Key | Effect |
|---|---|---|
| after the long tone, 3 s | BREAK | no RAM test, the ACT ends behind the PIC test: the memory of a crashed program can be examined |
| PIC test, 3 s | `A` | go to the monitor |
| | `C` | all tests, then the monitor |
| | `T` | all tests, then boot the file `test` instead of `mutos` |
| | blank | repeat the PIC test and show every key; any other key ends this and has its normal meaning |
| from the PIC test on | BREAK | `<** INTERRUPTED **>`, monitor |
| countdown before booting from IDE | any | monitor |

### Booting

Order: `:F0:`, `:F1:`, `:F2:`, `:F3:`, then the IDE devices `:I0:` (master) and `:I1:` (slave).

- **After the ACT** the first floppy with a boot label starts. A label counts if its flags and block size are plausible, so a data floppy or an empty one does not stop the start any more.
  Without such a floppy the countdown of 5 s comes, then the IDE devices.
- **IDE:** the ROM itself loads the MUTOS kernel `/mutos` from the V7 file system in the first partition, or on the whole device if there is no MBR. If there is an MBR, but no file system in its first partition, the ROM tries the whole device: the signature 55 AA can be a rest from an earlier use of the card. It does the same as the [boot floppy](../../../floppy-images/src/boot/README.md), without the five faults
  found in its [review](../../../floppy-images/src/boot/README.md#review-2026-12-22). If one device fails (`NO FILE SYSTEM`, `FILE NOT FOUND`, `FILE IS NOT A KERNEL`, `READ ERROR`), the next one follows.
- **A system on a floppy** gets the same stack and the same read routine as from the original ROM. SCP 1700, CP/K, MUTOS, the IDE boot floppy and the measuring floppy start unchanged in the simulation.

| Command | Boots |
|---|---|
| `B` | as after the ACT, but without the countdown |
| `B NAME` | the same; the loader of a floppy gets the name as its parameter, from IDE the ROM loads `/name` (small letters, at most 14 characters, only the root directory) |
| `B :F3:` or `B :F3:NAME` | only this drive, also without a boot label |
| `B :I1:` or `B :I1:NAME` | only this device |

### Clock

| Command | Effect |
|---|---|
| `Q` | shows the clock, for example `15.00 MHz`. Q = quartz, because `C` is the compare command of the original (in V2.0 and V2.1 the command was `K`) |
| `QS` | slow clock, 3.69 MHz |
| `QF` | fast clock, 15 MHz |

`QS`, then `B` boots a system with the slow clock. `QS` and `QF` only exist with a V30 and the V30IDE board.

### Switching off

| Command | Effect |
|---|---|
| `OFF` | switches the computer off, the same as `O CC,20`: the main power supply and the fans stop. The auxiliary supply stays on, the lowest LED (`REMOTE`) is green, and the computer can be switched on by the ASP over its V.24 port (Jens, 2026-12-24) |

No question comes before it. Only the three letters `OFF` alone in the line switch off. `O` is still the output command: `OFF,20` writes 20 to port FF, and `O FF` with a blank gives `Syntax Error`.

### Signals without a screen

As in the operating manual, with the timers in place of "crystals far off":

| Signal | Meaning |
|---|---|
| endless fast beeps | cells 00400 and 00401 (error 1). With RUN and HALT alternating very fast: another cell below 01000, or an address line (error 2) |
| no tone, RUN and HALT alternate with 3 Hz | timer 1 or 2 (error 3) |
| 1, 2 or 3 series of 32 beeps, then RUN and HALT alternate with 1 Hz | terminal card: 1 = IBF, 2 = data, 3 = both (error 4). One series is also the signal for a missing card, 20 s after the RAM test |
| nothing after RESET, not even the long tone after 3 s | the CPU does not run, or it hangs at 15 MHz because the RAM is too slow. An EPROM that is too slow does not hang it |

## Differences from the original ROM

For users:

- No support for the ZPS (dual port memory). The code for Winchester disks at the KES is gone, too; the original has it, but no device name for it.
- The time for a key is always 3 s. The original counts instructions: 7 s with an 8086, 3 s with a V30 at 3.69 MHz.
- `B :F3:` with a drive that is not ready ends with a message. The original searches without end.
- The key also works with the interrupt wiring for the K7672 (receiver or transmitter at IR6). The original [misses it](../../../original/sim/README.md).
- The bit for the port C test is right with every set-up, and errors in the RAM are reported again. Both were missing in the patched ROM used before.

For programs:

- The computer runs at 15 MHz when a system starts (only with a V30 and the V30IDE board). PA4 selects the clock as before.
- The same: monitor 0000–2CCF, entry points FFFB:0008 ff., KES driver FD0D:01B9 (`kes_open`) and FD0D:0381 (`kes_read`) with its variables in segment 006F, stack for the loaders, wake-up block 01000.
  `make` compares the monitor with the original and allows only the command list, the boot command and the delay to differ. Then `rom_image.py` changes the version in the sign-on message to V1.5; the source file belongs to the original ROM and stays as it is.
- `delay_ms` of the monitor waits the right time at every clock.
- Timer 1 is used for all waits; the KES driver starts it again with every command. Its output is not connected.
- 00A50–00FFF is used, too (reserved for monitor and ACT by the operating manual). The ACT leaves no results in 00401.

## How it works

1. **Slow clock** (`start.s`): RAM 00000–00FFF without using it, V30 or 8086, V30IDE board (`board_find`), timers, sums of the EPROMs.
2. **Check at 15 MHz** (`clock.s`, `fast_code`), only with a V30 and the board: a copy in the RAM switches the clock, waits 0.1 s, compares the EPROMs four times with the sums of step 1, copies 16 KByte to the RAM and compares them, and writes and reads the ports 256 times.
   Only if all is good, the CPU goes on in the EPROM at 15 MHz.
3. USART, keyboard, tone, RAM. The output goes to a buffer, because the terminal card is not ready.
4. Terminal card, then the other tests with the screen (`act.s`).

**Measuring the clock:** 120,000 clocks of shift instructions against all three timers (V30: 600 shifts by 255 minus 600 by 55 bits, 7 + n clocks each; 8086: by 55 minus 5 bits, 8 + 4n clocks each). The difference of two runs with the same number of memory accesses is used, so wait states do not matter. If one timer differs from the other two, the measurement is repeated up to 9 times; then the timer is bad.

**RAM test** (`ram.s`): different words copied from block to block, bytes at even and odd addresses, then A55A and 5AA5 in all cells. Finds stuck cells, address lines and errors with fast accesses. 992 KByte take 2.8 s at 15 MHz.

**Waits** (`time.s`): timer 1 with 153.6 kHz. It is started again if it stops or gives an impossible value. The limits are in `config.s`.

### Source files

| File | Offset in F800 | Contents |
|---|---|---|
| `v30ide.s` | | main file |
| `config.s` | | time limits, allowed clocks |
| `vars.s`, `macros.s` | | ports, variables; pauses, clock switch, beep |
| files of the original | 0000–2CCF | monitor, included from [`original/roms/ROM_A7100/src`](../../../original/roms/ROM_A7100/src/README.md) |
| `mon_boot.s`, `mon_delay.s` | 0780, 1952 | changed parts of the monitor |
| `title.s`, `mon_cmds.s` | 2CD0 | version; command list with `Q` and `OFF` |
| `start.s`, `fatal.s` | 2D4D | from RESET to the screen; signals without a screen |
| `time.s`, `clock.s`, `power.s` | | waits; looking for the V30IDE board, clock switch, measuring, `Q`; `OFF` |
| `out.s` | | output, buffer, frame around a test with its repetition |
| `keyb.s`, `ram.s`, `screen.s`, `pic.s`, `general.s`, `storage.s` | | the tests |
| `act.s` | | order of the tests, end of the ACT |
| `ide.s` | | IDE interface |
| `kes.s` | 5289 | driver for the KES |
| `boot.s`, `loader.s` | | boot routine; loader for the MUTOS kernel |
| `vectors.s` | 7FB6–7FFF | entry points, RESET, check word |
| `ram-floppy/` | | test floppy: loader, changes for the RAM, script |
| `rom_image.py` | | comparison with the original monitor, sums, images of the EPROMs |

8792 bytes are free (5D5E–7FB5).

## Build

```
sudo apt install bin86 python3 make gcc
make            # build/v30ide.rom and the images of the four EPROMs
make test       # about 2 minutes
make floppy     # build/v30ide-ram.img, the test floppy
make doc        # doc/ACT-Monitor-V2.7.pdf, the version comes from title.s; needs the Python package markdown and Chromium
```

For a new version change version and date in `title.s` and the document [doc/ACT-Monitor.md](doc/ACT-Monitor.md), then `make doc`. The version is part of the name of the PDF, so change the link at the top of this page, too. The document is an official reference manual (Jens, 2026-12-24): no names of persons, no dates or results of tests, no history. Results belong [here](#results-on-the-machine). The last two words of the EPROM pairs are set by `rom_image.py`: the sum of every EPROM ends with 00, so the ACT can name a bad one, and the check word is calculated like in the original ROM.

## Tests

All of them run in the [fast simulation](../../sim/README.md#fast-simulation-emuc) with own test programs: a floppy that prints the parameters it gets from the ROM and compares 16 blocks from all parts of the disk, a program file as from SCP, a kernel that checks its text and data.

- [`test/test_rom.py`](test/test_rom.py): 128 cases. Boot devices and commands, keys, 8086 with and without the V30IDE board, unmodified ZVE with SRAM card and OPS, other oscillators up to 100 MHz, remains of an old MBR, defective EPROMs, RAM cells, address lines, timers and interrupts, single and random bad accesses to the PIT, timers that are read just before a carry, slow EPROMs and RAM, OPS cards, both keyboards, KES or terminal card missing or
  hanging, bad floppies and IDE sectors, and the [test floppy](#test-floppy-the-rom-in-the-ram) started by the original ROM V1.1 from its monitor. As a control: the patched ROM used before failed in 74 of the first 80 cases.
- `test/test_rom.py --random 400 [seed]`: normal starts with random clocks, wait states and delays of all devices over several orders of magnitude. 3200 starts without an error, the last 400 of V2.6 on 2026-12-25, none with a message about the timers. 400 more with V2.7 (2026-12-31), about 3 of 10 with an 8086 or without the V30IDE board, without an error. It found an interrupt of the KES in the few microseconds in which the PIC has no mask yet.
- The simulation reports an error if the ROM uses an instruction of the V30 on an 8086, or if it makes port A an output without the V30IDE board (`emu.c --8086`, `--original`).
- By hand, with software that is not in the repository. V2.7 with an 8086 on an unmodified ZVE: SCP 1700 starts by itself with 1 and 3 OPS, exactly as with V1.1, and with the SRAM card from the changed disk. Earlier versions: SCP 1700, CP/K, the start of a MUTOS kernel from IDE and floppy.

Not tested: real delays of KGS, KES and Gotek beyond the [measurements](../../../floppy-images/src/measure/README.md#results-on-the-machine), OPS cards at 15 MHz, a real 8086.

### Test floppy: the ROM in the RAM

Changing the EPROMs stresses the board, so the ROM can first run from a floppy (wish of Jens, 2026-12-23). `make floppy` builds `build/v30ide-ram.img` for a Gotek, the finished image is in [`floppy-images/`](../../../floppy-images/README.md); the source is in [`ram-floppy/`](ram-floppy/load.s). It needs the SRAM card.

The ROM that is fitted now boots the floppy, automatically or with `B :F3:`. The loader reads the copy of the new ROM, checks its sum, copies it to F0000–F7FFF and jumps to its RESET entry. The self test starts from there with the slow clock.
The floppy does not count as a boot disk for the new ROM, so afterwards the machine boots from IDE, or from another floppy that is selected in the Gotek in the meantime. RESET leads back to the fitted ROM.

**The copy is the real ROM:** the same code at the same offsets. `make_floppy.py` compares both and allows only these differences:

| Difference | Effect |
|---|---|
| 38 segment numbers in far jumps, calls and the address of the read routine | runs at F000 instead of F800 |
| end of the RAM F0000 instead of F8000 | `960K` instead of `992K` |
| title | `V2.7 V30IDE FROM RAM` |
| test of the terminal card | eight `-`, because its dialogue is only possible after RESET |
| the sums of the EPROMs are read at F8000, as in the real ROM | `ROMCHECKSUM` and the check at 15 MHz test the EPROMs that are fitted now |

**What this test cannot show:**

- the start directly after power-on or RESET: first instructions from the EPROM, keyboard, KES and IDE devices just switched on, waiting 9 s for the terminal card, its dialogue
- the new ROM executed from EPROMs at 15 MHz. Code in the SRAM card runs slower (3 or 4 wait states instead of 1), so all steps follow each other a little later. The fitted EPROMs are only read. If other chips are used later, they are not tested at all
- a wrongly programmed or wrongly inserted EPROM
- F0000–F7FFF in the RAM test
- programs that call the monitor or the KES driver at their fixed addresses reach the fitted ROM, for example the MUTOS boot block and the IDE boot floppy

### Results on the machine

Machine of Jens: V30 at 15 MHz, V30IDE board, SRAM card, KES, KGS, keyboard, Gotek as drive F3. The ROM ran from the test floppy: on 2026-12-23 the version before V2.0 ("before" in the table, it only differs in the title and in the word `SRAM` instead of `RAM`) and V2.0, on 2026-12-24 V2.2 and V2.3. The photo shows V2.2. V2.3 only differs from it in the new monitor command `OFF` and in the version numbers. V2.4 ran on 2026-12-25: all lines GO, no message about the timers (photo by Jens, after a restart, so not proof that the repetition works on the machine). V2.6 ran on 2026-12-26 without an error (report of Jens). V2.5 has never run on the machine.

![Screen of the A7100 after the ACT V2.2, all lines GO, countdown before the start from IDE](../../pics/act-from-ram-2026-12-24.jpg)

| Test | Version | Result |
|---|---|---|
| ACT, several starts | all | all lines GO. 3.69 and 15.00 MHz measured, 960K tested, KES with all 7 steps |
| Symbols `-` | all | as expected: 8 for the terminal card (test floppy), 1 in GENERAL (no free address) |
| IDE devices | all | `PQI IDE DiskOnModule, 125 MiB` and `SanDisk SDCFH-128, 122 MiB` (V2.2, photo; the versions before V2.1 showed the same numbers as MB) |
| MUTOS disk in F3 | V2.0 | `mutosbdisk`, `BOOTING FROM :F3:` |
| Test floppy still in F3 | before | `NO BOOT LABEL`, not started again |
| Key in the countdown before IDE | before, V2.2 | monitor |
| No key in the countdown | V2.2 | starts from IDE (report of Jens, the photo ends at 1) |
| `Q`, `QS`, `Q`, `QF`, `Q` | V2.2 | 15.00, 3.69, 3.69, 15.00, 15.00 MHz |
| BREAK in the PIC test | V2.2 | `<** INTERRUPTED **>`, monitor |
| BREAK in the 3 s after the long tone | V2.3 | no RAM test, `A C T  ABORTED`, monitor V1.4 |
| `OFF` | V2.3 | the computer switches off |
| SCP 1700 in F3 | before | `SCP OR CP/K`, starts, asks for the memory disk |
| MUTOS in F3 | before | `mutosbdisk`, starts, finds KES, console, printer and ASP |

Not possible with the test floppy: the start from the EPROMs and the test of the terminal card.

### Results with the EPROMs

**V2.6, since 2026-12-26** (Jens, photo of 18:44): all lines GO, no message about the timers, 992K tested, all 8 checks of the terminal card good, both IDE devices with name and size, a key in the countdown leads to the monitor. The timer error of V2.3 did not come back: two power-ons with a warm machine on 2026-12-26 and a cold start in the morning of 2026-12-27, all without an error.

![Screen of the A7100 after the ACT V2.6 from the EPROMs, all lines GO, then the monitor](../../pics/act-eprom-v2.6-2026-12-26.jpg)

Directly after the change of the EPROMs the IDE interface failed. This was a [broken wire](#ide-failure-after-the-change-of-the-eproms), not the ROM.

**V2.3, 2026-12-25**, reported by Jens with photos.

| Start | Result |
|---|---|
| very first power-on, after 20 to 30 minutes without power | `CPU 15.00 MHz  . ? . . .`, `EXPECTED AT LEAST 7.50 MHz`, NOGO. `GENERAL  . . ? - . . . . .` NOGO, `AT 3.69 MHz` GO, the clock stayed at 3.69 MHz. All other lines GO, exit to the monitor ([photo](../../pics/act-eprom-first-start-2026-12-25.jpg)) |
| 2 × RESET, then 2 × power-on | no error, 992K tested, all 8 checks of the terminal card good, countdown before IDE ([photo of a start with RESET](../../pics/act-eprom-2026-12-25.jpg)) |
| power-on about 17:15, after 20 to 30 minutes without power | the same error as at the first power-on (no photo) |
| power-on 17:38, after 10 minutes without power | no error |
| power-on 19:48, after more than one hour without power | `CPU 15.00 MHz  . ? . . .`, `EXPECTED AT LEAST 7.50 MHz`, NOGO. All other lines GO, also `USART/TIMER` and `GENERAL`, exit to the monitor (photo) |

**Cause (2026-12-25): the ROM reads the timers in the wrong order.** The timers and the accesses are good, also at 15 MHz. The PIT holds only one latched value, so the ROM reads timer 2 while it counts. If this happens within 5 ticks before a carry from the low to the high byte, the value is wrong by 256 ticks (allowed: 40). The moment depends a little on the temperature. The numbers and the proof are in the results of the [timer test floppy](../../../floppy-images/src/timer-test/README.md#cause); the simulation shows the same line as the photo of 19:48. [V2.6](#changes-in-v24-to-v26) corrects it. Version 1.2 of the floppy [proved this on the machine](../../../floppy-images/src/timer-test/README.md#results-of-version-12).

Not explained in detail: the error in `GENERAL` at the first power-on. It is the same measurement, but in the simulation timer 2 is 14 ticks or more away from a critical count there.

**What the first power-on showed** (photo, sources and simulation):

- The measurement of the clock compares the three timers of the PIT. In the line `CPU 15.00 MHz` one timer did not fit to the others (the line does not show which one), in `GENERAL` it was timer 2. In the measurement between them (`USART/TIMER`) timer 2 was good.
- The clock was right: 15.00 MHz were measured, and a wrong clock would change all three timers in the same way. The text `EXPECTED AT LEAST 7.50 MHz` is misleading, because it is also printed when only the timers disagree. V2.4 and later print `TIMERS DISAGREE`.
- The four EPROMs, the RAM, the PIC and the PPI passed at 15 MHz in the same start. So slow EPROMs are not the reason.

**Dead end:** the first assumption was that single accesses to the PIT fail at 15 MHz, because its strobes are shorter than the data sheet asks for. The timer test floppy found no such error in 48,000 accesses. A longer wait after the switch to 15 MHz does not help either.

### IDE failure after the change of the EPROMs

2026-12-26, first starts with V2.6 in the EPROMs: `IDE  . ?` NOGO, also `AT 3.69 MHz`, with and without a CF card. LEDs of the CF adapter with a SanDisk card: red on, yellow dim, green off. The test floppy with V2.6, good before the change, now gave the same NOGO, so it was not the ROM.

**Cause: the +5 V wire of the IDE supply was broken at the connector** (cable to CN4 of the [piggyback board](../../ide-board/README.md#function), found by Jens). The cable has to be unplugged for every change of the EPROMs. After the repair both devices work again.

What helps to find such faults (schematic, and 19 faults in a copy of the simulation):

| Picture | Meaning |
|---|---|
| `IDE  ?` | no answer to an access at all: address decoder U4, `/IORC`, `READY` over U5 |
| `IDE  . ?` | the decoder and READY work, but the status always reads "busy". **This also comes if no device answers**, because the data lines keep the last value, E0 or F0 from the selection of the device. So: supply, cable, `/DIOR`, `/CS1FX` (AB5), a device that stays in reset, data line D7 stuck High, AB1 or AB3 stuck Low |
| `IDE  . .` GO, but `NOT READY` | the other data and address lines, or no write pulse `/DIOW` |
| IDE LED at the front on | only shows that the CPU accesses the interface, about 10 s for each line `. ?`. Later in the monitor it must be off |
| yellow LED of the CF adapter dim with a card | depends only on 5 V, GND and the contact of the card, on no GAL |

The [CF test floppy](../../../floppy-images/src/cf-test/README.md) tells more (`B :F3:` starts it also after NOGO). In the simulation `BUS 00>00 FF>FF` means that nobody answers, and all registers 80 that the device stays in reset.

### First test of V2.7

On a second card, a ZVE K2771.50 out of a K8918 with sockets for the EPROMs, not modified, its original 8086 soldered (Jens, 2026-12-31). Before the test nobody knew if this card works, so every step changes only one thing. The V30IDE card and its EPROMs stay as they are and are the way back.

1. **On the table:** look at the card, +5 V and +12 V against GND without a short, compare the wire-wrap jumpers with [table 7-21](../../../original/sim/jumpers_K2771.10.txt). **Done on 2026-12-31:** no short, all jumpers as in the factory setting of the A7100. The EPROMs need no reading, their content is the K8918 ROM in [original/roms](../../../original/roms). V2.7 is in the sockets (AT28C64, 150 ns), numbers and direction are right.
2. **V2.7 in the sockets, card in slot 3, SRAM card stays in slot 2** (order of Jens, 2026-12-31: nothing has to be changed on an OPS if the card is defective). Expected: `CPU 4.92 MHz … 8086`, `CLOCK SWITCH -` and `IDE -` with `NOT FITTED`, `RAM <= 992K` and everything else GO. `Q` shows about 4.92 MHz, `QS` and `QF` give `Bad Command`. SCP starts from the disk that is changed for this memory; the original one stops while loading, with every ROM.
   **Good on 2026-12-31** (Jens, photo of 12:19): `CPU 4.91 MHz … INTEL 8086`, `CLOCK SWITCH` and `IDE` `NOT FITTED`, 992K, all other tests GO, SCP starts. The card and the ROM worked at the first start. The photo was taken without a disk, so all drives are `NOT READY` and the ACT ends with `NO DEVICE IS READY` and NOGO, as intended. The `-` in GENERAL is right (no free address with 992K).
   4.91 instead of the 4.92 of the simulation is no error: the ROM calculates 225 × 65536 / ticks, for 4.9152 MHz this is 491.52, directly beside the limit of the rounding. One or two ticks of 30,000 (tolerance of the two crystals) make 491 of it.
   `Q` shows 4.91 MHz, `QS` and `QF` give `Bad Command` (Jens, 12:23). The [hardware test floppy](../../../floppy-images/src/hardware-test/README.md#results-on-the-machine-version-12) finds no error, 6 tests are skipped as in the simulation (12:32). The original MUTOS floppy `ROOT1_G` starts from F0 and reports `mem = 878k` (12:35). Step 2 is complete.
3. **V2.7 with one OPS** instead of the SRAM card (never both together), only if step 2 was good. The OPS must have the low front panel and the addresses 00000–3FFFF (X801–X810, X802–X809). Expected: also `PARITY-TEST` GO, SCP starts from its original floppy by itself.
   **Good on 2027-01-01, with one and with three OPS** (Jens, photos), set-up a2 of the manual: ABS in slot 6, KES in 5, ZVE in 3, ASP in 1, OPS in 2, with three cards also in 4 and 7. 256K and 768K found, `PARITY-TEST` and `OPS PER 00`, `02`, `40` GO, GENERAL without `-`, everything else GO. With 768K the [hardware test floppy](../../../floppy-images/src/hardware-test/README.md#results-on-the-machine-version-12) finds no error. NOGO at the end only means that there was no disk. Not reported: the start of SCP with OPS cards.
4. **V1.1 only if step 2 fails** (not needed, step 2 was good), to separate an error of the card from an error of the new ROM. With the SRAM card `USART/TIMER`, `KEYBOARD`, `ABS or KGS/ABG`, `PIC` and `ROMCHECKSUM` must be GO, then `Bad RAM` is normal. With the OPS all lines must be GO.
5. Back to the V30IDE card. V2.7 with V30, 15 MHz and IDE can be tried there with the [test floppy](#test-floppy-the-rom-in-the-ram), without changing the EPROMs.

![ZVE K2771.50 with the four EEPROMs of V2.7: from left to right Q262, Q261, Q260, Q259](../../pics/zve-k2771.50-rom-v2.7-2026-12-31.jpg)

![Self test with an 8086 and one OPS, 256K](../../pics/act-v2.7-8086-256k-2027-01-01.jpg)
![Self test with an 8086 and three OPS, 768K](../../pics/act-v2.7-8086-768k-2027-01-01.jpg)
![The same, end of the self test](../../pics/act-v2.7-8086-768k-end-2027-01-01.jpg)

The machine with [one OPS](../../pics/machine-zve-k2771.50-256k-2027-01-01.jpg) and with [three OPS](../../pics/machine-zve-k2771.50-768k-2027-01-01.jpg). The OPS in slots 2 and 4 have no front panel.

With KGS and ABG a ZVE only works in slot 3. For later tests slot 6 is possible, too, with an ABS instead of KGS and ABG ([details](../../../docs/project-notes.md)). An 8086 with the V30IDE board is only tested in the simulation.

### First test on the machine

This list is about V2.6 on the V30IDE card.

Done with the [test floppy](#test-floppy-the-rom-in-the-ram) from 2026-12-23 to 26: ACT, SCP and MUTOS from F3, start from IDE, `Q`, `QS`, `QF`, BREAK after the long tone and in the PIC test, `OFF`. Done with the EPROMs: starts with RESET and power-on, cold and warm, names and sizes of the IDE devices, key in the countdown, [results](#results-with-the-eproms).

Not reported yet:

1. Let MUTOS start from IDE.
2. Monitor: `Q`, `QS`, `QF`, `OFF`, `B :F3:` with and without a disk.
3. Start with a floppy: MUTOS, SCP, the IDE boot floppy.
4. BREAK after the long tone, `A`, `C` and `T` in the PIC test.

The check at 15 MHz is only made at the start, so EPROMs that become too slow later can still crash the machine; then use `QS` or faster EPROMs. Two starts with a warm machine were good (2026-12-26).
