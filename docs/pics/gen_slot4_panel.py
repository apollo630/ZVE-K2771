#!/usr/bin/env python3
"""Draw the slot 4 card of the Raspberry Pi plan to scale.

Usage: gen_slot4_panel.py en|de panel|steps|socket|handling|test|pi4|plugs > file.svg
panel: panel and view from above. steps: fitting the card, seen from the rear. socket: socket board on the ZVE,
from above and in section. handling: plugging and pulling the socket board. test: test set-up.
pi4: variant with a Raspberry Pi 4B on the card, in section, from above and from the rear.
plugs: the sockets of this Raspberry Pi with plugs, between the panels of slots 3 and 5.
All positions in mm: x from the left end of the panel (seen from the rear), y from the panel into the machine,
z above the component side of the ZVE. The size of the panel is measured, the holes follow the standard for
6 U panels, connector sizes are typical values, handles, housing and the parts of the ZVE are taken from photos.
Measure everything again before use (task A5 of raspi-adapter-plan.md).
"""
import sys

DE = sys.argv[1] == 'de'
S = 5.0                                  # pixels per mm
X0, YP, YT, YS = 60, 180, 440, 1375      # left margin, top of panel view, of the view from above, of the section
W, H, D = 262.0, 20.0, 160.0             # panel width and height, depth of the card
SPLIT = 169.0                            # border between the panel of the card and the cover
HOLES = (3.0, 258.9)                     # screws of the panel, 255.85 mm apart (standard for 6 U)
HANDLES = (13.5, 231.0)                  # left ends of the handles, 17.5 mm wide
WINDOW = (39.0, 112.5)                   # what the closed housing leaves open at slot 4
CF = (116.0, 50.0)                       # connector of the CF cable (44 pins, 2.0 mm), today's cable is at 120-171
CENTR, KBD = 77.8, 206.0                 # centres of the D-sub connectors of the ZVE
SB = (170.0, 73.0, 4.0, 46.0)            # socket board: left, width, distance from the panel, depth
ROWS = (31.0, 46.3)                      # pin rows of the CPU socket, distance from the panel
PI = 32.1                                # component side of the Raspberry Pi 4B: card at 20.3, header 11.0, spacer 0.8
KES = 36.0                               # expected end of the solder pins of the KES
SBZ = 16.5                               # lower side of the socket board, the ZVE allows parts up to 13.5 mm
out = []


def T(en, de):
    return de if DE else en


def rect(x, y, w, h, cls, r=0):
    out.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{r}" class="{cls}"/>')


def text(x, y, s, cls='t', a='middle'):
    out.append(f'<text x="{x:.1f}" y="{y:.1f}" class="{cls}" text-anchor="{a}">{s}</text>')


def vtext(x, y, s):
    out.append(f'<text transform="translate({x:.1f},{y:.1f}) rotate(-90)" class="w" text-anchor="middle">{s}</text>')


def line(pts, cls):
    out.append('<polyline points="' + ' '.join(f'{x:.1f},{y:.1f}' for x, y in pts) + f'" class="{cls}"/>')


def px(x):
    return X0 + x * S


def panel_view():
    def pz(z):                           # height above the lower edge of the panel
        return YP + (H - z) * S
    text(X0, 40, T('1. Panel of slot 4 from the rear', '1. Slotblende von Steckplatz 4, von hinten gesehen'), 'h', 'start')
    rect(px(0), pz(H), SPLIT * S - 2, H * S, 'panel', 3)
    rect(px(SPLIT) + 2, pz(H), (W - SPLIT) * S - 2, H * S, 'cover', 3)
    rect(px(HANDLES[0]), pz(H - 1.5), 17.5 * S, (H - 3) * S, 'grip', 6)
    text(px(HANDLES[0] + 8.75), pz(H / 2) + 5, T('handle', 'Griff'), 'w')
    for x in HOLES + (SPLIT + 3.5,):
        out.append(f'<circle cx="{px(x):.1f}" cy="{pz(7.5):.1f}" r="{(2.7 if x in HOLES else 1.6) * S}" class="screw"/>')
    bot = 4.5                            # component side of the card above the lower edge of the panel
    items = [                            # left, width, bottom, height, label, row of the label
        (40.5, 4, 7, 4, T('boot button', 'Boot-Taster'), 1),
        (47.5, 10, 11.5, 3, 'LEDs', 0),
        (48.5, 9, bot, 3.5, None, 0),
        (63.2, 15.5, bot, 6.5, 'HDMI', 0),
        (83, 16.5, bot, 13.5, 'RJ45', 1),
        (102.5, 8, 6, 8, T('antenna', 'Antenne'), 0),
        (CF[0] - 2, CF[1] + 4, bot, 10, T('CF cable, 44 wires, with supply', 'CF-Kabel, 44-polig, mit Strom'), 1),
        (176, 66, H - 4, 4, T('slot for the measuring cable', 'Schlitz für das Messkabel'), 1),
    ]
    for x, w, z, h, s, row in items:
        if s == 'LEDs':
            for k in range(3):
                out.append(f'<circle cx="{px(x + 1.5 + 3.5 * k):.1f}" cy="{pz(z + h / 2):.1f}" r="{1.5 * S}" class="led"/>')
        elif h == w:
            out.append(f'<circle cx="{px(x + w / 2):.1f}" cy="{pz(z + h / 2):.1f}" r="{w / 2 * S}" class="con"/>')
        else:
            rect(px(x), pz(z + h), w * S, h * S, 'con' if z < 10 else 'notch', 2)
        if s is None:
            continue
        yl = (120, 90)[row]
        text(px(x + w / 2), yl, s)
        line([(px(x + w / 2), yl + 7), (px(x + w / 2), pz(z + h) - 2)], 'lead')
    text(px(53), pz(bot) + 16, 'USB-C', 's')
    text(px((SPLIT + W) / 2), pz(7), T('cover, removable', 'Deckblech, abnehmbar'), 'b')
    for a, b, name in ((WINDOW[0], WINDOW[1], T('reachable with the housing closed', 'bei geschlossenem Gehäuse erreichbar')),
                       (WINDOW[1] + 1, W, T('behind the housing cover', 'hinter dem Gehäusedeckel'))):
        line([(px(a), pz(0) + 8), (px(a), pz(0) + 18), (px(b), pz(0) + 18), (px(b), pz(0) + 8)], 'dim')
        text(px((a + b) / 2), pz(0) + 38, name, 's')
    text(px(0), pz(0) + 64, T('Total 262 × 20 mm, screws 255.85 mm apart.', 'Gesamt 262 × 20 mm, Schraubenabstand 255,85 mm.'), 's', 'start')


def top_view():
    def py(y):
        return YT + (D - y) * S
    text(X0, YT - 60, T('2. Slot 4 from above', '2. Steckplatz 4 von oben gesehen'), 'h', 'start')
    rect(px(16), py(D) - 38, 95 * S, 34, 'bus')
    text(px(63.5), py(D) - 15, T('X1 of the backplane', 'X1 der Rückverdrahtung'), 'w')
    rect(px(148), py(D) - 38, 95 * S, 34, 'busx')
    text(px(195.5), py(D) - 15, T('X2, not used', 'X2, bleibt frei'))
    rect(px(14.2), py(D), 153.8 * S, D * S, 'card', 4)
    # cables first, the connectors cover their ends; flat cables with their real width
    rect(px(CF[0] + 3), py(10), 44 * S, 10 * S + 50, 'cab')
    rect(px(166), py(127.5), 72 * S, 63.5 * S, 'cpu')
    rect(px(174.7), py(127.5), 63.5 * S, 126 * S, 'cpu')
    text(px(207), py(94), T('CPU cable,', 'CPU-Kabel,'), 'b')
    text(px(207), py(89), T('50 wires, about 15 cm', '50-polig, etwa 15 cm'), 'b')
    parts = [                            # left, distance from the panel, width, depth, label
        (18, 146, 91, 11, T('connector X1: +5 V, GND, system bus', 'Stecker X1: +5 V, Masse, Systembus')),
        (20, 112, 52, 24, T('level shifters X1', 'Pegelwandler X1')),
        (78, 131, 71, 9, T('measuring header', 'Messleiste')),
        (92, 80, 30, 30, 'FPGA'),
        (22, 38, 40, 55, 'CM4'),
        (134, 64, 14, 63, None),
        (156, 60, 12, 71, None),
        (CF[0], 18, CF[1], 9, T('CF connector', 'CF-Anschluss')),
        (CF[0], 5, CF[1], 12, T('CF plug', 'CF-Stecker')),
        (40, 0, 71, 21, T('USB-C, HDMI, RJ45, antenna', 'USB-C, HDMI, RJ45, Antenne')),
    ]
    for x, y, w, h, s in parts:
        rect(px(x), py(y + h), w * S, h * S, 'part', 3)
        if s:
            text(px(x + w / 2), py(y + h / 2) + 5, s, 'w')
    vtext(px(141) + 5, py(95.5), T('level shifters CPU', 'Pegelwandler CPU'))
    vtext(px(162) + 5, py(95.5), T('CPU cable', 'CPU-Kabel'))
    text(px(100), py(52) + 5, T('new card, 154 × 160 mm', 'neue Karte, 154 × 160 mm'), 'b')
    rect(px(SB[0]), py(SB[2] + SB[3]), SB[1] * S, SB[3] * S, 'sock', 3)
    text(px(206.5), py(43) + 5, T('socket board on the ZVE,', 'Sockelplatine auf der ZVE,'), 'b')
    text(px(206.5), py(38) + 5, T('one slot below', 'einen Steckplatz tiefer'), 'b')
    rect(px(170.2), py(23), 72.6 * S, 20 * S, 'part', 3)
    text(px(206.5), py(13) + 5, T('plug, pushed in from the rear', 'Stecker, von hinten gesteckt'), 'w')
    rect(px(0), py(0), SPLIT * S - 2, 14, 'panel')
    rect(px(SPLIT) + 2, py(0), (W - SPLIT) * S - 2, 14, 'cover')
    rect(px(CF[0] + 3), py(0) - 1, 44 * S, 16, 'cab')
    text(px(65), py(0) + 36, T('panel of the card', 'Blende der Karte'), 's')
    text(px(CF[0] + 25), py(0) + 36, T('to the CF adapter', 'zum CF-Adapter'), 's')
    text(px(215), py(0) + 36, T('cover', 'Deckblech'), 's')


def stack(qx, qz, s, lift=0, plug=None, bracket=True, names=False):
    """Section at the CPU socket. lift: board raised by lift mm, plug: distance of the plug from its end position."""
    def box(y, z, d, h, cls, r=0):
        rect(qx(y), qz(z + h), d * s, h * s, cls, r)

    def name(y, z, en, de, cls='w'):
        if names:
            text(qx(y), qz(z) + 5, T(en, de), cls)
    box(0, -1.6, 75, 1.6, 'pcb')
    box(-2.5, -4.5, 2.5, 20, 'panel')
    box(0, 0, 13, 12.5, 'busx')
    name(6.5, 5, 'keyboard', 'Tastatur', 's')
    box(-8, 3.5, 5, 5.5, 'screw')
    box(20, 0, 6, 5, 'busx')
    box(49.7, 0, 25, 9, 'busx')
    name(62, 4.2, 'EPROMs', 'EPROMs', 's')
    box(ROWS[0] - 1.5, 0, ROWS[1] - ROWS[0] + 3, 4.4, 'con')
    mid = sum(ROWS) / 2
    name(mid, 2.2, 'CPU socket', '8086-Sockel')
    for k in (0, 1):
        box(ROWS[0] - 1.5, 4.5 + 4.2 * k + min(lift, 0), ROWS[1] - ROWS[0] + 3, 4.1, 'spare')
        name(mid, 6.6 + 4.2 * k, f'spare socket {k + 1}', f'Schonsockel {k + 1}')
    for y in ROWS:
        box(y - .3, 9.6 + lift, .6, 5, 'pin')
        box(y - 1.2, 13 + lift, 2.4, 3.5, 'spare')
    box(SB[2], SBZ + lift, SB[3], 1.6, 'pcb')
    box(14, SBZ + 2.6 + lift, 9, 9.2, 'con')        # box header, 1 mm above the board: room for screw heads below the plug
    box(24.5, SBZ + 1.6 + lift, .6, 6.5, 'pin')
    box(27, SBZ + 1.6 + lift, .6, 4, 'pin')
    box(22.5, 21.5 + lift, 4.6, .6, 'pin')
    box(22.5, 24 + lift, 2.5, .6, 'pin')
    if bracket:                          # rides on the upper edge of the panel, held by the bolts of the connector
        pts = [(-3.5, 2.5), (-3.5, 16.5), (13, 16.5), (13, 15.5), (1.2, 15.5), (1.2, 13.4), (.2, 13.4), (.2, 15.6), (-2.6, 15.6), (-2.6, 2.5)]
        out.append('<polygon points="' + ' '.join(f'{qx(y):.1f},{qz(z + (lift if lift > 0 else 0)):.1f}' for y, z in pts) + '" class="brk"/>')
        box(6.5, 13.1, 3, 5, 'screw')
        box(5.2, 18.1, 5.6, 1.6, 'screw', 2)
    if plug is not None:
        y = 3 - plug
        box(y, 20.4, 14, 7, 'plug', 2)
        out.append(f'<path d="M{qx(y):.1f},{qz(24):.1f} C{qx(y - 5):.1f},{qz(24):.1f} {qx(y - 5):.1f},{qz(31):.1f} {qx(y):.1f},{qz(31):.1f} L{qx(75):.1f},{qz(31):.1f}" class="wire"/>')
    return box


def socket_board():
    s = 12.5                             # 1. view from above
    x1, y1 = 40, 90

    def qx(x):
        return x1 + (x - 160) * s

    def qy(y):
        return y1 + (62 - y) * s

    def box(x, y, w, d, cls, r=0):
        rect(qx(x), qy(y + d), w * s, d * s, cls, r)
    text(x1, 38, T('1. Socket board from above, parts of the ZVE below it in grey', '1. Sockelplatine von oben, darunter in Grau die Teile der ZVE'), 'h', 'start')
    text(x1, 66, T('Rear of the machine at the bottom', 'Die Rückseite des Rechners ist unten'), 's', 'start')
    box(160, 0, 87.6, 62, 'zve')
    box(245.1, 0, 5, 62, 'rail')
    text(qx(251), qy(56), T('guide rail', 'Führungsschiene'), 's', 'start')
    text(qx(251), qy(56) + 20, T('of slot 4', 'von Steckplatz 4'), 's', 'start')
    for x, w, n in ((221, 16, 1), (202, 15.7, 2), (184, 14.3, 3), (166, 14, 4)):
        box(x, 49.7, w, 12.3, 'busx')
        text(qx(x + w / 2), qy(56), 'EPROM', 's')
    box(160, 29.4, 22.8, 13.4, 'busx')
    text(qx(165), qy(35.5), '8251', 's')
    box(179.5, 0, 53, 13, 'busx')
    for x in (207, 217):
        box(x, 20.4, 9, 5.8, 'busx')
    for x, y in ((185, 20), (185, 25.5), (189, 20), (189, 25.5), (197, 25.5), (201, 25.5), (201, 20), (204, 20)):
        box(x, y, .9, .9, 'pin')
    for y in (30.5, 41.5):
        box(187, y - 1.5, 1.8, 4.5, 'bead', 6)
    box(SB[0], SB[2], SB[1], SB[3], 'sock2', 4)
    for y in ROWS:
        for k in range(20):
            out.append(f'<circle cx="{qx(191.2 + 2.5 * k):.1f}" cy="{qy(y):.1f}" r="7" class="pin"/>')
    text(qx(215), qy(39.5), T('CPU socket below, 40 round pins', '8086-Sockel darunter, 40 runde Stifte'), 'b')
    text(qx(215), qy(39.5) + 22, T('board 73 × 46 mm, 2 layers', 'Platine 73 × 46 mm, 2 Lagen'), 'b')
    box(170.2, 14, 72.6, 9, 'con', 2)
    text(qx(206.5), qy(18), T('box header, 50 pins', 'Wanne, 50-polig'), 'w')
    for k in range(25):
        for y in (24.5, 27):
            out.append(f'<circle cx="{qx(176 + 2.54 * k):.1f}" cy="{qy(y):.1f}" r="4" class="pin"/>')
    box(0 + 160, -2.5, 102, 2.5, 'panel')
    for x in (KBD - 23.52, KBD + 23.52): # bracket and its screws
        box(x - 5, -3.5, 10, 16.5, 'brk')
        out.append(f'<circle cx="{qx(x):.1f}" cy="{qy(8):.1f}" r="{2.8 * s:.0f}" class="screw"/>')
        box(x - 2.5, -8, 5, 4.5, 'screw', 2)
    text(qx(KBD), qy(-6.5), T('hexagonal bolts of the keyboard connector hold the bracket', 'Sechskantbolzen der Tastaturbuchse halten den Bügel'), 't')
    text(qx(KBD), qy(10), T('keyboard connector below', 'Tastaturbuchse darunter'), 't')
    # 2. section
    s2, x0, top = 13.5, 380, qy(-8) + 130

    def ax(y):
        return x0 + y * s2

    def az(z):
        return top + (42 - z) * s2
    text(40, top - 60, T('2. Section with the heights in mm', '2. Schnitt mit den Höhen in mm'), 'h', 'start')
    text(40, top - 32, T('Rear of the machine on the left', 'Die Rückseite des Rechners ist links'), 's', 'start')
    rect(ax(0), az(40.6), 75 * s2, 1.6 * s2, 'pcb')
    rect(ax(-2.5), az(42), 2.5 * s2, 5.9 * s2, 'panel')
    text(ax(60), az(40.6) + 48, T('KES, slot 5', 'KES, Steckplatz 5'), 'b')
    stack(ax, az, s2, plug=0, names=True)
    line([(ax(0), az(13.5)), (ax(75), az(13.5))], 'limit')
    text(ax(75), az(13.5) + 22, T('highest part allowed on the ZVE: 13.5', 'höchstes erlaubtes Teil der ZVE: 13,5'), 's', 'end')
    text(ax(52), az(SBZ), T('socket board, lower side at 16.5', 'Sockelplatine, Unterseite bei 16,5'), 't', 'start')
    text(ax(18.5), az(26.5), T('header', 'Wanne'), 'w')
    text(ax(9.5), az(23.2), T('plug', 'Stecker'), 'w')
    text(ax(50), az(31) - 14, T('CPU cable to the new card', 'CPU-Kabel zur neuen Karte'), 't')
    text(ax(-10), az(15.5), T('bracket on the upper', 'Bügel auf der Oberkante'), 't', 'end')
    text(ax(-10), az(15.5) + 21, T('edge of the ZVE panel', 'des ZVE-Slotblechs'), 't', 'end')
    text(ax(-10), az(5.5), T('hexagonal bolt', 'Sechskantbolzen'), 't', 'end')
    line([(ax(-6), az(16.5)), (ax(-6), az(35.8))], 'dim')
    text(ax(-7), az(27), T('opening of slot 4', 'Öffnung von Steckplatz 4'), 's', 'end')
    text(40, az(-7.5), T('All sizes from photos or typical values, about ±2 mm. They are measured before the design.',
                         'Alle Maße aus Fotos oder Richtwerte, etwa ±2 mm. Vor dem Entwurf wird nachgemessen.'), 's', 'start')
    return az(-7.5) + 26, 1430


def handling():
    s, y0 = 8.0, 0
    steps_ = [
        (T('1. On the table, once: press the board straight down into the CPU socket.', '1. Auf dem Tisch, einmalig: Platine gerade von oben in den 8086-Sockel drücken.'), dict(lift=7, bracket=False)),
        (T('2. Put the bracket over the edge of the panel, fix it with bolts and screws.', '2. Bügel über die Kante des Slotblechs setzen, mit Bolzen und Schrauben befestigen.'), dict()),
        (T('3. In the machine: push the CPU plug in from the rear. To remove it, pull the tab.', '3. Im Rechner: CPU-Stecker von hinten einstecken. Lösen: an der Zuglasche ziehen.'), dict(plug=22)),
        (T('4. Only on the table: loosen the screws, take the bracket off, lift both ends in turn.', '4. Nur auf dem Tisch: Schrauben lösen, Bügel abnehmen, beide Enden abwechselnd anheben.'), dict(lift=6, bracket=False)),
    ]
    for n, (title, kw) in enumerate(steps_, 1):
        top = y0 + 50

        def qx(y):
            return 330 + y * s

        def qz(z, top=top):
            return top + (37 - z) * s
        text(40, y0 + 30, title, 'b', 'start')
        stack(qx, qz, s, **kw)
        if n == 1:
            for y in ROWS:
                line([(qx(y), qz(36)), (qx(y), qz(27.5))], 'arrow')
        if n == 2:
            line([(qx(-22), qz(6.2)), (qx(-9), qz(6.2))], 'arrow')
            line([(qx(8), qz(29)), (qx(8), qz(21.5))], 'arrow')
            text(qx(5), qz(26), T('screw', 'Schraube'), 't', 'end')
            text(qx(-23), qz(6.2) + 6, T('bolt', 'Bolzen'), 't', 'end')
        if n == 3:
            line([(qx(-3.5), qz(24)), (qx(12), qz(24))], 'arrow')
            line([(qx(-25), qz(21.5)), (qx(-36), qz(21.5))], 'arrow')
            line([(qx(-19), qz(21.5)), (qx(-25), qz(21.5))], 'tab')
            text(qx(-30), qz(17), T('tab', 'Lasche'), 't')
        if n == 4:
            for y in (SB[2] - 3, SB[2] + SB[3] + 3):
                line([(qx(y), qz(20)), (qx(y), qz(31))], 'arrow')
        y0 = qz(-4.5) + 14
    return y0 + 6, 1010


def test_setup():
    s, x0, y0 = 4.4, 60, 70

    def qx(x):
        return x0 + x * s

    def qy(y):
        return y0 + (160 - y) * s

    def box(x, y, w, d, cls, r=0, label=None, lc='w'):
        rect(qx(x), qy(y + d), w * s, d * s, cls, r)
        if label:
            for k, t in enumerate(label.split('|')):
                text(qx(x + w / 2), qy(y + d / 2) + 6 + 21 * k - 10 * label.count('|'), t, lc)
    text(x0, 40, T('1. Test card in slot 4 from above', '1. Testkarte in Steckplatz 4 von oben'), 'h', 'start')
    box(0, 0, W, 160, 'zve')
    text(qx(207), qy(150), T('inside the machine', 'im Rechner'), 's')
    text(qx(207), qy(-95), T('behind the machine', 'hinter dem Rechner'), 's')
    box(166, 64, 72, 63.5, 'cpu')
    box(174.7, 6, 63.5, 121, 'cpu')
    text(qx(207), qy(100), T('CPU cable', 'CPU-Kabel'), 'b')
    box(14.2, -105, 153.8, 265, 'card', 4)
    box(18, 146, 91, 11, 'part', 3, T('X1: +5 V, GND, system bus', 'X1: +5 V, Masse, Systembus'))
    box(20, 112, 60, 22, 'part', 3, T('level shifters X1', 'Pegelwandler X1'))
    box(122, 64, 26, 63, 'part', 3, T('level|shifters|CPU', 'Pegel-|wandler|CPU'))
    box(156, 60, 12, 71, 'part', 3)
    vtext(qx(162) + 5, qy(95.5), T('CPU cable', 'CPU-Kabel'))
    text(qx(66), qy(78), T('test card, about 154 × 265 mm', 'Testkarte, etwa 154 × 265 mm'), 'b')
    box(24, -56, 24, 24, 'part', 3, 'FPGA')
    box(55, -103, 57, 86, 'pi', 6, T('Raspberry Pi 4B|on top, plugged in|upside down', 'Raspberry Pi 4B|kopfüber|aufgesteckt'), 'b')
    box(56, -76, 5, 51, 'part', 2)
    box(122, -92, 6, 48, 'part', 2)
    text(qx(130), qy(-60), T('measuring', 'Mess-'), 't', 'start')
    text(qx(130), qy(-60) + 20, T('header', 'leiste'), 't', 'start')
    box(116, -104, 50, 9, 'part', 3, T('CF card', 'CF-Karte'))
    box(SB[0], SB[2], SB[1], SB[3], 'sock', 3, T('socket board|(stays later on)', 'Sockelplatine|(bleibt später)'), 'b')
    box(0, -2.5, W, 2.5, 'gap')
    text(qx(W) + 12, qy(-1.2) + 5, T('rear edge', 'Rückseite'), 's', 'start')
    # side view
    s2, zt = 4.4, qy(-110) + 130

    def ax(y):
        return 60 + (110 + y) * s2

    def az(z):
        return zt + (58 - z) * s2

    def sb(y, z, d, h, cls, r=0):
        rect(ax(y), az(z + h), d * s2, h * s2, cls, r)
    text(60, zt - 38, T('2. The same from the side, rear of the machine on the left', '2. Dasselbe von der Seite, Rückseite des Rechners links'), 'h', 'start')
    for z, name in ((0, T('ZVE, slot 3', 'ZVE, Steckplatz 3')), (40.6, T('KES, slot 5', 'KES, Steckplatz 5'))):
        sb(0, z - 1.6, 160, 1.6, 'pcb')
        sb(-2.5, z - 4.5, 2.5, 20, 'panel')
        text(ax(95), az(z) - 12, name, 't')
    sb(-105, 18.7, 265, 1.6, 'pcb')
    text(ax(95), az(20.3) - 10, T('test card, slot 4', 'Testkarte, Steckplatz 4'), 'b')
    sb(146, 20.3, 14, 9, 'part')
    sb(-76, 20.3, 51, 17.7, 'part', 2)
    text(ax(-50.5), az(27), T('high header', 'hohe Buchsenleiste'), 'w')
    sb(-103, 22, 18, 16, 'busx', 2)
    text(ax(-94), az(29), 'USB', 's')
    sb(-103, 38, 86, 1.6, 'pi')
    text(ax(-60), az(43), T('Raspberry Pi 4B, outside', 'Raspberry Pi 4B, liegt außerhalb'), 'b')
    return az(-9), 1330


def pi4():
    """Variant: Raspberry Pi 4B upside down on the card, its USB and RJ45 sockets in a cut-out of the card."""
    s, x0, zt = 11.0, 190, 110
    card, face, kes = 20.3, PI, KES

    def ax(y):
        return x0 + y * s

    def az(z):
        return zt + (42 - z) * s

    def sb(y, z, d, h, cls, r=0):
        rect(ax(y), az(z + h), d * s, h * s, cls, r)
    text(40, 40, T('1. Section, rear of the machine on the left, heights in mm', '1. Schnitt, Rückseite des Rechners links, Höhen in mm'), 'h', 'start')
    sb(0, -1.6, 98, 1.6, 'pcb')
    sb(0, 0, 98, 13.5, 'zve')
    sb(0, 0, 13, 12.5, 'busx')
    text(ax(6.5), az(6), 'Centronics', 's')
    text(ax(56), az(6), T('space for the parts of the ZVE, at most 13.5', 'Platz für die Bauteile der ZVE, höchstens 13,5'), 't')
    text(ax(56), az(-1.6) + 22, T('ZVE, slot 3', 'ZVE, Steckplatz 3'), 'b')
    sb(0, 39, 98, 1.6, 'pcb')
    sb(0, kes, 98, 3, 'zve')
    text(ax(56), az(37) + 1, T('solder pins of the KES, expected down to 36', 'Lötstifte der KES, erwartet bis 36'), 't')
    text(ax(56), az(40.6) - 8, T('KES, slot 5', 'KES, Steckplatz 5'), 'b')
    for z in (-4.5, 15.8, 36.1):
        sb(-2.5, z, 2.5, 20 if z < 36 else 5.9, 'panel')
    sb(-2.7, 15.7, 2.9, face - 15.7, 'gapw')
    sb(23, card - 1.6, 75, 1.6, 'pcb')
    text(ax(60), az(card - 1.6) + 20, T('new card, slot 4', 'neue Karte, Steckplatz 4'), 'b')
    sb(.5, face, 85, 1.6, 'pi')
    for y in (3.5, 8.5, 13.5, 31.5, 41.5, 51.5, 61.5, 71.5):
        sb(y, face + 1.6, .6, 1, 'pin')
    text(ax(87), az(face + .1), 'Raspberry Pi 4B', 'b', 'start')
    sb(-2.5, face - 16, 17.5, 16, 'con', 2)
    text(ax(6.2), az(face - 8) + 5, T('USB, 16 high', 'USB, 16 hoch'), 'w')
    sb(27.5, card, 51, .8, 'busx')
    sb(27.5, card + .8, 51, 8.5, 'part', 2)
    text(ax(53), az(card + 5) + 5, T('pin header, 40 pins', 'Steckleiste, 40-polig'), 'w')
    sb(27.5, card + 9.3, 51, 2.5, 'spare')
    line([(ax(0), az(13.5)), (ax(98), az(13.5))], 'limit')
    line([(ax(0), az(kes)), (ax(98), az(kes))], 'limit')
    for z1, z2, en, de in ((13.5, face - 16, 'gap 2.6', 'Luft 2,6'), (face + 2.6, kes, 'gap 1.3', 'Luft 1,3')):
        text(ax(-4), az((z1 + z2) / 2) + 6, T(en, de), 'b', 'end')
        line([(ax(-3.5), az((z1 + z2) / 2)), (ax(1), az((z1 + z2) / 2))], 'dim')
    # view from above
    k, xt, yt = 4.6, 60, az(-1.6) + 110

    def qx(x):
        return xt + x * k

    def qy(y):
        return yt + (160 - y) * k

    def box(x, y, w, d, cls, r=0, label=None, lc='w'):
        rect(qx(x), qy(y + d), w * k, d * k, cls, r)
        if label:
            n = label.count('|')
            for j, t in enumerate(label.split('|')):
                text(qx(x + w / 2), qy(y + d / 2) + 6 + 21 * j - 10.5 * n, t, lc)
    text(40, yt - 24, T('2. Card in slot 4 from above', '2. Karte in Steckplatz 4 von oben'), 'h', 'start')
    left = 46.0                          # left edge of the Raspberry Pi
    box(14.2, 0, 153.8, 160, 'card', 4)
    box(left - 1, 0, 58, 23, 'cut')
    box(18, 146, 91, 11, 'part', 3, T('X1: +5 V, GND, system bus', 'X1: +5 V, Masse, Systembus'))
    box(20, 112, 52, 24, 'part', 3, T('level shifters X1', 'Pegelwandler X1'))
    box(80, 112, 50, 9, 'part', 3, T('measuring header', 'Messleiste'))
    box(18, 45, 24, 24, 'part', 3, 'FPGA')
    box(134, 64, 14, 63, 'part', 3)
    vtext(qx(141) + 5, qy(95.5), T('level shifters CPU', 'Pegelwandler CPU'))
    box(156, 60, 12, 71, 'part', 3)
    vtext(qx(162) + 5, qy(95.5), T('CPU cable', 'CPU-Kabel'))
    box(CF[0], 18, CF[1], 9, 'part', 3, T('CF connector', 'CF-Anschluss'))
    box(left, .5, 56, 85, 'pi', 6)
    box(left + 1, 27.5, 5, 51, 'part', 2)
    text(qx(left + 32), qy(66), 'Raspberry Pi 4B', 'b')
    text(qx(left + 32), qy(66) + 22, T('upside down', 'kopfüber'), 't')
    for x, w, d, n in ((2.3, 16, 21.3, 'RJ45'), (21.5, 15, 17.5, 'USB'), (39.5, 15, 17.5, 'USB')):
        box(left + x, -2.5, w, d, 'con', 2, n)
    for y, w, n in ((74.3, 9, 'USB-C'), (59.5, 7, 'Micro-HDMI'), (46, 7, None)):
        box(left + 52, y - w / 2, 5, w, 'con', 1)
        if n:
            text(qx(left + 59), qy(y) + 6, n, 's', 'start')
    text(qx(left + 28), qy(23) - 8, T('cut-out in the card', 'Aussparung in der Karte'), 's')
    box(0, -2.5, left + 1.5, 2.5, 'panel')
    box(left + 55.5, -2.5, SPLIT - left - 55.5, 2.5, 'panel')
    # panel
    yp = qy(-2.5) + 100
    text(40, yp - 32, T('3. Panel from the rear', '3. Slotblech von hinten'), 'h', 'start')

    def pz(z):
        return yp + (35.8 - z) * k
    rect(qx(0), pz(35.8), SPLIT * k - 1, H * k, 'panel', 3)
    rect(qx(SPLIT) + 1, pz(35.8), (W - SPLIT) * k, H * k, 'cover', 3)
    text(qx((SPLIT + W) / 2), pz(24.5), T('cover', 'Deckblech'), 'b')
    rect(qx(HANDLES[0]), pz(34), 17.5 * k, 16.5 * k, 'grip', 6)
    for x in HOLES:
        out.append(f'<circle cx="{qx(x):.1f}" cy="{pz(23.3):.1f}" r="{2.7 * k:.1f}" class="screw"/>')
    rect(qx(left + 2.3), pz(face), 16 * k, 13.5 * k, 'con', 2)
    text(qx(left + 10.3), pz(face - 7), 'RJ45', 'w')
    for x in (21.5, 39.5):
        rect(qx(left + x), pz(face), 15 * k, 16 * k, 'con', 2)
        text(qx(left + x + 7.5), pz(face - 7), 'USB', 'w')
    rect(qx(CF[0] - 2), pz(30.5), 54 * k, 10 * k, 'hole', 2)
    text(qx(CF[0] + 25), pz(24.5), T('CF cable', 'CF-Kabel'), 'w')
    line([(qx(WINDOW[0]), pz(15.8) + 8), (qx(WINDOW[0]), pz(15.8) + 18), (qx(WINDOW[1]), pz(15.8) + 18), (qx(WINDOW[1]), pz(15.8) + 8)], 'dim')
    text(qx(sum(WINDOW) / 2), pz(15.8) + 38, T('reachable with the housing closed', 'bei geschlossenem Gehäuse erreichbar'), 's')
    text(40, pz(15.8) + 72, T('Heights of the Raspberry Pi from drawings, free space from the manual and photos. To be measured before the design.',
                              'Höhen des Raspberry Pi aus Zeichnungen, freier Platz aus Handbuch und Fotos. Vor dem Entwurf wird nachgemessen.'), 's', 'start')
    return pz(15.8) + 92, 1345


def plugs():
    """Sockets of the Raspberry Pi 4B with plugs. Port centres 4 mm from both ends of the USB sockets: estimate."""
    s, x0, zt = 11.0, 60, 90

    def az(z):
        return zt + (56.1 - z) * s

    def qx(x):
        return x0 + (x - 34) * s

    def box(x, z, w, h, cls, r=0):
        rect(qx(x), az(z + h), w * s, h * s, cls, r)
    usb, left = PI - 16, 46.0            # lower end of the USB sockets, left edge of the Raspberry Pi
    text(40, 36, T('1. From the rear', '1. Von hinten'), 'h', 'start')
    text(40, 64, T('dashed: plug bodies, USB at most 8 mm thick', 'gestrichelt: Körper der Stecker, USB höchstens 8 mm dick'), 's', 'start')
    for z in (-4.5, 15.8, 36.1):
        box(34, z, 82, 20, 'panel')
    text(qx(75), az(46), T('slot 5: KES', 'Steckplatz 5: KES'), 'b')
    text(qx(39), az(24.5), T('slot 4', 'Platz 4'), 'b')
    text(qx(36), az(10), T('slot 3:', 'Platz 3:'), 'b', 'start')
    text(qx(36), az(10) + 21, 'ZVE', 'b', 'start')
    box(CENTR - 27, 0.5, 54, 12, 'busx', 6)
    text(qx(CENTR), az(6), 'Centronics', 't')
    box(left + 2.3, PI - 13.5, 16, 13.5, 'con', 2)
    box(left + 4.4, PI - 11, 11.8, 8.5, 'hole')
    text(qx(left + 10.3), az(PI + 1.2), 'RJ45', 't')
    box(left + 3.6, PI - 12.7, 13.4, 11.5, 'body', 4)
    for x in (21.5, 39.5):
        box(left + x, usb, 15, 16, 'con', 2)
        text(qx(left + x + 7.5), az(PI + 1.2), 'USB', 't')
        for c in (4, 12):
            box(left + x + .95, usb + c - 2.85, 13.1, 5.7, 'hole')
            box(left + x - .5, usb + c - 3.95, 16, 7.9, 'body', 4)
    # section
    y0 = az(-4.5) + 110
    x1 = 520

    def ax(y):
        return x1 + y * s

    def bz(z):
        return y0 + (43 - z) * s

    def sb(y, z, d, h, cls, r=0):
        rect(ax(y), bz(z + h), d * s, h * s, cls, r)
    text(40, y0 - 50, T('2. Section at a USB socket, heights in mm', '2. Schnitt an einer USB-Buchse, Höhen in mm'), 'h', 'start')
    sb(0, -1.6, 40, 1.6, 'pcb')
    sb(0, 39, 40, 1.6, 'pcb')
    sb(0, KES, 40, 3, 'zve')
    sb(0, .5, 13, 12, 'busx')
    sb(-8, .5, 8, 12, 'busx')
    sb(-2.5, -4.5, 2.5, 20, 'panel')
    sb(-2.5, 36.1, 2.5, 6.9, 'panel')
    sb(-2.5, PI + .3, 2.5, 35.8 - PI - .3, 'panel')
    sb(23, 18.7, 17, 1.6, 'pcb')
    sb(27.5, 20.3, 12.5, .8, 'busx')
    sb(27.5, 21.1, 12.5, 8.5, 'part')
    sb(27.5, 29.6, 12.5, 2.5, 'spare')
    sb(.5, PI, 39.5, 1.6, 'pi')
    for y in (3.5, 8.5, 13.5, 31.5, 36.5):
        sb(y, PI + 1.6, .6, 1, 'pin')
    sb(-2.5, usb, 17.5, 16, 'con', 2)
    text(ax(6.5), bz(usb + 8) + 6, T('USB socket', 'USB-Buchse'), 'w')
    for c in (4, 12):
        sb(-24.5, usb + c - 3.95, 22, 7.9, 'bodyf', 6)
        text(ax(-13.5), bz(usb + c) + 6, T('USB plug', 'USB-Stecker'), 't')
    for z, en, de in ((40, 'KES, slot 5', 'KES, Steckplatz 5'), (32.9, 'Raspberry Pi 4B', 'Raspberry Pi 4B'), (24.6, 'header', 'Steckleiste'),
                      (19.5, 'new card, slot 4', 'neue Karte, Steckplatz 4'), (-.8, 'ZVE, slot 3', 'ZVE, Steckplatz 3')):
        text(ax(41), bz(z) + 6, T(en, de), 'b', 'start')
    text(ax(6.5), bz(5.8), 'Centronics', 's')
    line([(ax(-3.2), bz(15.5)), (ax(-29), bz(15.5))], 'limit')
    text(ax(-29.5), bz(15.5) + 6, T('panel of the ZVE 15.5', 'Slotblech ZVE 15,5'), 't', 'end')
    text(ax(-29.5), bz(18.2) + 6, T('USB down to 16.1', 'USB bis 16,1'), 't', 'end')
    text(40, bz(-4.5) + 40, T('Upper edge of the panel from photos, about ±1 mm. Position of the two USB ports estimated. To be measured before the design.',
                              'Oberkante des Slotblechs aus Fotos, etwa ±1 mm. Lage der beiden USB-Anschlüsse geschätzt. Vor dem Entwurf wird nachgemessen.'), 's', 'start')
    return bz(-4.5) + 60, 1260


def steps():
    k, x0 = 3.6, 40                      # own scale, left margin
    pitch = 20.32

    def qx(x):
        return x0 + x * k

    def panel(x, y, w, cls='panel'):
        rect(qx(x), y, w * k - 1, H * k, cls, 2)

    def screw(x, y):
        out.append(f'<circle cx="{qx(x):.1f}" cy="{y + 12.5 * k:.1f}" r="8" class="screw"/>')

    def handle(x, y):
        rect(qx(x), y + 1.5 * k, 17.5 * k, (H - 3) * k, 'grip', 5)

    titles = [
        T('1. ZVE with the socket board in slot 3. Slot 4 is still open.',
          '1. ZVE mit Sockelplatine steckt in Steckplatz 3. Steckplatz 4 ist noch offen.'),
        T('2. Push in the new card with its cables. The right part stays open, the CPU cable hangs out.',
          '2. Neue Karte mit ihren Kabeln einschieben. Rechts bleibt es offen, das CPU-Kabel hängt heraus.'),
        T('3. Push the CPU plug through the opening onto the socket board.',
          '3. CPU-Stecker durch die Öffnung in die Sockelplatine stecken.'),
        T('4. Screw the cover, a plain strip of sheet metal, in front of the opening.',
          '4. Deckblech, ein einfacher Blechstreifen, vor die Öffnung schrauben.'),
    ]
    y = 20
    for n, title in enumerate(titles, 1):
        text(x0, y + 16, title, 'b', 'start')
        y5, y4, y3 = (y + 36 + i * pitch * k for i in range(3))
        for yy, name in ((y5, T('slot 5: KES', 'Steckplatz 5: KES')), (y3, T('slot 3: ZVE', 'Steckplatz 3: ZVE'))):
            panel(0, yy, W)
            for x in HANDLES:
                handle(x, yy)
            for x in HOLES:
                screw(x, yy)
            if yy == y5:
                text(qx(75), yy + 42, name)
        for x in (CENTR, KBD):
            rect(qx(x - 23.5), y3 + 10, 47 * k, 12.5 * k, 'busx', 5)
        text(qx((CENTR + KBD) / 2), y3 + 42, T('slot 3: ZVE', 'Steckplatz 3: ZVE'))
        rect(qx(0), y4, W * k - 1, H * k, 'hole')
        if n < 4:                        # box header of the socket board, seen through the opening
            rect(qx(170.2), y4 + 11.8 * k, 72.6 * k, 8.2 * k, 'con', 2)
        if n == 1:
            text(qx(206.5), y4 + 11.8 * k + 20, T('header, socket board', 'Wanne der Sockelplatine'), 'w')
            text(qx(70), y4 + 42, T('slot 4: open', 'Steckplatz 4: offen'), 'w')
        else:
            panel(0, y4, SPLIT)
            handle(HANDLES[0], y4)
            screw(HOLES[0], y4)
            for x, w, h in ((48.5, 9, 3.5), (63.2, 15.5, 6.5), (83, 16.5, 13.5)):
                rect(qx(x), y4 + (15.5 - h) * k, w * k, h * k, 'con', 2)
            text(qx(40), y4 + 20, T('new card', 'neue Karte'), 's', 'start')
            rect(qx(CF[0] - 2), y4 + 5.5 * k, (CF[1] + 4) * k, 10 * k, 'hole', 2)
            rect(qx(CF[0] + 3), y4 - 9 * k, 44 * k, 21 * k, 'cab')
            text(qx(CF[0] + 25), y4 + 6, T('CF cable', 'CF-Kabel'))
        if n == 2:
            rect(qx(174.7), y4 + 4 * k, 63.5 * k, 30 * k, 'cpu')
            rect(qx(170.2), y4 + 34 * k, 72.6 * k, 7 * k, 'plug', 2)
            text(qx(206.5), y4 + 34 * k + 18, T('CPU plug', 'CPU-Stecker'), 'w')
            text(qx(206.5), y4 + 24 * k, T('CPU cable', 'CPU-Kabel'))
        if n == 3:
            rect(qx(174.7), y4 + 4 * k, 63.5 * k, 10 * k, 'cpu')
            rect(qx(170.2), y4 + 11.8 * k, 72.6 * k, 8.2 * k, 'plug', 2)
            text(qx(206.5), y4 + 11.8 * k + 20, T('CPU plug, connected', 'CPU-Stecker, gesteckt'), 'w')
        if n == 4:
            panel(SPLIT, y4, W - SPLIT, 'cover')
            screw(HOLES[1], y4)
            screw(SPLIT + 3.5, y4)
            rect(qx(176), y4, 66 * k, 4 * k, 'hole')
            text(qx(215), y4 + 46, T('cover', 'Deckblech'), 'b')
        y = y3 + H * k + 34
    return y - 14, x0 * 2 + W * k


if sys.argv[2] == 'panel':
    panel_view()
    top_view()
    h, w = YT + D * S + 60, X0 * 2 + W * S
else:
    h, w = {'steps': steps, 'socket': socket_board, 'handling': handling, 'test': test_setup, 'pi4': pi4, 'plugs': plugs}[sys.argv[2]]()
CSS = '''text{font-family:"DejaVu Sans",Arial,sans-serif;fill:#1d2733}.t{font-size:17px}.h{font-size:24px;font-weight:bold}.s{font-size:16px;fill:#51606f}
.b{font-size:17px;font-weight:bold}text.w{font-size:16px;fill:#fff}.panel{fill:#d9d6cb;stroke:#77746a;stroke-width:1.5}.cover{fill:#f0e3c8;stroke:#b4541a;stroke-width:1.5}
.grip{fill:#2b2d30}.con,.part{fill:#28435e;stroke:#0f2236}.led{fill:#3f9c55}.screw{fill:#c9ccd0;stroke:#4b4f55;stroke-width:2}.hole{fill:#4b4f55}.plug{fill:#b4541a}.notch{fill:#fff;stroke:#b4541a;stroke-width:2}.lead{fill:none;stroke:#8592a0;stroke-width:1.2}
.card{fill:#dcebdc;stroke:#3a7a48;stroke-width:2}.pcb{fill:#5f9d6c;stroke:#2f6a3c}.ghost{fill:#dcebdc;stroke:#3a7a48;stroke-dasharray:6 4}.pin{fill:#a88b3a}
.bus{fill:#6a6f75}.busx{fill:#e6e8ea;stroke:#6a6f75}.sock{fill:#fbeedb;fill-opacity:.92;stroke:#b4541a;stroke-width:2}.cab{fill:#cfd5db}.cpu{fill:#aebac6}
.wire{fill:none;stroke:#8d9aa7;stroke-width:7}.arrow{fill:none;stroke:#b4541a;stroke-width:4;marker-end:url(#a)}.dim{fill:none;stroke:#b4541a;stroke-width:3}
.zve{fill:#f3f5f2;stroke:#9aa39a;stroke-width:1.5}.rail{fill:#9aa0a6}.bead{fill:#dd9a3a}.spare{fill:#7d92a8;stroke:#28435e}.brk{fill:#d9822b;fill-opacity:.85;stroke:#8a3f12;stroke-width:1.2}
.sock2{fill:#fbeedb;fill-opacity:.5;stroke:#b4541a;stroke-width:3}.limit{fill:none;stroke:#c0392b;stroke-width:2;stroke-dasharray:9 6}.tab{fill:none;stroke:#b4541a;stroke-width:9}.pi{fill:#cfe3f5;stroke:#2f6da3;stroke-width:2;fill-opacity:.93}.gap{fill:#77746a}.gapw{fill:#fff}.body{fill:none;stroke:#f0a060;stroke-width:3;stroke-dasharray:8 5}.bodyf{fill:#b4541a;fill-opacity:.16;stroke:#b4541a;stroke-width:2;stroke-dasharray:8 5}.cut{fill:#fff;stroke:#b4541a;stroke-width:2;stroke-dasharray:8 5}'''
MARK = '<defs><marker id="a" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="#b4541a"/></marker></defs>'
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.0f} {h:.0f}" width="{w:.0f}" height="{h:.0f}"><style>{CSS}</style>{MARK}'
      '<rect width="100%" height="100%" fill="#fff"/>\n' + '\n'.join(out) + '\n</svg>')
