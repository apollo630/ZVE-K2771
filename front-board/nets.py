#!/usr/bin/env python3
"""Calculates the nets of the front board from the track lists in tracks/ and writes tracks/nets.txt.

Two things are connected if a track ends at a solder point or runs over it. Solder points go through both sides.
"""
import math
import os
from collections import defaultdict

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tracks")
# reference: type, column of pin 1, column of the other row, row of pin 1, pins per row
ICS = {"D1": ("74S10", 8, 11, 7.2, 7), "D2": ("555", 8, 11, 15.2, 4), "D3": ("74S74", 8, 11, 22.1, 7), "D4": ("74LS04", 4, 7, 32, 7),
       "D5": ("74LS00", 9, 12, 32, 7), "D6": ("74LS08", 14, 17, 32, 7), "D7": ("74LS74", 20, 23, 32, 7), "D8": ("E355D", 26, 29, 33.1, 8),
       "D9": ("555", 37, 40, 32.2, 4), "D10": ("74LS123", 41.2, 44.2, 8.7, 8), "D11": ("A302D", 13, 16, 7.2, 2), "D12": ("A302D", 13, 16, 9.7, 2),
       "D13": ("A302D", 13, 16, 12.2, 2), "D14": ("A302D", 13, 16, 14.7, 2), "D15": ("A302D", 17, 20, 23.7, 2), "D16": ("A302D", 20, 23, 27.1, 2)}
# net names; the signals follow connector X4 of the ZVE and the block diagram of the operating manual
NAMES = [("D3.7", "GND"), ("X4.A10", "5PH"), ("X4.B10", "5P"), ("X4.B1", "TONE"), ("X4.A2", "SET-DC-OFF"), ("X4.B2", "/AUX-RESET"),
         ("X4.A3", "/S2L"), ("X4.B3", "/S1L"), ("X4.A4", "/S0L"), ("R9.2", "5P-GOOD")]


def point(t):
    return tuple(map(float, t.strip("*").split(",")))


def read_parts():
    parts = {}
    for line in open(os.path.join(HERE, "parts.txt")):
        if line.strip() and line[0] != "#":
            ref, value, *pts = line.split()
            parts[ref] = (value, [point(p) for p in pts])
    return parts


def read_pads():
    pads = {}
    for ref, (_, a, b, v, m) in ICS.items():
        for i in range(m):
            pads["%s.%d" % (ref, i + 1)] = (a, v + i)
            pads["%s.%d" % (ref, 2 * m - i)] = (b, v + i)
    for i in range(1, 14):
        pads["X4.A%d" % i] = (37.1 - i, 7.2)
        pads["X4.B%d" % i] = (37.1 - i, 9.2)
    for ref, (_, pts) in read_parts().items():
        for i, p in enumerate(pts):
            pads["%s.%d" % (ref, i + 1)] = p
    for t in " ".join(l for l in open(os.path.join(HERE, "vias.txt")) if l[0] != "#").split():
        pads["via" + t] = point(t)
    return pads


def dist(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = dx * dx + dy * dy
    t = 0 if n == 0 else max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / n))
    return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)


def near(p, line):
    return min(dist(p, a, b) for a, b in zip(line, line[1:]))


def calculate():
    pads = read_pads()
    parent = {k: k for k in pads}

    def find(k):
        while parent[k] != k:
            k = parent[k]
        return k

    tracks, ends, doubtful = [], [], []
    nets_by_name = {n: p for p, n in NAMES}
    for name in ("assumed.txt", "measured.txt", "wires.txt"):
        for line in open(os.path.join(HERE, name)):
            if line.strip() and line[0] != "#" and line.split()[1] != "nc":
                pin, other = line.split()  # the second word is a net name or a pin
                parent[find(pin)] = find(nets_by_name.get(other, other))
    for side in ("solder-side", "component-side"):
        for line in open(os.path.join(HERE, side + ".txt")):
            assumed = line.startswith("#Q ")
            line = (line[3:] if assumed else line).split("#")[0].strip()
            if line:
                pts = line.split(";")
                key = "%s %d" % (side, len(tracks))
                parent[key] = key
                if assumed:
                    doubtful.append(key)
                tracks.append((side, [point(t) for t in pts], (pts[0][-1] == "*", pts[-1][-1] == "*"), key))
    for side, pts, hidden, key in tracks:
        for name, p in pads.items():
            if near(p, pts) < .2:
                parent[find(key)] = find(name)
        for end, hid in ((pts[0], hidden[0]), (pts[-1], hidden[1])):
            if hid:
                ends.append((key, end))
                continue
            d, name = min((math.dist(end, p), n) for n, p in pads.items())
            if d < .42:
                parent[find(key)] = find(name)
                continue
            joined = [k for s, l, _, k in tracks if k != key and s == side and near(end, l) < .25]
            for k in joined:
                parent[find(key)] = find(k)
            if not joined:
                ends.append((key, end))
    groups = defaultdict(lambda: ([], [], [], []))  # pins, vias, ends that go on below a part, assumed tracks
    for k in parent:
        if k[:3] == "via":
            groups[find(k)][1].append(k[3:])
        elif "-side " not in k:
            groups[find(k)][0].append(k)
    for k, e in ends:
        groups[find(k)][2].append("%g,%g" % e)
    for k in doubtful:
        groups[find(k)][3].append(k)
    return list(groups.values())


def named():
    out = []
    for pins, vias, ends, doubt in calculate():
        name = next((n for p, n in NAMES if p in pins), None)
        out.append([name, sorted(pins, key=natural), vias, ends, bool(doubt)])
    out.sort(key=lambda g: (-len(g[1]), g[1], g[2]))
    for g in out:  # other nets are named after their contact of X4 or their first pin
        if not g[0] and (len(g[1]) > 1 or (g[1] and (g[2] or g[3]))):
            first = min(g[1], key=lambda p: (p[:2] != "X4", p[0] != "D", natural(p)))
            g[0] = "X4-%s%02d" % (first[3], int(first[4:])) if first[:2] == "X4" else first.replace(".", "-")
    return out


def not_connected():
    """Pins measured as not connected: lines "D9.7 nc" in measured.txt."""
    return {l.split()[0] for l in open(os.path.join(HERE, "measured.txt")) if l[0] != "#" and l.split()[1:] == ["nc"]}


def natural(p):
    a, b = p.split(".")
    c = a.rstrip("0123456789")
    return c, int(a[len(c):] or 0), b[:1].isalpha() and b[0] or "", int(b.lstrip("AB"))


if __name__ == "__main__":
    nets, nc = named(), not_connected()
    with open(os.path.join(HERE, "nets.txt"), "w") as f:
        f.write("# Generated by nets.py - do not edit\n# name | pins | vias | ends of tracks that go on below a part | ? = contains an assumed track\n")
        for name, pins, vias, ends, doubt in nets:
            if name or (vias and ends) or len(vias) > 1 or len(ends) > 1:
                f.write("%s | %s | %s | %s | %s\n" % (name or "-", " ".join(pins), " ".join(vias), " ".join(ends), "?" if doubt else ""))
        f.write("\n# Pins without a visible connection\n%s\n" % " ".join(g[1][0] for g in sorted((g for g in nets if not g[0] and g[1] and g[1][0] not in nc), key=lambda g: natural(g[1][0]))))
        f.write("\n# Pins measured as not connected\n%s\n" % " ".join(sorted(nc, key=natural)))
    total = sum(len(g[1]) for g in nets)
    joined = sum(len(g[1]) for g in nets if len(g[1]) > 1)
    print("nets with two or more pins: %d, pins: %d, connected: %d, not connected (measured): %d, open: %d"
          % (sum(len(g[1]) > 1 for g in nets), total, joined, len(nc), total - joined - len(nc)))
