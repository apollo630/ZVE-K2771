#!/usr/bin/env python3
"""Evaluation of the routed trial layout (KiCad 10 Python): report.py BOARD DRC.json. Lengths per group, holes, open connections,
signals that cross a border between two supply planes, and the rule check."""
import collections
import json
import sys

import pcbnew

b = pcbnew.LoadBoard(sys.argv[1])
mm = pcbnew.ToMM
length, holes, back = collections.Counter(), collections.Counter(), collections.Counter()
for t in b.GetTracks():
    n = t.GetNetname()
    if t.Type() == pcbnew.PCB_VIA_T:
        holes[n] += 1
    else:
        length[n] += mm(t.GetLength())
        if t.GetLayer() == pcbnew.B_Cu:
            back[n] += mm(t.GetLength())
POWER = ("GND", "+", "-")
GROUPS = [("oscillator to FPGA", lambda n: n in ("OSC", "100 MHz_F")), ("FPGA to level shifters of the CPU cable", lambda n: n.endswith("_F") and (n.startswith(("AD", "A1", "/S", "/BHE", "/LOCK", "READY", "CLK", "RESET", "INTR", "CPU_OE")) and not n.startswith("ADR"))),
          ("level shifters to CPU cable", lambda n: n.endswith("_S") and not n.startswith(("SPARE", "/TEST"))), ("shared lines XB", lambda n: n.startswith("XB")),
          ("X1, commands and single lines to FPGA", lambda n: n.startswith("/") and n.endswith("_F")), ("X1 side, resistor to level shifter", lambda n: n.startswith("/") and not n.endswith(("_F", "_S", "_X", "_C"))),
          ("link, Raspberry Pi to resistor", lambda n: n.startswith("PI_") and not n.endswith("_F")), ("link, resistor to FPGA", lambda n: n.startswith("PI_") and n.endswith("_F")),
          ("measuring header", lambda n: n[0] in "PM" and n[1:2].isdigit())]
print("| Group | Lines | Length mm, typical / longest | Longest line |\n|---|---|---|---|")
for name, test in GROUPS:
    l = sorted((v, n) for n, v in length.items() if not n.startswith(POWER) and test(n))
    if l:
        print("| %s | %d | %.0f / %.0f | `%s` |" % (name, len(l), l[len(l) // 2][0], l[-1][0], l[-1][1]))
sig = [n for n in length if not n.startswith(POWER)]
print("\nsignals: %d nets, %.1f m of tracks, %.0f %% on the lower side, %d holes; holes of supplies and GND: %d" % (
    len(sig), sum(length[n] for n in sig) / 1000, 100 * sum(back[n] for n in sig) / sum(length[n] for n in sig), sum(holes[n] for n in sig), sum(v for n, v in holes.items() if n.startswith(POWER))))
print("longest:", ", ".join("%s %.0f" % (n, v) for n, v in sorted(((n, length[n]) for n in sig), key=lambda x: -x[1])[:12]))

# borders in the supply layer: tracks on the lower side have this layer as their reference
zones = [z for z in b.Zones() if z.IsOnLayer(pcbnew.In2_Cu)]
cross = collections.Counter()
for t in b.GetTracks():
    if t.Type() == pcbnew.PCB_VIA_T or t.GetLayer() != pcbnew.B_Cu or t.GetNetname().startswith(POWER):
        continue
    s, e = t.GetStart(), t.GetEnd()
    last, k = None, max(1, int(mm(t.GetLength()) / 0.5))
    for i in range(k + 1):
        p = pcbnew.VECTOR2I(s.x + (e.x - s.x) * i // k, s.y + (e.y - s.y) * i // k)
        z = next((z.GetNetname() for z in zones if z.Outline().Contains(p)), None)
        if z and last and z != last:
            cross[t.GetNetname()] += 1
        last = z or last
print("lower side, lines over a border between two supplies: %d (%s ...)" % (len(cross), ", ".join(sorted(cross)[:12])))
if len(sys.argv) > 2:
    d = json.load(open(sys.argv[2]))
    print("rule check:", dict(collections.Counter(v["type"] for v in d["violations"])), "open connections:", len(d["unconnected_items"]))
    for v in d["unconnected_items"]:
        print("  open:", " -- ".join(i["description"] for i in v["items"]))
