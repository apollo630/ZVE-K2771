# Memory timing at 3.75 and 15 MHz

Jens measured memory reads with a logic analyser and annotated the prints (received on 2026-12-23). We compared them with the netlist and repeated them in the [simulation](../sim/README.md#memory-accesses-run_mempy).
Source: **[M]** measured by Jens, **[N]** netlist of the original, **[S]** simulation, **[C]** conclusion.

**Goal for the future (Jens, 2026-12-23): memory accesses without any wait state at 15 MHz.** This page only records the present state. It does not propose a solution.

| Print | CPU clock | Card | Bus cycle | Wait states |
|---|---|---|---|---|
| [3.75 MHz, OPS](../pics/timing-3.75MHz-read-OPS.jpg) | 267 ns | OPS K3571 | 1600 ns, 6 clocks | 2 |
| [15 MHz, OPS](../pics/timing-15MHz-read-OPS.jpg) | 67 ns | OPS K3571 | 1000 ns, 15 clocks | 11 |
| [15 MHz, SRAM](../pics/timing-15MHz-read-SRAM.jpg) | 67 ns | [SRAM card](../sram/README.md) | 468 ns, 7 clocks, "or 8" | 3 or 4 |

## Where the time goes

Times in ns after the start of T1 (falling edge of CLK). The first number is read from the print [M], the second is from the simulation [S].

| Event | 3.75 MHz, OPS | 15 MHz, OPS | 15 MHz, SRAM | What decides |
|---|---|---|---|---|
| `/AENC` Low (8288 GJDI pin 6) | 295 / 297 | 162 / 163 | 100 / 97 | start of T2 or T3 + 28 ns, see below |
| `/MRDC` Low | 449 / 449 | 314 / 315 | 252 / 249 | TAELCV of the 8288: 152–154 ns [M] |
| `/XACK` Low | 915 / 915 | 804 / 805 | 262 / 259 | memory card: OPS 466–490 ns, SRAM 10 ns [M] |
| `READY` High | 1067 / 1074 | 867 / 874 | 333 / 341 | RDYFF2 takes `/XACK` over with the next rising edge of CLK, the D71011 with the falling edge after it |
| Clocks | 6 / 6 | 15 / 15 | 7 / 7 | |

Without rounding to the clock, the SRAM card itself needs almost nothing. The ZVE needs 250 ns before it starts the command.

## Check of the notes on the prints

1. **The 28 ns are not the arbiter 8289.** The channel "SBC /AEN" is `/AENC` = `/SB-AEN` (arbiter) OR the inverted first stage of the wait generator FLBO [N]. The arbiter keeps the bus between two CPU cycles, its output stays Low [S].
   `/AENC` goes High in every cycle because `ALE` resets the wait generator, and Low with the CLK edge that starts it. This agrees with the prints: always 28–33 ns after a falling edge of CLK. An edge of the arbiter would follow
   `/BCLK`, which has no fixed relation to CLK. The consequence: the 8288 has to wait its full TAELCV in **every** cycle, although the ZVE owns the bus all the time.
2. **Why 7 or 8 clocks:** in the SRAM print `/AENC` falls with T2, in the OPS print at 15 MHz one clock later, with T3. The wait generator is held in reset by `ALE`, and `ALE` ends only about 25 ns before the start of T2 [M]. Two gates later the reset is
   released, some 15 ns before the clock edge. A 74LS175 needs about 25 ns (data sheet value from memory). So it sometimes misses the first edge [C]. The simulation gives 8 instead of 7 clocks for the SRAM card, and 15 instead of 14 for the OPS, if the reset
   comes too late. Nothing goes wrong, the cycle only gets longer.
3. **TAELCV is the largest part, but not the only one.** Without it, a read from the SRAM card would take 5 clocks (6 if the wait generator is late) [S]. One wait state remains:
   - For 0 wait states `/XACK` must be Low before CLK rises in the middle of T2, that is 100 ns after the start of T1, less one gate and the set-up time of RDYFF2.
   - Even without waiting for `/AEN` the 8288 starts the command 10–35 ns after the start of T2, at 77–102 ns.
   - So two things prevent accesses without wait states: the way to the command, and READY that is made from `/XACK` through two flip-flop stages.
4. **"LATCH"** is drawn at the rising edge of CLK in the last wait state. At this edge the CPU samples `READY`. The data are taken half a clock later, at the falling edge that starts T4 (8086 data sheet, TDVCL).
5. The first print was made at **3.75 MHz**, not at the 3.6864 MHz of the present slow clock: the grid gives 267 ns per clock. The difference does not change the result.
   With 466–490 ns the OPS is close to the limit at both clocks: 490 ns would give 7 clocks [S].
6. The notes give TAELCV as 115–200 ns, which is the value of the bipolar 8288. The measured 152–154 ns are in the middle. A Siemens SAB 8288 is fitted (Jens, 2026-12-23).
   A CMOS type like the UM82C88 would not be a safe improvement: its data sheet allows 110–250 ns.

## Outside the data sheets at 15 MHz

- **8288:** the shortest clock period of the bipolar type is 100 ns (from memory; UM82C88: 125 ns). The card runs with 67 ns.
- **SRAM data:** the card sends `/XACK` 10 ns after the command, long before its data are ready (chip select from the GAL, 55 ns RAM, data buffer, then two transceivers on the ZVE: about 100–140 ns [C]). The CPU takes the data 150 ns after
  `/MRDC` at the earliest, so this works today only because of the wait states that follow. A faster way for READY would use up this reserve.
- D71011C-10: 10 MHz, see [ide-board](../ide-board/README.md#clock-switching-and-the-reason-for-it).

Not measured with the logic analyser: writes (the simulation gives the same 7 or 8 clocks), EPROM and on-board I/O at 15 MHz.

## Check with a program (2026-12-23)

The [measuring floppy](../../floppy-images/src/measure/README.md#results-on-the-machine) timed 2000H turns of `LOOP` on the machine:

| Place | 3.69 MHz | 15 MHz | What it says |
|---|---|---|---|
| SRAM card, even address | 16.0 clocks per turn | 21.0 | fits 1 wait state at the slow clock and 3.5 on average at 15 MHz, so "7 or 8 clocks" come about equally often [C] |
| EPROM, odd address | about 20 clocks per turn | the same | the EPROM has the same number of wait states at both clocks |

Copying and comparing 64 KByte in the SRAM card at 15 MHz gave no error, neither with words nor with single bytes.

What the wait states cost, simulated with [`emu.c`](../sim/README.md#fast-simulation-emuc) for BASIC under SCP 1700: at 15 MHz programs would run 1.6 times faster without wait states.
The present 15 MHz are only 3 to 4 % faster than 12 MHz would be, see [15 MHz only](../rom/new-rom-plan.md#15-mhz-only).
