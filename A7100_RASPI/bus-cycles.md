# Raspberry Pi card: signals and bus cycles at the 8086 socket (task A2)

Status (2027-01-01): **approved by Jens on 2027-01-01.** Basis for the [FPGA](fpga/README.md) (C1 to C5, done in the simulation on the same day) and D1 (socket board). Nothing is built yet. Confirmed with the real design; changed by it: `/TEST` does not go to the FPGA, and a write to the EPROMs is refused.
Marks: **[N]** netlist of the ZVE, **[D]** data sheet, **[S]** [simulation](sim/README.md) of the ZVE with the card in the socket, **[C]** calculated or concluded, not tested.

The ZVE runs in its original state: 8284, `CLK` 4.9152 MHz, period 203.5 ns, High for one third. The 8284 guarantees 69.8 ns High and 120.6 ns Low [D].
The card behaves like an 8086 in maximum mode. All limits below come from the chips of the ZVE, not from the CPU.

## Result

- **The planned FPGA is fast enough.** From an edge of `CLK` to the answer at the socket it needs 50 to 60 ns, in a slow case 80 ns. The narrowest limit is 83 ns, calculated with the slowest chips; all others are at 93 ns and more.
- All 279 checks of the board simulation pass with the card in the socket, also with the slow case and up to 130 ns [S].
- **Two rules are new,** the plan had them differently or not at all: [`READY` is evaluated after the falling edge of `CLK`](#ready-and-the-end-of-the-status), and [AD must be free before an interrupt acknowledge](#interrupt-acknowledge).
- No contact is missing in the cable, the 31 signals of the plan are enough.

## The 40 contacts

"Card" = the FPGA drives, through a level shifter with 3.3 V. "ZVE" = the ZVE drives, the card listens. Current: what the card has to sink at Low, sum of the inputs on the ZVE [N, D].

| Pin | Signal | Driven by | Connected on the ZVE to | Low current | What the card does |
|---|---|---|---|---|---|
| 1, 20 | GND | – | – | – | with all GND wires of the cable |
| 2–16, 39 | `AD14`–`AD0`, `AD15` | card or ZVE | address latches BGBW, AEBO (8282), data drivers BGAW, AEBG (8286); `AD8`–`AD10` also GVEK (74125), the cascade address of the PIC | 0.4 mA | address in T1, write data from T2 to T4, otherwise off |
| 17 | `NMI` | ZVE | ENBW (74LS08): `/INT0` or `/ZPS-NMI`, only if PC7 = 1 | – | stores the rising edge |
| 18 | `INTR` | ZVE | PIC GHDS | – | passes the level on to Linux |
| 19 | `CLK` | ZVE | 8284 DLBG; also 8288, 8289, wait generator | – | time base of every cycle. Input only, no load but the level shifter |
| 21 | `RESET` | ZVE | inverter FNCW, made from the line `/INIT` | – | High: [all drivers off at once](#reset-and-start) |
| 22 | `READY` | ZVE | 8284; also X2:C05 | – | [ends the cycle](#ready-and-the-end-of-the-status) |
| 23 | `/TEST` | ZVE | fixed to GND by X911–X925 | – | always Low: `WAIT` never waits. Not at the FPGA, only at the port expander, to check the cable |
| 24, 25 | `QS1`, `QS0` | nobody | test connector X4 only | – | not in the cable, pads on the socket board |
| 26, 27, 28 | `/S0`, `/S1`, `/S2` | card, always | two 8288 (GJDI, EODI), 8289 (FLDI), latch AEBW, `/S0` and `/S1` also ENBO (wait generator), X4 | 2.5 mA (`/S2` 2.1) | driven High when nothing is to do. Pull-ups for the time without an FPGA |
| 29 | `/LOCK` | card, always | FNCO (74LS10) to the arbiter, X4 | 0.4 mA | Low only in the [interrupt acknowledge](#interrupt-acknowledge) |
| 30, 32 | `RQ/GT1`, `/RD` | nobody | not connected | – | not in the cable |
| 31 | `RQ/GT0` | nobody | X4 only | – | not in the cable, pad on the socket board |
| 33 | `MN/MX` | – | GND = maximum mode | – | not in the cable |
| 34 | `/BHE` | card, always | driver COBO (74125) and latch AEBW, whose output is not used: **no latch works** | 1.8 mA | [from T1 to the end of T4](#rules-for-the-fpga) |
| 35–38 | `A19`–`A16` | card, always | latch AEBW | 0.2 mA | address in T1, then 0010 like an 8086 |
| 40 | +5 V | ZVE | – | – | not used; the card is supplied by X1 |

- **Levels:** every input of the ZVE needs at most 0.8 V for Low and at least 2.0 V for High [D]. An output with 3.3 V and a series resistor of about 33 to 47 ohm gives about 0.2 V and 3.0 V at these currents [C].
- An 8086 or V30 needs 3.9 V and more at `CLK`, therefore the 8284 gives at least 4.0 V. The level shifter takes it (5 V tolerant).

## Times

T1 begins with a falling edge of `CLK`. "Card" is the delay from the edge of `CLK` at the socket to the change at the socket: series resistor, cable and level shifter 11 ns, samples every 10 ns with a filter 20 to 30 ns, output and way back 19 ns. Slow case: 15 ns, one sample more, 25 ns.

| What | Counted from | Card | Slow case | Limit | Limit comes from |
|---|---|---|---|---|---|
| Status active | `CLK` rises in T4 or idle | 50–60 ns | 80 ns | 138 ns | 8289: 65 ns before `CLK` rises in T1 (8288: 35 ns) |
| Address, `A16`–`A19`, `/BHE` | `CLK` falls, T1 | 50–60 ns | 80 ns | **83 ns** | way over 8282, decoder PROM and gates to `/LB-ADR`, which the 8289 reads at the end of T1, with the slowest chips [C]. For the latch alone 124 ns |
| Write data | `CLK` falls, T2 | 50–60 ns | 80 ns | about 93 ns | 50 ns before `/IOWC` on X1, over 8286 and 8287 [C] |
| AD off for reading | `CLK` falls, T2 | 50–60 ns | 80 ns | 125 ns | the 8286 drive AD after `CLK` has risen in T2 |
| Status passive | `CLK` falls, last T3 or Tw | 70–80 ns | 110 ns | 153 ns | 8289: 50 ns before `CLK` falls (8288: 35 ns) |
| `/LOCK` Low | `CLK` falls, T2 | 50–60 ns | 80 ns | 133 ns | 8289: 40 ns before `CLK` falls, less two gates |
| Read data taken | `CLK` falls, T4 | 10–20 ns **before** the edge | the same | 30 ns before to 10 ns after | valid at least 264 ns before on this machine [S]; the 8286 may switch off 10 ns after the edge |

- **If the address is later than 83 ns,** nothing is wrong in the data: the arbiter may ask for X1 although the EPROM is meant. With typical chips the limit lies about 40 ns higher [C].
- Every delay must also be **at least 10 ns** (hold times of the status inputs). The way through FPGA and cable alone is longer, the smallest value is 30 ns [S].
- With all chips of the ZVE at their slowest values the card passes the same tests as the model of an 8086. Only the ZPS, which this machine does not have, gets one more wait state [S].

### Correction of an earlier statement

The [critical review](review.md) says that 110 ns from the edge to the output are without an error. The model of the 8288 had a mistake then: it only accepted a status that was active before `CLK` fell, and the test began T1 one clock later instead. The 8288 and 8289 were corrected on 2026-12-30: the status only has to be there before `CLK` rises in T1 [D]. With the corrected models the limit is 138 ns for the status by the data sheet; the first errors come at about 150 ns [S].

## Bus cycles

Times from the simulation with typical chips. The length counts T1 to T4 with wait states.

| Cycle | Status `/S2 /S1 /S0` | Wait states | Length | Command | Data at the socket before the end |
|---|---|---|---|---|---|
| EPROM, F8000–FFFFF | 100 (fetch), 101 (read) | 1 | 1017 ns | chip select, stays until the next `ALE` | 264 ns |
| Port of the ZVE, input | 001 | 1 | 1017 ns | `/IO-RD` 611 ns | 425 ns |
| Port of the ZVE, output | 010 | 1 | 1017 ns | `/IO-WT` 407 ns | – |
| Port on X1, input | 001 | 2 with a card that answers in 290 ns | 1220 ns | `/IORC` 650 ns | 340 ns |
| Port on X1, output | 010 | 2, or 4 if the ZVE does not have the bus | 1220, 1627 ns | `/IOWC` 610 ns | – |
| Interrupt acknowledge, PIC | 000, twice | 1 and 1 | 1017 ns each, 3 idle clocks between them | `/INTA` 610 ns | 270 ns |
| Interrupt acknowledge, slave on X1 (ASP) | 000, twice | 1 and about 6 | 1017 and 2034 ns | | 404 ns |
| HALT | 011 | – | status for 1.5 clocks | none | – |
| No card answers | 001, 010 | about 49,000 | 10 ms | | **reads 00** |

Memory cycles on X1 (101, 110) exist only for [tests](interfaces.md#memory); they look like the port cycles with `/MRDC` and `/MWTC`.

### Input

![Input from a port of the ZVE](pics/bus-ior.svg)

The card drives AD only during T1. After that nobody drives it until the ZVE switches its drivers on in the middle of T2, and they stay on until T4 begins. Between the two there are at least 106 ns, so card and ZVE never drive at the same time [S].

![Input from a card at X1](pics/bus-sbr.svg)

On X1 `/IORC` comes about 160 ns later, because the 8288 of the system bus waits for its enable time in every cycle. `/XACK` goes over a flip-flop and the 8284 to `READY`, that takes one to two clocks.

### Output

![Output to a port of the ZVE](pics/bus-iow.svg)

The write data follow the address without a pause. The command ends with T4, the data stay about 200 ns longer; the slowest chip, the 8253, needs 40 ns [D].
It also wants a command of at least 400 ns, and the ZVE gives 407 ns. This is a property of the original, the card does not change it. The FPGA could make the command longer by keeping the status one clock more; this is only a reserve.

### READY and the end of the status

- `READY` belongs to the T state that has just begun: the 8284 changes it at most 13 ns after the falling edge of `CLK` [D]. In T1 and T2 it has no meaning, it can be High there from the last cycle.
- **The card reads `READY` 30 to 40 ns after each falling edge from T3 on** (slow case 60 ns). High: the status goes to 111 in the same T state, and the next falling edge is T4. Low: one more wait state.
- **An 8086 reads `READY` with the rising edge. The FPGA must not wait for it:** the status would then only be passive about 10 ns before `CLK` falls, and the 8289 needs 50 ns. The simulations of the review did this and had no error, because the models do not check the setup time.
- For the same reason `READY` must not be taken from the past like the data. The value before the edge belongs to the T state before.

### Waiting for the bus

![The KES has the bus](pics/bus-wait.svg)

- If the KES has X1, the cycle simply gets longer. `READY` stays Low until the ZVE has got the bus and the card on X1 has answered. The `/XACK` of the KES cycles does not disturb, the 8284 ignores it while the ZVE does not own the bus [N, S].
- **The memory of the card must answer the KES during this time.** The state machine for the CPU cycle and the one for X1 are independent of each other, otherwise both wait for each other ([A3](plan.md#result-of-a3-times-and-rules)).
- After 10 ms the ZVE reports ready by itself. If neither `/IORC` nor `/IOWC` appeared on X1 until then, the cycle never reached the card, and the emulator [repeats it](plan.md#result-of-a3-times-and-rules) (rule 3 of A3).
- The FPGA never breaks off a cycle. If `READY` does not come for 20 ms, it reports an error to Linux and keeps waiting for `READY` or `RESET`.

### Interrupt acknowledge

![Interrupt acknowledge](pics/bus-inta.svg)

- In T1 of both cycles **the ZVE itself drives `AD8`–`AD10`**: the PIC puts the number of its slave there (GVEK, switched by `MCE` of the 8288), and the ASP reads it from `/ADR8`–`/ADRA` [N]. So the card switches AD off **at least one idle clock before the status 000**, also after an output, and gives no address.
- The level of all other AD lines, of `A16`–`A19` and `/BHE` does not matter: tested with all lines Low, all High, and with both levels of `/BHE` [S]. The decoder is off in this cycle [N]. The card gives 0 at `A16`–`A19` and Low at `/BHE`, like the V30.
- `/LOCK` is Low from T2 of the first to T2 of the second cycle. So the KES cannot take the bus between them.
- 3 idle clocks between the two cycles. `/INTA` is then High for about 1 µs, the PIC needs 160 ns [D].
- The vector is on `AD0`–`AD7` of the second cycle. The data of the first one are thrown away.
- **No [change of the INTA circuit](../A7100_V30IDE/docs/zve-changes.md#inta-glitch-fix-no-4) is needed at 4.9 MHz:** the glitch of `/F-INTA-ACK` ends 124 ns before the edge of `CLK` that could take it over [S]. At 15 MHz this distance is gone.

### HALT

![HALT](pics/bus-halt.svg)

- The status 011 once, for about 1.5 clocks. The 8288 gives `ALE` but no command, the latch AEBW keeps the status for the LED. `/S0`–`/S2` stay High after it.
- At least 4 idle clocks before the next cycle; directly after HALT an acknowledge read the vector 00 in the simulation.
- HALT also makes the arbiter give up X1. The next access on X1 then needs two more wait states.

### Reset and start

- While `RESET` is High, all drivers of the card are off, without waiting for a clock. A running cycle is lost, Linux gets a message. The pull-ups keep `/S0`–`/S2` High.
- `RESET` comes from the line `/INIT`, so it also comes when the card itself pulls `/INIT`, for at least 10 ms.
- After `RESET` the FPGA waits at least 8 clocks before the first cycle, then as long as the emulator needs. The ZVE has no limit for this time.
- The first cycle is a fetch from FFFF0, as with an 8086. It sets the latches of the ZVE and the LED `RUN`.

### NMI, INTR and TEST

- `NMI`: rising edge, stored in the FPGA until Linux has read it. An 8086 needs a High of 2 clocks and the V30 of 5; the FPGA takes everything longer than 30 ns.
- `INTR`: level. Before the acknowledge the FPGA looks at it once more; without a request the PIC would answer with a wrong vector (level 7).
- `/TEST` is always Low.

## Rules for the FPGA

1. The FPGA runs with its own clock of at least 100 MHz. `CLK` is an input like the others, an edge counts when two samples agree; no logic is clocked with it directly.
2. Edge to output: at least 10 ns, at most 80 ns, at the socket. Aim 60 ns.
3. `/BHE` keeps its level from T1 to the end of T4. The ZVE has no latch for it.
4. Read data: value of 10 to 20 ns before the falling edge that begins T4.
5. `READY`: value of 30 to 60 ns after the falling edge that begins T3 or Tw.
6. AD is off in T2 of a read, off before an acknowledge, off at `RESET`, off in idle clocks. Write data stay until `CLK` rises in T4.
7. `/S0`–`/S2`, `/BHE`, `/LOCK`, `A16`–`A19` are always driven, except at `RESET` and without a configuration.
8. No write to F8000–FFFFF: the EPROM does not look at the direction and would drive against the card [N].
9. Address and data of a cycle are complete in the FPGA before the status becomes active. A cycle never waits for Linux.
10. Two cycles may follow each other without an idle clock. The [minimum distances](interfaces.md#minimum-distances) of the chips are kept by idle clocks.
11. One state machine for the socket, one for X1, independent of each other.

## Open

| Point | Settled in |
|---|---|
| Edges and levels at the end of the cable, above all `CLK` | D3, with the counter board and an oscilloscope |
| Real delays of FPGA and level shifters | First values from the timing report of the free tools (C5): 7 ns from a pin to the flip-flop, 9 ns from the flip-flop to a pin. With them the sum is about that of the slow case, which passes with 66 ns reserve at the address. To be checked with Diamond before the order |
| Real times of KGS, KES and ASP up to `/XACK` (here 290 ns assumed) | D3, logic analyser |
| 8286 and 8287: no data sheet at hand, 35 ns assumed as the slowest value | not needed for the result |

Sources: data sheets 8282, 8284A, 8288, 8289, [80C86](https://users.ece.northwestern.edu/~ypa448/Microp/80c86.pdf), [8086](https://faculty.kfupm.edu.sa/COE/shazli/coe305/8086.pdf); netlist of the K2771.10. The data sheets of the bus controller and the latch are the versions for the wide temperature range, their values are the same or slower.
