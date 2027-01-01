#!/usr/bin/env python3
"""Trial layout of the Raspberry Pi card (task C6): writes card-trial.kicad_pcb with outline, parts, nets, planes and no tracks.

Needs the Python module of KiCad 10. Usage: gen_board.py [OUT.kicad_pcb]. Then route.sh routes and checks it.
The nets come from ../fpga/pins.py, ../fpga/pins.md (level shifters) and ../plan.md. It is NOT the schematic of E1 to E3:
values and the pins of the supply chips are provisional. Positions in mm: u from the left edge of the card (component side, seen
from above), y from the edge with X1 (backplane) to the edge with the panel (rear of the machine, y = 160).
"""
import json
import math
import os
import sys

import pcbnew

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "fpga"))
import pins as fpga_pins  # noqa: E402

LIB = os.environ.get("KICAD_FOOTPRINTS", "/usr/share/kicad/footprints")
MM = pcbnew.FromMM
OX, OY = 20.0, 20.0
W, STRIP_W, H, STRIP = 153.8, 233.35, 160.0, 16.0          # card, strip for the right handle (row 9 and 1 of the measurements)
CUT = (33.0, 87.4, 22.5)                                     # cut-out for RJ45 and USB: left, right, depth
PI_U, PI_Y = 31.8, 157.0                                     # Raspberry Pi 4B upside down: left edge, edge of its board with the sockets

board = pcbnew.BOARD()
board.SetCopperLayerCount(4)
nets, parts, used = {}, {}, {}


def V(u, y):
    return pcbnew.VECTOR2I(MM(OX + u), MM(OY + y))


def net(name):
    if name not in nets:
        nets[name] = pcbnew.NETINFO_ITEM(board, name)
        board.Add(nets[name])
    return nets[name]


def part(ref, fp, value, u, y, rot, conn, bom=True):
    """conn: pad number -> net. A pad without an entry stays open."""
    lib, name = fp.split(":")
    f = pcbnew.FootprintLoad(f"{LIB}/{lib}.pretty", name)
    assert f, fp
    assert ref not in parts, ref
    f.SetReference(ref)
    f.SetValue(value)
    board.Add(f)
    f.SetPosition(V(u, y))
    f.SetOrientationDegrees(rot)
    t = f.Reference()
    t.SetTextSize(pcbnew.VECTOR2I(MM(0.8), MM(0.8)))
    t.SetTextThickness(MM(0.12))
    f.Value().SetVisible(False)
    numbers = {p.GetNumber() for p in f.Pads()}
    for k, n in conn.items():
        assert str(k) in numbers, (ref, k)
    for p in f.Pads():
        n = conn.get(p.GetNumber(), conn.get(int(p.GetNumber()) if p.GetNumber().isdigit() else None))
        if n:
            p.SetNet(net(n))
            used.setdefault(n, []).append(f"{ref}.{p.GetNumber()}")
    if not bom:
        f.SetAttributes(f.GetAttributes() | pcbnew.FP_EXCLUDE_FROM_BOM | pcbnew.FP_EXCLUDE_FROM_POS_FILES)
    parts[ref] = f
    return f


count = {}


def auto(prefix):
    count[prefix] = count.get(prefix, 0) + 1
    return f"{prefix}{count[prefix]}"


R06, C06, C08 = "Resistor_SMD:R_0603_1608Metric", "Capacitor_SMD:C_0603_1608Metric", "Capacitor_SMD:C_0805_2012Metric"


def res(value, u, y, rot, a, b, fp=R06):
    r = auto("R")
    part(r, fp, value, u, y, rot, {1: a, 2: b})
    return r


def cap(u, y, rot, a, b="GND", value="100n", fp=C06):
    part(auto("C"), fp, value, u, y, rot, {1: a, 2: b})


def array(value, u, y, rot, pairs):
    """Four resistors 0603 in one case: pads 1-4 on one side, 8-5 opposite."""
    c = {}
    for i, p in enumerate(pairs):
        if p:
            c[1 + i], c[8 - i] = p
    part(auto("RN"), "Resistor_SMD:R_Array_Convex_4x0603", value, u, y, rot, c)


# ---------------------------------------------------------------------------------------------------- outline
def line(a, b, layer=pcbnew.Edge_Cuts, w=0.1):
    s = pcbnew.PCB_SHAPE(board)
    s.SetShape(pcbnew.SHAPE_T_SEGMENT)
    s.SetStart(V(*a)); s.SetEnd(V(*b)); s.SetLayer(layer); s.SetWidth(MM(w))
    board.Add(s)


def poly(pts, layer, w=0.1):
    for a, b in zip(pts, pts[1:] + pts[:1]):
        line(a, b, layer, w)


def text(u, y, s, size=1.2, layer=pcbnew.F_SilkS, rot=0):
    t = pcbnew.PCB_TEXT(board)
    t.SetText(s); t.SetPosition(V(u, y)); t.SetLayer(layer); t.SetTextAngleDegrees(rot)
    t.SetTextSize(pcbnew.VECTOR2I(MM(size), MM(size))); t.SetTextThickness(MM(size * 0.15))
    board.Add(t)


outline = [(0, 0), (W, 0), (W, H - STRIP), (STRIP_W, H - STRIP), (STRIP_W, H), (CUT[1], H), (CUT[1], H - CUT[2]), (CUT[0], H - CUT[2]), (CUT[0], H), (0, H)]
poly(outline, pcbnew.Edge_Cuts)
DRAW = pcbnew.Dwgs_User
poly([(PI_U, PI_Y - 85), (PI_U + 56, PI_Y - 85), (PI_U + 56, PI_Y), (PI_U, PI_Y)], DRAW)
text(PI_U + 28, PI_Y - 40, "Raspberry Pi 4B, upside down, 11 mm above", 1.6, DRAW)
for x0, w, d, n in ((2.3, 16, 21.3, "RJ45"), (21.5, 15, 17.5, "USB"), (39.5, 15, 17.5, "USB")):
    poly([(PI_U + x0, H - d), (PI_U + x0 + w, H - d), (PI_U + x0 + w, H), (PI_U + x0, H)], DRAW)


def hole(ref, u, y, d):
    part(ref, f"MountingHole:MountingHole_{d}mm", "hole", u, y, 0, {}, bom=False)


hole("H1", 6.8, 157.0, "2.7"); hole("H2", 226.8, 157.0, "2.7")                    # handles, as at the OPS panel
hole("H3", 106.0, 156.0, "2.7"); hole("H4", 201.8, 156.0, "2.7")                   # brackets, type still open
for i, (px, py) in enumerate(((3.5, 3.5), (61.5, 3.5), (3.5, 52.5), (61.5, 52.5))):  # Raspberry Pi
    hole(f"H{5 + i}", PI_U + py, PI_Y - 85 + px, "2.7")

# ---------------------------------------------------------------------------------------------------- X1
X1U, X1Y = 10.5, 5.25                                        # contact a1, from the SRAM card
X1 = {"a1": "/MRDC", "a2": "/MWTC", "a7": "/INT0", "a8": "/INT3", "a9": "/INT6", "b1": "/BCLK", "b3": "/BUSY", "b4": "/CBRQ", "b7": "/INT1", "b8": "/INT4",
      "b10": "/XACK", "b25": "/BHEN", "c1": "/IORC", "c2": "/IOWC", "c3": "/INTA", "c4": "/BREQ", "c7": "/INT2", "c8": "/INT5", "c9": "/INT7", "c10": "/INIT",
      "c11": "IDE_LED", "a26": "/XLOCK", "b15": "/INH1", "c15": "/INH2", "c23": "/ADR14", "a24": "/ADR15", "b24": "/ADR16", "a25": "/ADR17",
      "a16": "/ADR0", "b16": "/ADR1", "c16": "/ADR2", "a17": "/ADR3", "c17": "/ADR4", "a18": "/ADR5", "b18": "/ADR6", "c18": "/ADR7", "a19": "/ADR8", "b19": "/ADR9",
      "c19": "/ADRA", "a20": "/ADRB", "c20": "/ADRC", "a21": "/ADRD", "b21": "/ADRE", "c21": "/ADRF", "a22": "/ADR10", "b22": "/ADR11", "c22": "/ADR12", "a23": "/ADR13",
      "a27": "/DAT0", "b27": "/DAT1", "c27": "/DAT2", "a28": "/DAT3", "b28": "/DAT4", "c28": "/DAT5", "a29": "/DAT6", "c29": "/DAT7", "a30": "/DAT8", "b30": "/DAT9",
      "c30": "/DATA", "a31": "/DATB", "b31": "/DATC", "c31": "/DATD", "a32": "/DATE", "c32": "/DATF"}
assert len(X1) == 64 and len(set(X1.values())) == 64
conn = {k: n + "_X" for k, n in X1.items()}
conn.update({k: "+5V_X" for k in ("a11", "a12", "a14", "a15", "c24", "c25")})
conn.update({f"b{i}": "GND" for i in (2, 6, 9, 13, 17, 20, 23, 26, 29, 32)})
conn.update({"a3": "BPR", "a4": "BPR", "c26": "/CCLK_X", "b12": "+12V_X", "c12": "+12V_X", "b14": "-12V_X", "c14": "-12V_X"})
part("X1", "Connector_DIN:DIN41612_C_3x32_Male_Horizontal_THT", "DIN 41612 C 96 male", X1U, X1Y, 0, conn)


def x1u(contact):
    return X1U + 2.54 * (int(contact[1:]) - 1)


# one series resistor for every line of X1, in two rows below the connector
ROW = [14.2, 17.8]
order = sorted(X1, key=lambda c: (x1u(c), c[0]))
slots = [-9.0, -9.0]
for c in order:
    want = x1u(c)
    k = min((0, 1), key=lambda i: max(slots[i] + 1.65, want - 0.8) + i * 0.01)
    slots[k] = max(slots[k] + 1.65, want - 0.8)
    n = X1[c]
    res("33", slots[k], ROW[k], 270, n + "_X", n)

# ---------------------------------------------------------------------------------------------------- FPGA
pin_of = {}
fconn = {}
for num, port in fpga_pins.assign().items():
    fconn[num] = "FREE%d" % num if port is None else fpga_pins.title(port) + "_F"
for num, name in fpga_pins.FIXED.items():
    fconn[num] = {"SDA": "SDA", "SCL": "SCL"}.get(name, name)
fconn[87], fconn[99] = "GPIO25_F", "GPIO26_F"
# supply pins from memory of the Lattice pin table, to be checked with the original file in E2; 129 has no entry
VCC = [36, 72, 108, 144]
VCCIO = {7: 5, 16: 4, 30: 3, 37: 2, 51: 2, 66: 2, 79: 1, 88: 1, 102: 1, 118: 0, 123: 0, 135: 0}
GNDP = [8, 18, 29, 46, 53, 64, 80, 90, 101, 116, 124, 134]
for n in VCC:
    fconn[n] = "+3V3_F"
for n, b in VCCIO.items():
    fconn[n] = "+3V3_PI" if b == 1 else "+3V3_F"
for n in GNDP:
    fconn[n] = "GND"
assert sorted(list(fconn) + [129]) == list(range(1, 145))
FU, FY = 106.3, 66.0
fp = part("U13", "Package_QFP:TQFP-144_20x20mm_P0.5mm", "LCMXO2-7000HC-4TG144C", FU, FY, 180, fconn)
for n in VCC + list(VCCIO):                                  # one capacitor in front of every supply pin
    p = [q for q in fp.Pads() if q.GetNumber() == str(n)][0].GetPosition()
    u, y = pcbnew.ToMM(p.x) - OX, pcbnew.ToMM(p.y) - OY
    du, dy = u - FU, y - FY
    if abs(du) > abs(dy):
        cap(u + math.copysign(3.3, du), y, 180 if du < 0 else 0, fconn[n])
    else:
        cap(u, y + math.copysign(3.3, dy), 270 if dy > 0 else 90, fconn[n])

# ---------------------------------------------------------------------------------------------------- level shifters
SO48, TS20, TS14, TS16 = ("Package_SO:TSSOP-48_6.1x12.5mm_P0.5mm", "Package_SO:TSSOP-20_4.4x6.5mm_P0.65mm", "Package_SO:TSSOP-14_4.4x5mm_P0.65mm", "Package_SO:TSSOP-16_4.4x5mm_P0.65mm")
G48 = {n: "GND" for n in (4, 10, 15, 21, 28, 34, 39, 45)}
Y244 = [2, 3, 5, 6, 8, 9, 11, 12, 13, 14, 16, 17, 19, 20, 22, 23]
A244 = [47, 46, 44, 43, 41, 40, 38, 37, 36, 35, 33, 32, 30, 29, 27, 26]


def buf244(ref, u, y, rot, lines, oe, vcc="+3V3"):
    """SN74LVC16244A. lines: 16 x (input, output) or None; oe: 4 nets."""
    c = dict(G48); c.update({n: vcc for n in (7, 18, 31, 42)})
    for k, n in zip((1, 48, 25, 24), oe):
        c[k] = n
    for i, l in enumerate(lines):
        c[A244[i]], = [l[0] if l else "GND"]
        if l:
            c[Y244[i]] = l[1]
    part(ref, SO48, "SN74LVC16244ADGG", u, y, rot, c)
    decouple(u, y, rot, vcc)


def buf245(ref, u, y, rot, a, b, direction, oe, vcc="+3V3"):
    """SN74LVC16245A. a, b: 16 nets each. Direction High: from A to B."""
    c = dict(G48); c.update({n: vcc for n in (7, 18, 31, 42)})
    c.update({1: direction, 24: direction, 48: oe, 25: oe})
    c.update(zip(A244, a)); c.update(zip(Y244, b))
    part(ref, SO48, "SN74LVC16245ADGG", u, y, rot, c)
    decouple(u, y, rot, vcc)


def decouple(u, y, rot, vcc):
    for s in (-1, 1):
        for t in (-1.9, 1.9):
            if rot % 180:
                cap(u + s * 7.6, y + t, 90, vcc)
            else:
                cap(u + t, y + s * 7.6, 0, vcc)


def adr(i):
    return "/ADR%X" % i


def dat(i):
    return "/DAT%X" % i


xb = ["XB%d_F" % i for i in range(20)]
BY = 27.5
cmd = ["/IORC", "/MRDC", "/BCLK", "/MWTC", "/IOWC", "/BUSY", "/INTA", "/CBRQ", "/INIT", "/XACK", "/BHEN"]
# U4: three groups always on, one group with /ADR0-3
buf244("U4", 13.5, BY, 90, [(n, n + "_F") for n in cmd] + [None] + [(adr(i), xb[i]) for i in range(4)], ["GND", "GND", "GND", "ADR_OE#_F"])
buf244("U3", 57.5, BY, 90, [(adr(i), xb[i]) for i in range(4, 20)], ["ADR_OE#_F"] * 4)
# direction: DAT_DIR High = towards X1, so the FPGA side is A; the chip is turned, so that the B side looks to X1
buf245("U5", 81.5, BY, 270, [xb[i] for i in range(15, -1, -1)], [dat(i) for i in range(15, -1, -1)], "DAT_DIR_F", "DAT_OE#_F")
slow = ["/INT%d" % i for i in range(8)] + ["/XLOCK", "/INH1", "/INH2", "/BREQ", "/ADR14", "/ADR15", "/ADR16", "/ADR17"]
buf244("U6", 30.5, BY, 90, [(n, xb[i]) for i, n in enumerate(slow)], ["SLOW_OE#_F"] * 4)
c = {1: "DONE", 10: "GND", 11: "INT_CLK_F", 20: "+3V3"}
c.update(zip((3, 4, 7, 8, 13, 14, 17, 18), xb[:8])); c.update(zip((2, 5, 6, 9, 12, 15, 16, 19), ["IL%d" % i for i in range(8)]))
part("U7", TS20, "74LVC273APW", 30.5, 53.0, 90, c)
cap(36.2, 53, 90, "+3V3")
oc = [("IL%d" % i, "/INT%d" % i) for i in range(8)] + [("DBG2_F", "LED_RDY"), ("IDE_LED_F", "IDE_LED"), None, None]
for k, ref in enumerate(("U8", "U9")):
    c = {7: "GND", 14: "+3V3"}
    for (i, o), l in zip(((1, 2), (3, 4), (5, 6), (9, 8), (11, 10), (13, 12)), oc[6 * k:6 * k + 6]):
        c[i] = l[0] if l else "GND"
        if l:
            c[o] = l[1]
    part(ref, TS14, "74LVC06APW", 25.0 + 11 * k, 42.0, 90, c)
    cap(30.2 + 10.6 * k, 42, 90, "+3V3")
part("U14", "Package_TO_SOT_SMD:SOT-23-5", "74LVC1G125", 9.5, 42.0, 90, {1: "XACK_OE#_F", 2: "GND", 3: "GND", 4: "/XACK", 5: "+3V3"})
cap(12.9, 42, 90, "+3V3")
part("Q1", "Package_TO_SOT_SMD:SOT-23", "AO3400A", 16.8, 42.0, 90, {1: "INIT_G", 2: "GND", 3: "/INIT"})
res("100", 16.0, 46.5, 0, "INIT_DRV_F", "INIT_G"); res("2k2", 16.0, 48.5, 180, "GND", "INIT_G")

# ---------------------------------------------------------------------------------------------------- CPU cable
# wire order from AD0 upwards, GND between small groups, CLK and NMI between two GND wires
WIRES = ("G AD0 AD1 G AD2 AD3 G AD4 AD5 G AD6 AD7 G AD8 AD9 G AD10 AD11 G AD12 AD13 G AD14 AD15 G A16 A17 G A18 A19 G /BHE /S0 G /S1 /S2 G /LOCK READY G CLK G RESET INTR G NMI G /TEST G SPARE").split()
WIRES = WIRES[:50]
assert len(WIRES) == 50 and WIRES.count("G") == 18, (len(WIRES), WIRES.count("G"))
JU, JY = 140.5, 18.0
c, sig = {}, []
for i, n in enumerate(reversed(WIRES)):
    c[i + 1] = "GND" if n == "G" else n + "_C"
    if n != "G":
        sig.append(n)
part("J1", "Connector_IDC:IDC-Header_2x25_P2.54mm_Horizontal", "CPU cable, box header 2x25", JU, JY, 0, c)
for i, n in enumerate(sig):
    res("47", 135.6, JY + i * 60.96 / 31, 180, n + "_C", n + "_S")
UU = 128.3
buf245("U1", UU, 66.5, 180, ["AD%d_F" % i for i in range(16)], ["AD%d_S" % i for i in range(16)], "AD_DIR_F", "CPU_OE#_F")
out = ["A16", "A17", "A18", "A19", "/BHE", "/S0", "/S1", "/S2", "/LOCK"]
lines = [(n + "_F", n + "_S") for n in out] + [None] * 3 + [(n + "_S", n + "_F") for n in ("READY", "CLK", "RESET", "INTR")]
buf244("U2", UU, 44.0, 180, lines, ["CPU_OE#_F"] * 3 + ["GND"])
part("U21", "Package_TO_SOT_SMD:SOT-23-5", "74LVC1G125", 124.5, 30.5, 180, {1: "GND", 2: "NMI_S", 3: "GND", 4: "NMI_F", 5: "+3V3"})     # not in U4: 260 mm
cap(124.5, 27.2, 0, "+3V3")
for i, n in enumerate(("/S0_S", "/S1_S", "/S2_S")):
    res("4k7", 131.0, 27.0 + 1.8 * i, 0, "+3V3", n)

# ---------------------------------------------------------------------------------------------------- Raspberry Pi
GPIO = {2: 3, 3: 5, 4: 7, 14: 8, 15: 10, 17: 11, 18: 12, 27: 13, 22: 15, 23: 16, 24: 18, 10: 19, 9: 21, 25: 22, 11: 23, 8: 24, 7: 26, 0: 27, 1: 28, 5: 29, 6: 31, 12: 32, 13: 33,
        19: 35, 16: 36, 26: 37, 20: 38, 21: 40}
LINK = {4: "PI_A1", 5: "PI_A0", 6: "PI_RD#", 7: "PI_WR#", 24: "PI_ATTN", 25: "GPIO25", 26: "GPIO26"}
LINK.update({8 + i: "PI_D%d" % i for i in range(16)})
c = {n: "GND" for n in (6, 9, 14, 20, 25, 30, 34, 39)}
c.update({1: "+3V3_PI", 17: "+3V3_PI", 2: "+5V_PI", 4: "+5V_PI", GPIO[2]: "SDA", GPIO[3]: "SCL", GPIO[0]: "TXD", GPIO[1]: "RXD", GPIO[27]: "BOOT"})
c.update({GPIO[g]: n for g, n in LINK.items()})
part("J2", "Connector_PinSocket_2.54mm:PinSocket_2x20_P2.54mm_Vertical", "socket 2x20, 8.5 mm", PI_U + 4.77, PI_Y - 85 + 8.37, 0, c)
link = sorted(LINK, key=lambda g: GPIO[g])
AR = [("RN%d" % k, [(LINK[g], LINK[g] + "_F") for g in link[4 * k:4 * k + 4]]) for k in range(6)]
for k, (_, pairs) in enumerate(AR):
    array("33", 85.5, 50.0 + 4.0 * k, 0, pairs + [None] * (4 - len(pairs)))
res("100", 88.0, 84.0, 0, "SCL", "PI_WAKE_F")

# ---------------------------------------------------------------------------------------------------- measuring header
HU = 115.1                                                   # first column, from the panel drawing
PODS = [["CLK_S", "READY_S", "RESET_S", "/S0_S", "/S1_S", "/S2_S", "/BHE_S", "/LOCK_S"], ["AD%d_S" % i for i in range(8)], ["AD%d_S" % i for i in range(8, 16)],
        ["A16_S", "A17_S", "A18_S", "A19_S", "/BUSY_F", "INTR_S", "NMI_S", "/TEST_S"], ["DBG0_F", "DBG1_F", "DBG2_F", "/XACK_F", "/MRDC_F", "/MWTC_F", "/IORC_F", "/IOWC_F"]]     # X1 behind the level shifters: no long tracks at the bus
c = {}
for p in range(5):
    for k in range(5):
        up, low = 49 - 2 * (5 * p + k), 50 - 2 * (5 * p + k)
        c[up] = "GND" if k == 4 else f"P{p + 1}_{2 * k}"
        c[low] = "GND" if k == 4 else f"P{p + 1}_{2 * k + 1}"
part("J3", "Connector_PinHeader_2.54mm:PinHeader_2x25_P2.54mm_Horizontal", "measuring header 2x25, 0.64 mm", HU + 24 * 2.54, H - 6.58, 270, c)
ml = [(PODS[p][i], f"M{p + 1}_{i}") for p in range(5) for i in range(8)]
for p in range(5):
    for h in range(2):
        array("330", HU + 12.7 * p + 2.0 + 6.0 * h, 149.0, 270, [(f"P{p + 1}_{4 * h + i}", f"M{p + 1}_{4 * h + i}") for i in (3, 2, 1, 0)])
for k, (ref, u) in enumerate((("U10", 110.5), ("U11", 128.0), ("U12", 145.0))):
    l = ml[16 * k:16 * k + 16]
    buf244(ref, u, 137.0, 90, l + [None] * (16 - len(l)), ["MEAS_OE#"] * 4)
part("JP5", "Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical", "measuring on", 99.0, 133.0, 0, {1: "MEAS_OE#", 2: "GND"})
res("10k", 99.0, 130.0, 0, "+3V3", "MEAS_OE#")
LOOP = "TestPoint:TestPoint_Loop_D3.50mm_Drill1.4mm_Beaded"
for i, (u, y) in enumerate(((181.7, 155.5), (191.7, 155.5), (148.5, 90.0), (116.0, 88.0), (56.0, 71.0))):
    part(f"TP{i + 1}", LOOP, "GND", u, y, 0, {1: "GND"})

# ---------------------------------------------------------------------------------------------------- supply
# +5 V from X1 -> eFuse -> bridge -> Raspberry Pi; +5 V -> 3.3 V regulator -> two bridges
part("D1", "Diode_SMD:D_SMB", "SMBJ5.0A", 43.5, 24.0, 90, {1: "+5V_X", 2: "GND"})
cap(47.8, 24.0, 90, "+5V_X", value="10u", fp=C08)
part("U15", "Package_SON:Texas_DSG0008A_WSON-8-1EP_2x2mm_P0.5mm_EP0.9x1.6mm", "eFuse, TPS2595 or TPS25947", 44.3, 32.0, 270,
     {1: "EF_DVDT", 2: "EF_EN", 3: "+5V_X", 4: "+5V_X", 5: "+5V", 6: "+5V", 7: "EF_FLT", 8: "EF_ILM", 9: "GND"})
cap(47.6, 29.8, 0, "EF_DVDT", value="10n"); res("10k", 47.6, 31.6, 0, "EF_EN", "+5V_X"); res("1k", 47.6, 33.4, 0, "EF_ILM", "GND"); res("10k", 12.5, 106.0, 0, "+3V3", "EF_FLT")
ELKO = "Capacitor_SMD:CP_Elec_6.3x5.9"
for i in range(3):
    cap(50.0, 43.5 + 9.4 * i, 0, "+5V", value="330u polymer", fp=ELKO)
part("R901", "Resistor_SMD:R_1206_3216Metric", "0", 41.5, 70.3, 90, {2: "+5V", 1: "+5V_PI"}); part("R902", "Resistor_SMD:R_1206_3216Metric", "0", 44.3, 70.3, 90, {2: "+5V", 1: "+5V_PI"})
cap(48.5, 71.8, 0, "+5V_PI", value="22u", fp=C08)
part("U16", "Package_TO_SOT_SMD:SOT-223-3_TabPin2", "TLV1117LV33", 65.0, 48.0, 0, {1: "GND", 2: "+3V3_R", 3: "+5V"})
cap(58.5, 46.0, 90, "+5V", value="10u", fp=C08); cap(71.5, 46.0, 90, "+3V3_R", value="22u", fp=C08)
part("R903", "Resistor_SMD:R_1206_3216Metric", "0", 75.0, 46.0, 0, {1: "+3V3_R", 2: "+3V3"}); part("R904", "Resistor_SMD:R_1206_3216Metric", "0", 75.0, 50.0, 0, {1: "+3V3_R", 2: "+3V3_F"})
cap(81.0, 46.0, 90, "+3V3", value="22u", fp=C08); cap(81.0, 51.0, 90, "+3V3_F", value="22u", fp=C08)
for u, y, n in ((120.0, 84.5, "+3V3"), (100.0, 147.0, "+3V3"), (20.0, 53.5, "+3V3"), (92.0, 88.0, "+3V3_PI"), (113.0, 47.5, "+3V3_F")):
    cap(u, y, 0, n, value="10u", fp=C08)
part("J7", "Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical", "5 V bench", 103.0, 4.0, 0, {1: "+5V_X", 2: "GND"})

# ---------------------------------------------------------------------------------------------------- small parts around the FPGA
part("Y1", "Oscillator:Oscillator_SMD_Abracon_ASE-4Pin_3.2x2.5mm", "100 MHz, 3.3 V", 104.5, 85.5, 180, {1: "+3V3_F", 2: "GND", 3: "OSC", 4: "+3V3_F"})
cap(108.8, 86.5, 90, "+3V3_F"); res("33", 101.2, 83.6, 270, "100 MHz_F", "OSC")
part("J5", "Connector_PinHeader_2.54mm:PinHeader_2x05_P2.54mm_Vertical", "JTAG", 97.0, 96.0, 0,
     {1: "TCK", 2: "GND", 3: "TDO", 4: "+3V3_F", 5: "TMS", 6: "PROGRAMN", 7: "INITN", 8: "DONE", 9: "TDI", 10: "GND"})
for i, (n, v, to) in enumerate((("DONE", "4k7", "+3V3_F"), ("INITN", "4k7", "+3V3_F"), ("PROGRAMN", "4k7", "+3V3_F"), ("JTAGENB", "4k7", "+3V3_F"), ("TMS", "4k7", "+3V3_F"), ("TCK", "4k7", "GND"))):
    res(v, 109.0 + 1.8 * i, 94.0, 90, to, n)
res("4k7", 88.2, 53.0, 90, "+3V3_F", "SN")
for i, n in enumerate(("ADR_OE#", "DAT_OE#", "SLOW_OE#", "INT_CLK")):        # nothing drives before the FPGA is ready
    res("2k2", 84.0 + 1.8 * i, 41.5, 90, "+3V3", n + "_F")
res("2k2", 117.5, 41.0, 90, "+3V3", "CPU_OE#_F"); res("2k2", 9.5, 46.5, 0, "+3V3", "XACK_OE#_F")
PAD = "TestPoint:TestPoint_THTPad_D1.5mm_Drill0.7mm"
free = [n for n in fconn.values() if n.startswith("FREE")]
for i, n in enumerate(free):
    part(f"TP{10 + i}", PAD, n, 120.0 + 2.6 * i, 92.0, 0, {1: n})
for i, (n, u, y) in enumerate((("/CCLK_X", 93.5, 12.0), ("+12V_X", 97.0, 12.0), ("-12V_X", 100.5, 12.0), ("+5V", 57.0, 64.0), ("+3V3", 60.0, 64.0), ("+3V3_F", 77.0, 53.0), ("CLK_S", 131.0, 84.0), ("GND", 133.6, 84.0),
                               ("NMI_S", 136.2, 84.0), ("SPARE_S", 131.0, 87.0), ("RESET_S", 133.6, 87.0), ("READY_S", 136.2, 87.0))):
    part(f"TP{20 + i}", PAD, n, u, y, 0, {1: n})

# ---------------------------------------------------------------------------------------------------- I2C and the rest, left of the Raspberry Pi
part("BT1", "Battery:BatteryHolder_Keystone_3034_1x20mm", "CR2032", 15.0, 72.0, 0, {1: "VBAT", 2: "GND"})
c = {n: "GND" for n in range(5, 14)}
c.update({2: "+3V3", 14: "VBAT", 15: "SDA", 16: "SCL"})
part("U17", "Package_SO:SOIC-16W_7.5x10.3mm_P1.27mm", "DS3231SN", 20.5, 93.0, 180, c); cap(20.5, 100.6, 0, "+3V3")
part("U18", TS16, "TCA9534PW", 20.5, 109.0, 180,
     {1: "GND", 2: "GND", 3: "GND", 4: "LED_CF", 5: "LED_ATT", 6: "/TEST_S", 7: "IN1", 8: "GND", 9: "IN2", 10: "IN3", 11: "EF_FLT", 14: "SCL", 15: "SDA", 16: "+3V3"}); cap(20.5, 113.7, 0, "+3V3")
part("U19", "Package_SO:MSOP-10_3x3mm_P0.5mm", "ADS1115", 20.5, 120.5, 180, {1: "GND", 3: "GND", 4: "ADC5", 5: "ADC12", 6: "ADCN12", 7: "ADC3", 8: "+3V3", 9: "SDA", 10: "SCL"}); cap(20.5, 124.0, 0, "+3V3")
part("U20", "Package_SO:SOIC-8_3.9x4.9mm_P1.27mm", "LM75B", 74.0, 102.0, 0, {1: "SDA", 2: "SCL", 4: "GND", 5: "GND", 6: "GND", 7: "GND", 8: "+3V3"}); cap(74.0, 106.5, 0, "+3V3")
for i, (a, b, v) in enumerate((("ADC5", "GND", "10k"), ("+12V_X", "ADC12", "100k"), ("ADC12", "GND", "15k"), ("-12V_X", "ADCN12", "100k"), ("ADCN12", "+3V3", "15k"))):
    res(v, 8.0, 88.0 + 1.9 * i, 0, a, b)
res("10k", 61.0, 54.0, 0, "+5V", "ADC5"); res("1k", 77.0, 56.5, 0, "+3V3_F", "ADC3")
for i, n in enumerate(("ADC5", "ADC12", "ADCN12", "ADC3")):
    cap(8.0, 100.0 + 1.9 * i, 0, n)
H4 = "Connector_PinHeader_2.54mm:PinHeader_1x04_P2.54mm_Vertical"
part("J8", H4, "I2C 3.3 V", 4.5, 109.0, 0, {1: "GND", 2: "+3V3", 3: "SDA", 4: "SCL"})
part("J9", H4, "inputs, 5 V tolerant", 4.5, 121.0, 0, {1: "GND", 2: "IN1_J", 3: "IN2_J", 4: "IN3_J"})
part("J6", "Connector_PinHeader_2.54mm:PinHeader_1x03_P2.54mm_Vertical", "console", 4.5, 133.0, 0, {1: "GND", 2: "TXD_J", 3: "RXD_J"})
for i in range(3):
    res("1k", 10.5, 122.0 + 1.9 * i, 180, f"IN{i + 1}", f"IN{i + 1}_J"); res("100k", 14.5, 122.0 + 1.9 * i, 0, f"IN{i + 1}", "GND")
res("100", 10.5, 134.0, 180, "TXD", "TXD_J"); res("100", 10.5, 136.0, 180, "RXD", "RXD_J")
part("SW1", "Button_Switch_THT:SW_Tactile_SPST_Angled_PTS645Vx39-2LFS", "boot", 25.3, 152.5, 0, {1: "BOOT", 2: "GND"}); res("10k", 42.5, 92.0, 0, "+3V3_PI", "BOOT"); cap(25.0, 148.0, 0, "BOOT")
for i, (n, o, z, y) in enumerate((("LED_RDY", "6.35", "8.2", 152.5), ("LED_CF", "3.81", "4.9", 155.1), ("LED_ATT", "1.27", "1.6", 157.7))):      # one above the other
    part(f"LD{i + 1}", f"LED_THT:LED_D1.8mm_W1.8mm_H2.4mm_Horizontal_O{o}mm_Z{z}mm", ("green", "yellow", "red")[i], 91.5, y, 0, {1: n, 2: n + "_A"})
    res("470", 92.0, 139.5 + 1.9 * i, 0, "+3V3", n + "_A")
for i, (u, y) in enumerate(((4.0, 14.0), (149.0, 4.0), (229.0, 148.0))):
    part(f"FID{i + 1}", "Fiducial:Fiducial_1mm_Mask2mm", "fiducial", u, y, 0, {}, bom=False)

# ---------------------------------------------------------------------------------------------------- planes
def zone(name, layers, pts, prio=0, clearance=0.2, solid=False):
    z = pcbnew.ZONE(board)
    ls = pcbnew.LSET()
    for l in layers:
        ls.addLayer(l)
    z.SetLayerSet(ls)
    z.SetNet(net(name))
    o = z.Outline(); o.NewOutline()
    for p in pts:
        o.Append(V(*p))
    z.SetAssignedPriority(prio); z.SetLocalClearance(MM(clearance)); z.SetMinThickness(MM(0.2))
    z.SetThermalReliefGap(MM(0.25)); z.SetThermalReliefSpokeWidth(MM(0.35)); z.SetPadConnection(pcbnew.ZONE_CONNECTION_FULL if solid else pcbnew.ZONE_CONNECTION_THERMAL)
    z.SetIslandRemovalMode(pcbnew.ISLAND_REMOVAL_MODE_ALWAYS)
    z.SetZoneName(name)
    board.Add(z)
    return z


e = 0.5
inner = [(e, e), (W - e, e), (W - e, H - STRIP + e), (STRIP_W - e, H - STRIP + e), (STRIP_W - e, H - e), (CUT[1] + e, H - e), (CUT[1] + e, H - CUT[2] - e), (CUT[0] - e, H - CUT[2] - e), (CUT[0] - e, H - e), (e, H - e)]
IN1, IN2 = pcbnew.In1_Cu, pcbnew.In2_Cu
zone("GND", [IN1], inner)
main3 = zone("+3V3", [IN2], inner)
islands = []
islands.append(zone("+5V_X", [IN2], [(34.0, e), (105.0, e), (105.0, 8.0), (74.0, 8.0), (74.0, 20.5), (50.5, 20.5), (50.5, 32.2), (39.0, 32.2), (39.0, 23.5), (34.0, 23.5)], 3))
islands.append(zone("+5V", [IN2], [(39.0, 32.8), (54.0, 32.8), (54.0, 41.5), (64.0, 41.5), (64.0, 56.0), (56.5, 56.0), (56.5, 66.5), (46.0, 66.5), (46.0, 70.2), (39.0, 70.2)], 3))
islands.append(zone("+5V_PI", [IN2], [(31.5, 70.8), (50.0, 70.8), (50.0, 78.5), (35.2, 78.5), (35.2, 84.5), (31.5, 84.5)], 4))
islands.append(zone("+3V3_F", [IN2], [(73.5, 48.0), (119.5, 48.0), (119.5, 100.5), (94.5, 100.5), (94.5, 78.5), (88.5, 58.0), (73.5, 58.0)], 2))
islands.append(zone("+3V3_PI", [IN2], [(35.5, 78.8), (89.5, 78.8), (89.5, 59.0), (100.0, 59.0), (100.0, 73.0), (95.0, 73.0), (95.0, 96.0), (40.0, 96.0), (40.0, 102.0), (35.5, 102.0)], 5))

F = pcbnew.F_Cu
zone("+5V_X", [F], [(41.0, 24.8), (46.0, 24.8), (46.0, 28.5), (44.1, 28.5), (44.1, 31.4), (41.0, 31.4)], 5, 0.15, True)
zone("+5V", [F], [(41.0, 32.6), (44.1, 32.6), (44.1, 37.5), (49.0, 37.5), (49.0, 66.5), (41.0, 66.5)], 5, 0.15, True)
for a, b in (((61.85, 48.0), (68.15, 48.0)), ((68.15, 48.0), (73.5, 48.0)), ((71.5, 48.0), (71.5, 46.95)), ((73.5, 46.0), (73.5, 50.0))):
    t = pcbnew.PCB_TRACK(board)
    t.SetStart(V(*a)); t.SetEnd(V(*b)); t.SetWidth(MM(1.0)); t.SetLayer(F); t.SetNet(net("+3V3_R")); t.SetLocked(True)
    board.Add(t)
zone("+3V3_R", [F], [(66.5, 44.5), (74.7, 44.5), (74.7, 51.5), (66.5, 51.5)], 5, 0.15, True)
for z in islands:                                            # planes do not overlap, so that the router sees what the filler will make
    o = pcbnew.SHAPE_POLY_SET(z.Outline())
    o.Inflate(MM(0.25), pcbnew.CORNER_STRATEGY_CHAMFER_ALL_CORNERS, MM(0.01))
    main3.Outline().BooleanSubtract(o)
    if z is islands[-1]:
        islands[-2].Outline().BooleanSubtract(o)
main3.Outline().Fracture()
board.SetLayerType(IN1, pcbnew.LT_POWER)
board.SetLayerType(IN2, pcbnew.LT_POWER)

# ---------------------------------------------------------------------------------------------------- from the pads to the planes
# Every pad of a plane gets its own hole, as near as possible; power pins of the chips inwards, under the chip, so that the outside
# stays free for the signals. The router gets these holes as fixed.
VIA, DRILL, GAP = 0.55, 0.3, 0.16
pads = []                                                    # (u, y, half width, half height, net, is round hole)
for f in board.GetFootprints():
    for p in f.Pads():
        bb = p.GetBoundingBox()
        c0 = bb.GetCenter()
        half = [pcbnew.ToMM(bb.GetWidth()) / 2, pcbnew.ToMM(bb.GetHeight()) / 2]
        if p.GetAttribute() == pcbnew.PAD_ATTRIB_NPTH:
            half = [half[0] + 0.1, half[1] + 0.1]
        pads.append((pcbnew.ToMM(c0.x) - OX, pcbnew.ToMM(c0.y) - OY, half[0], half[1], p.GetNetname()))
plane_of = {"GND": None}
for z in [main3] + islands:
    plane_of[z.GetNetname()] = z
vias, segs, failed = [], [((61.85, 48.0), (73.5, 48.0), 1.0, "+3V3_R"), ((73.5, 46.0), (73.5, 50.0), 1.0, "+3V3_R")], []


def box_dist(u, y, b):
    return math.hypot(max(abs(u - b[0]) - b[2], 0), max(abs(y - b[1]) - b[3], 0))


def seg_dist(u, y, s):
    (x1, y1), (x2, y2) = s[0], s[1]
    l2 = (x2 - x1) ** 2 + (y2 - y1) ** 2
    t = max(0, min(1, ((u - x1) * (x2 - x1) + (y - y1) * (y2 - y1)) / l2)) if l2 else 0
    return math.hypot(u - x1 - t * (x2 - x1), y - y1 - t * (y2 - y1))


def via_ok(u, y, n):
    if not (0.8 < u < W - 0.8 or y > H - STRIP + 0.8) or not 0.8 < y < H - 0.8 or (CUT[0] - 0.8 < u < CUT[1] + 0.8 and y > H - CUT[2] - 0.8):
        return False
    z = plane_of[n]
    if z is not None:
        for du, dy in ((-0.5, 0), (0.5, 0), (0, -0.5), (0, 0.5)):
            if not z.Outline().Contains(V(u + du, y + dy)):
                return False
    if any(abs(b[0] - u) < 12 and box_dist(u, y, b) < VIA / 2 + (GAP if b[4] != n else 0.1) for b in pads):
        return False
    if any(math.hypot(u - v[0], y - v[1]) < (VIA + GAP if v[2] != n else 0.6) for v in vias):
        return False
    return all(s[3] == n or seg_dist(u, y, s) > VIA / 2 + s[2] / 2 + GAP for s in segs)


def seg_ok(a, b, w, n):
    steps = max(2, int(math.hypot(a[0] - b[0], a[1] - b[1]) / 0.08))
    for i in range(steps + 1):
        u, y = a[0] + (b[0] - a[0]) * i / steps, a[1] + (b[1] - a[1]) * i / steps
        if any(q[4] != n and abs(q[0] - u) < 12 and box_dist(u, y, q) < w / 2 + GAP for q in pads):
            return False
        if any(v[2] != n and math.hypot(u - v[0], y - v[1]) < w / 2 + VIA / 2 + GAP for v in vias):
            return False
        if any(s[3] != n and seg_dist(u, y, s) < w / 2 + s[2] / 2 + GAP for s in segs):
            return False
    return True


def add_via(u, y, n):
    v = pcbnew.PCB_VIA(board)
    v.SetPosition(V(u, y)); v.SetWidth(MM(VIA)); v.SetDrill(MM(DRILL)); v.SetNet(net(n)); v.SetLocked(True)
    board.Add(v)
    vias.append((u, y, n))


def fanout(f, p, count=1):
    n = p.GetNetname()
    pos = p.GetPosition()
    u, y = pcbnew.ToMM(pos.x) - OX, pcbnew.ToMM(pos.y) - OY
    c0 = f.GetPosition()
    du, dy = pcbnew.ToMM(c0.x) - OX - u, pcbnew.ToMM(c0.y) - OY - y
    chip = len(f.Pads()) > 8
    bb = p.GetBoundingBox()
    hw, hh = pcbnew.ToMM(bb.GetWidth()) / 2, pcbnew.ToMM(bb.GetHeight()) / 2
    w = 0.25 if min(hw, hh) < 0.2 else 0.3 if min(hw, hh) < 0.5 else 0.5
    cand = []
    for r in [i * 0.1 for i in range(4, 45)]:
        for k in range(16):
            a = math.pi * k / 8
            e, g = r * math.cos(a), r * math.sin(a)
            straight = 0 if k % 4 == 0 else 0.25
            inward = (e * du + g * dy) / (r * (math.hypot(du, dy) or 1))
            cand.append((r + straight + (-1.2 if chip else 0.6) * inward, e, g))
    done = 0
    for _, e, g in sorted(cand):
        if via_ok(u + e, y + g, n) and seg_ok((u, y), (u + e, y + g), w, n):
            add_via(u + e, y + g, n)
            t = pcbnew.PCB_TRACK(board)
            t.SetStart(V(u, y)); t.SetEnd(V(u + e, y + g)); t.SetWidth(MM(w)); t.SetLayer(pcbnew.F_Cu); t.SetNet(net(n)); t.SetLocked(True)
            board.Add(t)
            segs.append(((u, y), (u + e, y + g), w, n))
            done += 1
            if done == count:
                return
    failed.append(f"{f.GetReference()}.{p.GetNumber()} {n}")


MANY = {"U15": 2, "D1": 4, "C59": 4, "C60": 4, "C61": 4, "R901": 4, "R902": 4, "R903": 4, "R904": 4, "U16": 3}
for f in sorted(board.GetFootprints(), key=lambda f: -len(f.Pads())):
    for p in f.Pads():
        if p.GetAttribute() == pcbnew.PAD_ATTRIB_SMD and p.GetNetname() in plane_of and p.GetNumber():
            fanout(f, p, MANY.get(f.GetReference(), 1))
for u, y, n in [(41.6, 29.2 + 0.8 * i, "+5V_X") for i in range(3)] + [(41.6, 34.0 + 0.8 * i, "+5V") for i in range(3)] + [(44.3, 32.0, "GND")]:
    add_via(u, y, n)                                         # the way of the 5 V through the fuse
add_via(15.0, 72.0, "GND")
failed = [n for n in failed if not n.startswith(("U15", "BT1"))]
print(len(vias), "holes to the planes; without one:", failed)

# ---------------------------------------------------------------------------------------------------- rules and output
single = [n for n, p in used.items() if len(p) == 1]
print(len(parts), "parts,", len(nets), "nets,", sum(len(p) for p in used.values()), "connected pads; nets with one pad:", single)
out_file = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "card-trial.kicad_pcb")
pcbnew.SaveBoard(out_file, board)
CLASS = {"clearance": 0.15, "track_width": 0.15, "via_diameter": 0.55, "via_drill": 0.3, "priority": 2147483647, "name": "Default",
         "microvia_diameter": 0.3, "microvia_drill": 0.1, "diff_pair_width": 0.15, "diff_pair_gap": 0.2, "diff_pair_via_gap": 0.25}
POWER = dict(CLASS, name="Power", track_width=0.3, priority=0)
project = {"meta": {"filename": os.path.basename(out_file)[:-10] + ".kicad_pro", "version": 3},
           "board": {"design_settings": {"meta": {"version": 2}, "rules": {
               "min_clearance": 0.13, "min_track_width": 0.13, "min_via_diameter": 0.5, "min_through_hole_diameter": 0.3, "min_via_annular_width": 0.1,
               "min_copper_edge_clearance": 0.3, "min_hole_clearance": 0.2, "min_hole_to_hole": 0.25, "solder_mask_to_copper_clearance": 0.0}}},
           "net_settings": {"meta": {"version": 5}, "classes": [CLASS, POWER],
                            "netclass_patterns": [{"netclass": "Power", "pattern": n} for n in nets if n[0] in "+-" or n == "GND"]}}
with open(out_file[:-10] + ".kicad_pro", "w") as f:
    json.dump(project, f, indent=1)
