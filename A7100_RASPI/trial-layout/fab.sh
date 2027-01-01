#!/bin/sh
# Gerber, drill, parts and position files for a price at JLCPCB. usage: K10=/path/to/wrapper ./fab.sh   (K10 runs a command in KiCad 10)
cd "$(dirname "$0")" || exit 1
B=card-trial.kicad_pcb; O=jlcpcb; G=build/gerber; rm -rf $G; mkdir -p $G $O
$K10 kicad-cli pcb export gerbers --layers F.Cu,In1.Cu,In2.Cu,B.Cu,F.Paste,F.Silkscreen,B.Silkscreen,F.Mask,B.Mask,Edge.Cuts --no-x2 --subtract-soldermask -o $G/ $B || exit 1
$K10 kicad-cli pcb export drill --format excellon --excellon-separate-th --excellon-units mm -o $G/ $B || exit 1
$K10 python3 fab.py $B $O || exit 1
rm -f $O/gerber-jlcpcb.zip; (cd $G && python3 -m zipfile -c ../../$O/gerber-jlcpcb.zip *)
ls -l $O
