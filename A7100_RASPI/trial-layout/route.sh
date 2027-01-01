#!/bin/sh
# Generates, routes and checks the trial layout. usage: K10=wrapper FR="java -jar freerouting-2.2.4-executable.jar" ./route.sh
# K10 runs a command in KiCad 10, for example a script with: docker run --rm -v ... kicad/kicad:10.0.9 (README.md). Takes about half an hour.
cd "$(dirname "$0")" || exit 1
mkdir -p build; P=build/placed.kicad_pcb
$K10 python3 gen_board.py $P || exit 1
$K10 python3 dsn.py export $P build/card.dsn || exit 1
$FR -de build/card.dsn -do build/card.ses -mp ${PASSES:-20} -mt 1 --gui.enabled=false --usage_and_diagnostic_data.disable_analytics=true || exit 1
$K10 python3 dsn.py import $P build/card.ses card-trial.kicad_pcb || exit 1
cp build/placed.kicad_pro card-trial.kicad_pro
check() { $K10 kicad-cli pcb drc --format json --severity-all -o build/drc.json card-trial.kicad_pcb; }
check
grep -q '"unconnected_items": \[\]' build/drc.json || { $K10 python3 finish.py card-trial.kicad_pcb build/drc.json; check; }
$K10 python3 report.py card-trial.kicad_pcb build/drc.json | tee build/report.txt
