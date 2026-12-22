"""Symbols of the readable schematic: one drawing unit per gate, one block per LSI part, supply pins in a separate unit.

All coordinates are integers in steps of 1.27 mm, x to the right and y down (as on the page), relative to the unit's origin.
unit_list(part) returns the units of a part. The last unit of an IC holds the supply pins.
"""
import re

from parts import PARTS

S = 1.27  # mm per step

# ---- gates: type -> (function text, output shape, [(inputs, output), ...])
GATES = {
    "T138": ("&", "oc", [("01 02", "03"), ("04 05", "06"), ("09 10", "08"), ("12 13", "11")]),
    "T302": ("≥1", "inv", [("02 03", "01"), ("05 06", "04"), ("08 09", "10"), ("11 12", "13")]),
    "T304": ("1", "inv", [("01", "02"), ("03", "04"), ("05", "06"), ("09", "08"), ("11", "10"), ("13", "12")]),
    "T308": ("&", "", [("01 02", "03"), ("04 05", "06"), ("10 09", "08"), ("12 13", "11")]),
    "T330": ("&", "inv", [("06 11 02 04 05 03 01 12", "08")]),
    "T500": ("&", "inv", [("01 02", "03"), ("04 05", "06"), ("09 10", "08"), ("12 13", "11")]),
    "T502": ("≥1", "inv", [("02 03", "01"), ("06 05", "04"), ("08 09", "10"), ("11 12", "13")]),
    "T504": ("1", "inv", [("01", "02"), ("03", "04"), ("05", "06"), ("09", "08"), ("11", "10"), ("13", "12")]),
    "T508": ("&", "", [("01 02", "03"), ("04 05", "06"), ("09 10", "08"), ("12 13", "11")]),
    "T510": ("&", "inv", [("13 02 01", "12"), ("03 04 05", "06"), ("09 10 11", "08")]),
    "T520": ("&", "inv", [("01 02 04 05", "06"), ("09 10 12 13", "08")]),
    "N140": ("&", "inv", [("01 02 04 05", "06"), ("09 10 12 13", "08")]),
}

# ---- blocks: type -> [(half width, left pins, right pins, title), ...]; "-" = empty row
BLOCKS = {
    "U284": [(9, "17 16 - 13 14 01 - 04 03 - 06 07 - 11 15", "12 - - 08 02 - - 05 - - - - - 10")],
    "Q330": [(11, "16 15 14 13 12 11 10 09 08 07 06 05 04 03 02 39 - 19 21 22 23 17 18 33",
              "38 37 36 35 - 34 - 26 27 28 - 25 24 - 31 30 - 32 - 29")],
    "U288": [(9, "19 03 18 - 01 15 06 - 02", "07 09 08 13 11 12 14 - 04 16 17 05")],
    "U289": [(9, "18 19 01 - 16 15 04 14 02 03 - 06 17 05 09", "13 - 07 08 - 11 12")],
    "U282": [(7, "01 02 03 04 05 06 07 08 - 09 11", "19 18 17 16 15 14 13 12")],
    "U286": [(7, "01 02 03 04 05 06 07 08 - 09 11", "19 18 17 16 15 14 13 12")],
    "U287": [(7, "01 02 03 04 05 06 07 08 - 09 11", "19 18 17 16 15 14 13 12")],
    "U226": [(7, "04 02 07 05 09 11 12 14 - 01 15", "03 - 06 - 10 - 13")],
    "K175": [(6, "04 05 12 13 - 09 01", "02 03 07 06 10 11 15 14")],
    "K193": [(6, "15 01 10 09 - 05 04 - 11 14", "03 02 06 07 - 12 13")],
    "M155": [(7, "13 03 - 01 02 - 15 14", "07 06 05 04 - 09 10 11 12")],
    "Y622": [(6, "05 06 07 04 03 02 01 15 14 - 13", "12 - 11 - 10 - 09")],
    "Q212": [(7, "10 09 08 07 06 05 04 03 25 24 21 23 02 26 - 20 22 27 01", "11 12 13 15 16 17 18 19")],
    "Q335": [(8, "08 07 06 05 04 03 02 01 - 19 20 22 23 21 - 09 11 - 15 14 - 18 16",
              "- - - - - - - - - - - - - - - 10 - - 13 - - 17")],
    "Q334": [(9, "27 28 01 02 05 06 07 08 - 12 13 10 11 - 20 21", "19 03 - 09 25 - 24 23 22 17 - 15 14 18 16")],
    "Q337": [(8, "34 33 32 31 30 29 28 27 - 09 08 05 36 06 - 35",
              "04 03 02 01 40 39 38 37 - 18 19 20 21 22 23 24 25 - 14 15 16 17 13 12 11 10")],
    "Q340": [(8, "18 19 20 21 22 23 24 25 - 27 03 02 01 - 26", "11 10 09 08 07 06 05 04 - 12 13 15 16 - 17")],
    "K123": [(6, "01 02 03 - 14 15", "13 04"), (6, "09 10 11 - 06 07", "05 12")],
    "T574": [(4, "04 02 03 01", "05 - 06"), (4, "10 12 11 13", "09 - 08")],
    "T123": [(4, "02 03 05 06 04 01 15", "- - 07"), (4, "10 11 13 14 12", "- - 09")],
}
SHORT = {"T574": {"1CLR": "R", "2CLR": "R", "1PRE": "S", "2PRE": "S", "1D": "D", "2D": "D", "1CLK": "C", "2CLK": "C",
                  "1Q": "Q", "2Q": "Q", "1Q_N": "Q", "2Q_N": "Q"}}
INVERTED = {"T574": "01 04 06 08 10 13", "T123": "07 09", "K123": "01 09 04 12 03 11", "M155": "02 14 15 07 06 05 04 09 10 11 12",
            "K193": "11 12 13", "U287": "19 18 17 16 15 14 13 12", "U226": "03 06 10 13"}
CLOCK = {"T574": "03 11", "K175": "09", "K193": "04 05"}
OUTPUT = {  # everything else is an input
    "U284": "02 05 08 10 12", "U288": "04 05 16 17", "U289": "07 08 13", "K175": "02 03 07 06 10 11 15 14",
    "K193": "03 02 06 07 12 13", "M155": "07 06 05 04 09 10 11 12", "Q335": "10 13 17", "Q334": "19 24 23 15 14 18",
    "Q340": "17", "K123": "13 04 05 12", "T574": "05 06 08 09", "T123": "07 09", "Q330": "25 24 32 29",
}
TRISTATE = {
    "U282": "19 18 17 16 15 14 13 12", "U288": "07 09 08 13 11 12 14", "Y622": "12 11 10 09", "Q212": "11 12 13 15 16 17 18 19",
    "U226": "02 05 11 14", "Q330": "26 27 28 34",
}
BIDI = {
    "Q330": "16 15 14 13 12 11 10 09 08 07 06 05 04 03 02 39 38 37 36 35 31 30",
    "U286": "01 02 03 04 05 06 07 08 19 18 17 16 15 14 13 12", "U287": "01 02 03 04 05 06 07 08 19 18 17 16 15 14 13 12",
    "U226": "03 06 10 13", "Q335": "08 07 06 05 04 03 02 01", "Q334": "27 28 01 02 05 06 07 08 16",
    "Q337": "34 33 32 31 30 29 28 27 04 03 02 01 40 39 38 37 18 19 20 21 22 23 24 25 14 15 16 17 13 12 11 10",
    "Q340": "11 10 09 08 07 06 05 04 12 13 15 16", "U289": "12",
}
OPENCOLL = {"U289": "11"}
PASSIVE = {"U284": "16 17", "K123": "06 07 14 15", "T123": "01 15"}
RNETS = ("R1", "R2", "R3", "R12", "R101", "R102", "R103")


class Pin:
    __slots__ = ("num", "name", "x", "y", "side", "len", "shape", "etype")

    def __init__(self, num, name, x, y, side, ln=2, shape="line", etype="passive"):
        self.num, self.name, self.x, self.y, self.side, self.len, self.shape, self.etype = num, name, x, y, side, ln, shape, etype


class Unit:
    """One drawing unit. body = (x0, y0, x1, y1). gfx = graphic items: ("rect"|"line"|"circle"|"text", ...)."""

    def __init__(self, pins, body, gfx, kind, title=""):
        self.pins, self.body, self.gfx, self.kind, self.title = pins, body, gfx, kind, title
        self.show_names = kind == "block"
        self.show_numbers = kind not in ("pin", "two", "npn", "opto")


def _in(table, typ, num):
    return num in table.get(typ, "").split()


def _etype(typ, num):
    for tab, name in ((OUTPUT, "output"), (TRISTATE, "tri_state"), (BIDI, "bidirectional"), (OPENCOLL, "open_collector"), (PASSIVE, "passive")):
        if _in(tab, typ, num):
            return name
    return "input"


def _rows(n):
    return {1: [0], 2: [-2, 2], 3: [-2, 0, 2], 4: [-3, -1, 1, 3]}.get(n) or [2 * i - n + 1 for i in range(n)]


def gate(func, shape, ins, out):
    ins = ins.split()
    ys = _rows(len(ins))
    h = max(max(ys) + 2, 3 if len(ins) == 1 else 4)
    pins = [Pin(p, "", -5, y, "L", 2, "line", "input") for p, y in zip(ins, ys)]
    pins.append(Pin(out, "", 5, 0, "R", 2, "inverted" if shape else "line", "open_collector" if shape == "oc" else "output"))
    gfx = [("rect", -3, -h, 3, h), ("text", 0, -h + 1.1, func + (" oc" if shape == "oc" else ""), 1.27)]
    return Unit(pins, (-3, -h, 3, h), gfx, "gate")


def block(typ, w, left, right, title=""):
    names = PARTS[typ][2]
    pins = []
    left, right = left.split(), right.split()
    n = max(len(left), len(right))
    for side, lst in (("L", left), ("R", right)):
        for i, p in enumerate(lst):
            if p == "-":
                continue
            nm = SHORT.get(typ, {}).get(names.get(p, p), names.get(p, p))
            low = nm.endswith("_N")
            shape = "inverted" if low or _in(INVERTED, typ, p) else "line"
            if _in(CLOCK, typ, p):
                shape = "clock"
            pins.append(Pin(p, re.sub(r"_N$", "", nm), -w - 2 if side == "L" else w + 2, 2 * i, side, 2, shape, _etype(typ, p)))
    body = (-w, -6, w, 2 * n)
    return Unit(pins, body, [("rect",) + body], "block", title)


def aoi(a, b, out):
    """AND-OR-invert gate: two AND fields in front of an OR."""
    a, b = a.split(), b.split()
    n = len(a)
    ya = [2 * i - 2 * n + 1 - 1 for i in range(n)]
    yb = [2 * i + 2 for i in range(n)]
    top, bot = min(ya) - 2, max(yb) + 2
    pins = [Pin(p, "", -7, y, "L", 2, "line", "input") for p, y in zip(a + b, ya + yb)]
    pins.append(Pin(out, "", 7, 0, "R", 2, "inverted", "output"))
    gfx = [("rect", -5, top, 5, bot), ("line", -2, top, -2, bot), ("line", -5, 0, -2, 0),
           ("text", -3.5, (top) / 2, "&", 1.27), ("text", -3.5, bot / 2, "&", 1.27), ("text", 1.5, top + 1.1, "≥1", 1.27)]
    return Unit(pins, (-5, top, 5, bot), gfx, "aoi")


def buffer3(oe, a, y):
    pins = [Pin(a, "", -5, -2, "L", 2, "line", "input"), Pin(oe, "", -5, 2, "L", 2, "inverted", "input"), Pin(y, "", 5, 0, "R", 2, "line", "tri_state")]
    gfx = [("rect", -3, -4, 3, 4), ("text", 0, -2.9, "1", 1.27), ("text", -2.15, 2, "EN", 0.7),
           ("line", 1.2, -3.4, 2.4, -3.4), ("line", 1.2, -3.4, 1.8, -2.4), ("line", 2.4, -3.4, 1.8, -2.4)]
    return Unit(pins, (-3, -4, 3, 4), gfx, "gate")


def npn(b, c, e):
    pins = [Pin(b, "B", -4, 0, "L", 2, "line", "passive"), Pin(c, "C", 0, -4, "U", 2, "line", "passive"), Pin(e, "E", 0, 4, "D", 2, "line", "passive")]
    gfx = [("line", -2, 0, -1, 0), ("line", -1, -1.4, -1, 1.4), ("line", -1, -0.6, 0, -2), ("line", -1, 0.6, 0, 2),
           ("line", -0.15, 1.05, 0, 2), ("line", -0.85, 1.4, 0, 2), ("circle", -0.55, 0, 2.0)]
    return Unit(pins, (-2, -2, 2, 2), gfx, "npn")


def two(kind):
    """Two-pin part, horizontal: pin 1 left, pin 2 right."""
    p = [Pin("1", "1", -4, 0, "L", 2, "line", "passive"), Pin("2", "2", 4, 0, "R", 2, "line", "passive")]
    if kind == "R":
        g = [("rect", -2, -0.75, 2, 0.75)]
    elif kind == "C":
        g = [("line", -2, 0, -0.3, 0), ("line", 0.3, 0, 2, 0), ("line", -0.3, -1.3, -0.3, 1.3), ("line", 0.3, -1.3, 0.3, 1.3)]
    elif kind == "D":  # 1 = cathode, 2 = anode
        g = [("line", -2, 0, 2, 0), ("line", -0.8, -1, -0.8, 1), ("line", -0.8, 0, 0.9, -1), ("line", -0.8, 0, 0.9, 1), ("line", 0.9, -1, 0.9, 1)]
    else:
        g = [("line", -2, 0, -1, 0), ("line", 1, 0, 2, 0), ("line", -1, -1.2, -1, 1.2), ("line", 1, -1.2, 1, 1.2), ("rect", -0.5, -1.3, 0.5, 1.3)]
    return Unit(p, (-2, -1, 2, 1), g, "two")


def opto():
    pins = [Pin("01", "A", -6, -2, "L", 2, "line", "passive"), Pin("02", "K", -6, 2, "L", 2, "line", "passive"),
            Pin("06", "B", 6, -3, "R", 2, "line", "passive"), Pin("05", "C", 6, 0, "R", 2, "line", "passive"), Pin("04", "E", 6, 3, "R", 2, "line", "passive")]
    g = [("rect", -4, -4, 4, 4),
         ("line", -4, -2, -2.4, -2), ("line", -4, 2, -2.4, 2), ("line", -2.4, -2, -2.4, 2), ("line", -3.2, -0.7, -1.6, -0.7),
         ("line", -3.2, -0.7, -2.4, 0.7), ("line", -1.6, -0.7, -2.4, 0.7), ("line", -3.2, 0.7, -1.6, 0.7),
         ("line", -1.1, -0.5, -0.1, -0.5), ("line", -0.4, -0.8, -0.1, -0.5), ("line", -0.4, -0.2, -0.1, -0.5),
         ("line", -1.1, 0.5, -0.1, 0.5), ("line", -0.4, 0.2, -0.1, 0.5), ("line", -0.4, 0.8, -0.1, 0.5),
         ("line", 1, -1.6, 1, 1.6), ("line", 4, -3, 0.5, -3), ("line", 0.5, -3, 0.5, 0), ("line", 0.5, 0, 1, 0),
         ("line", 1, -0.6, 2.4, -1.6), ("line", 2.4, -1.6, 2.4, 0), ("line", 2.4, 0, 4, 0),
         ("line", 1, 0.6, 2.4, 3), ("line", 2.4, 3, 4, 3), ("line", 1.75, 2.45, 2.4, 3), ("line", 2.35, 2.15, 2.4, 3)]
    return Unit(pins, (-4, -4, 4, 4), g, "opto")


def conn_unit(contacts, title):
    """Vertical strip of contacts, wires to the right."""
    pins = [Pin(c, "", 6, 2 * i, "R", 2, "line", "passive") for i, c in enumerate(contacts)]
    body = (-2, -2, 4, 2 * len(contacts))
    return Unit(pins, body, [("rect",) + body], "conn", title)


def unit_list(p):
    """Units of a part (class Part of gen_kicad.py)."""
    typ = p.typ
    sup = sorted(PARTS.get(typ, ("", 0, {}, {}))[3].items(), key=lambda t: t[1])
    units = []
    if typ in GATES:
        f, shape, lst = GATES[typ]
        units = [gate(f, shape, i, o) for i, o in lst]
    elif typ in BLOCKS:
        units = [block(typ, *b) for b in BLOCKS[typ]]
    elif typ == "T551":
        units = [aoi("01 12 13", "09 10 11", "08"), aoi("02 03", "04 05", "06")]
    elif typ == "M125":
        units = [buffer3("01", "02", "03"), buffer3("04", "05", "06"), buffer3("10", "09", "08"), buffer3("13", "12", "11")]
    elif typ == "P450":
        units = [gate("&", "inv", "02 01", "03"), gate("&", "inv", "13 01", "12"), npn("04", "05", "06"), npn("11", "10", "09")]
    elif typ == "V4":
        units = [opto()]
    elif typ in ("R", "C", "D", "Y"):
        units = [two(typ)]
    elif typ == "Q":
        units = [npn("2", "3", "1")]
    elif typ == "PIN":
        units = [Unit([Pin("1", "1", 1, 0, "R", 0, "line", "passive")], (-1, -1, 0, 1), [("circle", 0.4, 0, 0.6)], "pin")]
    elif typ == "SW":
        units = []
        for a, b in (("01", "02"), ("03", "04")):
            units.append(Unit([Pin(a, a, -5, 0, "L", 2), Pin(b, b, 5, 0, "R", 2)], (-3, -2, 3, 1),
                              [("rect", -3, -2, 3, 1), ("circle", -2, 0, 0.3), ("circle", 2, 0, 0.3), ("line", -1.7, 0, 1.8, -1.2)], "switch"))
    elif typ == "W3":
        units = [Unit([Pin("1", "1", -4, 0, "L", 2), Pin("2", "2", 0, 4, "D", 2), Pin("3", "3", 4, 0, "R", 2)], (-2, -1, 2, 2),
                      [("circle", -1.5, 0, 0.5), ("circle", 0, 1.5, 0.5), ("circle", 1.5, 0, 0.5), ("line", -1.1, 0.4, -0.4, 1.1)], "link")]
    elif typ in RNETS:
        com = "01" if typ.startswith("R10") else "08"
        n = PARTS[typ][1]
        units = []
        for i in range(1, n + 1):
            k = "%02d" % i
            if k != com:
                units.append(Unit([Pin(com, "", -4, 0, "L", 2), Pin(k, "", 4, 0, "R", 2)], (-2, -1, 2, 1), [("rect", -2, -0.75, 2, 0.75)], "rn"))
    elif typ == "CONN":
        rows = {}
        for c in p.pins:
            rows.setdefault(re.sub(r"\d", "", c), []).append(c)
        for r in sorted(rows):
            c = sorted(rows[r], key=lambda s: int(re.sub(r"\D", "", s)))
            units.append(conn_unit(c, p.pos + (" row " + r if r else "")))
    else:
        raise KeyError(typ)
    if sup:
        pins = [Pin(k, "", 0, -4 if n != "GND" else 4, "U" if n != "GND" else "D", 2, "line", "power_in") for k, n in sup]
        g = [Pin for Pin in pins if Pin.side == "D"]
        for i, q in enumerate(g):  # the 8086 has two ground pins
            q.x = 4 * i - 2 * (len(g) - 1)
        units.append(Unit(pins, (-3, -2, 3, 2), [("rect", -3, -2, 3, 2)], "supply"))
    return units
