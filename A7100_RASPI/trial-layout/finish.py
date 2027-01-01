#!/usr/bin/env python3
"""Routes the few connections that Freerouting left open (KiCad 10 Python): finish.py BOARD DRC.json. Shortest way on a grid of
0.05 mm on both signal layers. If there is none, short lines between two pads are taken out on the way and routed again."""
import collections
import heapq
import json
import math
import sys

import pcbnew

G, CLEAR, W, VIA, MARGIN = 0.05, 0.155, 0.15, 0.55, 9.0
b = pcbnew.LoadBoard(sys.argv[1])
mm = pcbnew.ToMM
LAYERS = (pcbnew.F_Cu, pcbnew.B_Cu)
pads = collections.defaultdict(list)
for f in b.GetFootprints():
    for p in f.Pads():
        pads[p.GetNetname()].append(p)
pos = lambda i: (mm(i.GetPosition().x), mm(i.GetPosition().y))


price = collections.defaultdict(lambda: 10)                   # grows every time a line is taken out, so that others have to give way


def short(n):
    return n and len(pads[n]) == 2 and math.dist(pos(pads[n][0]), pos(pads[n][1])) < 30


def route(a, z, rip):
    """Way between two pads. rip: tracks of short lines may be crossed at a price; returns the lines that have to go."""
    net = a.GetNetname()
    (ax, ay), (zx, zy) = pos(a), pos(z)
    x0, y0 = min(ax, zx) - MARGIN, min(ay, zy) - MARGIN
    nx, ny = int((max(ax, zx) + MARGIN - x0) / G), int((max(ay, zy) + MARGIN - y0) / G)
    no_track, no_hole = [bytearray(nx * ny), bytearray(nx * ny)], bytearray(nx * ny)
    soft, soft_hole = [collections.defaultdict(set), collections.defaultdict(set)], collections.defaultdict(set)

    def block(layers, x1, y1, x2, y2, dist, owner=None):
        r = CLEAR + VIA / 2
        for i in range(max(0, int((x1 - r - x0) / G)), min(nx, int((x2 + r - x0) / G) + 2)):
            for j in range(max(0, int((y1 - r - y0) / G)), min(ny, int((y2 + r - y0) / G) + 2)):
                d = dist(x0 + G * i, y0 + G * j)
                if d <= r:
                    c = i * ny + j
                    if owner:
                        soft_hole[c].add(owner)
                    else:
                        no_hole[c] = 1
                    if d <= CLEAR + W / 2:
                        for k in layers:
                            if owner:
                                soft[k][c].add(owner)
                            else:
                                no_track[k][c] = 1

    for p in (p for n, l in pads.items() if n != net for p in l):
        bb = p.GetBoundingBox()
        x1, y1, x2, y2 = mm(bb.GetLeft()), mm(bb.GetTop()), mm(bb.GetRight()), mm(bb.GetBottom())
        block([k for k in (0, 1) if p.IsOnLayer(LAYERS[k]) or p.GetDrillSizeX()], x1, y1, x2, y2, lambda x, y: math.hypot(max(x1 - x, 0, x - x2), max(y1 - y, 0, y - y2)))
    for t in b.GetTracks():
        n = t.GetNetname()
        if n != net:
            via = t.Type() == pcbnew.PCB_VIA_T
            s, e = t.GetStart(), t.GetEnd()
            sx, sy, ex, ey = mm(s.x), mm(s.y), mm(e.x), mm(e.y)
            l2, h = (ex - sx) ** 2 + (ey - sy) ** 2, mm(t.GetWidth(pcbnew.F_Cu) if via else t.GetWidth()) / 2

            def dist(x, y):
                q = max(0, min(1, ((x - sx) * (ex - sx) + (y - sy) * (ey - sy)) / l2)) if l2 else 0
                return math.hypot(x - sx - q * (ex - sx), y - sy - q * (ey - sy)) - h

            block((0, 1) if via else [k for k in (0, 1) if t.GetLayer() == LAYERS[k]], min(sx, ex) - h, min(sy, ey) - h, max(sx, ex) + h, max(sy, ey) + h, dist, n if rip and short(n) else None)
    cell = lambda x, y: (round((x - x0) / G), round((y - y0) / G))
    start, goal = cell(ax, ay), cell(zx, zy)
    ends = lambda i: [k for k in (0, 1) if i.IsOnLayer(LAYERS[k])]
    cost, came, found = {(k,) + start: 0 for k in ends(a)}, {}, None
    heap = [(0, n) for n in cost]
    while heap:
        c, n = heapq.heappop(heap)
        if c > cost[n]:
            continue
        if n[1:] == goal and n[0] in ends(z):
            found = n
            break
        k, i, j = n
        steps = [((k, i + u, j + w), 1.414 if u and w else 1) for u in (-1, 0, 1) for w in (-1, 0, 1) if u or w]
        if not no_hole[i * ny + j]:
            steps.append(((1 - k, i, j), 40 + sum(4 * price[q] for q in soft_hole.get(i * ny + j, ()))))
        for m, s in steps:
            if 0 <= m[1] < nx and 0 <= m[2] < ny and not no_track[m[0]][m[1] * ny + m[2]]:
                s += sum(price[q] for q in soft[m[0]].get(m[1] * ny + m[2], ()))
                if c + s < cost.get(m, 1e9):
                    cost[m] = c + s
                    came[m] = n
                    heapq.heappush(heap, (c + s, m))
    if not found:
        return None
    way, hit = [found], set()
    while way[-1] in came:
        way.append(came[way[-1]])
    for p, q in zip(way, way[1:] + way[-1:]):
        hit |= soft[p[0]].get(p[1] * ny + p[2], set())
        if p[0] != q[0]:
            hit |= soft_hole.get(p[1] * ny + p[2], set())
    for t in [t for t in b.GetTracks() if t.GetNetname() in hit]:
        b.Delete(t)
    at = lambda n: pcbnew.VECTOR2I(pcbnew.FromMM(x0 + G * n[1]), pcbnew.FromMM(y0 + G * n[2]))
    at_end = {0: z.GetPosition(), len(way) - 1: a.GetPosition()}
    i = 0
    while i < len(way) - 1:
        j = i + 1
        if way[i][0] != way[j][0]:
            t = pcbnew.PCB_VIA(b)
            t.SetPosition(at(way[i])); t.SetWidth(pcbnew.FromMM(VIA)); t.SetDrill(pcbnew.FromMM(0.3))
        else:
            step = tuple(p - q for p, q in zip(way[j], way[i]))
            while j < len(way) - 1 and tuple(p - q for p, q in zip(way[j + 1], way[j])) == step:
                j += 1
            t = pcbnew.PCB_TRACK(b)
            t.SetStart(at(way[i])); t.SetEnd(at(way[j])); t.SetWidth(pcbnew.FromMM(W)); t.SetLayer(LAYERS[way[i][0]])
        t.SetNet(a.GetNet())
        b.Add(t)
        i = j
    return hit


todo = collections.deque(sorted({i["description"].split("[")[1].split("]")[0] for v in json.load(open(sys.argv[2]))["unconnected_items"] for i in v["items"]}))
for turn in range(40):
    if not todo:
        break
    n = todo.popleft()
    if len(pads[n]) != 2:
        print("more than two pads, left open:", n)
        continue
    for t in [t for t in b.GetTracks() if t.GetNetname() == n]:
        b.Delete(t)
    hit = route(*pads[n], False)
    if hit is None:
        hit = route(*pads[n], True)
    print(n, "no way" if hit is None else "closed" + (", taken out: " + " ".join(sorted(hit)) if hit else ""), flush=True)
    for h in hit or ():
        price[h] *= 1.7
    todo.extend(sorted(hit or ()))
print("open:", list(todo))
pcbnew.ZONE_FILLER(b).Fill(b.Zones())
pcbnew.SaveBoard(sys.argv[1], b)
