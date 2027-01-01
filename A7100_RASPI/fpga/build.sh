#!/bin/sh
# Synthesis, placement and timing with open tools. How to get them: README.md.
# usage: ./build.sh [4000|7000]      result: build/<size>.log, build/<size>.cfg, build/stat.txt; GRADE=6: faster chip, SEED, TAG, NOSYNTH=1
cd "$(dirname "$0")" || exit 1
SIZE=${1:-7000}; YOSYS=${YOSYS:-/opt/fpga/bin/yowasp-yosys}; PNR=${PNR:-/tmp/nextpnr/build/nextpnr-himbaechel}
mkdir -p build; python3 pins.py > build/card.lpf
if [ -z "$NOSYNTH" ]; then
  $YOSYS -q -p "read_verilog -sv rtl/card.v rtl/cpu_bus.v rtl/x1_mem.v rtl/link.v rtl/trace.v; synth_lattice -family xo2 -iopad -cmp2softlogic -top card -json build/card.json; tee -o build/stat.txt stat" || exit 1
fi
$PNR --device LCMXO2-${SIZE}HC-${GRADE:-4}TG144C --json build/card.json -o lpf=build/card.lpf -o textcfg=build/$SIZE$TAG.cfg --freq 100 --timing-allow-fail \
  --tmg-ripup --placer-heap-timingweight 30 \
  --seed ${SEED:-1} -l build/$SIZE$TAG.log -q 2>/dev/null || exit 1
echo "$SIZE seed ${SEED:-1}:$(grep "Max frequency" build/$SIZE$TAG.log | tail -1 | sed "s/.*'://")"
