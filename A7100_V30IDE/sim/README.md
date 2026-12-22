# Simulation of the interrupt acknowledge at 15 MHz

```
python3 run_inta.py        # about 1 min, needs Icarus Verilog
```

Answers one question: which interrupt vector does the CPU read if the ZVE runs with a faster clock? Reason and conclusions are in
[zve-changes.md](../zve-changes.md#divide-error-possible-pull-up-resistor-not-confirmed).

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

Limits: digital models with fixed delays. The timing of the V30 is estimated. That it leaves AD0–AD15 open during the acknowledge and inserts three idle clocks between the two cycles is from the
NEC V20/V30 user's manual (October 1986). The clock limits show the mechanism, they are not the limits of a real card. The rest of the piggyback board is not included.
