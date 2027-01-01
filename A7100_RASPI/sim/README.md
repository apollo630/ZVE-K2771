# Simulation of the card in the CPU socket

Status (2027-01-01): made for task A2, results in [bus-cycles.md](../bus-cycles.md). The real design has its own tests in [`../fpga/sim`](../fpga/README.md); they use `timing_check.v`, `slow_models.sh` and `times.py` from here. Needs Icarus Verilog 12 and Python 3, uses the board simulation in [`original/sim`](../../original/sim/README.md).

| File | Content |
|---|---|
| `cpu_fpga.v` | the card seen from the CPU socket. Same tasks as `original/sim/cpu_bfm.v`, but built like the later FPGA: free-running 100 MHz clock, inputs known only as samples, fixed delays of cable and level shifters. Not the design of the FPGA, that is in [`../fpga`](../fpga/README.md) |
| `timing_check.v` | measures the times at the socket and at the chips behind it during all tests and compares them with the data sheets |
| `run.sh` | runs all tests of the board (`original/sim/tests.v`) with the card, about 30 s |
| `slow_models.sh`, `times.py` | parts of `run.sh`: models with the longest delays of the data sheets; smallest value of every time over all parts |
| `cycles.v` | one example of every bus cycle with waits, length and times |
| `diagrams.py` | runs `cycles.v` and draws the diagrams `../pics/bus-*.svg` |

```
./run.sh                        # planned times: 11 ns to the FPGA, 19 ns from the FPGA, filter of 2 samples
./run.sh 15 25 3 3              # slow case: input, output, filter, samples before READY is evaluated
./run.sh 11 75 2 2 +quick       # +quick reads only a part of the EPROMs
MAX=1 ./run.sh                  # every chip of the ZVE as slow as its data sheet allows
ORIG=1 ./run.sh                 # for comparison: the model of a real 8086 in the socket
./run.sh 11 19 2 2 +show=10     # shows where the smallest value of line 10 (counted from 0) comes from
```

Other options: `+float0`, `+float1` (level of the open AD lines), `+inta_bhe1` (`/BHE` High in the interrupt acknowledge).

One line is marked with `<--` in every run: `/LB-ADR` changes after T2 has begun. This only happens in the test in which another bus master uses the memory at X2 (ZPS), also with the 8086 model. The machine has no ZPS.
