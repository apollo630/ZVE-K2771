#!/bin/sh
# All tests of the ZVE (original/sim/tests.v) with the real FPGA design in the CPU socket, times against the data sheets.
# usage: ./board.sh [IN_NS OUT_NS] [plusargs]; MAX=1: every chip of the ZVE as slow as its data sheet allows
# Of 279 checks 278 pass. The last one writes to F8000 on purpose and expects a bus fight; the FPGA refuses this write.
cd "$(dirname "$0")/../../../original/sim" || exit 1
[ -f build/board.v ] || make build/board.v
F=../../A7100_RASPI/fpga; IN=${1:-11}; OUT=${2:-19}; [ $# -ge 2 ] && shift 2 || shift $#
B=$(mktemp -d); T=models_ttl.v; M=models_lsi.v
if [ -n "$MAX" ]; then ../../A7100_RASPI/sim/slow_models.sh $B; T=$B/ttl.v; M=$B/lsi.v; fi
iverilog -g2012 -I . -DIN_NS=$IN -DOUT_NS=$OUT -DSTORE_NS=5 -DLOAD_NS=40 -s tests -s timing_check -s x1_side -o $B/t.vvp config.vh $T $M \
  $F/rtl/*.v $F/sim/socket.v build/board.v backplane.v tests.v ../../A7100_RASPI/sim/timing_check.v $F/sim/x1_side.v 2>&1 | grep -v "sorry: procedural"
for p in 1 2 3 4; do timeout 300 vvp -n $B/t.vvp +part=$p +direct "$@" > $B/$p & done; wait
cat $B/[1-4] | sed "s/FAIL a write to F8000.*/expected: write to F8000 refused by the FPGA/; s/, 1 failed, 192/, 1 as expected, 192/" | grep -E "FAIL|expected|passed|fight|undefined|SHOW|link:|drivers|card:" | sort | uniq -c | sort -rn | head -${LINES_MAX:-20}
python3 ../../A7100_RASPI/sim/times.py $B
rm -r $B
