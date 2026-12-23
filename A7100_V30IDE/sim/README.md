# Simulations of the ZVE at 15 MHz

```
python3 run_inta.py        # interrupt acknowledge, about 2 min, needs Icarus Verilog
python3 run_mem.py         # memory accesses over the system bus, a few seconds
```

## Interrupt acknowledge (`run_inta.py`)

Answers one question: which interrupt vector does the CPU read if the ZVE runs with a faster clock? Reason and conclusions are in
[zve-changes.md](../zve-changes.md#divide-error-solved).

`run_inta.py` copies the netlist of the original card and the models of [`original/sim`](../../original/sim/README.md) to `build/` and changes in the copy: the CPU clock (50 % duty cycle, any
frequency), the timing of the CPU outputs, the two inverters of the INTA glitch fix (can be switched on and off), pull-up resistors at AD8 and AD9, and the delays of the 74125 GVEK and of the
signals `MCE` and `ALE` of the 8288. `inta.v` sets up the PIC like the ROM and runs one interrupt acknowledge.

| Case | Result (2026-12-22) |
|---|---|
| A: PIC alone, typical delays, without the fix | vector 00 at 15.6, 16.0 and 16.6 MHz; correct at 3.7–15.4 and 17 MHz |
| A: with the fix | correct at all tested clocks, 3.7–17 MHz |
| B: slave PIC with the address 3, typical delays | correct at 4.9, 10, 15 and 16 MHz |
| B: 74125 enable time 22 ns or more, `MCE` 20 ns, `ALE` off 10 ns, 15 MHz | slave address 0 instead of 3, time-out after 10 ms, vector 00 |
| B: the same with one pull-up at AD8 or AD9 | slave address 1 or 2, vector 00 |
| B: the same with pull-ups at AD8 and AD9 | correct |
| B: the same without pull-ups at 4.9 MHz | correct |

Case C (2026-12-23) adds the decoder of the piggyback board, its READY and `/LB-ADR` and the IDE data buffers, and puts `E` on the floating lines AD12–AD15. The results are the same at 3.69 and 15 MHz:

| IDE decoder | `E` in INTA cycle | IDE data lines | Vector (correct: 23) |
|---|---|---|---|
| earlier version (`/ADV-IO-ADR`) | none | | 23 |
| | first | 0000 or FFFF | 00 |
| | second | 0000 / FFFF | 00 / FF |
| | both | 0000 | 00 |
| earlier version, AD14 at GND over 1.5 kΩ | both | | 23 |
| present version (strobes) | both | | 23 |

Both decoders answer a real read of the IDE port E010 in the same run. The wiring of the earlier board is not known, only its decoder; the rest is taken from the present one.

Limits: digital models with fixed delays. The timing of the V30 is estimated. That it leaves AD0–AD15 open during the acknowledge and inserts three idle clocks between the two cycles is from the
NEC V20/V30 user's manual (October 1986). The clock limits show the mechanism, they are not the limits of a real card. Cases A and B run without the piggyback board.

## Memory accesses (`run_mem.py`)

How many clocks does a memory access over the system bus take? Results and explanation: [memory-timing.md](../memory-timing.md).

Uses the same changed copy of the models. Three delays are set to the values that Jens measured (2026-12-23): enable delay of the 8288 (152 ns), response of the memory cards (OPS 466 and 490 ns, SRAM 10 ns), and the path from CLK over the
wait generator to `/AENC` (30 ns, measured 28 ns). `mem.v` runs four accesses one after the other and prints the times of the last one.

| CPU clock | Card | Wait generator starts with T2 | One clock later |
|---|---|---|---|
| 3.75 MHz | OPS 466 / 490 ns | 6 / 7 clocks | – |
| 4.9152 MHz | OPS 466 and 490 ns | 7 clocks | – |
| 15 MHz | OPS 466 and 490 ns | 14 clocks | 15 clocks |
| 15 MHz | SRAM, read and write | 7 clocks | 8 clocks |
| 15 MHz | SRAM, 8288 without enable delay | 5 clocks | 6 clocks |

"One clock later" is forced with a late end of `ALE`. The model does not check the recovery time of the 74LS175, so it cannot say how often this happens.
