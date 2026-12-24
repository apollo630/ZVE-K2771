#!/usr/bin/env python3
"""Generates the KiCad project (KiCad 7 format) of the A7100_V30IDE: the complete ZVE K2771 with all changes and the piggyback board.

Connections: netlists of the original (original/schematics/K2771.10/kicad/netlist)
             + schematic/netlist/zve-changes.txt (changes on the ZVE) + schematic/netlist/ide-board.net.txt (piggyback board).
Placement:   original/tools/pages.py + v30ide_pages.py. The generator itself is original/tools/gen_kicad.py.
Usage: gen_v30ide.py [page key ...]   (without a key all pages; the PDF needs kicad-cli)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "original", "tools"))
import gen_kicad as g  # noqa: E402
import page  # noqa: E402
import pages  # noqa: E402
import symbols as s  # noqa: E402
from parts import DIP14, DIP20, G00, G04, PARTS, _p  # noqa: E402

ORIGINAL = [os.path.join(g.BASE, "netlist", n + ".net.txt") for n, _ in g.SHEETS]
BASE = os.path.join(HERE, "..", "schematic")
CHANGES = os.path.join(BASE, "netlist", "zve-changes.txt")
BOARD = os.path.join(BASE, "netlist", "ide-board.net.txt")

# ---------------------------------------------------------------- part types
G245 = _p("1:DIR 2:A1 3:A2 4:A3 5:A4 6:A5 7:A6 8:A7 9:A8 11:B8 12:B7 13:B6 14:B5 15:B4 16:B3 17:B2 18:B1 19:OE_N")
PARTS.update({
    "V30": ("NEC D70116HCZ-16 (CPU, 16 MHz)", 40, PARTS["Q330"][2], PARTS["Q330"][3]),
    "SOCKET18": ("socket of the 8284, takes the plug BU1", 18, PARTS["U284"][2], PARTS["U284"][3]),
    "D71011": ("NEC D71011C-10 (clock generator, like 8284)", 18, PARTS["U284"][2], PARTS["U284"][3]),
    "74F08": ("74F08 (4x AND2)", 14, G00, DIP14),
    "74LS04": ("74LS04 (6x INV)", 14, G04, DIP14),
    "74LS05": ("74LS05 (6x INV, open collector)", 14, G04, DIP14),
    "74HCT245": ("bus transceiver", 20, G245, DIP20),
    "NE555": ("timer", 8, _p("2:TRIG_N 3:OUT 4:RESET_N 5:CV 6:THRES 7:DISCH"), {"08": "+5V", "01": "GND"}),
    "OSC": ("crystal oscillator", 14, _p("1:NC 8:OUT"), DIP14),
    "GAL16V8": ("IDE decoder, gal/decode.pld", 20,
                _p("1:AB1 2:AB2 3:AB3 4:ABC 5:ABD 6:ABE 7:ABF 8:IORC_N 9:AIOWC_N 11:LBADDRIN_N 12:LBADROUT_N 13:IDEVALID_N 14:DA0 15:DA1 16:DA2 17:DIOR_N 18:DIOW_N 19:NC"), DIP20),
    "GAL20RA10": ("clock control, gal/clkctrl.pld", 24,
                  _p("1:PL_N 2:SELCLK 3:CLKSLOW 4:CLKFAST 5:IDEVALID_N 6:AB4 7:AB5 8:RESET 9:READYIN 10:NC 11:NC 13:OE_N 14:SLOWFF1 15:SLOWFF2 16:FASTFF1 17:FASTFF2 "
                     "18:CLKOUT 19:CS3FX_N 20:CS1FX_N 21:IDERESET_N 22:READYOUT 23:NC"), {"24": "+5V", "12": "GND"}),
})
s.GATES.update({"74F08": s.GATES["T308"], "74LS04": s.GATES["T504"], "74LS05": ("1", "oc", s.GATES["T504"][2])})
s.BLOCKS.update({
    "V30": s.BLOCKS["Q330"], "SOCKET18": s.BLOCKS["U284"],
    "D71011": [(9, "17 16 - 13 14 01 - 04 03 - 06 07 - 11 15", "12 - - 08 02 - - 05 - - - - - 10")],
    "74HCT245": [(7, "11 12 13 14 15 16 17 18 - 01 19", "09 08 07 06 05 04 03 02")],
    "NE555": [(7, "02 04 - 06 07 05", "03")],
    "OSC": [(6, "01", "08")],
    "GAL16V8": [(9, "01 02 03 - 04 05 06 07 - 08 09 - 11", "14 15 16 - 17 18 - 19 - - 13 - 12")],
    "GAL20RA10": [(10, "02 03 04 05 06 07 08 09 - 01 13 10 11", "18 15 - 20 19 21 - 22 - 14 16 17 23")],
})
s.OUTPUT.update({"V30": s.OUTPUT["Q330"], "D71011": s.OUTPUT["U284"], "NE555": "03", "OSC": "08", "GAL16V8": "12 13 14 15 16 17 18",
                 "GAL20RA10": "14 15 16 17 18 19 20 21 22"})
s.TRISTATE["V30"] = s.TRISTATE["Q330"]
s.BIDI.update({"V30": s.BIDI["Q330"], "74HCT245": "02 03 04 05 06 07 08 09 11 12 13 14 15 16 17 18"})
s.PASSIVE.update({"SOCKET18": " ".join("%02d" % i for i in range(1, 19)), "D71011": "16 17", "NE555": "05 06 07"})


# ---------------------------------------------------------------- netlist
def read_changes():
    """[(command, arguments)] of the change list, without the added parts."""
    res = []
    for ln in open(CHANGES, encoding="utf-8"):
        w = ln.split("#", 1)[0].split()
        if w and "|" not in w:
            res.append((w[0], w[1:]))
    return res


def pin_of(spec):
    pos, pin = spec.rsplit(".", 1)
    return pos, pin


original_netlists = g.read_netlists


def read_netlists():
    """Original + changes + piggyback board. Stops if the original is not in the state that the change list expects."""
    parts, order = original_netlists(ORIGINAL)
    Variant.original = set(order)
    changed, nets = set(), set()
    for cmd, a in read_changes():
        if cmd == "NAME":
            hit = [(p, k) for p in parts.values() for k, n in p.pins.items() if n == a[0]]
            if not hit or any(n == a[1] for p in parts.values() for n in p.pins.values()):
                sys.exit("NAME %s: net not found or new name in use" % a)
            for p, k in hit:
                p.pins[k] = a[1]
        elif cmd == "TYPE":
            p = parts[a[0]]
            if p.typ != a[1]:
                sys.exit("TYPE %s: the original has %s" % (a, p.typ))
            p.typ = a[2]
            changed.add(p.key)
        elif cmd == "MOVE":
            pos, pin = pin_of(a[0])
            if parts[pos].pins.get(pin, "-") != a[1]:
                sys.exit("MOVE %s: the original has %s" % (a, parts[pos].pins.get(pin)))
            parts[pos].pins[pin] = a[2]
            nets.add(a[2])
        else:
            sys.exit("unknown command " + cmd)
    for fn in (CHANGES, BOARD):
        more, o2 = original_netlists([fn])
        if set(more) & set(parts):
            sys.exit("position used twice: %s" % (set(more) & set(parts)))
        parts.update(more)
        order += o2
        if fn == CHANGES:
            changed |= set(o2)
            for p in more.values():
                nets |= {n for n in p.pins.values() if n not in page.CONST and n != "NC" and n not in ("LB-INTA", "/AUX-RESET")}
    Variant.changed, Variant.changed_nets = changed, nets
    return parts, order


original_refs = g.assign_refs


def assign_refs(plist):
    """Parts of the original keep their designators. Added ICs on the ZVE get the next numbers, the piggyback board keeps its own with a B."""
    own = [p for p in plist if p.key in Variant.original]
    added = [p for p in plist if p.key not in Variant.original]
    ics = [p for p in added if "/" in p.key]
    original_refs(own + ics)
    for p in added:
        if p not in ics:
            p.ref = p.pos


class Variant(g.Design):
    date, rev = "2026-12-24", "2"

    def __init__(self):
        super().__init__()
        for net in list(self.contacts):  # the plugs of the piggyback board are no contacts of the card
            self.contacts[net] = [c for c in self.contacts[net] if not c.startswith("B")]


def setup():
    """Switches the generator of the original to this card."""
    import v30ide_pages
    g.BASE = BASE
    g.PROJECT = page.PROJECT = "A7100_V30IDE"
    page.NS = page.uuid.uuid5(page.NS, "A7100_V30IDE")
    page.COMPANY = "VEB Robotron-Elektronik Dresden (original), modified for V30 and IDE"
    page.CARD = "A7100_V30IDE = ZVE K2771.10 + V30 + piggyback board V1.1"
    g.ROOT = ("A7100_V30IDE - ZVE K2771 with NEC V30 and IDE interface", page.CARD, "Sources: netlists of the original + netlist/zve-changes.txt + netlist/ide-board.net.txt")
    g.Design = Variant
    g.read_netlists = read_netlists
    g.assign_refs = assign_refs
    pages.build = v30ide_pages.build


if __name__ == "__main__":
    setup()
    g.main()
