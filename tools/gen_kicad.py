#!/usr/bin/env python3
"""Generates the KiCad project (KiCad 7 format) for ZVE K2771.10 from the
hand-transcribed netlists schematics/K2771.10/kicad/netlist/sheet*.net.txt.

Netlist format (one line per part; several lines per position are merged):
    <position> <type> | <pin>=<net> <pin>=<net> ...
Comments start with '#'. Net 'NC' places a no-connect flag.
A trailing '?' on a net name marks the connection as uncertain (red '?' in the schematic).

Schematic structure: one hierarchical sub-sheet per original sheet; every IC is a single
package with all pins; connections via net labels (global, except names starting 'n_').
"""
import os
import re
import sys
import uuid

sys.path.insert(0, os.path.dirname(__file__))
from parts import PARTS  # noqa: E402

PROJECT = "K2771.10"
BASE = os.path.join(os.path.dirname(__file__), "..", "schematics", "K2771.10", "kicad")
SHEETS = [
    ("sheet1", "Sheet 1 - CPU and system bus"),
    ("sheet2", "Sheet 2 - Memory and peripherals"),
    ("sheet3", "Sheet 3 - Interrupts, data bus, power"),
]
G = 2.54
CROSS = set()  # local nets touching several sheets -> global labels
NS = uuid.UUID("6f1c2a4e-2771-4a10-9c1d-5a7e00000000")


def uid(*k):
    return str(uuid.uuid5(NS, "/".join(map(str, k))))


def q(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


def fnum(v):
    return ("%.2f" % v).rstrip("0").rstrip(".")


# ---------------------------------------------------------------- Netlists
class Part:
    def __init__(self, pos, typ, sheet, key=None):
        self.pos, self.typ, self.sheet = pos, typ, sheet
        self.key = key or pos
        self.pins = {}  # pin -> net
        self.unsure = set()  # pins whose connection was read with uncertainty

    ref = None  # set in assign_refs()


def assign_refs(plist):
    """KiCad needs references of the form <prefix><number>. Discrete parts keep their
    designator from the drawing (R15, C601, V101, X724); ICs are numbered D1.., resistor
    networks RN1.., switches S1, other wire pins TP1. The Robotron position code is kept in the field 'Position'."""
    cnt = {}
    for p in plist:
        if p.typ == "SW":
            pre = "S"
        elif re.match(r"^[VCRXW]\d+$", p.pos):
            p.ref = p.pos
            continue
        elif p.typ in ("R1", "R2", "R3", "R12", "R101", "R102", "R103"):
            pre = "RN"
        elif p.typ == "PIN":
            pre = "TP"
        else:
            pre = "D"
        cnt[pre] = cnt.get(pre, 0) + 1
        p.ref = "%s%d" % (pre, cnt[pre])


def norm_pin(p, typ):
    if typ in ("CONN", "SW"):
        return p
    if p.isdigit():
        return "%02d" % int(p) if PARTS.get(typ, ("", 0))[1] > 3 or len(p) == 2 else str(int(p))
    return p


def read_netlists():
    parts = {}
    order = []
    for sh, _ in SHEETS:
        fn = os.path.join(BASE, "netlist", sh + ".net.txt")
        if not os.path.exists(fn):
            continue
        for ln in open(fn, encoding="utf-8"):
            ln = ln.split("#", 1)[0].strip()
            if not ln or "|" not in ln:
                continue
            head, body = ln.split("|", 1)
            pos, typ = head.split()[:2]
            key = pos
            if key in parts and parts[key].typ != typ:
                print("WARN position %s used with type %s and %s" % (pos, parts[key].typ, typ), file=sys.stderr)
                key = pos + "_" + typ
            if key not in parts:
                parts[key] = Part(pos, typ, sh, key)
                order.append(key)
            p = parts[key]
            for tok in body.split():
                pin, net = tok.split("=", 1)
                pin = norm_pin(pin, typ)
                if net.endswith("?"):
                    net = net[:-1]
                    p.unsure.add(pin)
                if pin in p.pins and p.pins[pin] != net:
                    print("WARN %s pin %s: %s vs %s" % (pos, pin, p.pins[pin], net), file=sys.stderr)
                p.pins[pin] = net
    # supply pins from the part table
    for p in parts.values():
        sup = PARTS.get(p.typ, ("", 0, {}, {}))[3]
        for pin, net in sup.items():
            p.pins.setdefault(pin, net)
    return parts, order


# ---------------------------------------------------------------- Symbols
def symbol_pins(p):
    """List of (pin, name) in display order."""
    info = PARTS.get(p.typ)
    if info and info[1] > 0 and p.typ not in ("CONN", "SW"):
        n = info[1]
        names = info[2]
        pins = []
        for i in range(1, n + 1):
            k = "%02d" % i if n > 3 else str(i)
            pins.append((k, names.get(k, k)))
        return pins
    ks = sorted(p.pins, key=lambda s: (re.sub(r"\d", "", s), int(re.sub(r"\D", "", s) or 0)))
    return [(k, k) for k in ks]


def sym_name(p):
    info = PARTS.get(p.typ)
    if p.typ in ("CONN", "SW", "PIN") or (info and info[1] == 0):
        return "%s_%s" % (p.typ, p.pos)
    if p.typ in ("R1", "R2", "R3", "R12", "R101", "R102", "R103"):
        return p.typ
    return p.typ


def layout_pins(pins):
    """Left half / right half."""
    n = len(pins)
    if n <= 2:
        return pins[:1], pins[1:]
    h = (n + 1) // 2
    return pins[:h], pins[h:][::-1] if n > 3 else pins[h:]


def sym_def(name, p, lib_prefix=""):
    pins = symbol_pins(p)
    left, right = layout_pins(pins)
    rows = max(len(left), len(right), 1)
    w = 7.62 if p.typ not in ("Q330", "Q337") else 10.16
    top = (rows - 1) * G / 2.0
    top = round(top / G) * G
    y0 = top + G
    y1 = top - (rows - 1) * G - G
    out = []
    full = lib_prefix + name
    out.append("(symbol %s (in_bom yes) (on_board yes)" % q(full))
    out.append('(property "Reference" "D" (at 0 %s 0) (effects (font (size 1.27 1.27))))' % fnum(y0 + 1.27))
    out.append('(property "Value" %s (at 0 %s 0) (effects (font (size 1.27 1.27))))' % (q(p.typ), fnum(y1 - 1.27)))
    out.append('(property "Footprint" "" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))')
    out.append('(property "Datasheet" "" (at 0 0 0) (effects (font (size 1.27 1.27)) hide))')
    out.append('(property "Description" %s (at 0 0 0) (effects (font (size 1.27 1.27)) hide))'
               % q(PARTS.get(p.typ, ("",))[0]))
    out.append("(symbol %s (rectangle (start %s %s) (end %s %s) (stroke (width 0.254) (type default)) (fill (type background))))"
               % (q(name + "_0_1"), fnum(-w), fnum(y0), fnum(w), fnum(y1)))
    out.append("(symbol %s" % q(name + "_1_1"))
    coords = {}
    for i, (num, nm) in enumerate(left):
        y = top - i * G
        out.append("(pin passive line (at %s %s 0) (length 2.54) (name %s (effects (font (size 1.0 1.0)))) (number %s (effects (font (size 1.0 1.0)))))"
                   % (fnum(-w - G), fnum(y), q(nm), q(num)))
        coords[num] = (-w - G, y, "L")
    for i, (num, nm) in enumerate(right):
        y = top - i * G
        out.append("(pin passive line (at %s %s 180) (length 2.54) (name %s (effects (font (size 1.0 1.0)))) (number %s (effects (font (size 1.0 1.0)))))"
                   % (fnum(w + G), fnum(y), q(nm), q(num)))
        coords[num] = (w + G, y, "R")
    out.append(")")
    out.append(")")
    height = (y0 - y1)
    return "\n".join(out), coords, height


# ---------------------------------------------------------------- Schematic
def global_label(name, x, y, ang, key):
    just = "right" if ang == 180 else "left"
    return ('(global_label %s (shape passive) (at %s %s %d) (fields_autoplaced) (effects (font (size 1.27 1.27)) (justify %s)) (uuid %s)'
            ' (property "Intersheetrefs" "${INTERSHEET_REFS}" (at %s %s 0) (effects (font (size 1.27 1.27)) hide)))'
            % (q(name), fnum(x), fnum(y), ang, just, uid("gl", key), fnum(x), fnum(y)))


def local_label(name, x, y, ang, key):
    just = "right" if ang == 180 else "left"
    return ('(label %s (at %s %s %d) (fields_autoplaced) (effects (font (size 1.27 1.27)) (justify %s bottom)) (uuid %s))'
            % (q(name), fnum(x), fnum(y), ang, just, uid("ll", key)))


def gen_sheet(sh, title, parts, root_uuid, page):
    mine = [p for p in parts if p.sheet == sh]
    libs = {}
    placed = []
    for p in mine:
        name = sym_name(p)
        d, coords, h = sym_def(name, p, "zve:")
        if name not in libs:
            libs[name] = d
        placed.append((p, name, coords, h))
    # layout in columns
    col_w = 101.6
    x0, y0 = 50.8, 30.48
    max_h = 530.0
    x, y = x0, y0
    pos = []
    for p, name, coords, h in placed:
        if y + h > max_h:
            x += col_w
            y = y0
        top = max(c[1] for c in coords.values()) if coords else 0
        cy = round((y + top + G) / G) * G
        pos.append((p, name, coords, x, cy))
        y += h + 12.7
    width = x + col_w
    paper = "A1" if width <= 841 else "A0"
    out = ['(kicad_sch (version 20230121) (generator zve_gen)', "(uuid %s)" % uid("sheet", sh), '(paper "%s")' % paper,
           '(title_block (title %s) (company "VEB Robotron-Elektronik Dresden (Original)") (comment 1 "ZVE K2771.10, type 031-0350, drawing no. 1.31.035010.1/104") (comment 2 "Reconstructed from scans - pins marked ? are uncertain"))' % q(title)]
    out.append("(lib_symbols")
    for name, d in libs.items():
        out.append(d)
    out.append(")")
    sheet_path = "/%s/%s" % (root_uuid, uid("sheetbox", sh))
    for p, name, coords, X, Y in pos:
        su = uid("sym", p.key)
        out.append('(symbol (lib_id %s) (at %s %s 0) (unit 1) (in_bom yes) (on_board yes) (dnp no) (uuid %s)'
                   % (q("zve:" + name), fnum(X), fnum(Y), su))
        top = max(c[1] for c in coords.values()) if coords else 0
        bot = min(c[1] for c in coords.values()) if coords else 0
        out.append('(property "Reference" %s (at %s %s 0) (effects (font (size 1.27 1.27))))' % (q(p.ref), fnum(X), fnum(Y - top - 3.81)))
        out.append('(property "Value" %s (at %s %s 0) (effects (font (size 1.27 1.27))))' % (q(p.typ), fnum(X), fnum(Y - bot + 3.81)))
        out.append('(property "Footprint" "" (at %s %s 0) (effects (font (size 1.27 1.27)) hide))' % (fnum(X), fnum(Y)))
        out.append('(property "Datasheet" "" (at %s %s 0) (effects (font (size 1.27 1.27)) hide))' % (fnum(X), fnum(Y)))
        out.append('(property "Position" %s (at %s %s 0) (effects (font (size 1.27 1.27) italic)))' % (q(p.pos), fnum(X), fnum(Y - top - 6.35)))
        out.append('(property "Equivalent" %s (at %s %s 0) (effects (font (size 1.27 1.27)) hide))'
                   % (q(PARTS.get(p.typ, ("",))[0]), fnum(X), fnum(Y)))
        for num in coords:
            out.append('(pin %s (uuid %s))' % (q(num), uid("pin", p.key, num)))
        out.append('(instances (project %s (path %s (reference %s) (unit 1))))' % (q(PROJECT), q(sheet_path), q(p.ref)))
        out.append(")")
        for num, (px, py, side) in coords.items():
            ax, ay = X + px, Y - py
            net = p.pins.get(num)
            if net is None:
                continue
            key = (p.key, num)
            if net == "NC":
                out.append("(no_connect (at %s %s) (uuid %s))" % (fnum(ax), fnum(ay), uid("nc", *key)))
                continue
            dx = -5.08 if side == "L" else 5.08
            bx = ax + dx
            out.append("(wire (pts (xy %s %s) (xy %s %s)) (stroke (width 0) (type default)) (uuid %s))"
                       % (fnum(ax), fnum(ay), fnum(bx), fnum(ay), uid("w", *key)))
            ang = 180 if side == "L" else 0
            if num in p.unsure:
                out.append('(text "?" (at %s %s 0) (effects (font (size 1.5 1.5) (thickness 0.3) bold (color 255 0 0 1))) (uuid %s))'
                           % (fnum(ax + dx / 2), fnum(ay - 1.0), uid("unsure", *key)))
            if net.startswith("n_") and net not in CROSS:
                out.append(local_label(net, bx, ay, ang, key))
            else:
                out.append(global_label(net, bx, ay, ang, key))
    out.append(")")
    return "\n".join(out)


def gen_root(root_uuid):
    out = ['(kicad_sch (version 20230121) (generator zve_gen)', "(uuid %s)" % root_uuid, '(paper "A3")',
           '(title_block (title "ZVE K2771.10 - Schematic (reconstructed)") (company "VEB Robotron-Elektronik Dresden (Original)") (comment 1 "PCB type 031-0350, drawing no. 1.31.035010.1/104") (comment 2 "Source: schematics/K2771.10/scan"))']
    out.append("(lib_symbols)")
    for i, (sh, title) in enumerate(SHEETS):
        x, y = 30 + i * 120, 60
        out.append('(sheet (at %d %d) (size 100 40) (fields_autoplaced) (stroke (width 0.1524) (type solid)) (fill (color 0 0 0 0)) (uuid %s)'
                   % (x, y, uid("sheetbox", sh)))
        out.append('(property "Sheetname" %s (at %d %s 0) (effects (font (size 1.27 1.27)) (justify left bottom)))' % (q(title), x, fnum(y - 0.71)))
        out.append('(property "Sheetfile" %s (at %d %s 0) (effects (font (size 1.27 1.27)) (justify left top)))' % (q(sh + ".kicad_sch"), x, fnum(y + 40.6)))
        out.append('(instances (project %s (path %s (page %s))))' % (q(PROJECT), q("/" + root_uuid), q(str(i + 2))))
        out.append(")")
    out.append('(sheet_instances (path "/" (page "1")))')
    out.append(")")
    return "\n".join(out)


def gen_lib(parts):
    seen = {}
    for p in parts:
        n = sym_name(p)
        if n not in seen:
            seen[n] = sym_def(n, p)[0]
    return "(kicad_symbol_lib (version 20220914) (generator zve_gen)\n" + "\n".join(seen.values()) + "\n)\n"


def main():
    parts, order = read_netlists()
    plist = [parts[k] for k in order]
    assign_refs(plist)
    sh_of = {}
    for p in plist:
        for n in p.pins.values():
            sh_of.setdefault(n, set()).add(p.sheet)
    CROSS.update(n for n, v in sh_of.items() if len(v) > 1)
    os.makedirs(BASE, exist_ok=True)
    root_uuid = uid("root")
    open(os.path.join(BASE, PROJECT + ".kicad_sch"), "w").write(gen_root(root_uuid))
    for i, (sh, title) in enumerate(SHEETS):
        open(os.path.join(BASE, sh + ".kicad_sch"), "w").write(gen_sheet(sh, title, plist, root_uuid, i + 2))
    open(os.path.join(BASE, "zve.kicad_sym"), "w").write(gen_lib(plist))
    open(os.path.join(BASE, "sym-lib-table"), "w").write(
        '(sym_lib_table\n  (lib (name "zve")(type "KiCad")(uri "${KIPRJMOD}/zve.kicad_sym")(options "")(descr "ZVE K2771 Robotron types"))\n)\n')
    pro = os.path.join(BASE, PROJECT + ".kicad_pro")
    if not os.path.exists(pro):
        open(pro, "w").write('{\n  "meta": {"filename": "%s.kicad_pro", "version": 1},\n  "schematic": {},\n  "sheets": []\n}\n' % PROJECT)
    nets = {}
    for p in plist:
        for pin, n in p.pins.items():
            nets.setdefault(n, []).append("%s.%s" % (p.ref, pin))
    single = sorted(n for n, v in nets.items() if len(v) == 1 and n not in ("NC",))
    nuns = sum(len(p.unsure) for p in plist)
    print("Parts: %d, nets: %d, uncertain pins: %d, single-pin nets: %d"
          % (len(plist), len(nets), nuns, len(single)))
    with open(os.path.join(BASE, "netlist", "open-items.txt"), "w") as f:
        f.write("# Generated by tools/gen_kicad.py - do not edit\n")
        f.write("# Nets with only one pin (other end not yet transcribed, or misread):\n")
        for n in single:
            f.write("%-24s %s\n" % (n, nets[n][0]))
        f.write("\n# Uncertain pins (marked with a red ? in the schematic):\n")
        for p in plist:
            for pin in sorted(p.unsure):
                f.write("%s.%s = %s\n" % (p.ref, pin, p.pins.get(pin)))


if __name__ == "__main__":
    main()
