"""Placement plan of the ZVE K2771: chips, wire-wrap pins, coordinates and signals.

Usage: python3 tools/gen_placement_plan.py [out.pdf]    (default: docs/K2771_placement_plan.pdf)
Needs: reportlab, numpy, Pillow, DejaVu fonts.

Sources: netlist/*.net.txt (types, signals), kicad/*.kicad_sch (D numbers, pages), sim/jumpers_K2771.10.txt, photos in pics/.
The position codes are PCB coordinates, see schematics/K2771.10/analysis/chip-placement.md. In this file a position is
(h, v) in units of 1.27 mm: h from the right edge to the left, v from the X1/X2 edge down, seen from the component side.
"""
import glob
import io
import os
import re
import sys

import numpy as np
from PIL import Image
from reportlab.lib.colors import HexColor as C, black, white
from reportlab.lib.pagesizes import A4, landscape
from reportlab.lib.units import mm
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

from gen_kicad import LOOP_JUMPERS
from parts import PARTS

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
OUT = sys.argv[1] if len(sys.argv) > 1 else R + 'docs/K2771_placement_plan.pdf'
for _n, _f in (('S', 'DejaVuSans'), ('B', 'DejaVuSans-Bold'), ('M', 'DejaVuSansMono'), ('MB', 'DejaVuSansMono-Bold')):
    pdfmetrics.registerFont(TTFont(_n, f'/usr/share/fonts/truetype/dejavu/{_f}.ttf'))

# ---- photos
# Board position -> photo pixel (x, y), cubic polynomial, fitted to the chip pads. Terms: see terms().
MAP_BACK = [
    [451.273, 122.595],
    [1723.925, -18.269],
    [22.938, 1036.783],
    [2.939, 20.47],
    [-24.3, -10.613],
    [-10.782, -19.949],
    [14.202, 4.117],
    [-9.854, -7.891],
    [5.229, 6.494],
    [1.303, 0.748]]
MAP_FRONT = [
    [3207.124, 33.517],
    [-1525.648, -2.481],
    [-1.499, 891.137],
    [-44.085, -1.883],
    [34.948, 1.532],
    [38.189, 4.309],
    [-19.963, 1.905],
    [28.505, 3.821],
    [-21.51, -5.251],
    [-5.246, 5.735]]
PX = 14  # pixels per unit in the rectified photo


def terms(h, v):
    h, v = h / 100, v / 60
    return np.stack([np.ones_like(h), h, v, h * v, h * h, v * v, h**3, h * h * v, h * v * v, v**3], -1)


def rectify(name, coeff, mirror):
    """Photo on the board grid, h -6..184 and v -4..128; mirror=True for the component side."""
    a = np.asarray(Image.open(R + 'pics/' + name).convert('RGB'))
    h, v = np.meshgrid(np.arange(-6 * PX, 184 * PX) / PX, np.arange(-4 * PX, 128 * PX) / PX)
    p = terms(h, v) @ np.array(coeff)
    x, y = np.clip(p[..., 0], 0, a.shape[1] - 1.001), np.clip(p[..., 1], 0, a.shape[0] - 1.001)
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = (x - xi)[..., None], (y - yi)[..., None]
    o = (a[yi, xi] * (1 - fx) + a[yi, xi + 1] * fx) * (1 - fy) + (a[yi + 1, xi] * (1 - fx) + a[yi + 1, xi + 1] * fx) * fy
    o = o.astype(np.uint8)
    return Image.fromarray(o[:, ::-1] if mirror else o)


# ---- parts and positions
def dec(s):
    # two letters -> number, base 24, A = 0
    return (ord(s[0]) - 65) * 24 + ord(s[1]) - 65


def enc(n): return chr(65 + n // 24) + chr(65 + n % 24)


types = {}
for i in (1, 2, 3):
    for l in open(R + f'schematics/K2771.10/kicad/netlist/sheet{i}.net.txt'):
        m = re.match(r'^(\S+)\s+(\S+)\s*\|', l)
        if m:
            types[m[1]] = m[2]


def ics():
    """position code -> (Robotron type, pins, notch: L = left, R = right, T = top)"""
    out = {}
    for c, t in types.items():
        if t in ('CONN', 'PIN', 'R', 'C', 'D', 'Y', 'Q', 'SW', 'W3') or t.startswith('R') or t == 'V4':
            continue
        code = c[:4]
        if 'x' in code:
            continue
        n = PARTS[t][1]
        o = 'T' if code.endswith('CL') else ('R' if code.endswith('DS') else 'L')
        out[code] = (t, n, o)
    return out


def pins(code, n, o):
    """pin -> (h, v) on the 2.54 mm grid"""
    h, v = dec(code[:2]), dec(code[2:])
    w = 12 if n in (24, 28, 40) else 6
    k = n // 2
    P = {}
    for i in range(k):
        if o == 'L':
            P[i + 1] = (h + 2 * (k - 1) - 2 * i, v + w)
            P[n - i] = (h + 2 * (k - 1) - 2 * i, v)
        if o == 'R':
            P[i + 1] = (h + 2 * i, v)
            P[n - i] = (h + 2 * i, v + w)
        if o == 'T':
            P[i + 1] = (h + w, v + 2 * i)
            P[n - i] = (h, v + 2 * i)
    return P


# pitch of the 2.5 mm chips in units; OFF = measured offset of the first pin
q = 2.5 / 1.27
IC = ics()
IC.pop('EDDS')
IC['EODS'] = ('Q337', 40, 'R')
IC['DLDS'] = ('Q335', 24, 'R')
IC['CFDS'] = ('Q334', 28, 'R')
# position code -> name in the netlist
NET = {'EODS': 'EDDS', 'DLDS': 'DxDS_PIT', 'CFDS': 'CxDS_USART', 'GHDS': 'GHDS_PIC'}
OFF = {'GJDI': -.5, 'FLDI': -.2, 'EODI': -.8, 'GHDS': -.4, 'EODS': -.8, 'DLDS': -.2, 'CFDS': -.2}
METRIC = set(OFF) | {'AHDS', 'CGCL', 'BOCL', 'AWCL', 'AHCL'}


def chip_pins(c):
    """pin -> (h, v) as measured on the board"""
    t, n, o = IC[c]
    P = pins(c, n, o)
    if c not in METRIC:
        return P
    h, v = dec(c[:2]), dec(c[2:])
    k = q / 2
    f = OFF.get(c, 0)
    if o == 'T':
        return {p: (x, v + (y - v) * k) for p, (x, y) in P.items()}
    return {p: (h + f + (x - h) * k, y) for p, (x, y) in P.items()}


# wire-wrap pins
X = {}
for i in range(1, 49):
    if i != 47:
        X['X8%02d' % i] = (175 + 2 * ((i - 1) // 16), 10 + 2 * ((i - 1) % 16))
for i in range(1, 34):
    X['X9%02d' % i] = (175 + 2 * ((i - 1) // 11), 56 + 2 * ((i - 1) % 11))
def at(s): return (dec(s[:2]), dec(s[2:]))


X['BKEJ'] = at('BLEK')
for first, codes in ((701, 'BNEK BNEQ BPEK BPEQ BPES BREK BREQ BRES BXEK BXEQ BXES CBEK CBEQ CBES'),
                     (715, 'CECC CECE CGCC CGCE CICC CWDF CWDH DADF DADH DEDF DEDH ELBG ELBM ELBO'),
                     (729, 'FGES FIES FKES FMES FJCO FLCM FLCO FJCU FJCW FLCU FLCW GJBE GJBG GJBK GJBM GJBO')):
    for i, code in enumerate(codes.split()):
        X['X%d' % (first + i)] = at(code)
# resistor networks: designator, number of pins
SIL = {'CKCH': ('R101', 10), 'DIAU': ('R102', 10), 'GPES': ('R103', 10), 'GLAW': ('R2', 8), 'GPEV': ('R3', 8)}
nets = {}
for i in (1, 2, 3):
    for l in open(R + f'schematics/K2771.10/kicad/netlist/sheet{i}.net.txt'):
        m = re.match(r'^(\S+)\s+(\S+)\s*\|(.*)', l)
        if m:
            for p, n in re.findall(r'(\S+?)=(\S+)', m[3]):
                nets.setdefault(m[1], {})[p] = n

# ---- drawing
W, H = landscape(A4)
cv = canvas.Canvas(OUT, pagesize=(W, H), invariant=1)
cv.setTitle('ZVE K2771: Placement Plan and Coordinate Reference')
cv.setAuthor('ZVE-K2771 project')
U = 1.27 * mm
PAGE = dict(clock=2, cpu=3, address=4, databus=5, control=6, cycle=7, decoder=8, eprom=9,
            timer=10, serial=11, parallel=12, interrupt=13, inta=14, connectors=15, supply=16)
DN = {}
PG = {}
for f in glob.glob(R + 'schematics/K2771.10/kicad/*.kicad_sch'):
    nm = f.split('/')[-1][:-10]
    if nm not in PAGE:
        continue
    for b in open(f).read().split('(symbol (lib_id')[1:]:
        ps = dict(re.findall(r'\(property "([^"]+)" "([^"]*)"', b))
        r = ps.get('Reference', '')
        p = ps.get('Position')
        if re.match(r'D\d+', r) and p:
            DN[p] = re.match(r'D\d+', r)[0]
            PG.setdefault(p, set()).add(PAGE[nm])
        if re.match(r'(X\d\d\d|BKEJ)$', r):
            PG.setdefault(r, set()).add(PAGE[nm])


def key(c): return NET.get(c, c)


def dn(c):
    k = key(c)
    for x in (k, k.split('_')[0], k.replace('_', ' ')):
        if x in DN:
            return DN[x], PG[x]
    for x in DN:
        if x[-2:] == 'DS' and c in ('DLDS', 'CFDS') and x[0] == c[0]:
            return DN[x], PG[x]
    raise KeyError(c, sorted(DN))


CH = {
    'T504': '74LS04',
    'T574': '74LS74',
    'K123': '74LS123',
    'T304': '74S04',
    'T308': '74S08',
    'T500': '74LS00',
    'T138': '7438',
    'T520': '74LS20',
    'K175': '74LS175',
    'T302': '74S02',
    'T510': '74LS10',
    'N140': '74S140',
    'T502': '74LS02',
    'T508': '74LS08',
    'K193': '74LS193',
    'U284': '8284A',
    'T330': '74S30',
    'T551': '74LS51',
    'Y622': '74S571',
    'U226': '8226',
    'U287': '8287',
    'M125': '74125',
    'T123': '7423',
    'U286': '8286',
    'U282': '8282',
    'Q212': '2764',
    'U288': '8288',
    'U289': '8289',
    'M155': '74155',
    'Q340': '8259A',
    'Q337': '8255A',
    'Q335': '8253',
    'Q334': '8251A',
    'Q330': '8086',
    'P450': '75450'}
FN = {
    'T504': '6 inverters',
    'T574': '2 D flip-flops',
    'K123': '2 one-shots',
    'T304': '6 inverters',
    'T308': '4 AND',
    'T500': '4 NAND',
    'T138': '4 NAND, open collector',
    'T520': '2 NAND, 4 inputs',
    'K175': '4 D flip-flops, wait states',
    'T302': '4 NOR',
    'T510': '3 NAND, 3 inputs',
    'N140': '2 NAND line drivers',
    'T502': '4 NOR',
    'T508': '4 AND',
    'K193': 'counter, clock divider',
    'T330': 'NAND, 8 inputs',
    'T551': 'AND-OR-invert',
    'M125': '4 tri-state buffers',
    'T123': '2 NOR, 4 inputs',
    'U282': 'address latch',
    'U226': 'address driver, system bus',
    'Y622': 'PROM, memory decoder',
    'M155': 'I/O decoder (/CS)',
    'P450': 'current loop driver'}
SP = {
    'DLAW': 'bus clock, 9.832 MHz',
    'DLBG': 'CPU clock, 14.7456 MHz',
    'GNBG': 'READY flip-flops',
    'FNCG': 'INTA flip-flop',
    'GLBO': 'bus time-out',
    'CIBG': 'address driver, system bus',
    'BGBO': 'address driver, system bus',
    'BGAO': 'data driver, system bus',
    'AEAO': 'data driver, byte swap',
    'AEAW': 'data driver, system bus',
    'BGAW': 'data driver, local bus',
    'AEBG': 'data driver, local bus',
    'FKEK': 'printer data (X5)',
    'CGCL': 'EPROM Q262, DB0–7',
    'BOCL': 'EPROM Q261, DB0–7',
    'AWCL': 'EPROM Q260, DB8–F',
    'AHCL': 'EPROM Q259, DB8–F',
    'GJDI': 'bus controller, system (SBC)',
    'EODI': 'bus controller, local (LBC)',
    'FLDI': 'bus arbiter',
    'GHDS': 'interrupt controller (PIC)',
    'EODS': 'parallel port (PPI)',
    'DLDS': 'timer (PIT)',
    'CFDS': 'serial port (USART)',
    'AHDS': 'CPU'}
COL = {
    'T': '#e6e9ee',
    'K': '#dfe8f6',
    'N': '#e6e9ee',
    'M': '#e6e9ee',
    'P': '#f7e6d3',
    'U': '#dcefe0',
    'Q': '#f6e3e3',
    'Y': '#f6e3e3'}
RED = C('#c62828')
BLU = C('#1a4f9c')
GRY = C('#666666')


def T(x, y, s, f='S', z=8, c=black, a='l'):
    cv.setFillColor(c)
    cv.setFont(f, z)
    {'l': cv.drawString, 'c': cv.drawCentredString, 'r': cv.drawRightString}[a](x, y, s)


pg = [0]


def head(t, sub=''):
    pg[0] += 1
    T(12 * mm, H - 11 * mm, t, 'B', 13)
    T(12 * mm, H - 15.5 * mm, sub, 'S', 7.5, GRY)
    T(W - 12 * mm, 5 * mm, f'Page {pg[0]}', 'S', 7, GRY, 'r')
    T(12 * mm, 5 * mm, 'ZVE K2771.10 / .30 / .50, same circuit board', 'S', 7, GRY)


def para(x, y, s, w, z=8.8, ld=12.2, f='S'):
    for ln in s.split('\n'):
        cur = ''
        for wd in ln.split(' '):
            if pdfmetrics.stringWidth(cur + ' ' + wd, f, z) > w and cur:
                T(x, y, cur, f, z)
                y -= ld
                cur = wd
            else:
                cur = (cur + ' ' + wd).strip()
        T(x, y, cur, f, z)
        y -= ld
    return y
# --- board drawing. mir: solder side


class B:
    def __init__(s, ox, oy, u=U, mir=False): s.ox, s.oy, s.u, s.mir = ox, oy, u, mir
    def X(s, h): return s.ox + ((h + 1) if s.mir else (183 - h)) * s.u
    def Y(s, v): return s.oy + (126 - v) * s.u

    def scale(s, edge=True):
        u = s.u
        for h in range(0, 183):
            if h % 2:
                continue
            L = 2.2 if h % 24 == 0 else (1.4 if h % 6 == 0 else .7)
            cv.setLineWidth(.7 if h % 24 == 0 else .35)
            cv.setStrokeColor(BLU)
            for y0, d in ((s.Y(0) + .4 * mm, 1), (s.Y(126) - .4 * mm, -1)):
                cv.line(s.X(h), y0, s.X(h), y0 + d * L * mm * .8)
            if h % 6 == 0:
                for y in (s.Y(0) + 2.7 * mm, s.Y(126) - 4.4 * mm):
                    T(s.X(h), y, enc(h), 'B' if h % 24 == 0 else 'S', 6.2 if h % 24 == 0 else 5, BLU, 'c')
        xl, xr = min(s.X(-1), s.X(183)), max(s.X(-1), s.X(183))
        for v in range(0, 127, 2):
            L = 2.2 if v % 24 == 0 else (1.4 if v % 6 == 0 else .7)
            cv.setLineWidth(.7 if v % 24 == 0 else .35)
            cv.setStrokeColor(BLU)
            for x0, d in ((xl - .4 * mm, -1), (xr + .4 * mm, 1)):
                cv.line(x0, s.Y(v), x0 + d * L * mm * .8, s.Y(v))
            if v % 6 == 0:
                T(xl - 2.7 * mm, s.Y(v) - 1.8, enc(v), 'B' if v % 24 == 0 else 'S', 6.2 if v % 24 == 0 else 5, BLU, 'r')
                T(xr + 2.7 * mm, s.Y(v) - 1.8, enc(v), 'B' if v % 24 == 0 else 'S', 6.2 if v % 24 == 0 else 5, BLU)

    def rect(s, h0, v0, h1, v1, **k):
        x0, x1 = sorted((s.X(h0), s.X(h1)))
        y0, y1 = sorted((s.Y(v0), s.Y(v1)))
        cv.rect(x0, y0, x1 - x0, y1 - y0, **k)
        return x0, y0, x1, y1

    def ic(s, c, text=True, fill=True, nums=True):
        t, n, o = IC[c]
        P = chip_pins(c)
        hs = [p[0] for p in P.values()]
        vs = [p[1] for p in P.values()]
        a, b, e, d = min(hs), max(hs), min(vs), max(vs)
        cv.setLineWidth(.6)
        cv.setStrokeColor(black)
        if o == 'T':
            bx = (a + .9, e - 1, b - .9, d + 1)
        else:
            bx = (a - 1, e + .9, b + 1, d - .9)
        if fill:
            cv.setFillColor(C(COL[t[0]]))
        x0, y0, x1, y1 = s.rect(*bx, fill=1 if fill else 0, stroke=1)
        r = 1.1 * s.u
        cv.setLineWidth(.5)
        # notch
        if fill:
            cv.setFillColor(white)
            if o == 'T':
                cv.wedge((x0 + x1) / 2 - r, y1 - r, (x0 + x1) / 2 + r, y1 + r, 180, 180, fill=1)
            else:
                left = (o == 'L') != s.mir
                xx = x0 if left else x1
                cv.wedge(xx - r, (y0 + y1) / 2 - r, xx + r, (y0 + y1) / 2 + r, -90 if left else 90, 180, fill=1)
        for p, (h, v) in P.items():
            cv.setFillColor(RED if p == 1 else (C('#888888') if fill else C('#ffffff')))
            cv.setStrokeColor(RED if p == 1 else black)
            cv.setLineWidth(.3)
            if p == 1:
                cv.rect(s.X(h) - .62 * s.u, s.Y(v) - .62 * s.u, 1.24 * s.u, 1.24 * s.u, fill=1)
            else:
                cv.circle(s.X(h), s.Y(v), .42 * s.u, fill=1 if fill else 0)
        if text:
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            if o == 'T':
                cv.saveState()
                cv.translate(cx, cy)
                cv.rotate(90)
                T(0, 1, c, 'MB', 8.5 if n > 16 else 6.5, a='c')
                T(0, -7 if n > 16 else -5.5, CH[t], 'S', 6 if n > 16 else 5, a='c')
                cv.restoreState()
            else:
                big = n >= 24
                T(cx, cy + (1.5 if big else .3), c, 'MB', 9.5 if big else 7.6, a='c')
                T(cx, cy - (8 if big else 5.6), CH[t], 'S', 7 if big else 5.4, a='c')

    def conn(s, name, h0, v0, h1, v1, note=''):
        cv.setFillColor(C('#f4f1e6'))
        cv.setStrokeColor(GRY)
        cv.setLineWidth(.6)
        x0, y0, x1, y1 = s.rect(h0, v0, h1, v1, fill=1, stroke=1)
        T((x0 + x1) / 2, (y0 + y1) / 2 - 3, name + note, 'B', 7.5, GRY, 'c')

    def board(s):
        cv.setStrokeColor(black)
        cv.setLineWidth(1)
        cv.setFillColor(white)
        s.rect(-.9, 0, 182.9, 126, fill=1, stroke=1)


CON = [('X1', 111, 0, 179, 9, ' system bus'), ('X2', 5, 0, 77, 9, ' ZPS'), ('X5', 111, 117.5, 155, 126, ' Centronics'),
       ('X4', 63, 117.5, 103, 126, ' front panel/test'), ('X3', 12, 117.5, 55, 126, ' IFSS')]


def sil(b, txt=True):
    for c, (r, n) in SIL.items():
        h, v = dec(c[:2]), dec(c[2:])
        cv.setFillColor(C('#fdf3cf'))
        cv.setStrokeColor(black)
        cv.setLineWidth(.5)
        x0, y0, x1, y1 = b.rect(h - 1, v - .8, h + 2 * (n - 1) + 1, v + .8, fill=1, stroke=1)
        if txt:
            T((x0 + x1) / 2, (y0 + y1) / 2 - 1.8, c + '  ' + r, 'MB', 5.2, a='c')


def wpins(b, lab=False):
    for x, (h, v) in X.items():
        cv.setFillColor(C('#e08a00'))
        cv.setStrokeColor(black)
        cv.setLineWidth(.25)
        cv.rect(b.X(h) - .6 * b.u, b.Y(v) - .6 * b.u, 1.2 * b.u, 1.2 * b.u, fill=1)


def misc(b):
    cv.setStrokeColor(black)
    cv.setLineWidth(.5)
    cv.setFillColor(C('#ececec'))
    x0, y0, x1, y1 = b.rect(80, 54.8, 84, 63.2, fill=1, stroke=1)
    cv.saveState()
    cv.translate((x0 + x1) / 2 + 2, (y0 + y1) / 2)
    cv.rotate(90)
    T(0, 0, 'S1 DJCI', 'MB', 5, a='c')
    cv.restoreState()
    for n, c, h0 in (('V101', 'ASEJ', 19), ('V102', 'B?EJ', 27)):
        cv.setFillColor(C('#e3dcef'))
        cv.setStrokeColor(black)
        x0, y0, x1, y1 = b.rect(h0 - 1.2, 106.9, h0 + 5.2, 111.1, fill=1, stroke=1)
        T((x0 + x1) / 2, (y0 + y1) / 2 + .5, c, 'MB', 5, a='c')
        T((x0 + x1) / 2, (y0 + y1) / 2 - 5, n, 'S', 4.6, a='c')
    for n, h0, h1 in (('9.832 MHz (V6)', 92, 99), ('14.7456 MHz (V5)', 81, 88)):
        cv.setFillColor(C('#ececec'))
        x0, y0, x1, y1 = b.rect(h0, 3, h1, 13, fill=1, stroke=1)
        a, c = n.split(' (')
        T((x0 + x1) / 2, (y0 + y1) / 2, a.split()[0], 'S', 4.3, a='c')
        T((x0 + x1) / 2, (y0 + y1) / 2 - 6, c[:-1], 'S', 4.6, a='c')


def codeof(p): return enc(round(p[0])) + enc(round(p[1]))


# ===== page 1
head('ZVE K2771: Placement Plan and Coordinate Reference',
     'CPU card of the Robotron A7100. Positions of the chips and wire-wrap pins, signals at all chip pins.')
x = 12 * mm
w = 128 * mm
y = H - 25 * mm


def sec(t, s, y): T(x, y, t, 'B', 9.5, BLU); return para(x, y - 13, s, w) - 6


def table(rows, y, col, lh=11.5, first='S'):
    # two columns, light lines between the rows
    for i, (a, b) in enumerate(rows):
        if i % 2 == 0:
            cv.setFillColor(C('#f2f5fa'))
            cv.rect(x, y - 3.2, w, lh, fill=1, stroke=0)
        T(x + 1.5 * mm, y, a, first, 7.8)
        T(x + col, y, b, 'S', 7.8)
        y -= lh
    return y - 7


y = sec('1. Scope', 'This document applies to the ZVE K2771.10, K2771.30 and K2771.50. All three use the same circuit board (type 031-0350).', y)
y = table([('Pages 2 to 4', 'component side (drawing and photo), solder side (photo)'),
           ('Page 5', 'list of the chips'),
           ('Pages 6 and 7', 'wire-wrap pins: position, coordinate, signal, factory jumpers'),
           ('Pages 8 and 9', 'signals at the chip pins')], y + 3, 30 * mm)
y = sec('2. Position code', 'The code of a chip is its position on the circuit board. GNCW consists of GN = horizontal and CW = vertical. The component side is the reference, with X1 and X2 at the top. The horizontal coordinate counts from right (CPU) to left, the vertical coordinate from top (X1, X2) to bottom.', y)
y = sec('3. Units', 'One unit is 1.27 mm, half the pin pitch. The two letters form a number with the base 24, A = 0 to X = 23.\nGN = 6 × 24 + 13 = 157 units from the right, CW = 2 × 24 + 22 = 70 units from the top.', y)
y = sec('4. Scale on the circuit board', 'The scale is printed on the right and on the lower edge, on both sides of the board. The line in “D|B” marks the start of a block (DA). The letters G, M and S follow at intervals of 6 units, with dots every 2 units.', y)
y = sec('5. Reference pin', 'The code refers to the upper right pin of the chip, seen from the component side. The number of this pin depends on the position of the notch, see the figures. Pin 1 is red and square in the plans.', y)
y = sec('6. Notation', 'Connection points are designated as follows:', y)
y = table([('GNCW.8', 'pin 8 of the chip GNCW'),
           ('X740', 'wire-wrap pin'),
           ('X2:A03', 'connector X2, row A, contact 03'),
           ('via GJBS, solder side', 'other point: coordinate and side of the board'),
           ('GNCW.8 – X2:A03', 'connection between two points')], y + 3, 45 * mm, first='M')
# figures right
rx = 150 * mm
T(rx, H - 25 * mm, 'Scale on the circuit board (right edge, rotated)', 'B', 8)
im = Image.open(R + 'pics/ZVE-K2771.10.JPG').convert('RGB').crop((3150, 1005, 3225, 1520)).rotate(90, expand=True)
iw = 135 * mm
ih = iw * im.height / im.width
iy = H - 27 * mm - ih
cv.drawImage(ImageReader(im), rx, iy, iw, ih)
f = iw / 515
for yy, lab in ((1024, 'CS'), (1116, 'DA'), (1208, 'DG'), (1302, 'DM'), (1397, 'DS'), (1489, 'EA')):
    xx = rx + (yy - 1005) * f
    cv.setStrokeColor(RED)
    cv.setLineWidth(.8)
    cv.line(xx, iy - 1, xx, iy - 7)
    T(xx, iy - 14, lab, 'MB', 8, RED, 'c')
T(rx, iy - 23, 'Red: vertical coordinate of the mark.', 'S', 7, GRY)
yy = iy - 36
T(rx, yy, 'Reference pin (blue circle), component side', 'B', 8)


class F(B):
    def X(s, h): return s.ox - h * s.u
    def Y(s, v): return s.oy - v * s.u


def fig(c, cx, cy, u, cap, cap2, lbl):
    h, v = dec(c[:2]), dec(c[2:])
    b = F(cx + h * u, cy + v * u, u)
    b.ic(c, False)
    P = chip_pins(c)
    t, n, o = IC[c]
    xs = [b.X(p[0]) for p in P.values()]
    ys = [b.Y(p[1]) for p in P.values()]
    T((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2 - 3, c, 'MB', 9, a='c') if o != 'T' else None
    for p in lbl:
        X0, Y0 = b.X(P[p][0]), b.Y(P[p][1])
        up = P[p][1] == min(q[1] for q in P.values())
        if o == 'T':
            T(X0 + (13 if P[p][0] == min(q[0] for q in P.values()) else -8), Y0 - 2.5, str(p), 'B',
              7, RED if p == 1 else black, 'l' if P[p][0] == min(q[0] for q in P.values()) else 'r')
        else:
            T(X0, Y0 + (14 if up else -13), str(p), 'B', 7, RED if p == 1 else black, 'c')
    X0, Y0 = max(xs), max(ys)
    cv.setStrokeColor(BLU)
    cv.setLineWidth(1.6)
    cv.circle(X0, Y0, 1.45 * u, fill=0)
    T((min(xs) + max(xs)) / 2, min(ys) - 21, cap, 'S', 7, a='c')
    T((min(xs) + max(xs)) / 2, min(ys) - 30, cap2, 'S', 7, a='c')


fig('GNCW', rx + 44 * mm, yy - 30, 8.2, 'Notch at the left: all other chips',
    'Reference pin = half the number of pins + 1', (1, 7, 8, 14))
fig('DLDS', rx + 126 * mm, yy - 30, 6.2, 'Notch at the right: large chips of row DS',
    '(CPU, PIC, PPI, PIT, USART). Reference pin 1', (1, 12, 13, 24))
yb = yy - 160
fig('CWCL', rx + 27 * mm, yb, 7, 'Notch at the top: PROM CWCL, EPROMs', 'Reference pin 16 or 28 (highest number)', (1, 8, 9, 16))
tx = rx + 62 * mm
T(tx, yb + 2, 'Rows and columns', 'B', 8)
yq = para(
    tx,
    yb -
    10,
    'The small chips are in the rows AO, AW, BG, BO, BW, CG, CO and CW. Below them are the rows CL (EPROMs, PROM), DI (8288, 8289, 74155), DS (large chips) and EK (interfaces).\nThe large chips, EPROMs, 8288 and 8289 have a pin pitch of 2.5 mm, not 2.54 mm. Some of their pins are up to about 1.5 units off the grid.',
    iw -
    62 *
    mm,
    7.6,
    10)
T(tx, yq - 4, 'Solder side', 'B', 8)
para(
    tx,
    yq -
    16,
    'The solder side appears mirrored: X1 is at the right, and the horizontal coordinate counts from left to right. The codes are the same. Page 4 shows this view.',
    iw -
    62 *
    mm,
    7.6,
    10)
cv.showPage()
# ===== page 2: 1:1
head(
    'Placement plan, component side',
    'Scale 1:1 when printed on A4 at 100 %. Red = pin 1, orange = wire-wrap pin, blue = coordinate scale. Capacitors and single resistors have no position code and are not shown.')
ox = (W - 184 * U) / 2
oy = 15 * mm
b = B(ox, oy)
b.board()
b.scale()
for c in CON:
    b.conn(*c)
sil(b)
wpins(b)
misc(b)
for c in IC:
    b.ic(c)
cv.showPage()
# ===== page 3 photo


def photo(src, title, sub, mir):
    head(title, sub)
    im, u = src, PX
    # image covers h -6..184, v -4..128
    H0, H1 = -1, 183
    if mir:
        im = im.crop(((H0 + 6) * u, 4 * u, (H1 + 6) * u, 130 * u))
    else:
        im = im.crop(((190 - (H1 + 6)) * u, 4 * u, (190 - (H0 + 6)) * u, 130 * u))
    bio = io.BytesIO()
    im.save(bio, 'JPEG', quality=86)
    bio.seek(0)
    b = B(ox, oy, U, mir)
    cv.drawImage(ImageReader(bio), ox, oy, 184 * U, 126 * U)
    b.scale()
    return b


b = photo(rectify('ZVE-K2771.10.JPG', MAP_FRONT, True), 'Photo of the component side with coordinates',
          'K2771.10, rectified to the coordinate grid. Tall parts and wires appear slightly shifted.', False)


def tag(cx, cy, s, rot=False, z=7.5):
    cv.saveState()
    cv.translate(cx, cy)
    if rot:
        cv.rotate(90)
    ww = pdfmetrics.stringWidth(s, 'MB', z) + 4
    cv.setFillColor(C('#ffee58'))
    cv.setStrokeColor(black)
    cv.setLineWidth(.3)
    cv.rect(-ww / 2, -z * .62, ww, z * 1.24, fill=1)
    T(0, -z * .35, s, 'MB', z, a='c')
    cv.restoreState()


for c in IC:
    P = chip_pins(c).values()
    cx = (min(p[0] for p in P) + max(p[0] for p in P)) / 2
    cy = (min(p[1] for p in P) + max(p[1] for p in P)) / 2
    tag(b.X(cx), b.Y(cy), c, IC[c][2] == 'T', 9 if IC[c][1] >= 24 else 7.2)
for n, h, v in (('X1', 145, 4), ('X2', 41, 4), ('X5', 133, 121), ('X4', 83, 120.5), ('X3', 33.5, 121),
                ('X8', 180, 24), ('X9', 180, 66), ('S1', 82, 59), ('V101', 21, 109), ('V102', 29, 109)):
    tag(b.X(h), b.Y(v), n, z=6)
cv.showPage()
b = photo(
    rectify(
        'ZVE-K2771.50_back.jpg',
        MAP_BACK,
        False),
    'Photo of the solder side with coordinates',
    'K2771.50, same circuit board, rectified to the coordinate grid. View of the solder side: X1 at the right, X2 at the left. Red square = pin 1, yellow outline = chip on the component side.',
    True)
for c in IC:
    P = chip_pins(c)
    hs = [p[0] for p in P.values()]
    vs = [p[1] for p in P.values()]
    cv.setStrokeColor(C('#ffee58'))
    cv.setLineWidth(.7)
    b.rect(min(hs) - 1.1, min(vs) - 1.1, max(hs) + 1.1, max(vs) + 1.1, fill=0, stroke=1)
    h, v = P[1]
    cv.setStrokeColor(C('#ff1744'))
    cv.setLineWidth(1.1)
    cv.rect(b.X(h) - .95 * U, b.Y(v) - .95 * U, 1.9 * U, 1.9 * U, fill=0)
    tag(b.X((min(hs) + max(hs)) / 2), b.Y((min(vs) + max(vs)) / 2), c, IC[c][2] == 'T', 9 if IC[c][1] >= 24 else 6.4)
for n, h, v in (('X8', 181, 24), ('X9', 181, 66), ('V101', 21, 109), ('V102', 29, 109)):
    tag(b.X(h), b.Y(v), n, z=5.5)
cv.showPage()
# ===== page 5 list
head(
    'List of the chips',
    '“D no.” and “Page” refer to the schematic K2771.10.pdf, “Robotron” is the type code in the original drawing. Schematic page 16 (supply, unused gates) is not listed.')
rows = [(c, CH[IC[c][0]], IC[c][0], *dn(c), SP.get(c, FN.get(IC[c][0], '')), codeof(chip_pins(c)[1])) for c in sorted(IC)]
cw = [0, 15, 31, 46, 55, 75, 119]
x0s = [12 * mm, 150 * mm]
top = H - 23 * mm
lh = 5.35 * mm
for k in range(2):
    x = x0s[k]
    cv.setFillColor(C('#dfe8f6'))
    cv.rect(x - 1 * mm, top - 1.4 * mm, 134 * mm, 5 * mm, fill=1, stroke=0)
    for t, o in zip(('Code', 'Chip', 'Robotron', 'D no.', 'Page', 'Function', 'Pin 1 at'), cw):
        T(x + o * mm, top, t, 'B', 7)
    for i, r in enumerate(rows[k * 31:(k + 1) * 31]):
        y = top - (i + 1) * lh
        if i % 2:
            cv.setFillColor(C('#f5f6f8'))
            cv.rect(x - 1 * mm, y - 1.6 * mm, 134 * mm, lh, fill=1, stroke=0)
        T(x, y, r[0] + ('*' if r[0] in ('EODS', 'DLDS', 'CFDS') else ''), 'MB', 7.6)
        for j, o in ((1, 15), (2, 31), (3, 46), (5, 75)):
            T(x + o * mm, y, r[j], 'S', 7)
        T(x + 55 * mm, y, ', '.join(map(str, sorted(r[4] - ({16} if len(r[4]) > 1 else set())))), 'S', 7)
        T(x + 119 * mm, y, r[6], 'M', 7)
y = 12.4 * mm
T(12 * mm, y, '* Code determined from the position on the circuit board. The schematic designates the 8255 as EDDS; the original drawing has no legible code for the 8253 and the 8251.', 'S', 7)
T(12 * mm, y - 9, 'Other parts: resistor networks CKCH (R101), DIAU (R102), GPES (R103), GLAW (R2), GPEV (R3). DIP switch S1 = DJCI. Optocouplers V101 = ASEJ, V102 = B?EJ (second letter not legible in the original drawing).', 'S', 7)
cv.showPage()
# ===== page 6 wire wrap
head('Wire-wrap pins: position', 'Enlarged details of the component side, X1/X2 at the top. The codes at the edges of the details are the coordinates.')


def det(title, x, y, h0, h1, v0, v1, u, ics=(), lab=True):
    # x,y = top left
    b = F(x + h1 * u, y + v0 * u, u)
    T(x, y + 15, title, 'B', 8)
    cv.setStrokeColor(GRY)
    cv.setLineWidth(.5)
    cv.setFillColor(white)
    cv.rect(x, y - (v1 - v0) * u, (h1 - h0) * u, (v1 - v0) * u, fill=1)
    cv.saveState()
    p = cv.beginPath()
    p.rect(x, y - (v1 - v0) * u, (h1 - h0) * u, (v1 - v0) * u)
    cv.clipPath(p, stroke=0)
    for c in ics:
        b.ic(c, False)
        P = chip_pins(c)
        hs = [max(h0, min(h1, q[0])) for q in P.values()]
        vs = [max(v0, min(v1, q[1])) for q in P.values()]
        if max(hs) - min(hs) > 4 and max(vs) - min(vs) > 2:
            T((b.X(max(hs)) + b.X(min(hs))) / 2, (b.Y(max(vs)) + b.Y(min(vs))) / 2 - 3, c, 'MB', 7, a='c')
    cv.restoreState()
    hh = set()
    vv = set()
    for n, (h, v) in X.items():
        if h0 <= h <= h1 and v0 <= v <= v1:
            hh.add(h)
            vv.add(v)
            cv.setFillColor(C('#ffd18a'))
            cv.setStrokeColor(black)
            cv.setLineWidth(.4)
            r = .92 * u
            cv.rect(b.X(h) - r, b.Y(v) - r, 2 * r, 2 * r, fill=1)
            T(b.X(h), b.Y(v) - 2.3, n[1:] if n != 'BKEJ' else 'BK', "B", min(6.6, u * 1.0), a='c')
    for h in hh:
        T(b.X(h), y + 3, enc(h), 'M', 6, BLU, 'c')
    for v in vv:
        T(x - 2, b.Y(v) - 2, enc(v), 'M', 6, BLU, 'r')
    return b


yt = H - 28 * mm
det('X8 (interrupts, bus)', 20 * mm, yt, 173.5, 180.5, 8.5, 41.5, 7.6)
det('X9 (port C, timer)', 20 * mm, yt - 33 * 7.6 - 26, 173.5, 180.5, 54.5, 77.5, 7.6)
det('X740–X744', 62 * mm, yt, 150, 164, 25, 42, 7.6, ('GNBG', 'GLBO'))
det('X726–X728', 112 * mm, yt, 98, 114, 27, 41, 7.6, ('ENBG', 'ENBO', 'DLBG'))
det('X715–X719', 164 * mm, yt, 46, 64, 46, 55, 7.6, ('BGBW', 'CMBW'))
det('X720–X725', 222 * mm, yt, 66, 79, 70, 82, 7.6, ('CWCL',))
det('X733–X739', 62 * mm, yt - 17 * 7.6 - 34, 125, 141, 54, 73, 7.6, ('FNCG', 'FNCO', 'FNCW'))
det('X701–X714, BKEJ (current loop X3)', 114 * mm, yt - 14 * 7.6 - 52, 33, 52, 104, 116.5, 9.5)
bb = det('X729–X732 (port B, below FKEK)', 186 * mm, yt - 14 * 7.6 - 52, 123, 136, 108, 116, 9.5, ('FKEK',))
b = F(114 * mm + 52 * 9.5, yt - 14 * 7.6 - 52 + 104 * 9.5, 9.5)
for h, n in ((43, 'W101'), (45, 'W102')):
    cv.setStrokeColor(GRY)
    cv.setLineWidth(2)
    cv.line(b.X(h), b.Y(112), b.X(h), b.Y(114))
    T(b.X(h), b.Y(110.6), n, 'S', 5, GRY, 'c')
tx = 114 * mm
ty = 54 * mm
T(tx, ty, 'Notes', 'B', 9, BLU)
para(tx, ty - 13, 'The pins are labelled without the X: 726 is X726, BK is BKEJ. X8 and X9 are at the left edge, pin 01 is at the upper right of each field.\nX8 has 16 rows of 3 pins, X847 does not exist. Figure 7-1 of the manual shows only 13 rows, which does not agree with the circuit board.\nThe positions of the solder link W103 and of the small parts without a code are not specified.\nFactory jumpers for the A7100: page 7.', 160 * mm)
cv.showPage()
# ===== page 7 pins table
head(
    'Wire-wrap pins: coordinate and signal',
    'Jumper to = factory jumper for the A7100 (manual, table 7-21). Names with n_, or N and a number, are nets without a signal name in the original drawing.')
J = {}
for a, b in LOOP_JUMPERS:
    J[a], J[b] = [b], [a]
for l in open(R + 'sim/jumpers_K2771.10.txt'):
    m = re.match(r'(X\d+)\s+(X\d+)\s', l)
    if m:
        J.setdefault(m[1], []).append(m[2])
        J.setdefault(m[2], []).append(m[1])
al = sorted((x for x in X if x != 'BKEJ')) + ['BKEJ']
n = 32
top = H - 23 * mm
lh = 5.25 * mm
for i, xn in enumerate(al):
    k, j = divmod(i, n)
    x = 12 * mm + k * 69 * mm
    y = top - (j + 1) * lh
    if j == 0:
        cv.setFillColor(C('#dfe8f6'))
        cv.rect(x - 1 * mm, top - 1.4 * mm, 67 * mm, 5 * mm, fill=1, stroke=0)
        for t, o in (('Pin', 0), ('Coord.', 11), ('Signal', 23), ('Jumper to', 50)):
            T(x + o * mm, top, t, 'B', 7)
    if j % 2:
        cv.setFillColor(C('#f5f6f8'))
        cv.rect(x - 1 * mm, y - 1.6 * mm, 67 * mm, lh, fill=1, stroke=0)
    T(x, y, xn, 'B', 7)
    T(x + 11 * mm, y, codeof(X[xn]), 'M', 7)
    T(x + 23 * mm, y, nets[xn]['1'], 'S', 6.6)
    T(x + 50 * mm, y, ', '.join(J.get(xn, [])), 'S', 6.4)
cv.showPage()
# ===== nets
cols = 6
cwid = (W - 24 * mm) / cols
state = {'c': cols, 'y': 0}


def newp():
    if pg[0] >= 8:
        cv.showPage()
    head(
        'Signals at the chip pins',
        'According to the schematic K2771.10.pdf. “–” or NC = not connected. Names with n_, or N and a number, are nets without a signal name in the original drawing.')
    state.update(c=0, y=H - 22 * mm)


for c in sorted(IC):
    t, n, o = IC[c]
    hh = (n / 2 + 1.75) * 7.6
    if state['c'] >= cols or state['y'] - hh < 10 * mm:
        state['c'] += 1
        state['y'] = H - 22 * mm
        if state['c'] >= cols:
            newp()
    x = 12 * mm + state['c'] * cwid
    y = state['y']
    sup = PARTS[t][3]
    cv.setFillColor(C(COL[t[0]]))
    cv.rect(x, y - 2.2, cwid - 2.5 * mm, 8.6, fill=1, stroke=0)
    T(x + 1.5, y, c, 'MB', 7)
    T(x + cwid - 3.2 * mm, y, CH[t], 'S', 6.3, a='r')
    N = nets[key(c)]

    def nn(p):
        s = N.get('%02d' % p) or sup.get('%02d' % p) or '–'
        return s
    for i in range(n // 2):
        yy = y - (i + 1) * 7.6 - 1
        a, bp = i + 1, n - i
        hw = (cwid - 2.5 * mm) / 2
        for side, p in ((0, a), (1, bp)):
            s = nn(p)
            z = 5.4
            while pdfmetrics.stringWidth(s, 'S', z) > hw - 10.5:
                z -= .1
            if side == 0:
                T(x + 7, yy, str(p), 'B', 5.2, RED if p == 1 else GRY, 'r')
                T(x + 8.5, yy, s, 'S', z)
            else:
                T(x + 2 * hw - 7, yy, str(p), 'B', 5.2, GRY, 'l')
                T(x + 2 * hw - 8.5, yy, s, 'S', z, a='r')
    state['y'] -= hh + 3
cv.save()
print(OUT, pg[0], 'pages')
