# FPGA of the Raspberry Pi card

Status (2027-01-01): **design complete in the simulation (tasks C1 to C5).** It fits into the MachXO2-7000 and the MachXO2-4000. 100 MHz are reached by the -7000 without reserve, with speed grade -6 by both with reserve. Nothing has been tried on hardware; the [trial layout C6](../trial-layout/README.md) uses it with the final pin list, later comes the link on the real Raspberry Pi (B6).

| File | Content |
|---|---|
| [`../protocol.md`](../protocol.md) | protocol of the link, registers, results, queue |
| [`pins.md`](pins.md), `pins.py` | pin list with level shifters and GPIO; constraints for the tools |
| `rtl/card.v` | top level: clocks, `/INIT`, light signals without an emulator, debugging signals |
| `rtl/cpu_bus.v` | CPU socket: one order in, one bus cycle out; minimum distances |
| `rtl/x1_mem.v` | X1: memory and ports for other bus masters, slow lines, `/INT0`–`/INT7`, reading ahead |
| `rtl/link.v` | link to the Raspberry Pi: registration, orders, queue, status |
| `rtl/trace.v` | record of the last 256 cycles |
| `build.sh` | synthesis, placement and timing |
| `sim/socket.v` | the card in the socket: FPGA, level shifters, cable, and a model of the Raspberry Pi with its link thread |
| `sim/x1_side.v` | the card at X1 |
| `sim/board.sh` | all tests of the ZVE ([`tests.v`](../../original/sim/tests.v)) with the card in the socket, times against the data sheets |
| `sim/link.sh`, `sim/link_tests.v` | tests through the real protocol, with a second bus master as KES |
| `sim/selftest.py` | the original ROM V1.1 with the card instead of the CPU |

## How it is built

- One clock of 100 MHz from an oscillator. All inputs are samples; `CLK` of the ZVE is an input like every other. The rules come from [bus-cycles.md](../bus-cycles.md).
- **Two state machines that do not wait for each other**, one for the socket, one for X1. So the KES is served while a cycle of the CPU waits for the bus (rule 1 of [A3](../plan.md#result-of-a3-times-and-rules)).
- Writes of the KES are acknowledged at once and go through a queue of 512 words. Results, `INTR` and "there was a RESET" are only shown when everything before them has been read, so the emulator has nothing to sort (rule 4).
- The minimum distances at PIC, PPI, PIT, USART and ports at X1 are kept by the FPGA.

## Results

| Test | Result |
|---|---|
| Board tests with the card, planned times (11 and 19 ns) and slow case (15 and 25 ns) | 278 of 279. The last one writes to F8000 on purpose and expects a fight on the bus; the FPGA refuses this write |
| The same, every chip of the ZVE as slow as its data sheet allows | the same differences as with the model of A2: one more wait state for the ZPS, which the machine does not have, and overlaps of 50 ns in the slow drivers |
| Smallest reserve at the socket | address 76 ns (slow case 66 ns), status 78 and 63 ns, `/LOCK` 103 ns |
| 1500 orders in any sequence over the link (memory and ports at X1, EPROM, ports of the ZVE) | all right; about 1.8 µs per order, 2.0 µs for a port at X1 |
| Time-out without a card, cycle without the bus, RESET during an order, wrong sequence, 20 ms without `READY` | every case is reported as in the protocol; the cycle without the bus was repeated, nothing lost |
| Registration | 20,000 random states of the lines do not register; wrong order neither. Without a sign of life the FPGA gives up after 250 ms |
| RUN LED | slow and fast flashing, steady red, green with one fetch |
| Minimum distances, 250 random accesses | 1.22 µs at every chip, 4.5 µs between two writes to the USART, 12.2 µs from data to status |
| KES writes, bus held, CPU thread works at the same time | answer after **142 ns** on average, 220 at most |
| KES reads, bus held | **424 ns** on average, 850 at most. Limit: 600 ns on average |
| KES reads and gives the bus away after every byte | 712 ns on average; there the limit of 600 ns does not apply, the CPU gets its cycles in between |
| Linux stops for 60 µs again and again, and once for 350 µs | nothing lost, the KES waits when the queue is full |
| Interrupt of the KES after its data, 12 times with disturbances | never early |
| Self test of ROM V1.1 up to the prompt of the monitor: 768K, no memory card in the machine, KGS, KES with four drives | **all lines GO**, screen and registers of the chips as in the operating manual; 49,318 port cycles over the link, 11,410 bytes between KES and the RAM of the emulator without an error |

Times of the Raspberry Pi in these tests: 150 ns for a read of the GPIO registers, 10 ns for a write. The real values come in B2 and B6.

## Size and speed

Yosys 0.72 and nextpnr (version 4f840b1), slowest speed grade (-4):

| | MachXO2-7000 | MachXO2-4000 |
|---|---|---|
| logic cells | 1611 of 6864 (23 %) | 1611 of 4320 (37 %) |
| flip-flops | 1185 | 1185 |
| block RAM | 3 of 26 | 3 of 10 |
| clock reached, needed are 100 MHz, four placements | 95.1 to 101.4 MHz, 3 of 4 pass | 93.4 to 98.8 MHz, none passes |

The pins are those of the [trial layout](../trial-layout/README.md) (2027-01-01). With the first pin list of the same day the results were 96.6 to 101.1 MHz (2 of 4) and 100.3 and 103.0 MHz for the MachXO2-4000; the clock depends more on the start value of the placement (`SEED`) than on the pins. That is enough to show that the design works, but there is no reserve. **Before the order the timing is checked with Lattice Diamond** as planned, and the version that is loaded must have passed the timing check. If it gets tight, there are two ways:

- **The same chip in a faster speed grade**, same pins, same configuration flow. Four placements each for the MachXO2-7000 (`GRADE=6 ./build.sh`), 2027-01-01:

  | Speed grade | clock reached | pass 100 MHz |
  |---|---|---|
  | -4 | 95.1 to 101.4 MHz | 3 of 4 |
  | -5, first pin list | 111.9 to 121.7 MHz | 4 of 4 |
  | -6 | 120.5 to 130.1 MHz | 4 of 4 |

  The MachXO2-4000 reaches 132 MHz with -6 (one placement). Availability and price: [plan.md](../plan.md#result-of-c1-to-c5-the-fpga-in-the-simulation).
- **80 MHz:** the filter then needs about 5 to 8 ns more. The reserve of 66 ns at the socket holds with typical chips of the ZVE; with the slowest chips and the slow case of the card the address comes at 80 of 83 ns ([times](../bus-cycles.md#times)), so all times would have to be simulated again.

**Heat [C]:** static current 12.9 mA from 3.3 V at 25 °C ([data sheet](https://www.farnell.com/datasheets/1673542.pdf)), with this design at 100 MHz estimated 0.2 to 0.5 W. With [28.8 °C/W](https://www.mouser.lt/pdfDocs/FPGA-TN-02044-4-5-Thermal-Management.pdf) without moving air the chip is 6 to 15 °C warmer than the air; 85 °C inside the chip are allowed. No heat sink. The Power Calculator of Diamond gives the exact value (before the order).

**Layout:** only one track carries 100 MHz, the short one from the oscillator to pin 128. Outputs change much more slowly, but their edges are fast (1 to 2 ns), and these decide the layout: unbroken GND layer below, capacitors at every supply pin, series resistors, see the [rules of the plan](../plan.md#layers-layout-and-cost).

## Use

```
sim/board.sh                     # 2 min; sim/board.sh 15 25 = slow case; MAX=1 sim/board.sh = slowest chips of the ZVE
sim/link.sh                      # all parts, 3 to 4 min; sim/link.sh "2 5" = only these parts; LOAD=40 STORE=5 = fastest Raspberry Pi
python3 sim/selftest.py --progress       # needs unicorn, 15 min
./build.sh 7000                  # or 4000; SEED=2 = other placement
```

**`selftest.py`** is [`cosim.py`](../../original/sim/README.md#the-original-rom-in-a-complete-a7100) with the card: Unicorn executes the instructions, every port, interrupt acknowledge and HALT goes over the link and the FPGA to the ZVE, and the KES reaches the RAM only through X1 and the FPGA. RAM and parity registers are in the emulator, as [interfaces.md](../interfaces.md) says. Of the EPROMs every 16th word is read through the socket. While nothing happens the clock of the FPGA stands still to save computing time. The instructions come from Unicorn, not from the [emulator of B1](../emulator/README.md); both come together in B6.

`board.sh` puts the orders directly into the registers of the FPGA, because those tests look at signals a fixed number of clocks after the start of a cycle. `link.sh` and `selftest.py` use the lines of the Raspberry Pi.

Simulation: Icarus Verilog 12. Synthesis: `pip install yowasp-yosys`. The ready packages of nextpnr do not know these two chips, so it has to be built:

```
git clone https://github.com/YosysHQ/prjtrellis-db
git clone https://github.com/YosysHQ/prjtrellis        # build and install libtrellis, with the database above
git clone https://github.com/YosysHQ/nextpnr
cmake -S nextpnr -B nextpnr/build -DARCH=himbaechel -DHIMBAECHEL_UARCH=machxo2 \
      -DHIMBAECHEL_MACHXO2_DEVICES="LCMXO2-4000;LCMXO2-7000" -DTRELLIS_INSTALL_PREFIX=<prefix of libtrellis>
```

Then `YOSYS=... PNR=.../nextpnr-himbaechel ./build.sh`. Whether the configuration file (`build/7000.cfg`) works in the real chip is not known: the free tools have hardly been used with the MachXO2-7000 [C].
