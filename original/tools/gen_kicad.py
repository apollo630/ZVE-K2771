#!/usr/bin/env python3
"""Generates the KiCad project (KiCad 7 format) for ZVE K2771.10.

Connections: the hand-transcribed netlists schematics/K2771.10/kicad/netlist/sheet*.net.txt.
Placement:   tools/pages.py (one function per page). Wires are routed by tools/router.py.

Netlist format (one line per part; several lines per position are merged):
    <position> <type> | <pin>=<net> <pin>=<net> ...
Comments start with '#'. Net 'NC' places a no-connect flag.
A trailing '?' on a net name marks the connection as uncertain (red '?' in the schematic).

Every gate is a drawing unit of its own. The wires come from the netlist, so the placement can not change a connection.
tools/check_kicad.py compares the netlist that KiCad exports with the source.
Usage: gen_kicad.py [page key ...]   (without a key all pages; the PDF needs kicad-cli)
"""
import os
import re
import subprocess
import sys
from multiprocessing import Pool

sys.path.insert(0, os.path.dirname(__file__))
import page  # noqa: E402
from page import BUSES, PROJECT, lib_flag, lib_name, lib_symbol, uid, q, fx, CONST  # noqa: E402
from parts import PARTS  # noqa: E402
from symbols import unit_list  # noqa: E402

BASE = os.path.join(os.path.dirname(__file__), "..", "schematics", "K2771.10", "kicad")
JUMPERS = os.path.join(os.path.dirname(__file__), "..", "sim", "jumpers_K2771.10.txt")  # default wiring, drawn as dashed lines
# The jumpers of the current loop (manual, table 7-21, no. 13-17: active on both sides) are not needed by the simulation.
LOOP_JUMPERS = (("X703", "X704"), ("X706", "X707"), ("X709", "X710"), ("X712", "X713"), ("X701", "X702"))
NET_NAMES = {"N521": "NMI", "N593": "C-BAUD", "n_X3_SCHIRM": "X3-SHIELD", "n_X3_12": "X3-12",
             "n_X3_16": "X3-16", "n_X3_21": "X3-21", "n_X3_24": "X3-24", "n_STROBE": "STROBE"}  # better names for nets that the drawing does not name
ROOT = ("ZVE K2771.10 - CPU card of the Robotron A7100", "PCB type 031-0350, drawing no. 1.31.035010.1/104", "Source: schematics/K2771.10/scan")
SHEETS = [("sheet1", ""), ("sheet2", ""), ("sheet3", "")]  # netlist files = sheets of the original drawing


# ---------------------------------------------------------------- Netlists
class Part:
    def __init__(self, pos, typ, sheet, key=None):
        self.pos, self.typ, self.sheet = pos, typ, sheet
        self.key = key or pos
        self.pins = {}  # pin -> net
        self.unsure = set()  # pins whose connection was read with uncertainty

    ref = None  # set in assign_refs()
    value = None  # shown instead of the type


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


def read_netlists(files=None):
    """All parts and their order. A third word in front of the '|' is the value of the part."""
    parts = {}
    order = []
    for fn in files or [os.path.join(BASE, "netlist", s + ".net.txt") for s, _ in SHEETS]:
        sh = os.path.basename(fn).split(".")[0]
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
                parts[key].value = (head.split() + [None])[2]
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


# ---------------------------------------------------------------- Design
class Design:
    """The netlist together with the pages and everything the pages need to know about each other."""
    date, rev = "2026-12-24", "3"

    def __init__(self):
        self.parts, order = read_netlists()
        self.plist = [self.parts[k] for k in order]
        assign_refs(self.plist)
        for p in self.plist:
            for pin, n in p.pins.items():
                p.pins[pin] = NET_NAMES.get(n, n)
        self.jumpers = [ln.split("#")[0].split() for ln in open(JUMPERS, encoding="utf-8") if ln.split("#")[0].strip()]
        self.jumpers = [tuple(s if "." in s else s + ".1" for s in j) for j in self.jumpers]
        self.jumpers += [(a + ".1", b + ".1") for a, b in LOOP_JUMPERS]
        self.bypos = {p.key: p for p in self.plist}
        self.placed = {}          # (part key, unit) -> page key
        self.pages = []
        self._units = {}
        self.contacts = {}
        for p in self.plist:
            if p.typ == "CONN":
                for c, n in p.pins.items():
                    if n not in CONST:
                        self.contacts.setdefault(n, []).append("%s:%s" % (p.pos, c))

    def units(self, p):
        if p.key not in self._units:
            self._units[p.key] = unit_list(p)
        return self._units[p.key]

    def letter(self, p, i):
        n = len(self.units(p))
        return "" if n == 1 else chr(64 + i)

    def index(self):
        """Pages and drivers of every net, after all units have been placed."""
        self.netpages, self.drivers, self.bidir = {}, {}, {}
        for pg in self.pages:
            for pl in pg.units:
                for n in pl.unit.pins:
                    net = pl.part.pins.get(n.num)
                    if net in (None, "NC"):
                        continue
                    self.netpages.setdefault(net, set()).add(pg.key)
                    if n.etype in ("output", "tri_state", "open_collector"):
                        self.drivers.setdefault(net, []).append(pg.key)
                    elif n.etype == "bidirectional":
                        self.bidir[net] = True

    def number(self, key):
        return [p.key for p in self.pages].index(key) + 2

    def pages_of(self, net):
        if net.startswith("{"):
            return {k for m in BUSES[net[1:-1]] for k in self.netpages.get(m, ())}
        return self.netpages.get(net, set())

    def only_on(self, net, key):
        return self.netpages.get(net, set()) <= {key}

    def is_local(self, net):
        return not net.startswith("{") and len(self.netpages.get(net, set())) < 2

    def driver_page(self, net):
        d = self.drivers.get(net)
        return d[0] if d else None

    def bidi(self, net):
        return net in self.bidir and net not in self.drivers


# ---------------------------------------------------------------- Project files
def gen_root(d):
    out = ['(kicad_sch (version 20230121) (generator zve_gen)', "(uuid %s)" % uid("root"), '(paper "A3")',
           '(title_block (title %s) (date %s) (rev %s) (company %s)'
           ' (comment 1 %s) (comment 2 %s))' % (q(ROOT[0]), q(d.date), q(d.rev), q(page.COMPANY), q(ROOT[1]), q(ROOT[2]))]
    out.append("(lib_symbols)")
    from pages import overview
    out += overview(d)
    out.append('(sheet_instances (path "/" (page "1")))')
    out.append(")")
    return "\n".join(out)


def gen_lib(d):
    seen = {}
    for p in d.plist:
        seen.setdefault(lib_name(p), p)
    return "(kicad_symbol_lib (version 20220914) (generator zve_gen)\n" + "\n".join([lib_symbol(p) for p in seen.values()] + [lib_flag(c) for c in CONST]) + "\n)\n"


PRO = """{
  "meta": {"filename": "%s.kicad_pro", "version": 1},
  "schematic": {
    "drawing": {
      "intersheets_ref_own_page": false, "intersheets_ref_prefix": "[", "intersheets_ref_short": false,
      "intersheets_ref_show": false, "intersheets_ref_suffix": "]"
    }
  },
  "sheets": []
}
"""


def open_items(plist):
    nets = {}
    for p in plist:
        for pin, n in p.pins.items():
            nets.setdefault(n, []).append("%s.%s" % (p.ref, pin))
    single = sorted(n for n, v in nets.items() if len(v) == 1 and n not in ("NC",))
    print("Parts: %d, nets: %d, uncertain pins: %d, single-pin nets: %d"
          % (len(plist), len(nets), sum(len(p.unsure) for p in plist), len(single)))
    with open(os.path.join(BASE, "netlist", "open-items.txt"), "w") as f:
        f.write("# Generated by tools/gen_kicad.py - do not edit\n")
        f.write("# Nets with only one pin (other end not yet transcribed, or misread):\n")
        for n in single:
            f.write("%-24s %s\n" % (n, nets[n][0]))
        f.write("\n# Uncertain pins:\n")
        for p in plist:
            for pin in sorted(p.unsure):
                f.write("%s.%s = %s\n" % (p.ref, pin, p.pins.get(pin)))


def finish(i):
    pg = DESIGN.pages[i]
    return pg.finish(), pg.log, pg.failed


def main():
    global DESIGN
    from pages import build
    d = DESIGN = Design()
    build(d)
    d.index()
    open_items(d.plist)
    want = [i for i, p in enumerate(d.pages) if not sys.argv[1:] or p.key in sys.argv[1:]]
    with Pool() as pool:
        bad = 0
        for i, (text, log, failed) in zip(want, pool.imap(finish, want)):
            p = d.pages[i]
            open(os.path.join(BASE, p.key + ".kicad_sch"), "w", encoding="utf-8").write(text)
            print("page %2d %-12s %s" % (i + 2, p.key, log[-1] if log else ""))
            for s in log:
                if "needs a label" in s or "no room" in s:
                    print("   ", s)
            bad += len(failed)
    open(os.path.join(BASE, PROJECT + ".kicad_sch"), "w", encoding="utf-8").write(gen_root(d))
    open(os.path.join(BASE, "zve.kicad_sym"), "w", encoding="utf-8").write(gen_lib(d))
    open(os.path.join(BASE, "sym-lib-table"), "w").write(
        '(sym_lib_table\n  (lib (name "zve")(type "KiCad")(uri "${KIPRJMOD}/zve.kicad_sym")(options "")(descr "ZVE K2771 Robotron types"))\n)\n')
    open(os.path.join(BASE, PROJECT + ".kicad_pro"), "w").write(PRO % PROJECT)
    if bad:
        sys.exit("%d nets could not be routed" % bad)
    subprocess.run(["kicad-cli", "sch", "export", "pdf", "--no-background-color", "-o", PROJECT + ".pdf", PROJECT + ".kicad_sch"], cwd=BASE,
                   check=True, stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    main()
