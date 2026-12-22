#!/usr/bin/env python3
"""Checks the schematic of the A7100_V30IDE. Needs kicad-cli.

1. The netlist that KiCad exports from the schematic agrees with original + changes + piggyback board.
2. The netlist of the piggyback board agrees with the layout (ide-board/kicad/a7100_v30ide.kicad_pcb).
3. Without the piggyback board, the pins of the ZVE are joined as in the exported netlist of the original,
   except for the pins of the change list.
"""
import os
import re
import subprocess
import sys

import gen_v30ide as v

import check_kicad  # noqa: E402  (original/tools, in the path after gen_v30ide)

g = v.g
PCB = os.path.join(v.HERE, "..", "ide-board", "kicad", "a7100_v30ide.kicad_pcb")


def export(folder, project):
    r = subprocess.run(["kicad-cli", "sch", "export", "netlist", "--format", "kicadsexpr", "-o", "/dev/stdout", project + ".kicad_sch"],
                       cwd=folder, check=True, stdout=subprocess.PIPE, text=True)
    return check_kicad.read_export(r.stdout)


def blocks(s, tag):
    """All s-expressions (tag ...) in the text."""
    i = s.find("(" + tag + " ")
    while i >= 0:
        depth, quoted, j = 0, False, i
        while True:
            c = s[j]
            if c == '"':
                quoted = not quoted
            elif not quoted:
                depth += (c == "(") - (c == ")")
                if not depth:
                    break
            j += 1
        yield s[i:j + 1]
        i = s.find("(" + tag + " ", j)


def layout():
    """{(reference with B, pin): net} from the layout."""
    res = {}
    for b in blocks(open(PCB, encoding="utf-8").read(), "module"):
        ref = re.search(r"fp_text reference (\S+)", b)[1]
        for pad in blocks(b, "pad"):
            num = re.match(r'\(pad ("[^"]*"|\S+)', pad)[1].strip('"')
            net = re.search(r'\(net \d+ ("[^"]*"|[^)\s]+)\)', pad)
            if num:
                res["B" + ref, int(num)] = net[1].strip('"') if net else None
    return res


def groups(pins):
    """The connections without the net names: sets of pins."""
    nets = {}
    for pin, net in pins.items():
        nets.setdefault(net, set()).add(pin)
    return {frozenset(s) for s in nets.values()}


def check_board():
    parts, _ = v.original_netlists([v.BOARD])
    mine = {(p.pos, int(pin)): n for p in parts.values() for pin, n in p.pins.items() if n != "NC"}
    pcb = {k: n for k, n in layout().items() if n}
    a, b = groups(mine), groups(pcb)
    for s in a ^ b:
        print("%s: %s" % ("only in ide-board.net.txt" if s in a else "only in the layout", sorted(s)))
    print("piggyback board: %d nets with %d pins compared with the layout, %d differences" % (len(b), len(pcb), len(a ^ b)))
    return len(a ^ b)


def check_changes(have):
    """Which pins of the original card are joined, before and after. Without the pins of the change list nothing may differ."""
    v.Variant()
    old = export(ORIGINAL, "K2771.10")
    d = v.g.Design()
    refs = {p.key: p.ref for p in d.plist if p.key in v.Variant.original}
    moved = set()
    for cmd, a in v.read_changes():
        if cmd == "MOVE":
            pos, pin = a[0].rsplit(".", 1)
            moved.add((refs[pos], pin))
    own = set(refs.values())

    def joined(nets, without):
        res = {frozenset(p for p in s if p[0] in own and p not in without) for s in nets.values()}
        return {s for s in res if len(s) > 1}
    a, b = joined(old, moved), joined(have, moved)
    for s in a ^ b:
        print("%s: %s" % ("only in the original" if s in a else "only in the modified card", " ".join("%s.%s" % p for p in sorted(s))))
    bad = len(a ^ b)

    def partners(nets, pin):
        return next((frozenset(p for p in s if p[0] in own and p not in moved) for s in nets.values() if pin in s), frozenset())
    for pin in sorted(moved):  # a pin of the list that still has its old partners was not changed
        x, y = partners(old, pin), partners(have, pin)
        in_any = any(pin in s for s in have.values())
        if (x and x == y) or not in_any:
            print("in the list, but not changed: %s.%s" % pin)
            bad += 1
    print("ZVE: %d nets with %d pins as in the original, %d pins changed by the list, %d differences"
          % (len(a & b), sum(map(len, a & b)), len(moved), bad))
    return bad


def check_source(have):
    want = check_kicad.source()
    a, b = ({frozenset(s) for s in n.values() if len(s) > 1} for n in (want, have))
    for s in a ^ b:
        print("%s: %s" % ("only in the netlists" if s in a else "only in KiCad", " ".join("%s.%s" % p for p in sorted(s))))
    print("schematic: %d nets with %d pins compared with the netlists, %d differences" % (len(a), sum(map(len, a)), len(a ^ b)))
    return len(a ^ b)


if __name__ == "__main__":
    ORIGINAL = os.path.abspath(g.BASE)
    v.setup()
    exported = export(v.BASE, "A7100_V30IDE")
    sys.exit(1 if check_source(exported) + check_board() + check_changes(exported) else 0)
