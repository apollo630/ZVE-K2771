"""Pages of the A7100_V30IDE schematic: the pages of the original (original/tools/pages.py) with the changes, and new pages.

Changed or added parts on the ZVE get a red frame, changed wires are red, notes are red. Parts and wires of the original keep their place.
"""
import pages as o
from page import BUSES, CONST

RED, AREA = "200 0 0 1", "255 232 225 1"
BUSES["DD"] = ["DD%d" % i for i in range(16)]


class VP(o.P):
    """Page that marks what differs from the original."""

    def __init__(self, *a):
        super().__init__(*a)
        self.red = set()  # groups (one of several pieces of a net) with red wires

    def put(self, spec, x, y, rot=0, mirror=False):
        pl = super().put(spec, x, y, rot, mirror)
        if pl.part.key in self.d.changed and pl.unit.kind != "supply":
            x0, y0, x1, y1 = pl.unit.body
            (xa, ya), (xb, yb) = pl.tr(x0, y0), pl.tr(x1, y1)
            self.mark(min(xa, xb) - 1, min(ya, yb) - 2.2, max(xa, xb) + 1, max(ya, yb) + (2.2 if pl.unit.kind == "block" else 1))
        return pl

    def fields(self, pl):
        """With the value next to the designator of small parts, and the position only if it is not the designator."""
        f, p = super().fields(pl), pl.part
        if p.value and pl.unit.kind == "two":
            x, y, name, size, just = f[0]
            f.append((x, y + 2, p.value, 1.0, just) if just else (pl.x, pl.y + 2, p.value, 1.0, ""))
        elif p.value:
            f = [t[:2] + (p.value,) + t[3:] if t[2] == p.typ else t for t in f]
        return [t for i, t in enumerate(f) if not i or t[2] != p.ref]

    def mark(self, x0, y0, x1, y1):
        self.gfx.append(("mark", x0, y0, x1, y1, RED, AREA))

    def note(self, x, y, *lines):
        for i, s in enumerate(lines):
            self.text(x, y + 2.2 * i, s, 1.27, color=RED)

    def wire_style(self, net, group):
        if not self.board and (net in self.d.changed_nets or group in self.red):
            return "(width 0.35) (type default) (color %s)" % RED
        return super().wire_style(net, group)

    board = False  # True on the pages of the piggyback board: everything is new there


# ---------------------------------------------------------------- changed pages
def clock(p):
    p.note(196, 122, "Change 2: the 8284 is removed. The socket takes the plug BU1 of the piggyback board (page 18);",
           "its D71011 and a GAL create CLK, READY, INIT, C-PCL and OSC. The contacts X1, X2, F/C and EFI",
           "are not connected on the board, so the crystal, EFI and /SEL-EFI have no function any more.")
    for i, net in enumerate(("RDY1", "/AEN1", "RDY2", "CSYNC")):
        p.lab(net, 214, 100 + 4 * i, "R")


def cpu(p):
    p.tag("EODI.12")
    p.note(86, 22, "Change 1: V30 instead of the 8086")
    p.note(162, 142, "Change 6: /AIOWC goes to the piggyback", "board (BCN1), like /IO-RD.")


def decoder(p):
    p.labels = [lb for lb in p.labels if lb[0] != "/LB-ADR"]
    p.R("/LBADDRIN", 62)
    p.note(236, 54, "Change 3: 74F08 instead of 74S08. Pin 08 is cut off from /LB-ADR",)
    p.note(236, 69, "and goes to the GAL BU4 (page 19), which drives /LB-ADR.")


def eprom(p):
    p.note(74, 200, "Patched ROM: other contents, same circuit. The differences are described in A7100_V30IDE/rom/README.md.")


def parallel(p):
    p.lab("SELCLK", 104, 16, "L")
    p.put("GVEK/P.08", 196, 96)
    p.vert("RP1.1", 176, 98)
    p.lab("/AUX-RESET", 206, 96, "R", "new")
    p.groups["GVEK/P.08"] = "new"
    p.red.add("new")
    p.note(212, 90, "Change 5: soft reset with PA5, 74LS05 on top of GVEK")
    p.note(66, 12.5, "Change 6: PA4 selects the CPU clock (High = slow)")


def inta(p):
    p.put("FNCG/P.04", 146, 48)
    p.put("FNCG/P.06", 164, 48)
    p.note(134, 38, "Change 4: INTA glitch fix, 74LS04 on top of FNCG. The delay keeps",
           "/F-INTA-ACK High when LB-INTA rises before INTA-FF falls.")


def connectors(p):
    p.note(118, 98, "Change 7: IDE-LED on X1:C11", "(free contact), to the front panel")


EXTRA = {f.__name__: f for f in (clock, cpu, decoder, eprom, parallel, inta, connectors)}


# ---------------------------------------------------------------- new pages
def changes(d):
    p = VP(d, "changes", "Changes, plugs of the board", "none, new page")
    p.board = True
    x = 24
    for c, title in (("BU1.1", "BU1: plug in the socket DLBG"), ("BCN1.1", "BCN1: control signals"), ("BCN3.1", "BCN3: bus"), ("BCN4.1", "BCN4")):
        p.put(c, x, 26)
        p.text(x - 8, 20, title, 1.5, True)
        x += 48 if c != "BCN3.1" else 40
    for k, (_, _, _, net) in list(p.pins.items()):
        if net not in CONST and net != "NC":
            p.tag(k)
    p.text(16, 56, "Contacts 13-17 of BU1 have no", 1.27)
    p.text(16, 58.2, "connection on the board.", 1.27)
    p.text(154, 34, "BCN4: supply of the IDE device", 1.27)
    # list
    y = 98
    p.text(14, y, "Changes on the ZVE", 2.2, True)
    for no, page, pos, what in CHANGES:
        y += 5
        p.text(14, y, no, 1.5, True, color=RED)
        p.text(20, y, "page " + page, 1.5)
        p.text(40, y, pos, 1.5, True)
        p.text(66, y, what[0], 1.5)
        for w in what[1:]:
            y += 3
            p.text(66, y, w, 1.5)
    # supply of the board
    p.text(14, 166, "Piggyback board: supply pins and decoupling", 1.6, True)
    for i, r in enumerate(("BU2.09", "BU3.01", "BU4.10", "BU5.12", "BU6.10", "BU7.10", "BX1.07", "BX2.07")):
        p.put(r, 22 + 14 * i, 184)
    caps = [k for k in d.bypos if k.startswith("BC") and not k.startswith("BCN") and k not in ("BC18", "BC19")]
    for i, c in enumerate(caps):
        p.vert("%s.%s" % (c, "1" if d.bypos[c].pins["1"] == "+5V" else "2"), *((20 + 14 * i, 200) if i < 15 else (146 + 14 * (i - 15), 180)))
    p.text(14, 214, "Four more SMD capacitors were added by hand on the solder side (at both GALs, at BU2 and at BU1).", 1.27)
    return p


CHANGES = (
    ("1", "3", "AHDS", ("8086 replaced by NEC D70116HCZ-16 (V30).",)),
    ("2", "2", "DLBG", ("8284 removed; the plug BU1 of the piggyback board sits in its socket.",)),
    ("3", "8", "GNCW", ("74S08 replaced by 74F08 in a socket. Pin 08 cut off from /LB-ADR: new net /LBADDRIN to BU4 pin 11.",
                        "BU4 pin 12 now drives /LB-ADR (loads: GJDI pin 15, FLDI pin 03).")),
    ("4", "14", "FNCG, ENCO", ("INTA glitch fix: 74LS04 on top of FNCG. ENCO pin 12 cut off from LB-INTA, gets it delayed by two inverters.",)),
    ("5", "12", "GVEK, EDDS", ("Soft reset: 74LS05 on top of GVEK, input PA5 (EDDS pin 39) with 1.5 kOhm to GND, output to /AUX-RESET.",)),
    ("6", "3, 12", "EODI, EDDS", ("Two pins that the original does not use: EODI pin 12 = /AIOWC, EDDS pin 40 (PA4) = SELCLK. The other wires of",
                                   "the piggyback board join existing nets.")),
    ("7", "15", "X1:C11", ("IDE-LED on a contact that the original does not use.",)),
    ("-", "9", "EPROMs", ("Patched ROM, no change of the circuit. GJDI (8288) and EDDS (8255) were replaced by the same type.",)),
)


def ideclock(d):
    p = VP(d, "ideclock", "Board: clock, READY, IDE LED", "none, KiCad project of the piggyback board")
    p.board = True
    p.put("BX1.08", 104, 44)
    p.put("BX2.08", 104, 90)
    p.L("SELCLK", 60)
    p.L("/IDEVALID", 66)
    p.L("AB4", 68)
    p.L("AB5", 70)
    p.L("INIT", 72)
    p.put("BU5.02", 130, 60)
    p.put("BR3.1", 139, 44)
    p.put("BR4.1", 172, 60)
    p.put("BJ1.1", 196, 40, mirror=True)
    p.put("BU2.14", 214, 60)
    p.tag("BU2.01", "BU2.04", "BU2.03", "BU2.06", "BU2.07", "BU2.11", "BU2.12", "BU2.08", "BU2.02", "BU2.10")
    p.tag("BU5.20", "BU5.19", "BU5.21", "BU5.22")
    p.text(112, 18, "Clock: SELCLK High = slow (7.3728 MHz, CPU 3.69 MHz), Low = fast (30 MHz, CPU 15 MHz). BU2 divides by two.", 1.27)
    p.text(112, 20.2, "BR3 feeds the state back to SELCLK, so that it stays when the PPI pin is an input. After a reset: slow (the self test needs it).", 1.27)
    p.text(112, 104, "READY = READYIN or /IDEVALID active. /CS1FX = AB5, /CS3FX = AB4, /IDERESET = INIT inverted.", 1.27)
    p.text(194, 34, "BJ1: debug connector", 1.27)
    # LED
    p.text(60, 128, "Pulse stretcher for the IDE LED (about 11 ms)", 1.6, True)
    p.put("BU3.02", 130, 150)
    p.lab("/IDEVALID", 110, 150, "L", "led")
    p.groups["BU3.02"] = "led"
    p.vert("BR2.2", 114, 134)
    p.vert("BC18.1", 114, 164)
    p.vert("BC19.2", 124, 166)
    p.put("BR1.1", 160, 150)
    p.lab("IDE-LED", 180, 150, "R")
    return p


def ide(d):
    p = VP(d, "ide", "Board: IDE decoder and buffers", "none, KiCad project of the piggyback board")
    p.board = True
    for net, y in (("AB1", 30), ("AB2", 32), ("AB3", 34), ("ABC", 38), ("ABD", 40), ("ABE", 42), ("ABF", 44), ("/IO-RD", 48), ("/AIOWC", 50), ("/LBADDRIN", 54)):
        p.L(net, y)
    p.put("BU4.01", 110, 30)
    p.lab("/LB-ADR", 170, 54, "R")
    p.lab("/IDEVALID", 170, 50, "R")
    p.put("BU6.11", 110, 90)
    p.put("BU7.11", 110, 140)
    p.bus("DB", [(80, 160), (80, 76), (60, 76)], [(60, 76, "L")])
    p.tobus("DB", 80, "BU6", "BU7")
    p.bus("DD", [(210, 158), (210, 66)])
    p.put("BCN2.1", 250, 70, mirror=True)
    p.tobus("DD", 210, "BU6", "BU7", "BCN2")
    p.tag("BCN2.1", "BCN2.37", "BCN2.38")
    p.text(244, 62, "BCN2: IDE connector", 1.6, True)
    p.text(66, 14, "I/O addresses Exxx: /IDEVALID opens the buffers and pulls /LB-ADR, so that the system bus drivers stay off.", 1.27)
    p.text(66, 16.2, "Command block E010-E01E, control block E02C (even addresses). No interrupt, no DMA, no IORDY.", 1.27)
    p.text(100, 178, "low byte: DB0-DB7 - DD0-DD7 (BU6), high byte: DB8-DBF - DD8-DD15 (BU7)", 1.27)
    return p


def build(d):
    """Original pages with the changes, then the new pages. Supply and unused gates of the piggyback board are on the new pages."""
    o.P = VP
    everything = d.plist
    d.plist = [p for p in everything if not p.key.startswith("B") or p.key in d.original]
    for f in o.PAGES:
        p = f(d)
        if p.key in EXTRA:
            EXTRA[p.key](p)
        d.pages.append(p)
    d.plist = everything
    d.pages += [f(d) for f in (changes, ideclock, ide)]


o.BOXES.update({
    "clock": (20, 32, 80, 36, ("CHANGED: 8284 removed, clock and READY come", "from the piggyback board (page 18)", "reset, wait requests of both buses")),
    "cpu": (115, 32, 80, 36, ("CHANGED: V30 in maximum mode", "8288 for the system bus, 8288 for the local bus", "8289 bus arbiter")),
    "connectors": (325, 32, 70, 96, ("CHANGED: IDE LED on X1:C11", "X1: system bus MMS 16", "X2: local bus extension", "X4: test connector")),
    "decoder": (20, 172, 58, 34, ("CHANGED: /LB-ADR through the GAL", "PROM 74S571 for EPROM and ZPS", "chip selects of 00C0-00DE")),
    "eprom": (84, 172, 58, 34, ("CHANGED contents: patched ROM", "4 x 2764", "F8000-FFFFF")),
    "parallel": (276, 172, 58, 34, ("CHANGED: clock selection, soft reset", "8255", "X5: printer")),
    "inta": (20, 226, 58, 28, ("CHANGED: INTA glitch fix", "one-shot 10 ms")),
    "changes": (148, 226, 58, 28, ("NEW: list of all changes", "plugs BU1, BCN1, BCN3, BCN4")),
    "ideclock": (212, 226, 58, 28, ("NEW: piggyback board, D71011,", "two clocks, GAL 20RA10, LED")),
    "ide": (276, 226, 58, 26, ("NEW: piggyback board, GAL 16V8,", "2 x 74HCT245, IDE connector")),
})
o.HEADING = "A7100_V30IDE: ZVE K2771 with V30 and IDE, block diagram and contents"
o.NOTES_AT = (20, 262, 4)
o.NOTES = (
    "Reading the pages",
    "Pages 2-16 are the pages of the original K2771.10 with the changes, pages 17-19 are new. Red frames: changed or added parts. Red wires: changed or added connections. List: page 17.",
    "A signal name in a frame continues on other pages: their numbers follow in brackets, then the contact of the connector. Designators with B: parts of the piggyback board.",
    "Dashed orange lines: jumpers as set in the factory for the A7100, the modified card has the same (Jens). They are drawn only, not connected.",
    "The connections come from the netlists of the original, netlist/zve-changes.txt and netlist/ide-board.net.txt; tools/check_v30ide.py compares them with this drawing.",
)
