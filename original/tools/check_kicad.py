#!/usr/bin/env python3
"""Compares the netlist that KiCad exports from the schematic with the source netlists. Needs kicad-cli.

Use it after gen_kicad.py and after every change that was made by hand in KiCad: the drawing may change, the connections not.
Usage: check_kicad.py [other.net]     (a second exported netlist instead of the source, to compare two states of the schematic)
"""
import os
import re
import subprocess
import sys
import tempfile

import gen_kicad as g


def read_export(text):
    """{net name: set of (reference, pin)} from the netlist export; unconnected pins are left out."""
    nets = {}
    for m in re.finditer(r'\(net \(code "\d+"\) \(name "((?:[^"\\]|\\.)*)"\)(.*?)(?=\(net \(code|\Z)', text, re.S):
        name = m[1].replace("{slash}", "/")
        if not name.startswith("unconnected-"):
            nets[name] = set(re.findall(r'\(ref "([^"]+)"\) \(pin "([^"]+)"', m[2]))
    return nets


def source():
    d = g.Design()
    nets = {}
    for p in d.plist:
        for pin, n in p.pins.items():
            if n not in (None, "NC"):
                nets.setdefault(n, set()).add((p.ref, pin))
    return nets


def main():
    with tempfile.TemporaryDirectory() as t:
        f = os.path.join(t, "o.net")
        subprocess.run(["kicad-cli", "sch", "export", "netlist", "--format", "kicadsexpr", "-o", f, g.PROJECT + ".kicad_sch"],
                       cwd=g.BASE, check=True, stdout=subprocess.DEVNULL)
        have = read_export(open(f, encoding="utf-8").read())
    want = read_export(open(sys.argv[1], encoding="utf-8").read()) if len(sys.argv) > 1 else source()
    a, b = {frozenset(v): k for k, v in want.items() if len(v) > 1}, {frozenset(v): k for k, v in have.items() if len(v) > 1}
    bad = 0
    for pins in sorted(set(a) ^ set(b), key=lambda s: sorted(s)):
        bad += 1
        print("%s %s: %s" % ("only in the source: " if pins in a else "only in KiCad:      ", a.get(pins) or b.get(pins), " ".join("%s.%s" % i for i in sorted(pins))))
    names = [(a[k], b[k]) for k in a if k in b and not b[k].endswith(a[k]) and not a[k].startswith("n_")]
    for n in names:
        print("name differs: %s, in KiCad %s" % n)
    pins = sum(len(v) for v in a)
    print("%d nets with %d pins compared, %d differences, %d other names" % (len(a), pins, bad, len(names)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
