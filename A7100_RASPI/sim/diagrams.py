#!/usr/bin/env python3
"""Runs cycles.v and draws the timing diagrams of ../bus-cycles.md from the result.

usage: diagrams.py [--de FOLDER]     --de: German labels, files go to FOLDER instead of ../pics"""
import collections
import os
import subprocess
import sys
import tempfile

here = os.path.dirname(os.path.abspath(__file__))
de = len(sys.argv) > 2 and sys.argv[1] == "--de"
out = os.path.abspath(sys.argv[2]) if de else os.path.join(here, "../pics")
L = lambda en, g: g if de else en
CARD, ZVE, GREY = "#1f6fb4", "#2e8540", "#8a8a8a"

tmp = tempfile.mkdtemp()
os.chdir(os.path.join(here, "../../original/sim"))
if not os.path.exists("build/board.v"):
    subprocess.run(["make", "build/board.v"], check=True)
subprocess.run(["iverilog", "-g2012", "-I", ".", "-s", "cycles", "-o", tmp + "/c.vvp", "config.vh", "models_ttl.v", "models_lsi.v",
                here + "/cpu_fpga.v", "build/board.v", "backplane.v", here + "/cycles.v"], check=True)
print(subprocess.run(["vvp", "-n", tmp + "/c.vvp", "+dir=" + tmp], capture_output=True, text=True, check=True).stdout)


def load(name):
    sig = collections.defaultdict(list)
    for line in open(f"{tmp}/{name}.txt"):
        t, n, v = line.split()
        if sig[n] and sig[n][-1][0] == int(t):
            sig[n][-1] = (int(t), v)
        else:
            sig[n].append((int(t), v))
    return sig


def at(ev, t):
    v = ev[0][1]
    for a, b in ev:
        if a <= t:
            v = b
    return v


def draw(name, title, rows, end, words, notes=(), px=0.62, start=0):
    """rows: signal names; words: text for the AD bus: {'card': [...], 'zve': [...]} in the order of the phases"""
    s = load(name)
    X0, H, top = 118, 34, 62
    W = X0 + (end - start) * px + 14
    hh = top + H * len(rows) + 18 + 18 * len(notes)
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {hh}" font-family="Arial, Helvetica, sans-serif" font-size="12">',
         f'<rect width="{W:.0f}" height="{hh}" fill="#ffffff"/><text x="10" y="20" font-size="14" font-weight="bold" fill="#222222">{title}</text>']
    x = lambda t: X0 + (max(start, min(t, end)) - start) * px
    # T states
    falls = [t for t, v in s["CLK"] if v == "0" and t > 0]
    act = [(t, v) for t, v in s["S"]]
    state, names, waits = 0, [], 0
    for i, t in enumerate(falls):
        st = at(s["S"], t + 90)
        if state == 0 and st not in ("111",):
            state = 1
            names.append("T1")
        elif state == 1:
            state = 2
            names.append("T2")
        elif state == 2:
            state = 3
            names.append("T3")
        elif state == 3:
            if at(s["S"], t - 3) == "111":
                state = 0
                names.append("T4")
            else:
                names.append("Tw")
        else:
            names.append("Ti")
    if name == "halt":
        names = ["Ti" for _ in names]
    for t, t2, n in zip(falls, falls[1:] + [end], names):
        if t >= end or t < start:
            continue
        o.append(f'<line x1="{x(t):.1f}" y1="34" x2="{x(t):.1f}" y2="{top + H * len(rows)}" stroke="#d8d8d8"/>')
        if x(t2) - x(t) > 30:
            o.append(f'<text x="{(x(t) + x(t2)) / 2:.1f}" y="46" text-anchor="middle" fill="#555555">{n}</text>')
    for r, sg in enumerate(rows):
        y = top + r * H
        hi, lo, mid = y + 5, y + 25, y + 15
        col = CARD if sg in ("S", "/BHE", "/LOCK") else "#222222" if sg == "CLK" else ZVE
        lab = {"S": "/S2 /S1 /S0", "/INTA-L": "/INTA " + L("(ZVE)", "(ZVE)"), "/INTA": "/INTA (X1)", "/XACK": "/XACK (X1)", "/IORC": "/IORC (X1)", "/IOWC": "/IOWC (X1)",
               "AD": "AD0–AD15"}.get(sg, sg)
        o.append(f'<text x="10" y="{mid + 4}" fill="{col if sg != "AD" else "#222222"}">{lab}</text>')
        if sg == "S":
            ev = s["S"] + [(end, None)]
            for (a, v), (b, _) in zip(ev, ev[1:]):
                if b <= start or a >= end:
                    continue
                xa, xb = x(a), x(b)
                if v == "111":
                    o.append(f'<line x1="{xa:.1f}" y1="{hi}" x2="{xb:.1f}" y2="{hi}" stroke="{CARD}" stroke-width="2"/>')
                else:
                    o.append(f'<path d="M{xa:.1f} {hi}L{xa + 3:.1f} {lo}H{xb - 3:.1f}L{xb:.1f} {hi}" fill="none" stroke="{CARD}" stroke-width="2"/>')
                    o.append(f'<text x="{(xa + xb) / 2:.1f}" y="{lo - 5}" text-anchor="middle" fill="{CARD}">{" ".join(v)}</text>')
        elif sg == "AD":
            marks = sorted({t for k in ("card", "zve", "mce", "AD") for t, _ in s[k]} | {start, end})
            seg = []
            for a, b in zip(marks, marks[1:]):
                who = "card" if at(s["card"], a) == "1" else "zve" if at(s["zve"], a) == "1" else "mce" if at(s["mce"], a) == "1" else ""
                val = at(s["AD"], a) if who in ("card",) else ""
                if seg and seg[-1][2] == who and seg[-1][3] == val:
                    seg[-1][1] = b
                else:
                    seg.append([a, b, who, val])
            w = {k: list(v) for k, v in words.items()}
            for a, b, who, _ in seg:
                if a >= end:
                    continue
                xa, xb = x(a), x(b)
                if not who:
                    o.append(f'<line x1="{xa:.1f}" y1="{mid}" x2="{xb:.1f}" y2="{mid}" stroke="{GREY}" stroke-width="2" stroke-dasharray="4 3"/>')
                    continue
                c = CARD if who == "card" else ZVE
                o.append(f'<path d="M{xa:.1f} {mid}L{xa + 4:.1f} {hi}H{xb - 4:.1f}L{xb:.1f} {mid}L{xb - 4:.1f} {lo}H{xa + 4:.1f}Z" fill="{c}22" stroke="{c}" stroke-width="1.6"/>')
                txt = w.get(who, []).pop(0) if w.get(who) else ""
                o.append(f'<text x="{(xa + xb) / 2:.1f}" y="{mid + 4}" text-anchor="middle" fill="{c}">{txt}</text>')
        else:
            pts, v = [], at(s[sg], start)
            lv = lambda q: hi if q == "1" else lo if q == "0" else mid
            d = f'M{x(start):.1f} {lv(v)}'
            for t, q in s[sg]:
                if start < t < end:
                    d += f'H{x(t):.1f}V{lv(q)}'
            o.append(f'<path d="{d}H{x(end):.1f}" fill="none" stroke="{col}" stroke-width="2"/>')
    y = top + H * len(rows) + 16
    for n in notes:
        o.append(f'<text x="10" y="{y}" fill="#444444">{n}</text>')
        y += 18
    o.append("</svg>")
    fn = os.path.join(out, "bus-" + name.replace("_", "-") + ".svg")
    open(fn, "w").write("\n".join(o) + "\n")
    print("written", os.path.relpath(fn, here))


who = L("blue: the card drives, green: the ZVE drives, dashed: nobody drives", "blau: die Karte treibt, grün: die ZVE treibt, gestrichelt: niemand treibt")
addr, data = L("address", "Adresse"), L("data", "Daten")
sig = ["CLK", "S", "AD", "/BHE", "ALE"]
draw("ior", L("Input from a port of the ZVE (00C8), one wait state", "Eingabe von einem Port der ZVE (00C8), ein Wartetakt"), sig + ["/IO-RD", "READY"], 1500,
     {"card": [addr], "zve": [data]}, [who])
draw("iow", L("Output to a port of the ZVE (00CE), one wait state", "Ausgabe an einen Port der ZVE (00CE), ein Wartetakt"), sig + ["/IO-WT", "READY"], 1500,
     {"card": [addr, data]}, [who])
draw("sbr", L("Input from a card at X1 (0202), the ZVE already has the bus", "Eingabe von einer Karte an X1 (0202), die ZVE hat den Bus schon"),
     sig + ["/IORC", "/XACK", "READY"], 1700, {"card": [addr], "zve": [data]}, [who])
draw("inta", L("Interrupt acknowledge, two cycles, vector from the PIC of the ZVE", "Interrupt-Bestätigung, zwei Zyklen, Vektor vom PIC der ZVE"),
     ["CLK", "INTR", "S", "AD", "/LOCK", "ALE", "/INTA-L", "READY"], 3100, {"zve": ["", L("vector", "Vektor")]},
     [who + L("; short green parts: cascade address of the PIC", "; kurze grüne Stücke: Kaskadenadresse des PIC")], px=0.4, start=100)
draw("wait", L("The KES has the bus: the cycle is stretched with Tw", "Die KES hat den Bus: der Zyklus wird mit Tw verlängert"),
     ["CLK", "S", "AD", "/SB-AEN", "/IORC", "/XACK", "READY"], 3900, {"card": [addr], "zve": [data]},
     [who, L("/XACK and /IORC before the last pulse belong to the KES; /SB-AEN Low = the ZVE owns X1", "/XACK und /IORC vor dem letzten Impuls gehören der KES; /SB-AEN Low = die ZVE hat X1")], px=0.31)
draw("halt", L("HALT: only the status, no command", "HALT: nur der Status, kein Kommando"), ["CLK", "S", "AD", "ALE", "/IO-RD"], 1200, {}, [who])
