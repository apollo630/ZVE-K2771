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
  sed -E 's/^(`(QUAD|QNOR|HEXINV|NAND4)\(T5[0-9]+, )10/\115/; s/^(`[A-Z0-9]+\([TN][0-9]+, )[345]\b/\17/; s/#\(10\)/#(15)/; s/#\(5\)/#(7)/; s/#\(12\)/#(20)/
    s/#\(13\)/#(22)/; s/#\(14\)/#(22)/; s/#\(18\)/#(30)/; s/#\(45\)/#(60)/' $T > $B/ttl.v
  sed -E '/8284 clock/,/^endmodule/!{/module U282/,/^endmodule/s/#\(20\)/#(35)/; /define XCVR/,/^endmodule/s/#\(20\)/#(35)/; /module U226/,/^endmodule/s/#\(20\)/#(30)/
    /module U288/,/^endmodule/{s/#\(15\)/#(25)/; s/#\(25\)/#(50)/; s/#\(20\) p16/#(45) p16/; s/#\(20\)/#(35)/; s/#115/#200/}
    /module U289/,/^endmodule/{s/#\(20\)/#(40)/; s/#\(25\)/#(50)/}}' $M > $B/lsi.v
  T=$B/ttl.v; M=$B/lsi.v
fi
iverilog -g2012 -I . $DOE -DIN_NS=$IN -DOUT_NS=$OUT -DFILTER=$FI -DREADY_WAIT=$RW -s tests -s timing_check -o $B/t.vvp config.vh $T \
  $M $CPU build/board.v backplane.v tests.v $C/timing_check.v 2>&1 | grep -v "sorry: procedural"
for p in 1 2 3 4; do timeout 100 vvp -n $B/t.vvp +part=$p "$@" > $B/$p & done; wait
echo "card: input $IN ns, output $OUT ns, filter $FI, ready wait $RW $*"
cat $B/[1-4] | grep -E "FAIL|passed|fight|system bus: |undefined|SHOW" | sort | uniq -c | sort -rn | head -${LINES_MAX:-12}
python3 - $B <<'PY'
import sys, re
best = {}
for p in "1234":
    for l in open(f"{sys.argv[1]}/{p}"):
        m = re.match(r"  (.{62}) +(-?\d+) +(-?\d+) +(-?\d+)", l)
        if m and (m[1] not in best or int(m[2]) < best[m[1]][0]): best[m[1]] = (int(m[2]), int(m[3]))
print(f"{'smallest value of all tests (ns)':62} value limit reserve")
for k, (v, l) in best.items(): print(f"{k} {v:5} {l:5} {v-l:7}{'  <--' if v < l else ''}")
PY
rm -r $B
