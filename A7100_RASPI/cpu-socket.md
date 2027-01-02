# CPU socket of the ZVE K2771.50

Status (2027-01-02): **finished. Socket fitted by Jens, all 40 contacts have continuity, [measured](plan.md#result-of-the-measurements-at-the-k277150), [good in the machine](#test-in-the-machine).** The K2771.50 is the [ZVE for the Raspberry Pi card](plan.md#the-zve-for-the-card-k277150). Its soldered 8086 was replaced by a 40-pin precision socket with round contacts, pitch 2.54 mm. The CPU is now a Siemens SAB 8086-P (5 MHz type). From now on nothing is soldered to this card any more.
Marks: **[N]** netlist of the ZVE, **[C]** conclusion, not tested.

## Steps

1. **Before soldering:** take a photo of the area around the CPU and measure the highest part near it (row 5 below), because it is easier without a socket in the way.
2. **Take the 8086 out.** Safest for the board: cut its legs close to the body and pull them out one by one. This destroys the chip, so first make sure that the other 8086 is at hand; any 8086 for 5 MHz or more fits at 4.9 MHz. Pins 1, 20, 33 and 40 carry GND and +5 V and probably need more heat (inner layers) [C].
3. **Clean the holes** and look at them with a magnifier: every ring on both sides still there, no bridge.
4. **Electrolytic capacitors** (1988): if they are to be replaced, then now. Decided on 2027-01-02: they stay for now, one was unsoldered and its capacitance is good.
5. **Socket in.** The pads have a pitch of 2.5 mm, the socket 2.54 mm. Over 20 pins that is 0.76 mm. So centre it: about 0.4 mm too much at each end. Notch to the right like the 8086. Solder two opposite corners first, check that it is flat, then the rest.
6. **Continuity and shorts** without CPU, see below. The card is not connected to anything.
7. **Measurements for the socket board**, see below.
8. **EPROMs** with [V2.7 of 2027-01-01](../A7100_V30IDE/rom/v30ide/README.md#changes-in-v27), 8086 into the socket (notch to the right), card into slot 3 in place of the V30IDE card, SRAM card in slot 2. Expected: all lines GO, CPU shown as `8086`, `CLOCK SWITCH` and `IDE` `NOT FITTED`, SCP starts.

## Test in the machine

Run by Jens on 2027-01-02: K2771.50 with the new socket, Siemens SAB 8086-P, ROM V2.7, 4.91 MHz.

| Test | Result |
|---|---|
| ACT | good |
| Full run of the [hardware test floppy](../floppy-images/src/hardware-test/README.md) | `TESTS: 23, FAILED: 0, SKIPPED: 6`. The 6 skipped tests need parts that this computer does not have, the same number as with the old CPU |
| `R 32` | `PASSES: 474`, 0 failed, `SINCE THE START: 10` |

The 10 are [values latched during a count](../floppy-images/src/hardware-test/README.md#changes), no errors: one in 47 runs, with the old CPU one in 73 (11 in 806). The difference is within the chance of such small numbers, so neither socket nor CPU have changed anything. Whether SCP was started was not reported; the hardware test itself was loaded from a floppy.

## Continuity

![Photo of the K2771.50 with the chips A to G and the pins to be measured](pics/cpu-socket-k2771.50.jpg)

One lead in the contact of the empty socket (from above), the other one at the leg of the chip, not at the solder joint of the socket. So the whole way is tested. The photo shows the letters and the pins. Most contacts count against each other: contacts 2 to 8 meet A7 to A1.

| Contact of the socket | Goes to [N] | Signal |
|---|---|---|
| 2, 3, 4, 5, 6, 7, 8 | A: 7, 6, 5, 4, 3, 2, 1 | AD14 to AD8 |
| 39 | A: 8 | AD15 |
| 9, 10, 11, 12, 13, 14, 15, 16 | B: 8, 7, 6, 5, 4, 3, 2, 1 | AD7 to AD0 |
| 38, 37, 36, 35 | C: 1, 2, 3, 4 | A16 to A19 |
| 26, 27, 28 | C: 5, 6, 7 | `/S0`, `/S1`, `/S2` |
| 34 | C: 8 | `/BHE` |
| 17 | D: 11 | `NMI` |
| 19 | E: 8 | `CLK` |
| 22 | E: 5 | `READY` |
| 18 | F: 17 | `INTR` |
| 21 | G: 35 | `RESET` |
| 23, 24, 25 | X4: B9, A9, B10 | `/TEST`, `QS1`, `QS0` |
| 29, 31 | X4: B12, A12 | `/LOCK`, `RQ/GT0` |
| 1, 20, 33 | A: 10 (GND) | GND |
| 40 | A: 20 (+5 V) | +5 V |
| 30, 32 | nothing | not connected |

A, B, C: 8282 (marking КР580ИР82). D: 74LS08 (К555ЛИ1). E: 8284, the lower one of the two. F: 8259. G: 8255.

**Shorts:** each contact against its neighbours; no pair of neighbours is connected on the board [N]. Contact 40 against 1: no short (a low resistance that rises while measuring is normal, these are the capacitors).

## Measurements for the socket board

Rows of the [list of measurements](plan.md#to-be-measured-before-the-design), to 0.1 mm where possible:

| Row | What |
|---|---|
| 4 | last contact to the right edge of the card; front row to the outer side of the panel; height of the socket above the board, and top of the 8086 in it |
| 5 | highest parts around the socket: keyboard connector, wire-wrap pins with wires, optocouplers, capacitors, EPROMs. Also the highest part between 40 and 105 mm from the left edge, up to 90 mm behind the panel |
| 7 | width of the board |
| 19 | highest part between the CPU socket and the backplane, right of the EPROMs, above all the electrolytic capacitors |
| 20 | X701 (first wire-wrap pin from the right in front of the CPU): continuity to GND, without a wire, free length |
