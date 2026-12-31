#!/usr/bin/env python3
"""Generates the KiCad project (KiCad 7 format) of the A7100 front board from the traced tracks.

Connections: nets.py, calculated from tracks/. Placement: the page functions below. Drawing: original/tools/gen_kicad.py.
A red "?" is a pin whose connection is not known, "nc" a pin measured as not connected, an orange wire is a net that contains an assumed track.
Usage: gen_front_board.py            (the PDF needs kicad-cli)
       gen_front_board.py --check    compares the netlist that KiCad exports with the traced nets
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "original", "tools"))
import gen_kicad as g  # noqa: E402
import page  # noqa: E402
import pages  # noqa: E402
import symbols as s  # noqa: E402
import nets as traced  # noqa: E402
from parts import G00, G04, G10, G74, G123, PARTS, _p  # noqa: E402

RED, ORANGE, BLACK = "200 0 0 1", "210 110 0 1", "60 60 60 1"
CONST = ("5P", "5PH", "GND")
D14S = {"14": "5PH", "07": "GND"}  # the names only decide on which side of the symbol the pin is drawn
PARTS.update({
    "74S10": ("74S10 (3x NAND3)", 14, G10, D14S), "74S74": ("74S74 (2x D-FF)", 14, G74, D14S), "74LS74": ("74LS74A (2x D-FF)", 14, G74, D14S),
    "74LS04": ("74LS04 (6x INV)", 14, G04, D14S), "74LS00": ("74LS00 (4x NAND2)", 14, G00, D14S), "74LS08": ("74LS08 (4x AND2)", 14, G00, D14S),
    "74LS123": ("74LS123 (2x one-shot)", 16, G123, {"16": "5PH", "08": "GND"}),
    "555": ("B555D (timer)", 8, _p("2:TRIG_N 3:OUT 4:RESET_N 5:CV 6:THRES 7:DISCH"), {"08": "5PH", "01": "GND"}),
    "E355D": ("timer with divider, HFO", 16, {}, {}),
    "A302D": ("threshold switch, like TCA345A", 4, _p("2:IN 4:OUT"), {"01": "5PH", "03": "GND"}),
    "Q": ("transistor, type and electrodes not known", 3, {}, {}), "V": ("two-pin part in a transistor case, type not known", 2, {}, {}),
    "BZ": ("piezo loudspeaker", 2, {}, {}), "TSE": ("push-button with place for an LED", 7, {}, {}),
})
s.GATES.update({"74S10": s.GATES["T510"], "74LS04": s.GATES["T504"], "74LS00": s.GATES["T500"], "74LS08": s.GATES["T508"], "A302D": ("S", "oc", [("02", "04")])})
s.BLOCKS.update({
    "74S74": s.BLOCKS["T574"], "74LS74": s.BLOCKS["T574"], "74LS123": s.BLOCKS["K123"], "555": [(7, "02 04 - 06 07 05", "03")],
    "E355D": [(6, "01 02 03 04 05 06 07 08", "16 15 14 13 12 11 10 09")],
})
for new, old in (("74S74", "T574"), ("74LS74", "T574"), ("74LS123", "K123")):
    for table in (s.SHORT, s.INVERTED, s.CLOCK, s.OUTPUT, s.PASSIVE):
        if old in table:
            table[new] = table[old]
s.OUTPUT["555"] = "03"
s.PASSIVE.update({"555": "05 06 07", "E355D": " ".join("%02d" % i for i in range(1, 17))})


def box(pins, gfx, kind="own"):
    return [s.Unit([s.Pin(n, "", x, y, side) for n, x, y, side in pins], (-3, -2, 3, 2), gfx, kind)]


frame = ("rect", -3, -2, 3, 2)
OWN = {
    "Q": box([("1", -5, 0, "L"), ("2", 0, -4, "U"), ("3", 0, 4, "D")], [frame, ("text", 0, 0, "T", 1.5)]),
    "V": box([("1", -5, 0, "L"), ("2", 5, 0, "R")], [frame, ("text", 0, 0, "?", 1.5)]),
    "LED": box([("1", -5, 0, "L"), ("2", 5, 0, "R")], [frame, ("text", 0, 0, "LED", 1.0)]),
    "LED2": box([("1", -5, 0, "L"), ("2", 5, -1, "R"), ("3", 5, 1, "R")], [frame, ("text", 0, 0, "LED", 1.0)]),
    "BZ": box([("1", -5, 0, "L"), ("2", 5, 0, "R")], [frame, ("text", 0, 0, "piezo", 1.0)]),
    "TSE": [s.Unit([s.Pin("1", "", -5, 0, "L"), s.Pin("2", "", 5, 0, "R")], (-3, -2, 3, 1),
                   [("circle", -2, 0, 0.3), ("circle", 2, 0, 0.3), ("line", -1.7, -0.9, 1.7, -0.9), ("line", 0, -0.9, 0, -2)], "own")]
           + [s.Unit([s.Pin(str(i), "", 3, 2 * i - 6, "R") for i in range(3, 8)], (-3, -2, 1, 10), [("rect", -3, -2, 1, 10), ("text", -1, 4, "case", 1.0)], "own")],
}
original_units = s.unit_list


def unit_list(p):
    return OWN[p.typ] if p.typ in OWN else original_units(p)


g.unit_list = page.unit_list = unit_list


# ---------------------------------------------------------------- netlist
def pin_name(ref, pin):
    return "%02d" % int(pin) if TYPES[ref] in traced_types else pin


SIGNALS = {n for _, n in traced.NAMES}
TYPES, VALUES, PLACE = {}, {}, {}
NOT_CONNECTED = traced.not_connected()
traced_types = {t for t, *_ in traced.ICS.values()}
for ref, (typ, x, _, y, _) in traced.ICS.items():
    TYPES[ref], VALUES[ref], PLACE[ref] = typ, typ, "%g/%g" % (x, y)
for ref, (value, pads) in traced.read_parts().items():
    TYPES[ref] = {"H3": "LED2"}.get(ref) or {"R": "R", "C": "C", "Q": "Q", "V": "V", "B": "BZ", "S": "TSE", "H": "LED"}[ref[0]]
    VALUES[ref] = "TSE" if ref == "S1" else value
TYPES["X4"], VALUES["X4"] = "CONN", ""


def read_netlists(files=None):
    parts = {}
    g.Design.assumed = set()
    for name, pins, vias, ends, doubt in traced.named():
        named_signal = name in SIGNALS
        if doubt:
            g.Design.assumed.add(name)
        for k in pins:
            ref, pin = k.split(".")
            p = parts.setdefault(ref, g.Part(ref, TYPES[ref], ""))
            p.value = VALUES[ref]
            p.pins[pin_name(ref, pin)] = name if len(pins) > 1 or named_signal else None
    order = sorted(parts, key=lambda r: traced.natural(r + ".1"))
    for r in order:
        parts[r].pins = dict(sorted(parts[r].pins.items(), key=lambda i: traced.natural(r + "." + i[0])))
    return parts, order


def assign_refs(plist):
    for p in plist:
        p.ref = p.pos


class Design(g.Design):
    date, rev = "2026-12-31", "draft 6"

    def __init__(self):
        self.parts, order = read_netlists()
        self.plist = [self.parts[k] for k in order]
        assign_refs(self.plist)
        self.jumpers, self.placed, self.pages, self._units, self.contacts = [], {}, [], {}, {}
        self.bypos = {p.key: p for p in self.plist}
        for c, n in self.parts["X4"].pins.items():
            if n and n not in CONST:
                self.contacts.setdefault(n, []).append("X4:%s%02d" % (c[0], int(c[1:])))

    def only_on(self, net, key):
        return self.netpages.get(net, set()) <= {key}


# ---------------------------------------------------------------- pages
class P(pages.P):
    def finish(self):
        for spec, (x, y, side, net) in self.pins.items():
            if net is None:
                dx, dy = page.VEC[side]
                nc = "%s.%d" % (spec.split(".")[0], int(spec.split(".")[1])) in NOT_CONNECTED if spec.split(".")[1].isdigit() else False
                self.texts.append((x + dx * .9, y + dy * .9, "nc" if nc else "?", 1 if nc else 1.5, True, "", BLACK if nc else RED))
        for net in sorted({v[3] for v in self.pins.values()} - {None} - set(CONST)):
            alone = sum(list(q.pins.values()).count(net) for q in self.d.plist) == 1  # signal whose far end is not known
            if (alone or not self.d.only_on(net, self.key)) and not any(lb[0] == net for lb in self.labels):  # one label for a net that leaves the page
                x, y, side, _ = min((v for v in self.pins.values() if v[3] == net), key=lambda v: ("LRUD".index(v[2]), v[0]))
                dx, dy = page.VEC[side]
                self.lab(net, x + dx * 3, y + dy * 3, side, local=False if alone else None)
                if alone:
                    self.texts.append((x + dx * 1.5, y - 0.9, "?", 1.5, True, "", RED))
        return super().finish().replace("Original drawing: ", "")

    @staticmethod
    def poscode(p):
        return PLACE.get(p.pos, "")

    def fields(self, pl):
        u, p, X, Y = pl.unit, pl.part, pl.x, pl.y
        name = p.ref + self.d.letter(p, pl.idx)
        if u.kind == "two":
            v = p.value
            if pl.rot in (90, 270):
                return [(X + 1.8, Y - 0.9, name, 1.27, "left"), (X + 1.8, Y + 0.9, v, 1.0, "left")]
            return [(X, Y - 2, name, 1.27, ""), (X, Y + 2, v, 1.0, "")]
        if u.kind == "own":
            return [(X, Y - 3.2, name, 1.27, "left" if p.typ == "Q" else "")] if p.typ != "Q" else [(X + 1.2, Y - 3, name, 1.27, "left")]
        if u.kind == "gate":
            t = 0.1 if u.body[3] == 3 else u.body[1] + 4
            return [(X, Y + u.body[1] - 1, name, 1.27, ""), (X, Y + t, p.typ, 1.0, "")]
        return super().fields(pl)

    def wire_style(self, net, group):
        return "(width 0.3) (type dash) (color %s)" % ORANGE if net in self.d.assumed else super().wire_style(net, group)

    def netname(self, net, segs, used, out):
        pass  # the numbers of the nets are not stable, a name would mislead

    def row(self, refs, x, y, step=10):
        """Parts that are not connected with each other, upright in a row."""
        for i, r in enumerate(refs):
            self.vert(r + ".1", x + i * step, y)


def is_block_cap(d, p):
    return p.typ == "C" and set(p.pins.values()) <= set(CONST)


def connectors(d):
    p = P(d, "connectors", "Connector X4, LED block, supply", "traced from photos, change level /06")
    p.put("X4.A1", 40, 26)
    p.put("X4.B1", 100, 26)
    p.text(20, 16, "Connector X4 (26 pins, flat cable), numbers as printed on the board", 1.5)
    p.text(150, 16, "LEDs and their driver", 1.5)
    for y, gate, r, led in ((32, "D1.09", "R37.2", "H1.2"), (52, "D1.03", "R38.2", "H2.2")):
        p.put(gate, 180, y)
        p.put(r, 204, y)
        p.put(led, 224, y, 180)
    p.put("D1.13", 180, 72)
    p.put("D2.02", 180, 92)
    p.vert("R1.1", 150, 76)
    p.vert("R39.1", 160, 76)
    p.vert("C40.1", 160, 98)
    p.put("H3.2", 224, 92, 180)
    p.vert("R21.2", 240, 80)
    p.vert("R20.2", 254, 80)
    p.put("C5.1", 270, 92)
    x = 20
    p.text(20, 108, "Supply pins of the ICs. 5P = main supply, 5PH = standby supply (also there when the computer is off)", 1.5)
    for q in d.plist:
        if q.typ in traced_types and q.typ != "E355D":
            p.put(q.pos + (".03" if q.typ == "A302D" else ".07" if PARTS[q.typ][1] == 14 else ".08" if PARTS[q.typ][1] == 16 else ".01"), x, 134)
            x += 18
    p.text(20, 150, "Capacitors between supply and GND", 1.5)
    p.row([q.pos for q in d.plist if is_block_cap(d, q)], 24, 160, 16)
    return p


def monitor(d):
    p = P(d, "monitor", "RESET key, 5 V monitoring, threshold switches", "traced from photos, change level /06")
    # supply monitoring
    p.put("Q1.1", 60, 50)
    p.put("D12.02", 60, 30)
    p.vert("R14.2", 82, 18)
    p.put("C2.2", 96, 30, 180)
    p.put("R7.2", 114, 30, 180)
    p.put("R6.1", 78, 58, 0)
    p.put("V1.2", 100, 58, 180)
    p.put("Q2.3", 122, 50)
    p.vert("R12.2", 140, 66)
    p.vert("C32.2", 152, 66)
    p.put("R9.2", 172, 50, 180)
    p.vert("C34.1", 190, 60)
    p.put("D11.02", 206, 50)
    p.put("D13.02", 206, 70)
    p.vert("C1.2", 230, 60)
    p.put("R3.2", 244, 86, 180)
    # RESET key
    p.put("R19.1", 50, 112, 180)
    p.put("S1.1", 60, 112)
    p.put("S1.4", 96, 110)
    p.put("D16.02", 34, 126)
    p.text(30, 98, "RESET key: conductive rubber contact to GND", 1.5)
    # power fail input
    p.put("R8.2", 60, 150)
    p.put("R11.1", 84, 150)
    p.vert("C28.2", 110, 158)
    p.put("D14.02", 124, 150)
    p.put("R10.1", 84, 172)
    p.vert("C31.2", 104, 180)
    p.vert("R5.1", 116, 180)
    p.put("R4.1", 128, 172)
    p.vert("C35.1", 146, 180)
    # pull-ups at the connector
    p.row(["R13", "R15", "R27"], 190, 130, 22)
    p.put("V2.1", 200, 170)
    return p


def logic(d):
    p = P(d, "logic", "Flip-flops, gates, start-up timing, loudspeaker", "traced from photos, change level /06")
    p.put("D3.02", 60, 36)
    p.put("D3.12", 60, 62)
    p.vert("C29.1", 46, 72)
    p.vert("R2.1", 34, 72)
    p.vert("C6.1", 84, 44)
    p.put("D7.02", 170, 36)
    p.vert("C11.2", 152, 44)
    p.vert("R29.1", 140, 44)
    p.put("C12.1", 146, 66)
    p.put("R28.2", 194, 38)
    p.put("D7.12", 170, 62)
    p.put("D6.02", 110, 80)
    for i, pin in enumerate(("05", "09", "13")):
        p.put("D6." + pin, 110, 126 + 18 * i)
    for i, pin in enumerate(("01", "05", "09", "13")):
        p.put("D5." + pin, 60, 108 + 18 * i)
    p.vert("R30.2", 78, 152)
    for i, pin in enumerate(("13", "01", "03", "05", "09", "11")):
        p.put("D4." + pin, 240, 34 + 20 * i)
    p.put("R25.1", 222, 54, 180)
    p.put("R24.1", 230, 114, 180)
    p.vert("C10.1", 226, 118)
    p.put("R26.2", 226, 134, 180)
    p.vert("C7.1", 234, 142)
    p.vert("C9.1", 224, 142)
    p.put("D15.02", 278, 54)
    p.vert("C27.2", 266, 62)
    p.put("BZ1.1", 278, 76)
    p.put("Q3.1", 278, 100)
    p.vert("C25.2", 268, 108)
    p.vert("R22.1", 296, 92)
    p.vert("C26.2", 256, 108)
    p.text(30, 176, "Parts with only one or no known connection", 1.5)
    p.row(["C33", "C39", "C37"], 36, 188, 18)
    return p


def timers(d):
    p = P(d, "timers", "Timers: E355D, 555, 74LS123 (tone)", "traced from photos, change level /06")
    p.put("D8.01", 70, 50)
    p.put("R31.1", 104, 52)
    p.vert("R32.1", 118, 58)
    p.vert("C15.2", 104, 76)
    p.put("D9.02", 170, 50)
    p.vert("R34.1", 146, 158)
    p.put("R17.2", 112, 134, 180)
    p.vert("C16.2", 152, 60)
    p.vert("C17.1", 176, 78)
    p.vert("R33.1", 164, 78)
    p.put("D10.01", 70, 130)
    p.put("D10.09", 70, 166)
    p.vert("C23.1", 46, 146)
    p.vert("R35.1", 32, 146)
    p.vert("C4.1", 18, 146)
    p.vert("C3.2", 46, 182)
    p.vert("R36.1", 32, 182)
    p.put("V3.1", 130, 120)
    p.put("Q4.1", 130, 150)
    p.put("R18.2", 112, 120, 180)
    done = {k for k, _ in d.placed}
    rest = [q.pos for q in d.plist if q.typ in "RC" and q.pos not in done]
    p.row(rest[:8], 170, 110, 16)
    p.row(rest[8:], 170, 140, 16)
    return p


def build(d):
    d.pages = [f(d) for f in (monitor, connectors, logic, timers)]
    for q in d.plist:
        for i in range(1, len(d.units(q)) + 1):
            if (q.key, i) not in d.placed:
                sys.exit("not placed: %s unit %d" % (q.pos, i))


pages.BOXES = {
    "monitor": (30, 50, 110, 60, ["5 V monitoring with threshold switches A302D", "RESET key", "inputs of X4 with pull-up resistors"]),
    "connectors": (160, 50, 110, 60, ["X4 to the ZVE and to the power supplies", "LED block with its driver 74S10", "supply pins and capacitors"]),
    "logic": (30, 130, 110, 60, ["74S74, 74LS74: flip-flops", "74LS00, 74LS04, 74LS08", "555, loudspeaker"]),
    "timers": (160, 130, 110, 60, ["E355D: probably the 7 s of the fan failure", "555", "74LS123: probably the tone"]),
}
pages.LINES = []
pages.HEADING = "Front board of the A7100 (031-1200) - DRAFT"
pages.NOTES_AT = (285, 55, 6)
pages.NOTES = ["How to read this draft", "Traced from photos of both sides, partly measured.", "Red ? = connection not known: the track is hidden", "  below a part or its far end was not found.", "nc = measured as not connected.",
               "Orange dashed = contains an assumed track.", "Reference numbers were given for this drawing,", "  the board carries none.",
               "IC position x/y: pin 1 in steps of 2.5 mm,", "  see README.md.", "Q, V: types and electrodes not known, pins are", "  numbered from left to right or top to bottom.",
               "IC pins at GND with hidden track (D1.7, D9.1,", "  D10.1) are taken from the pinout."]


def setup():
    g.BASE = os.path.join(HERE, "kicad")
    g.PROJECT = page.PROJECT = "front-board"
    page.NS = page.uuid.uuid5(page.NS, "front-board")
    page.COMPANY = "VEB Robotron-Elektronik Dresden (original), traced from the board"
    page.CARD = "Front board of the A7100, 031-1200, change level /06"
    page.CONST = g.CONST = pages.CONST = CONST
    g.ROOT = ("A7100 front board - draft, traced from photos", page.CARD, "Source: front-board/tracks")
    g.Design, g.read_netlists, g.assign_refs, g.open_items, pages.build = Design, read_netlists, assign_refs, lambda plist: None, build


if __name__ == "__main__":
    setup()
    if "--check" in sys.argv:
        import check_kicad
        sys.argv = sys.argv[:1]
        check_kicad.main()
    else:
        g.main()
