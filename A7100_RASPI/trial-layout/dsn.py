#!/usr/bin/env python3
"""Exchange with the router (KiCad 10 Python). dsn.py export BOARD DSN | dsn.py import BOARD SES OUT (also fills the planes).
gen_board.py has already connected every pad of a plane. So the router gets these nets only as obstacles without a name."""
import re
import sys

import pcbnew

b = pcbnew.LoadBoard(sys.argv[2])
planes = {z.GetNetname() for z in b.Zones()}
if sys.argv[1] == "export":
    assert pcbnew.ExportSpecctraDSN(b, sys.argv[3])
    s = open(sys.argv[3]).read()
    for n in planes:
        q = re.escape(n)
        s = re.sub(r"\n    \(net %s\n.*?\n    \)" % q, "", s, flags=re.S)
        s = re.sub(r"\n    \(plane %s .*?\)\)" % q, "", s, flags=re.S)
        s = s.replace("(net %s)" % n, "")
    def drop(m):
        return m.group(1) + " ".join(w for w in m.group(2).split() if w not in planes) + "\n      (circuit"
    s = re.sub(r"(\(class \S+ )(.*?)\(circuit", drop, s, flags=re.S)
    keep = []                                                # no tracks through the copper of the supplies on the upper side and at the edge
    for z in b.Zones():
        if z.IsOnLayer(pcbnew.F_Cu):
            o = z.Outline().COutline(0)
            keep.append(("F.Cu", [(o.CPoint(i).x / 1000, -o.CPoint(i).y / 1000) for i in range(o.PointCount())]))
    for g in b.GetDrawings():
        if g.GetLayer() == pcbnew.Edge_Cuts:
            x1, x2 = sorted((g.GetStart().x / 1000, g.GetEnd().x / 1000))
            y1, y2 = sorted((-g.GetStart().y / 1000, -g.GetEnd().y / 1000))
            p = [(x1 - 200, y1 - 200), (x2 + 200, y1 - 200), (x2 + 200, y2 + 200), (x1 - 200, y2 + 200)]
            keep += [("F.Cu", p), ("B.Cu", p)]
    text = "".join('    (keepout "" (polygon %s 0 %s))\n' % (l, " ".join("%g %g" % q for q in p + p[:1])) for l, p in keep)
    i = s.index("    (via ", s.index("(structure"))
    s = s[:i] + text + s[i:]
    open(sys.argv[3], "w").write(s)
else:
    keep = [t.Duplicate() for t in b.GetTracks() if t.GetNetname() in planes]
    assert pcbnew.ImportSpecctraSES(b, sys.argv[3])
    for t in [t for t in b.GetTracks() if t.GetNetname() in planes or not t.GetNetname()]:
        b.Delete(t)
    for t in keep:
        b.Add(t)
    pcbnew.ZONE_FILLER(b).Fill(b.Zones())
    pcbnew.SaveBoard(sys.argv[4], b)
