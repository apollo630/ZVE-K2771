"""One page of the schematic: placement of units, labels, buses, wires, and the output as KiCad 7 file.

Coordinates are integers in steps of 1.27 mm, x to the right, y down. A pin is named "<position code>.<pin number>".
"""
import math
import re
import uuid

from parts import PARTS
from router import Router
from symbols import RNETS, S, unit_list

PROJECT = "K2771.10"  # A7100_V30IDE/tools/gen_v30ide.py replaces these texts for the modified card
COMPANY = "VEB Robotron-Elektronik Dresden (original), redrawn from the scans"
CARD = "ZVE K2771.10, PCB type 031-0350, drawing no. 1.31.035010.1/104"
GRAY = "80 80 80 1"
NS = uuid.UUID("6f1c2a4e-2771-4a10-9c1d-5a7e00000000")
W, H = 330, 233                                   # A3 in steps
CONST = ("+5V", "+12V", "GND", "H1", "H2", "H3")  # drawn as small flags at every pin
VEC = {"L": (-1, 0), "R": (1, 0), "U": (0, -1), "D": (0, 1)}
OPP = {"L": "R", "R": "L", "U": "D", "D": "U"}
ROT = {"U": 0, "L": 90, "D": 180, "R": 270}       # rotation of a flag that points up in the library
HEX = "0123456789ABCDEF"
BUSES = {  # an alias must not start with "/": KiCad would not join it with the global labels of other pages
    "AD": ["AD" + c for c in HEX] + ["AD1%d" % i for i in range(4)],
    "AB": ["AB" + c for c in HEX] + ["AB1%d" % i for i in range(4)],
    "ADR": ["/ADR" + c for c in HEX] + ["/ADR1%d" % i for i in range(4)],
    "DB": ["DB" + c for c in HEX],
    "DAT": ["/DAT" + c for c in HEX],
    "PDAT": ["PDAT%d" % i for i in range(1, 9)],
    "PC": ["PC%d" % i for i in range(8)],
    "IRQ": ["IRQ%d" % i for i in range(8)],
}


def uid(*k):
    return str(uuid.uuid5(NS, "/".join(map(str, k))))


def q(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


def mm(v):
    return ("%.3f" % (v * S)).rstrip("0").rstrip(".") or "0"


def twidth(s, size=1.27):
    """Width of a text in steps (stroke font, slightly generous)."""
    return sum(0.55 if c in "/.,:il[]|" else 1.2 if c in "MW-" else 1.0 for c in s) * size * 0.98 / S


def fx(size=1.27, just="", hide=False, extra=""):
    return "(effects (font (size %.2f %.2f)%s)%s%s)" % (size, size, extra, " (justify %s)" % just if just else "", " hide" if hide else "")


# ---------------------------------------------------------------- library symbols
def lib_name(p):
    if p.typ in ("CONN", "SW"):
        return "%s_%s" % (p.typ, p.pos)
    return p.typ


def gfx_item(g):
    st = "(stroke (width %s) (type default))"
    if g[0] == "rect":
        x0, y0, x1, y1 = g[1:]
        return "(rectangle (start %s %s) (end %s %s) %s (fill (type background)))" % (mm(x0), mm(-y0), mm(x1), mm(-y1), st % "0.254")
    if g[0] == "line":
        x0, y0, x1, y1 = g[1:]
        return "(polyline (pts (xy %s %s) (xy %s %s)) %s (fill (type none)))" % (mm(x0), mm(-y0), mm(x1), mm(-y1), st % "0.2")
    if g[0] == "circle":
        return "(circle (center %s %s) (radius %s) %s (fill (type none)))" % (mm(g[1]), mm(-g[2]), mm(g[3]), st % "0.2")
    return "(text %s (at %s %s 0) %s)" % (q(g[3]), mm(g[1]), mm(-g[2]), fx(g[4]))


def lib_symbol(p, prefix=""):
    name = lib_name(p)
    units = unit_list(p)
    ref = re.sub(r"\d+$", "", p.ref)
    names = any(u.show_names for u in units)
    out = ["(symbol %s%s (pin_names (offset 0.762)%s) (in_bom yes) (on_board yes)"
           % (q(prefix + name), "" if any(u.show_numbers for u in units) else " (pin_numbers hide)", "" if names else " hide")]
    for k, v in (("Reference", ref), ("Value", p.typ), ("Footprint", ""), ("Datasheet", ""), ("Description", PARTS.get(p.typ, ("",))[0])):
        out.append("(property %s %s (at 0 0 0) %s)" % (q(k), q(v), fx(hide=k not in ("Reference", "Value"))))
    if len(units) > 1:
        out.append('(property "ki_locked" "" (at 0 0 0) %s)' % fx())
    for i, u in enumerate(units, 1):
        out.append("(symbol %s" % q("%s_%d_1" % (name, i)))
        out += [gfx_item(g) for g in u.gfx]
        for n in u.pins:
            ang = {"L": 0, "R": 180, "U": 270, "D": 90}[n.side]
            out.append("(pin %s %s (at %s %s %d) (length %s) (name %s %s) (number %s %s))"
                       % (n.etype, n.shape, mm(n.x), mm(-n.y), ang, mm(n.len), q(n.name or "~"), fx(1.0), q(n.num), fx(0.9)))
        out.append(")")
    out.append(")")
    return "\n".join(out)


def lib_flag(net, prefix=""):
    """Supply and constant-High symbols, pointing up."""
    if net == "GND":
        g = [("line", 0, 0, 0, -1), ("line", -0.9, -1, 0.9, -1), ("line", -0.55, -1.35, 0.55, -1.35), ("line", -0.2, -1.7, 0.2, -1.7)]
    elif net.startswith("+"):
        g = [("line", 0, 0, 0, -1.4), ("line", -0.6, -0.7, 0, -1.4), ("line", 0.6, -0.7, 0, -1.4)]
    else:
        g = [("line", 0, 0, 0, -1), ("line", -0.8, -1, 0.8, -1)]
    return "\n".join(["(symbol %s (power) (pin_numbers hide) (pin_names (offset 0) hide) (in_bom no) (on_board no)" % q(prefix + net),
                      '(property "Reference" "#PWR" (at 0 0 0) %s)' % fx(hide=True), '(property "Value" %s (at 0 0 0) %s)' % (q(net), fx(1.0)),
                      "(symbol %s" % q(net + "_0_1")] + [gfx_item(i) for i in g] + [")", "(symbol %s" % q(net + "_1_1"),
                      "(pin power_in line (at 0 0 90) (length 0) (name %s %s) (number \"1\" %s))" % (q(net), fx(1.0), fx(1.0)),
                      "))"])


# ---------------------------------------------------------------- page
class Placed:
    def __init__(self, part, idx, unit, x, y, rot, mirror=False):
        self.part, self.idx, self.unit, self.x, self.y, self.rot, self.mirror = part, idx, unit, x, y, rot, mirror

    def tr(self, x, y):
        if self.mirror:
            x = -x
        for _ in range(self.rot // 90):
            x, y = y, -x
        return self.x + x, self.y + y

    def side(self, s):
        if self.mirror and s in "LR":
            s = OPP[s]
        for _ in range(self.rot // 90):
            s = {"L": "D", "D": "R", "R": "U", "U": "L"}[s]
        return s


class Page:
    def __init__(self, design, key, title, orig):
        self.d, self.key, self.title, self.orig = design, key, title, orig
        self.units, self.labels, self.buses, self.gfx, self.texts = [], [], [], [], []
        self.pins = {}            # "POS.pin" -> (x, y, side, net)
        self.tagged = set()       # pins that got their own label
        self.onbus = {}           # pins connected to a bus: pin -> (alias, bus x, dy)
        self.vias = {}            # net -> additional points
        self.groups = {}          # pin -> group name (nets routed in separate pieces)
        self.nofield = set()
        self.log = []

    # ---- placement
    def put(self, spec, x, y, rot=0, mirror=False):
        """Places the unit that contains this pin so that the pin is at (x, y). mirror swaps left and right (only without rotation)."""
        pos, pin = spec.split(".")
        part = self.d.bypos[pos]
        ul = self.d.units(part)
        for i, u in enumerate(ul, 1):
            hit = [n for n in u.pins if n.num == pin]
            if hit and not (part.typ in RNETS and u.pins[1].num != pin):
                break
        else:
            raise KeyError(spec)
        pl = Placed(part, i, u, 0, 0, rot, mirror)
        dx, dy = pl.tr(hit[0].x, hit[0].y)
        pl.x, pl.y = x - dx, y - dy
        if (part.key, i) in self.d.placed:
            raise ValueError("%s unit %d placed twice" % (pos, i))
        self.d.placed[(part.key, i)] = self.key
        self.units.append(pl)
        for n in u.pins:
            net = part.pins.get(n.num)
            px, py = pl.tr(n.x, n.y)
            k = "%s.%s" % (pos, n.num) + ("" if part.typ not in RNETS or n is not u.pins[0] else "@%s" % u.pins[1].num)
            if k in self.pins:            # shared pin, second unit
                k += "@%d" % i
            self.pins[k] = (px, py, pl.side(n.side), net)
        return pl

    def at(self, spec, dx=0, dy=0):
        p = self.pins[spec]
        return p[0] + dx, p[1] + dy

    def right(self, spec, target, gap, dy=0, rot=0):
        """Places the unit with pin `spec` to the right of the already placed pin `target`, on the same height."""
        x, y = self.at(target)
        return self.put(spec, x + gap, y + dy, rot)

    def left(self, spec, target, gap, dy=0, rot=0):
        return self.right(spec, target, -gap, dy, rot)

    def lab(self, net, x, y, side="L", group=None, local=None):
        """Label with the text on the given side of (x, y); the wire leaves on the other side."""
        self.labels.append((net, x, y, side, group, local))

    def tag(self, *specs, n=2, local=None):
        """Labels directly at pins."""
        for s in specs:
            x, y, side, net = self.pins[s]
            dx, dy = VEC[side]
            g = "tag " + s
            self.groups[s] = g
            self.lab(net, x + dx * n, y + dy * n, side, g, local)

    def group(self, name, *specs):
        """Pins of one net that are wired separately from the rest (joined by label name)."""
        for s in specs:
            self.groups[s] = name

    def via(self, net, *pts, group=None):
        self.vias.setdefault((net, group), []).extend(pts)

    def bus(self, alias, pts, labels=()):
        """Bus line through the points; labels = [(x, y, side)]."""
        self.buses.append((alias, pts))
        for x, y, side in labels:
            self.labels.append(("{%s}" % alias, x, y, side, "bus", False))

    def tobus(self, alias, bx, *specs, dy=-2):
        """Straight wires from the pins to the vertical bus at x = bx. specs: "POS" (all pins of the bus) or "POS.pin"."""
        for s in specs:
            keys = [s] if "." in s else [k for k, v in self.pins.items() if k.startswith(s + ".") and v[3] in BUSES[alias] and k not in self.onbus
                                         and (v[2] == "L") == (bx < v[0])]
            for k in keys:
                self.onbus[k] = (alias, bx, dy)

    def text(self, x, y, s, size=1.5, bold=False, just="left", color=GRAY):
        self.texts.append((x, y, s, size, bold, just, color))

    def frame(self, x0, y0, x1, y1, title=""):
        self.gfx.append(("frame", x0, y0, x1, y1))
        if title:
            self.text(x0 + 1, y0 + 1.4, title, 1.6, True)

    # ---- nets of the page
    def contacts(self, net):
        res = [c for c in self.d.contacts.get(net, [])]
        return " ".join(res) if len(res) < 4 else ""

    def refs(self, net):
        """Numbers of the other pages with this net."""
        pages = [self.d.number(k) for k in self.d.pages_of(net) if k != self.key]
        return "[%s]" % ",".join(map(str, sorted(pages))) if pages else ""

    def finish(self):
        """Assigns labels, routes the wires. Returns the text of the .kicad_sch file."""
        self.labels = [lb[:5] + (self.d.is_local(lb[0]) if lb[5] is None else lb[5],) for lb in self.labels]
        r = self.r = Router(W, H)
        ids = {}

        def nid(net, group=None):
            return ids.setdefault((net, group), len(ids) + 1)
        # obstacles
        for pl in self.units:
            u = pl.unit
            pts = [pl.tr(u.body[0], u.body[1]), pl.tr(u.body[2], u.body[3])]
            x0, x1 = sorted(p[0] for p in pts)
            y0, y1 = sorted(p[1] for p in pts)
            r.add_block(math.ceil(x0), math.ceil(y0), math.floor(x1), math.floor(y1))
            r.add_soft(x0 - 1, y0 - 1, x1 + 1, y1 + 1, 25)
            for n in u.pins:
                px, py = pl.tr(n.x, n.y)
                vx, vy = VEC[pl.side(n.side)]
                for k in range(1, n.len + 1):
                    r.add_block(px - vx * k, py - vy * k, px - vx * k, py - vy * k)
            for x, y, t, size, just in self.fields(pl):
                w = twidth(t, size)
                xa = x - w / 2 if just == "" else x if just == "left" else x - w
                r.add_soft(math.floor(xa), round(y - 0.6), math.ceil(xa + w), round(y + 0.6), 100)
        for x0, y0, size, s in [(t[0], t[1], t[3], t[2]) for t in self.texts if t[5] == "left"]:
            r.add_soft(math.floor(x0), round(y0 - 0.7), math.ceil(x0 + twidth(s, size)), round(y0 + 0.7), 60)
        for a, b in self.d.jumpers:
            if a in self.pins and b in self.pins:
                ends = []
                for s in (a, b):
                    x, y, side, _ = self.pins[s]
                    vx, vy = VEC[side]
                    ends.append((x - 0.6 * vx, y - 0.6 * vy) if s[0] == "X" else (x, y))
                self.gfx.append(("jumper", tuple(ends)))
        for g in self.gfx:  # do not run along a frame
            if g[0] == "frame":
                _, x0, y0, x1, y1 = g
                for a in ((x0, y0, x1, y0), (x0, y1, x1, y1), (x0, y0, x0, y1), (x1, y0, x1, y1)):
                    r.add_soft(*a, 12)
        terms, self.flags, self.entries, self.buswires = {}, [], [], []
        # buses first
        for alias, pts in self.buses:
            k = nid("{%s}" % alias)
            for (xa, ya), (xb, yb) in zip(pts, pts[1:]):
                r.add_fixed(xa, ya, xb, yb, k)
        unconnected = []
        for s, (x, y, side, net) in self.pins.items():
            if net is None or net == "NC":
                r.add_pin(x, y, nid("nc " + s))
                if net == "NC":
                    self.flags.append(("nc", x, y, side))
                else:
                    unconnected.append(s)
            elif s in self.onbus:
                alias, bx, dy = self.onbus[s]
                sx = 1 if bx < x else -1
                if not (r.ver[r.n(bx, y + dy)] or r.hor[r.n(bx, y + dy)]):
                    raise ValueError("page %s: %s does not meet the bus %s at (%d, %d)" % (self.key, s, alias, bx, y + dy))
                k = nid(net, "bus " + s)
                r.add_pin(x, y, k)
                ex = bx + 2 * sx
                r.add_pin(ex, y, k)
                r.add_fixed(x, y, ex, y, k)
                self.buswires.append((net, x, ex, y))
                self.entries.append((bx, y + dy, 2 * sx, -dy))
                r.add_block(bx + sx, y + dy // 2, bx + sx, y + dy // 2)
            elif net in CONST:
                r.add_pin(x, y, nid(net, "flag " + s))
                self.flags.append((net, x, y, side))
                vx, vy = VEC[side]
                r.add_block(x + vx, y + vy, x + vx, y + vy)
                w = 2 + twidth(net, 1.0) if vx else 3
                r.add_soft(min(x, x + vx * w) - abs(vy), min(y, y + vy * w), max(x, x + vx * w) + abs(vy), max(y, y + vy * w), 60)
            else:
                g = self.groups.get(s)
                terms.setdefault((net, g), []).append((x, y))
        for net, x, y, side, g, local in self.labels:
            if g == "bus":
                continue
            terms.setdefault((net, g), []).append((x, y))
            wt = self.label_len(net, local)
            dx, dy = VEC[side]
            if not local:  # page list and contact
                more = wt + math.ceil(twidth(self.refs(net), 1.0) + twidth(self.contacts(net), 1.0) + 1)
                r.add_soft(min(x, x + dx * more), min(y, y + dy * more), max(x, x + dx * more), max(y, y + dy * more), 200)
            r.add_block(min(x + dx, x + dx * wt), min(y + dy, y + dy * wt), max(x + dx, x + dx * wt), max(y + dy, y + dy * wt))
        # nets that leave the page need a label (nets of one page get their name in netname())
        labelled = {(n, g) for n, _, _, _, g, _ in self.labels}
        for (net, g), t in sorted(terms.items(), key=lambda i: str(i[0])):
            if (net, g) not in labelled and not self.d.only_on(net, self.key):
                self.log.append("net %s (group %s) needs a label, pins %s" % (net, g, [s for s, v in self.pins.items() if v[3] == net]))
        for (net, g), t in terms.items():
            for x, y in t:
                r.add_pin(x, y, nid(net, g))
        for (net, g), pts in self.vias.items():
            terms[(net, g)] += pts
        jobs = {nid(*k): t for k, t in terms.items() if len(t) > 1}
        names = {v: k for k, v in ids.items()}
        failed = r.route_all(jobs, log=lambda s: self.log.append(re.sub(r"\[(.*)\]", lambda m: str([names[int(i)] for i in m[1].split(",") if i.strip()]), s)))
        self.unconnected, self.names, self.failed = unconnected, names, failed
        return self.render()

    def label_len(self, net, local):
        return math.ceil(twidth(net) + (1 if local else 3))

    @staticmethod
    def poscode(p):
        """Position code; the codes of timer and USART are not legible in the drawing (netlist: DxDS_PIT, CxDS_USART)."""
        return p.pos.split("_")[0].replace("x", "?")

    def fields(self, pl):
        """Texts of a unit: (x, y, text, size, justify)."""
        u, p = pl.unit, pl.part
        x0, y0, x1, y1 = u.body
        name = p.ref + self.d.letter(p, pl.idx)
        vert = pl.rot in (90, 270)
        X, Y = pl.x, pl.y
        if u.kind == "gate":
            t = 0.1 if y1 == 3 else y0 + 4
            dx = 0.7 if p.typ == "M125" else 0
            return [(X, Y + y0 - 1, name, 1.27, ""), (X + dx, Y + t, p.typ, 1.27, ""), (X + dx, Y + t + 1.8, p.pos, 1.27, "")]
        if u.kind == "aoi":
            return [(X, Y + y0 - 1, name, 1.27, ""), (X + 1.5, Y + 3, p.typ, 1.27, ""), (X + 1.5, Y + 4.8, p.pos, 1.27, "")]
        if u.kind == "block":
            return [(X, Y - 7, name, 1.27, ""), (X, Y - 4.8, p.typ, 1.5, ""), (X, Y - 2.6, self.poscode(p), 1.27, ""),
                    (X, Y + y1 + 1.2, PARTS[p.typ][0], 1.0, "")]
        if u.kind == "two":
            return [(X + 2, Y, name, 1.27, "left")] if vert else [(X, Y - 2, name, 1.27, "")]
        if u.kind == "rn" and vert:
            return [(X + 1.2, Y, name, 0.9, "left")]
        if u.kind == "rn":
            return [(X, Y - 1.7, name, 1.0, ""), (X, Y + 1.7, p.pos, 1.0, "")]
        if u.kind == "pin":
            under = any(b in self.pins and self.pins[b][1] < Y and abs(self.pins[b][0] - X) < 12
                        for j in self.d.jumpers for a, b in (j, j[::-1]) if a == p.pos + ".1")
            return [(X + 0.4, Y + (1.9 if under else -1.7), name, 1.0, "")]
        if u.kind in ("npn",):
            m, j = (-1, "right") if pl.mirror else (1, "left")
            return [(X + 2.4 * m, Y - 1.6, name, 1.27, j)] + ([(X + 2.4 * m, Y + 0.2, p.pos, 1.0, j)] if p.typ == "P450" else [])
        if u.kind == "supply":
            return [(X, Y - 0.8, name, 1.1, ""), (X, Y + 0.9, self.poscode(p), 1.1, "")]
        if u.kind == "conn":
            return [(X + 1, Y + y0 - 1, name, 1.27, "")]
        return [(X, Y + y0 - 1.2, name, 1.27, "")]

    # ---- output
    def wire_style(self, net, group):
        """Hook for a variant of the card: width and colour of the wires of this net."""
        return "(width 0) (type default)"

    def render(self):
        d, r = self.d, self.r
        out = ["(kicad_sch (version 20230121) (generator zve_gen)", "(uuid %s)" % uid("page", self.key), '(paper "A3")',
               "(title_block (title %s) (date %s) (rev %s) (company %s)"
               " (comment 1 %s) (comment 2 %s))"
               % (q(self.title), q(d.date), q(d.rev), q(COMPANY), q(CARD), q("Original drawing: " + self.orig))]
        out.append("(lib_symbols")
        seen = set()
        for pl in self.units:
            n = lib_name(pl.part)
            if n not in seen:
                seen.add(n)
                out.append(lib_symbol(pl.part, "zve:"))
        for f in sorted({f[0] for f in self.flags if f[0] != "nc"}):
            out.append(lib_flag(f, "zve:"))
        out.append(")")
        for a in sorted({b[0] for b in self.buses}):
            out.append("(bus_alias %s (members %s))" % (q(a), " ".join(q(m) for m in BUSES[a])))
        for g in self.gfx:
            fill = "none"
            if g[0] in ("frame", "mark"):
                x0, y0, x1, y1 = g[1:5]
                pts = ((x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0))
                st = "(width 0.15) (type dash) (color 120 120 120 1)"
                if g[0] == "mark":  # changed or added part: colour of the line, colour of the area
                    st, fill = "(width 0.35) (type solid) (color %s)" % g[5], "color) (color %s" % g[6]
            else:
                pts, st = g[1], "(width 0.25) (type dash) (color 200 90 0 1)"
            out.append("(polyline (pts %s) (stroke %s) (fill (type %s)) (uuid %s))"
                       % (" ".join("(xy %s %s)" % (mm(x), mm(y)) for x, y in pts), st, fill, uid("gfx", self.key, g)))
        for i, (x, y, s, size, bold, just, color) in enumerate(self.texts):
            out.append("(text %s (at %s %s 0) %s (uuid %s))" % (q(s), mm(x), mm(y), fx(size, just, extra="%s (color %s)" % (" bold" if bold else "", color)),
                                                                uid("text", self.key, i)))
        # wires
        used = []
        for k, (net, g) in self.names.items():
            segs, junc = r.segments(k)
            kind = "bus" if net.startswith("{") else "wire"
            for s in sorted(segs):
                out.append("(%s (pts (xy %s %s) (xy %s %s)) (stroke %s) (uuid %s))"
                           % (kind, mm(s[0]), mm(s[1]), mm(s[2]), mm(s[3]), self.wire_style(net, g), uid("w", self.key, k, s)))
            for x, y in sorted(junc):
                out.append("(junction (at %s %s) (diameter 0) (color 0 0 0 0) (uuid %s))" % (mm(x), mm(y), uid("j", self.key, x, y)))
            if kind == "wire" and not net.startswith(("n_", "nc ")) and net not in CONST and not (g or "").startswith(("bus", "tag", "flag")) and not any(lb[0] == net and lb[4] == g for lb in self.labels):
                self.netname(net, segs, used, out)
        for bx, y, sx, sy in self.entries:
            out.append("(bus_entry (at %s %s) (size %s %s) (stroke (width 0) (type default)) (uuid %s))" % (mm(bx), mm(y), mm(sx), mm(sy), uid("e", self.key, bx, y, sx, sy)))
        for net, x, ex, y in self.buswires:
            w = twidth(net, 1.1)
            lx = ex + 0.5 if ex < x else ex - 0.5 - w
            out.append("(label %s (at %s %s 0) %s (uuid %s))" % (q(net), mm(lx), mm(y), fx(1.1, "left bottom"), uid("bl", self.key, x, y)))
        for i, (net, x, y, side, g, local) in enumerate(self.labels):
            out.append(self.label(net, x, y, side, local, i))
        path = "/%s/%s" % (uid("root"), uid("sheetbox", self.key))
        for pl in self.units:
            out.append(self.symbol(pl, path))
        n = 0
        for f, x, y, side in self.flags:
            if f == "nc":
                out.append("(no_connect (at %s %s) (uuid %s))" % (mm(x), mm(y), uid("nc", self.key, x, y)))
                continue
            n += 1
            ref = "#PWR%02d%03d" % (d.number(self.key), n)
            vx, vy = VEC[side]
            tx, ty = x + vx * 1.9, y + vy * 2.6
            just = {"L": "right", "R": "left"}.get(side, "")
            rot = ROT[side]
            ang = 90 if rot in (90, 270) else 0
            out.append('(symbol (lib_id %s) (at %s %s %d) (unit 1) (in_bom no) (on_board no) (dnp no) (uuid %s) (property "Reference" %s (at %s %s 0) %s)'
                       ' (property "Value" %s (at %s %s %d) %s) (pin "1" (uuid %s)) (instances (project %s (path %s (reference %s) (unit 1)))))'
                       % (q("zve:" + f), mm(x), mm(y), rot, uid("pwr", self.key, x, y), q(ref), mm(x), mm(y), fx(hide=True), q(f), mm(tx), mm(ty), ang,
                          fx(1.0, self.just(just, rot)), uid("pwrpin", self.key, x, y), q(PROJECT), q(path), q(ref)))
        out.append(")")
        return "\n".join(out)

    @staticmethod
    def just(j, rot, mirror=False):
        """KiCad turns the justification of a field together with the symbol."""
        if (rot in (90, 180)) != mirror and j:
            return {"left": "right", "right": "left"}[j]
        return j

    def netname(self, net, segs, used, out):
        w = twidth(net, 0.9)
        best = None
        for x0, y0, x1, y1 in segs:
            if y0 == y1 and x1 - x0 >= w + 1:
                for x in [x0 + 0.3 + i for i in range(int(x1 - x0 - w) + 1)]:
                    c = sum(self.r.soft[self.r.n(int(x + i), y0 - 1)] + (30 if self.r.hor[self.r.n(int(x + i), y0 - 1)] or self.r.ver[self.r.n(int(x + i), y0 - 1)]
                            or self.r.block[self.r.n(int(x + i), y0 - 1)] or self.r.ver[self.r.n(int(x + i), y0)] else 0) for i in range(int(w) + 1))
                    if best is None or c < best[0]:
                        best = (c, x, y0)
        if best and best[0] < 60:
            out.append("(label %s (at %s %s 0) %s (uuid %s))" % (q(net), mm(best[1]), mm(best[2]), fx(0.9, "left bottom"), uid("nn", self.key, net)))
        else:
            self.log.append("no room for the net name %s" % net)

    def label(self, net, x, y, side, local, i):
        ang = {"L": 180, "R": 0, "U": 90, "D": 270}[side]
        j = "right" if side in "LD" else "left"
        if local:
            return "(label %s (at %s %s %d) %s (uuid %s))" % (q(net), mm(x), mm(y), ang if side in "RU" else ang, fx(1.27, j + " bottom"), uid("ll", self.key, i))
        d = self.d
        drv = d.driver_page(net)
        shape = "bidirectional" if net[0] == "{" or d.bidi(net) else "output" if drv == self.key else "input" if drv else "passive"
        if side in "UD" or net[0] == "{":
            dx, dy = VEC[side]
        dx, dy = VEC[side]
        ln = twidth(net) + 2.7
        refs = self.refs(net)
        out = '(global_label %s (shape %s) (at %s %s %d) %s (uuid %s)' % (q(net), shape, mm(x), mm(y), ang, fx(1.27, j), uid("gl", self.key, i))
        fa = 90 if side in "UD" else 0
        out += ' (property "Intersheetrefs" "${INTERSHEET_REFS}" (at %s %s %d) %s)' % (mm(x + dx * ln), mm(y + dy * ln), fa, fx(1.0, j, hide=True))
        if refs:
            out += ' (property "Pages" %s (at %s %s %d) %s)' % (q(refs), mm(x + dx * ln), mm(y + dy * ln), fa, fx(1.0, j))
        c = self.contacts(net)
        if c and self.key != "connectors" and side in "LR":
            ln += twidth(refs, 1.0) + 0.8
            out += ' (property "Contact" %s (at %s %s 0) %s)' % (q(c), mm(x + dx * ln), mm(y + dy * ln), fx(1.0, j))
        return out + ")"

    def symbol(self, pl, path):
        d, p, u = self.d, pl.part, pl.unit
        fl = self.fields(pl)
        vert = pl.rot in (90, 270)
        ang = 90 if vert else 0
        out = ["(symbol (lib_id %s) (at %s %s %d)%s (unit %d) (in_bom yes) (on_board yes) (dnp no) (uuid %s)"
               % (q("zve:" + lib_name(p)), mm(pl.x), mm(pl.y), pl.rot, " (mirror y)" if pl.mirror else "", pl.idx, uid("sym", p.key, pl.idx))]
        value = p.value or p.typ
        shown = {"Reference": fl[0]}
        rest = fl[1:]
        for f in rest:
            shown["Value" if f[2] == value else "Equivalent" if f[2] == PARTS[p.typ][0] else "Position"] = f
        for k, v in (("Reference", p.ref), ("Value", value), ("Footprint", ""), ("Datasheet", ""), ("Position", self.poscode(p)), ("Equivalent", PARTS.get(p.typ, ("",))[0])):
            f = shown.get(k)
            if f:
                out.append("(property %s %s (at %s %s %d) %s)" % (q(k), q(v), mm(f[0]), mm(f[1]), ang, fx(f[3], self.just(f[4], pl.rot, pl.mirror))))
            else:
                out.append("(property %s %s (at %s %s 0) %s)" % (q(k), q(v), mm(pl.x), mm(pl.y), fx(hide=True)))
        for n in u.pins:
            out.append("(pin %s (uuid %s))" % (q(n.num), uid("pin", p.key, pl.idx, n.num)))
        out.append("(instances (project %s (path %s (reference %s) (unit %d)))))" % (q(PROJECT), q(path), q(p.ref), pl.idx))
        return "\n".join(out)
