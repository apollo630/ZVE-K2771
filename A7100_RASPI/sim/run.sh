#!/bin/sh
# Runs all tests of the original board with the card in the CPU socket.
# usage: ./run.sh [IN_NS OUT_NS FILTER READY_WAIT] [plusargs, for example +float1]
cd "$(dirname "$0")/../../original/sim" || exit 1
[ -f build/board.v ] || make build/board.v
IN=${1:-11}; OUT=${2:-19}; FI=${3:-2}; RW=${4:-2}; [ $# -ge 4 ] && shift 4 || shift $#
B=$(mktemp -d); C=../../A7100_RASPI/sim
CPU=$C/cpu_fpga.v; DOE=; [ -n "$ORIG" ] && CPU=cpu_bfm.v DOE=-DDOE=doe      # ORIG=1: model of the 8086 instead of the card
T=models_ttl.v; M=models_lsi.v
if [ -n "$MAX" ]; then                          # MAX=1: every chip of the ZVE is as slow as its data sheet allows
  $C/slow_models.sh $B
  T=$B/ttl.v; M=$B/lsi.v
fi
iverilog -g2012 -I . $DOE -DIN_NS=$IN -DOUT_NS=$OUT -DFILTER=$FI -DREADY_WAIT=$RW -s tests -s timing_check -o $B/t.vvp config.vh $T \
  $M $CPU build/board.v backplane.v tests.v $C/timing_check.v 2>&1 | grep -v "sorry: procedural"
for p in 1 2 3 4; do timeout 100 vvp -n $B/t.vvp +part=$p "$@" > $B/$p & done; wait
echo "card: input $IN ns, output $OUT ns, filter $FI, ready wait $RW $*"
cat $B/[1-4] | grep -E "FAIL|passed|fight|system bus: |undefined|SHOW" | sort | uniq -c | sort -rn | head -${LINES_MAX:-12}
python3 $C/times.py $B
rm -r $B
