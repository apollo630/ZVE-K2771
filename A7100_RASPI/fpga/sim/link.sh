#!/bin/sh
# Tests of the FPGA through the real protocol (link_tests.v), all parts at the same time.
# usage: ./link.sh ["parts"] [plusargs]      LOAD=150 STORE=10: times of the GPIO in ns; MAX=1: slowest chips of the ZVE
cd "$(dirname "$0")/../../../original/sim" || exit 1
[ -f build/board.v ] || make build/board.v
F=../../A7100_RASPI/fpga; P=${1:-1 2 3 4 5 6 7}; [ $# -ge 1 ] && shift
B=$(mktemp -d); T=models_ttl.v; M=models_lsi.v
if [ -n "$MAX" ]; then ../../A7100_RASPI/sim/slow_models.sh $B; T=$B/ttl.v; M=$B/lsi.v; fi
for ms in 2 10 1000; do
  iverilog -g2012 -I . -DIN_NS=${IN:-11} -DOUT_NS=${OUT:-19} -DSTORE_NS=${STORE:-10} -DLOAD_NS=${LOAD:-150} -DMS_US=$ms -s tests -s x1_side -o $B/$ms.vvp \
    config.vh $T $M $F/rtl/*.v $F/sim/socket.v build/board.v backplane.v $F/sim/link_tests.v $F/sim/x1_side.v 2>&1 | grep -v "sorry: procedural"
done
for p in $P; do
  ms=1000; ops=0; case $p in 2) ms=10;; 3) ms=2;; esac; case $p in 1|2) ops=1;; esac
  timeout 280 vvp -n $B/$ms.vvp +part=$p +ops=$ops "$@" > $B/out$p &
done; wait
for p in $P; do cat $B/out$p; done
rm -r $B
