#!/bin/sh
# Pictures of the trial layout: placement with the names of the groups, upper and lower signal layer. usage: K10=wrapper SHOT="command svg png pixels-per-mm" ./pics.sh
cd "$(dirname "$0")" || exit 1
E="--mode-single --page-size-mode 2 --exclude-drawing-sheet"; B=card-trial.kicad_pcb
$K10 kicad-cli pcb export svg $E --layers F.Mask,F.Fab,F.Courtyard,User.Drawings,Edge.Cuts -o build/placement.svg $B
$K10 kicad-cli pcb export svg $E --layers F.Cu,F.Mask,Edge.Cuts -o build/upper.svg $B
$K10 kicad-cli pcb export svg $E --layers B.Cu,Edge.Cuts -o build/lower.svg $B
python3 - <<'P'
LABELS = [(50, 2.6, "X1, system bus"), (12.8, 35.2, "U4 commands"), (31, 35.2, "U6 slow lines"), (57.5, 35.2, "U3 address"), (81.5, 35.2, "U5 data"), (30.5, 62, "interrupt latch"),
          (64, 38.8, "fuse, capacitors, 3.3 V"), (15, 85, "battery"), (21.5, 103.6, "clock, ports, voltages"), (106.3, 66, "FPGA"), (126.8, 53.6, "U1, U2 CPU"), (147, 82, "CPU cable"),
          (59, 112, "Raspberry Pi above"), (128, 129.5, "measuring buffers"), (147, 158.8, "measuring header"), (210, 150.5, "strip for the handle"), (25, 140, "boot button"),
          (92, 136.5, "3 LEDs"), (98.5, 111, "JTAG"), (60, 148, "cut-out: RJ45, USB")]
s = open("build/placement.svg").read()
t = "".join(f'<text x="{x}" y="{y}" font-size="2.4" font-family="DejaVu Sans" font-weight="bold" text-anchor="middle" fill="#123a7a" stroke="#fff" stroke-width=".7" paint-order="stroke">{n}</text>' for x, y, n in LABELS)
open("build/placement.svg", "w").write(s.replace("</svg>", t + "</svg>"))
P
for n in placement upper lower; do $SHOT build/$n.svg pics/$n.png 7; done
