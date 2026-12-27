#!/usr/bin/env python3
"""Draw the slot 4 card of the Raspberry Pi plan to scale.

Usage: gen_slot4_panel.py en|de panel|socket|fitting|test|pi4|plugs|reader > file.svg
panel: panel and view from above. socket: socket board on the ZVE, from above and in section.
fitting: fitting ZVE and new card together, seen from the side. test: test set-up.
pi4: variant with a Raspberry Pi 4B on the card, in section, from above and from the rear.
plugs: the sockets of this Raspberry Pi with plugs, between the panels of slots 3 and 5.
reader: USB card reader for the CF card behind the housing cover, from the rear and in section.
All positions in mm: x from the left end of the panel (seen from the rear), y from the panel into the machine,
z above the component side of the ZVE. Size and height of the panel are measured, the holes follow the standard for
6 U panels, connector sizes are typical values, handles, housing and the parts of the ZVE are taken from photos.
Measure everything again before use (task A5 of raspi-adapter-plan.md).
"""
import sys

DE = sys.argv[1] == 'de'
S = 5.0                                  # pixels per mm
X0, YP, YT, YS = 60, 180, 440, 1375      # left margin, top of panel view, of the view from above, of the section
W, H, D = 262.0, 20.0, 160.0             # panel width and height, depth of the card
HOLES = (3.0, 258.9)                     # screws of the panel, 255.85 mm apart (standard for 6 U)
HANDLES = (13.5, 231.0)                  # left ends of the handles, 17.5 mm wide
WINDOW = (39.0, 112.5)                   # what the closed housing leaves open at slot 4
CF = (116.0, 50.0)                       # connector of the CF cable (44 pins, 2.0 mm), today's cable is at 120-171
CENTR, KBD = 77.8, 206.0                 # centres of the D-sub connectors of the ZVE
SB = (170.0, 73.0, 28.0, 40.0)           # socket board: left, width, distance from the panel, depth
ROWS = (31.0, 46.3)                      # pin rows of the CPU socket, distance from the panel
PI = 31.3                                # component side of the Raspberry Pi 4B: card at 20.3, header 11.0
BACK = 2.0                               # its sockets begin this far behind the panel, the bent edge of the ZVE panel ends at 1.5
P3, P4, P5 = -3.8, 16.5, 36.8            # lower edges of the panels in slots 3 to 5; upper edge of the ZVE panel measured: 16.0-16.5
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
    rect(px(0), pz(H), W * S, H * S, 'panel', 3)
    rect(px(HANDLES[1]), pz(H - 1.5), 17.5 * S, (H - 6) * S, 'grip', 6)
    rect(px(HANDLES[0]), pz(H - 1.5), 17.5 * S, (H - 3) * S, 'grip', 6)
    text(px(HANDLES[0] + 8.75), pz(H / 2) + 5, T('handle', 'Griff'), 'w')
    for x in HOLES:
        out.append(f'<circle cx="{px(x):.1f}" cy="{pz(7.5):.1f}" r="{2.7 * S}" class="screw"/>')
    bot = 3.8                            # component side of the card above the lower edge of the panel
    items = [                            # left, width, bottom, height, label, row of the label
        (40.5, 4, 7, 4, T('boot button', 'Boot-Taster'), 1),
        (47.5, 10, 11.5, 3, 'LEDs', 0),
        (48.5, 9, bot, 3.5, None, 0),
        (63.2, 15.5, bot, 6.5, 'HDMI', 0),
        (83, 16.5, bot, 13.5, 'RJ45', 1),
        (102.5, 8, 6, 8, T('antenna', 'Antenne'), 0),
        (CF[0] - 2, CF[1] + 4, bot, 10, T('CF cable, 44 wires, with supply', 'CF-Kabel, 44-polig, mit Strom'), 1),
        (172, 56, H - 4, 4, T('slot for the measuring cable', 'Schlitz für das Messkabel'), 1),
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
    rect(px(166), py(146), 72.2 * S, 63.5 * S, 'cpu')
    rect(px(174.7), py(146), 63.5 * S, 70 * S, 'cpu')
    text(px(207), py(118), T('CPU cable, 50 wires,', 'CPU-Kabel, 50-polig,'), 'b')
    text(px(207), py(113), T('about 20 cm, with a loop', 'etwa 20 cm, mit Schlaufe'), 'b')
    parts = [                            # left, distance from the panel, width, depth, label
        (18, 146, 91, 11, T('connector X1: +5 V, GND, system bus', 'Stecker X1: +5 V, Masse, Systembus')),
        (20, 112, 52, 24, T('level shifters X1', 'Pegelwandler X1')),
        (78, 131, 71, 9, T('measuring header', 'Messleiste')),
        (92, 80, 30, 30, 'FPGA'),
        (22, 38, 40, 55, 'CM4'),
        (134, 82, 14, 46, None),
        (156, 78, 12, 73, None),
        (CF[0], 18, CF[1], 9, T('CF connector', 'CF-Anschluss')),
        (CF[0], 5, CF[1], 12, T('CF plug', 'CF-Stecker')),
        (40, 0, 71, 21, T('USB-C, HDMI, RJ45, antenna', 'USB-C, HDMI, RJ45, Antenne')),
    ]
    for x, y, w, h, s in parts:
        rect(px(x), py(y + h), w * S, h * S, 'part', 3)
        if s:
            text(px(x + w / 2), py(y + h / 2) + 5, s, 'w')
    vtext(px(141) + 5, py(105), T('level shifters CPU', 'Pegelwandler CPU'))
    vtext(px(162) + 5, py(114.5), T('CPU cable', 'CPU-Kabel'))
    text(px(100), py(52) + 5, T('new card, 154 × 160 mm', 'neue Karte, 154 × 160 mm'), 'b')
    rect(px(SB[0]), py(SB[2] + SB[3]), SB[1] * S, SB[3] * S, 'sock', 3)
    text(px(206.5), py(43) + 5, T('socket board on the ZVE,', 'Sockelplatine auf der ZVE,'), 'b')
    text(px(206.5), py(38) + 5, T('one slot below', 'einen Steckplatz tiefer'), 'b')
    rect(px(170.2), py(81), 72.6 * S, 23 * S, 'part', 3)
    text(px(206.5), py(69.5) + 5, T('plug, faces the inside', 'Stecker, zeigt nach innen'), 'w')
    rect(px(0), py(0), W * S, 14, 'panel')
    rect(px(CF[0] + 3), py(0) - 1, 44 * S, 16, 'cab')
    text(px(65), py(0) + 36, T('panel of the card', 'Blende der Karte'), 's')
    text(px(CF[0] + 25), py(0) + 36, T('to the CF adapter', 'zum CF-Adapter'), 's')


def stack(qx, qz, s, lift=0, names=False):
    """Section at the CPU socket. lift: socket board raised by lift mm."""
    def box(y, z, d, h, cls, r=0):
        rect(qx(y), qz(z + h), d * s, h * s, cls, r)

    def name(y, z, en, de, cls='w'):
        if names:
            text(qx(y), qz(z) + 5, T(en, de), cls)
    box(0, -1.6, 160 if not names else 90, 1.6, 'pcb')
    box(-2.5, P3, 2.5, 20, 'panel')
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
        box(ROWS[0] - 1.5, 4.5 + 4.2 * k, ROWS[1] - ROWS[0] + 3, 4.1, 'spare')
        name(mid, 6.6 + 4.2 * k, f'spare socket {k + 1}', f'Schonsockel {k + 1}')
    for y in ROWS:
        box(y - .3, 9.6 + lift, .6, 5, 'pin')
        box(y - 1.2, 13 + lift, 2.4, 3.5, 'spare')
    box(SB[2], SBZ + lift, SB[3], 1.6, 'pcb')
    box(58, SBZ + 1.6 + lift, 9, 9.2, 'con')        # box header, opening to the inside of the machine
    box(56, SBZ + 1.6 + lift, .6, 6.5, 'pin')
    box(53.5, SBZ + 1.6 + lift, .6, 4, 'pin')
    box(53.5, 20.5 + lift, 4.6, .6, 'pin')
    box(56, 23 + lift, 2.5, .6, 'pin')
    box(64, 19.2 + lift, 14, 7, 'plug', 2)


def socket_board():
    s = 9.5                              # 1. view from above
    x1, y1 = 40, 90

    def qx(x):
        return x1 + (x - 160) * s

    def qy(y):
        return y1 + (100 - y) * s

    def box(x, y, w, d, cls, r=0):
        rect(qx(x), qy(y + d), w * s, d * s, cls, r)
    text(x1, 38, T('1. Socket board from above, parts of the ZVE below it in grey', '1. Sockelplatine von oben, darunter in Grau die Teile der ZVE'), 'h', 'start')
    text(x1, 66, T('Rear of the machine at the bottom', 'Die Rückseite des Rechners ist unten'), 's', 'start')
    box(160, 0, 87.6, 100, 'zve')
    box(245.1, 0, 5, 100, 'rail')
    text(qx(251), qy(90), T('guide rail', 'Führungsschiene'), 's', 'start')
    text(qx(251), qy(90) + 20, T('of slot 4', 'von Steckplatz 4'), 's', 'start')
    for x, w in ((221, 16), (202, 15.7), (184, 14.3), (166, 14)):
        box(x, 49.7, w, 37, 'busx')
    for x, w in ((221, 16), (202, 15.7), (184, 14.3)):
        text(qx(x + w / 2), qy(83.5), 'EPROM', 's')
    box(160, 29.4, 22.8, 13.4, 'busx')
    text(qx(165), qy(35.5), '8251', 's')
    box(179.5, 0, 53, 13, 'busx')
    text(qx(KBD), qy(6), T('keyboard connector', 'Tastaturbuchse'), 't')
    for x in (207, 217):
        box(x, 20.4, 9, 5.8, 'busx')
    box(174.7, 76, 63.5, 24, 'cpu')
    box(SB[0], SB[2], SB[1], SB[3], 'sock2', 4)
    for y in ROWS:
        for k in range(20):
            out.append(f'<circle cx="{qx(191.2 + 2.5 * k):.1f}" cy="{qy(y):.1f}" r="5.5" class="pin"/>')
    text(qx(215), qy(39.5), T('CPU socket below, 40 round pins', '8086-Sockel darunter, 40 runde Stifte'), 'b')
    text(qx(215), qy(39.5) + 22, T('board 73 × 40 mm, 2 layers', 'Platine 73 × 40 mm, 2 Lagen'), 'b')
    for x in (187, 241):
        out.append(f'<circle cx="{qx(x):.1f}" cy="{qy(38.6):.1f}" r="{1.6 * s:.0f}" class="screw"/>')
    line([(qx(187), qy(36.6)), (qx(187), qy(23.5))], 'lead')
    text(qx(187), qy(21), T('hole for a pull strap', 'Loch für Zugschlaufe'), 't')
    box(170.2, 58, 72.6, 9, 'con', 2)
    text(qx(206.5), qy(62), T('box header, 50 pins', 'Wanne, 50-polig'), 'w')
    box(170.2, 67, 72.6, 11, 'plug', 2)
    text(qx(206.5), qy(72), T('plug of the CPU cable', 'Stecker des CPU-Kabels'), 'w')
    text(qx(206.5), qy(93), T('CPU cable, runs into the machine', 'CPU-Kabel, läuft ins Innere'), 'b')
    for k in range(25):
        for y in (53.8, 56.3):
            out.append(f'<circle cx="{qx(176 + 2.54 * k):.1f}" cy="{qy(y):.1f}" r="3.2" class="pin"/>')
    box(160, -2.5, 102, 2.5, 'panel')
    # 2. section
    s2, x0, top = 9.5, 230, qy(-2.5) + 120

    def ax(y):
        return x0 + y * s2

    def az(z):
        return top + (42 - z) * s2
    text(40, top - 56, T('2. Section with the heights in mm', '2. Schnitt mit den Höhen in mm'), 'h', 'start')
    text(40, top - 28, T('Rear of the machine on the left', 'Die Rückseite des Rechners ist links'), 's', 'start')
    rect(ax(0), az(40.6), 90 * s2, 1.6 * s2, 'pcb')
    rect(ax(0), az(39), 90 * s2, 3 * s2, 'zve')
    rect(ax(-2.5), az(42), 2.5 * s2, (42 - P5) * s2, 'panel')
    rect(ax(-2.5), az(P4 + 20), 2.5 * s2, 20 * s2, 'panel')
    text(ax(92), az(39.8) + 6, T('KES, slot 5', 'KES, Steckplatz 5'), 'b', 'start')
    text(ax(-4), az(26), T('panel of slot 4,', 'Slotblech von'), 't', 'end')
    text(ax(-4), az(26) + 21, T('one piece', 'Platz 4, einteilig'), 't', 'end')
    out.append(f'<path d="M{ax(78):.1f},{az(22.7):.1f} L{ax(90):.1f},{az(22.7):.1f}" class="wire"/>')
    stack(ax, az, s2, names=True)
    line([(ax(0), az(13.5)), (ax(90), az(13.5))], 'limit')
    text(ax(92), az(13.5) + 6, T('highest part of the ZVE 13.5', 'höchstes Teil der ZVE 13,5'), 's', 'start')
    line([(ax(74), az(36)), (ax(74), az(28.9))], 'dim')
    text(ax(75.5), az(31.8), T('about 8 mm free', 'etwa 8 mm frei'), 't', 'start')
    text(ax(38.6), az(20.5), T('socket board', 'Sockelplatine'), 'b')
    text(ax(62.3), az(27.9), T('header', 'Wanne'), 't')
    text(ax(92), az(22.7) + 6, T('CPU cable', 'CPU-Kabel'), 't', 'start')
    text(ax(92), az(-.8) + 6, T('ZVE, slot 3', 'ZVE, Steckplatz 3'), 'b', 'start')
    text(40, az(-7.5), T('All sizes from photos or typical values, about ±2 mm. They are measured before the design.',
                         'Alle Maße aus Fotos oder Richtwerte, etwa ±2 mm. Vor dem Entwurf wird nachgemessen.'), 's', 'start')
    return az(-7.5) + 26, 1330


def fitting():
    s, y0 = 5.0, 0
    steps_ = [                           # title, lift of the socket board, position of ZVE and card, machine drawn
        (T('1. On the table: press the socket board straight down into the CPU socket. The CPU cable is plugged in at both ends.',
           '1. Auf dem Tisch: Sockelplatine gerade in den 8086-Sockel drücken. Das CPU-Kabel steckt schon an beiden Enden.'), 8, 0, 0, False),
        (T('2. Push both cards into slots 3 and 4 together, the new card a little ahead.',
           '2. Beide Karten zusammen in die Steckplätze 3 und 4 schieben, die neue Karte etwas voraus.'), 0, -62, -56, True),
        (T('3. Press the new card home first, then the ZVE. The loop of the cable takes up the difference.',
           '3. Zuerst die neue Karte ganz eindrücken, dann die ZVE. Die Kabelschlaufe gleicht den Unterschied aus.'), 0, -10, 0, True),
        (T('4. Fasten both panels. To take the cards out, do the same in reverse order.',
           '4. Beide Slotbleche anschrauben. Ausbau genau umgekehrt.'), 0, 0, 0, True),
    ]
    for n, (title, lift, dz, dc, machine) in enumerate(steps_, 1):
        top = y0 + 56

        def qx(y, d=0):
            return 370 + (y + d) * s

        def qz(z, top=top):
            return top + (42 - z) * s

        def box(y, z, d, h, cls, r=0, off=0):
            rect(qx(y, off), qz(z + h), d * s, h * s, cls, r)
        text(40, y0 + 32, title, 'b', 'start')
        if machine:
            box(0, 39, 160, 1.6, 'pcb')
            box(-2.5, P5, 2.5, 42 - P5, 'panel')
            text(qx(80), qz(36.3) + 4, T('KES, slot 5', 'KES, Steckplatz 5'), 's')
            box(161, -4.5, 4, 46.5, 'bus')
            text(qx(167), qz(20), T('backplane', 'Rückverdrahtung'), 't', 'start')
        box(0, 18.7, 160, 1.6, 'ghost', 0, dc)
        box(-2.5, P4, 2.5, 20, 'panel', 0, dc)
        stack(lambda y: qx(y, dz), qz, s, lift)
        z = 22.7 + lift
        out.append(f'<path d="M{qx(78, dz):.1f},{qz(z):.1f} C{qx(92, dz):.1f},{qz(z):.1f} {qx(94, dz):.1f},{qz(15.5):.1f} {qx(104, dz):.1f},{qz(15.5):.1f} '
                   f'S{qx(116, dc):.1f},{qz(20):.1f} {qx(122, dc):.1f},{qz(20.3):.1f}" class="wire2"/>')
        box(78, 20.3, 73, 9, 'part', 2, dc)
        text(qx(114, dc), qz(24.8) + 6, T('CPU cable at the new card', 'CPU-Kabel an der neuen Karte'), 'w')
        text(qx(105, dz), qz(5), T('ZVE, slot 3', 'ZVE, Steckplatz 3'), 'b')
        if n == 1:
            text(qx(162), qz(19.5) + 6, T('new card, slot 4', 'neue Karte, Platz 4'), 't', 'start')
        else:
            text(qx(24, dc), qz(29), T('new card, slot 4', 'neue Karte, Platz 4'), 't')
        if n == 1:
            for y in ROWS:
                line([(qx(y), qz(42)), (qx(y), qz(29.5))], 'arrow')
        if n == 2:
            for z, off in ((1, dz), (25, dc)):
                line([(qx(-12, off), qz(z)), (qx(-3.5, off), qz(z))], 'arrow')
        if n == 3:
            line([(qx(-22), qz(25)), (qx(-4), qz(25))], 'arrow')
            text(qx(-23), qz(25) + 6, T('first', 'zuerst'), 't', 'end')
            line([(qx(-32), qz(1)), (qx(-20), qz(1))], 'arrow')
            text(qx(-33), qz(1) + 6, T('then', 'danach'), 't', 'end')
        y0 = qz(-4.5) + 16
    text(40, y0 + 18, T('Green dashed: the new card lies to the left of the CPU socket, not above it. It goes first, because the sockets of the',
                        'Grün gestrichelt: Die neue Karte liegt links neben dem 8086-Sockel, nicht darüber. Sie geht voraus, weil die Buchsen des'), 's', 'start')
    text(40, y0 + 40, T('Raspberry Pi 4B are behind the bent edge of the ZVE panel.', 'Raspberry Pi 4B hinter der umgebogenen Kante des ZVE-Slotblechs sitzen.'), 's', 'start')
    return y0 + 58, 1370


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
    box(166, 82.5, 72.2, 63.5, 'cpu')
    box(174.7, 60, 63.5, 86, 'cpu')
    text(qx(207), qy(112), T('CPU cable', 'CPU-Kabel'), 'b')
    box(14.2, -105, 153.8, 265, 'card', 4)
    box(18, 146, 91, 11, 'part', 3, T('X1: +5 V, GND, system bus', 'X1: +5 V, Masse, Systembus'))
    box(20, 112, 60, 22, 'part', 3, T('level shifters X1', 'Pegelwandler X1'))
    box(122, 64, 26, 63, 'part', 3, T('level|shifters|CPU', 'Pegel-|wandler|CPU'))
    box(156, 78, 12, 73, 'part', 3)
    vtext(qx(162) + 5, qy(114.5), T('CPU cable', 'CPU-Kabel'))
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
        sb(-2.5, z + P3, 2.5, 20, 'panel')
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
    sb(-2.5, P3, 2.5, 20, 'panel')
    sb(-2.5, P3 + 18.5, 4, 1.5, 'panel')
    sb(-2.5, P5, 2.5, 42 - P5, 'panel')
    sb(-2.5, P5, 4, 1.5, 'panel')
    sb(-2.5, P4, 2.5, face - 8.3 - P4, 'panel')
    sb(-2.5, 35, 2.5, P4 + 20 - 35, 'panel')
    sb(28, card - 1.6, 70, 1.6, 'pcb')
    text(ax(60), az(card - 1.6) + 20, T('new card, slot 4', 'neue Karte, Steckplatz 4'), 'b')
    sb(BACK + 3, face, 85, 1.6, 'pi')
    for y in (7.5, 12.5, 17.5, 35.5, 45.5, 55.5, 65.5, 75.5):
        sb(y, face + 1.6, .6, 1, 'pin')
    text(ax(91), az(face + .1), 'Raspberry Pi 4B', 'b', 'start')
    sb(BACK, face - 16, 17.5, 16, 'con', 2)
    text(ax(BACK + 8.7), az(face - 8) + 5, T('USB, 16 high', 'USB, 16 hoch'), 'w')
    sb(32, card, 51, 8.5, 'part', 2)
    text(ax(57), az(card + 4.2) + 5, T('pin header, 40 pins', 'Steckleiste, 40-polig'), 'w')
    sb(32, card + 8.5, 51, 2.5, 'spare')
    line([(ax(0), az(13.5)), (ax(98), az(13.5))], 'limit')
    line([(ax(0), az(kes)), (ax(98), az(kes))], 'limit')
    for z1, z2, en, de in ((13.5, face - 16, 'gap 1.8', 'Luft 1,8'), (face + 2.6, kes, 'gap 2.1', 'Luft 2,1')):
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
    box(left - 1, 0, 58, 28, 'cut')
    box(18, 146, 91, 11, 'part', 3, T('X1: +5 V, GND, system bus', 'X1: +5 V, Masse, Systembus'))
    box(20, 112, 52, 24, 'part', 3, T('level shifters X1', 'Pegelwandler X1'))
    box(76, 131, 73, 9, 'part', 3, T('measuring header', 'Messleiste'))
    box(18, 45, 24, 24, 'part', 3, 'FPGA')
    box(134, 78, 14, 50, 'part', 3)
    vtext(qx(141) + 5, qy(103), T('level shifters CPU', 'Pegelwandler CPU'))
    box(156, 78, 12, 73, 'part', 3)
    vtext(qx(162) + 5, qy(114.5), T('CPU cable', 'CPU-Kabel'))
    box(CF[0], 18, CF[1], 9, 'part', 3, T('CF connector', 'CF-Anschluss'))
    box(left, BACK + 3, 56, 85, 'pi', 6)
    box(left + 1, 32, 5, 51, 'part', 2)
    text(qx(left + 32), qy(70), 'Raspberry Pi 4B', 'b')
    text(qx(left + 32), qy(70) + 22, T('upside down', 'kopfüber'), 't')
    for x, w, d, n in ((2.3, 16, 21.3, 'RJ45'), (21.5, 15, 17.5, 'USB'), (39.5, 15, 17.5, 'USB')):
        box(left + x, BACK, w, d, 'con', 2, n)
    for y, w, n in ((78.3, 9, 'USB-C'), (63.5, 7, 'Micro-HDMI'), (50, 7, None)):
        box(left + 52, y - w / 2, 5, w, 'con', 1)
        if n:
            text(qx(left + 59), qy(y) + 6, n, 's', 'start')
    text(qx(left + 28), qy(28) - 8, T('cut-out in the card', 'Aussparung in der Karte'), 's')
    box(0, -2.5, W, 2.5, 'panel')
    box(left + 1.8, -2.5, 17, 2.5, 'cut')
    box(left + 20.2, -2.5, 35.5, 2.5, 'cut')
    # panel
    yp = qy(-2.5) + 100
    text(40, yp - 32, T('3. Panel from the rear', '3. Slotblech von hinten'), 'h', 'start')

    def pz(z):
        return yp + (P4 + 20 - z) * k
    rect(qx(0), pz(P4 + 20), W * k, H * k, 'panel', 3)
    rect(qx(HANDLES[1]), pz(P4 + 18.2), 17.5 * k, 14 * k, 'grip', 6)
    rect(qx(HANDLES[0]), pz(P4 + 18.2), 17.5 * k, 16.5 * k, 'grip', 6)
    for x in HOLES:
        out.append(f'<circle cx="{qx(x):.1f}" cy="{pz(P4 + 7.5):.1f}" r="{2.7 * k:.1f}" class="screw"/>')
    rect(qx(left + 1.8), pz(35), 17 * k, 16.4 * k, 'con', 2)
    text(qx(left + 10.3), pz(face - 6), 'RJ45', 'w')
    rect(qx(left + 20.2), pz(35), 35.5 * k, 12 * k, 'con', 2)
    for x in (21.5, 39.5):
        text(qx(left + x + 7.5), pz(face - 4), 'USB', 'w')
    rect(qx(40.5), pz(face - 3), 4 * k, 4 * k, 'grip', 3)
    for x in (105, 108.3, 111.6):
        out.append(f'<circle cx="{qx(x):.1f}" cy="{pz(face - 5):.1f}" r="{1.3 * k:.1f}" class="led"/>')
    line([(qx(42.5), pz(P4 + 20) - 6), (qx(42.5), pz(face - 3) - 1)], 'lead')
    text(qx(42.5), pz(P4 + 20) - 10, T('boot button', 'Boot-Taster'), 's')
    line([(qx(108.3), pz(P4 + 20) - 6), (qx(108.3), pz(face - 3.7) - 1)], 'lead')
    text(qx(108.3), pz(P4 + 20) - 10, 'LEDs', 's')
    rect(qx(CF[0] - 2), pz(30.5), 54 * k, 10 * k, 'hole', 2)
    text(qx(CF[0] + 25), pz(24.5), T('CF cable', 'CF-Kabel'), 'w')
    line([(qx(WINDOW[0]), pz(P4) + 8), (qx(WINDOW[0]), pz(P4) + 18), (qx(WINDOW[1]), pz(P4) + 18), (qx(WINDOW[1]), pz(P4) + 8)], 'dim')
    text(qx(sum(WINDOW) / 2), pz(P4) + 38, T('reachable with the housing closed', 'bei geschlossenem Gehäuse erreichbar'), 's')
    text(40, pz(P4) + 72, T('Heights of the Raspberry Pi from drawings, panel of the ZVE measured to 0.5 mm. Everything is measured again before the design.',
                              'Höhen des Raspberry Pi aus Zeichnungen, Slotblech der ZVE auf 0,5 mm gemessen. Vor dem Entwurf wird alles nachgemessen.'), 's', 'start')
    return pz(P4) + 92, 1345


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
    for z in (P3, P4, P5):
        box(34, z, 82, 20, 'panel')
    text(qx(75), az(46), T('slot 5: KES', 'Steckplatz 5: KES'), 'b')
    text(qx(39), az(24.5), T('slot 4', 'Platz 4'), 'b')
    text(qx(36), az(10), T('slot 3:', 'Platz 3:'), 'b', 'start')
    text(qx(36), az(10) + 21, 'ZVE', 'b', 'start')
    box(CENTR - 27, 1.7, 54, 10, 'busx', 6)
    text(qx(CENTR), az(6), 'Centronics', 't')
    box(left + 1.8, 18.6, 17, 16.4, 'con', 2)
    box(left + 4.4, PI - 11.4, 11.8, 7, 'hole')
    box(left + 7.3, PI - 4.4, 6, 3, 'hole')
    text(qx(left + 10.3), az(17), 'RJ45', 't')
    box(left + 3.3, PI - 12, 14, 14, 'body', 4)
    text(qx(left + 10.3), az(PI - .2), T('latch', 'Rastnase'), 'w')
    box(left + 20.2, 23, 35.5, 12, 'con', 2)
    text(qx(left + 38), az(32.6), T('USB, two ports', 'USB, zwei Anschlüsse'), 'w')
    text(qx(left + 38), az(17.6), T('lower ports covered', 'untere Anschlüsse verdeckt'), 's')
    for x in (21.5, 39.5):
        box(left + x + .95, PI - 4 - 2.85, 13.1, 5.7, 'hole')
        box(left + x - .5, PI - 4 - 3.95, 16, 7.9, 'body', 4)
    # section
    y0 = az(P3) + 110
    x1 = 580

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
    sb(0, .9, 13, 12.5, 'busx')
    sb(-8, 2.3, 8, 9.3, 'busx')
    sb(-2.5, P3, 2.5, 20, 'panel')
    sb(-2.5, P3 + 18.5, 4, 1.5, 'panel')
    sb(-2.5, P5, 2.5, 43 - P5, 'panel')
    sb(-2.5, P5, 4, 1.5, 'panel')
    sb(-2.5, P4, 2.5, PI - 8.3 - P4, 'panel')
    sb(-2.5, 35, 2.5, P4 + 20 - 35, 'panel')
    sb(28, 18.7, 12, 1.6, 'pcb')
    sb(32, 20.3, 8, 8.5, 'part')
    sb(32, 28.8, 8, 2.5, 'spare')
    sb(BACK + 3, PI, 40 - BACK - 3, 1.6, 'pi')
    for y in (7.5, 12.5, 17.5, 35.5):
        sb(y, PI + 1.6, .6, 1, 'pin')
    sb(BACK, usb, 17.5, 16, 'con', 2)
    text(ax(BACK + 8.7), bz(usb + 8) + 6, T('USB socket', 'USB-Buchse'), 'w')
    sb(BACK - 22, PI - 4 - 3.95, 22, 7.9, 'bodyf', 6)
    text(ax(BACK - 13.5), bz(PI - 4) + 6, T('USB plug', 'USB-Stecker'), 't')
    for z, en, de in ((40, 'KES, slot 5', 'KES, Steckplatz 5'), (32.1, 'Raspberry Pi 4B', 'Raspberry Pi 4B'), (24.6, 'header', 'Steckleiste'),
                      (19.5, 'new card, slot 4', 'neue Karte, Steckplatz 4'), (-.8, 'ZVE, slot 3', 'ZVE, Steckplatz 3')):
        text(ax(41), bz(z) + 6, T(en, de), 'b', 'start')
    text(ax(6.5), bz(6.5), 'Centronics', 's')
    line([(ax(-3.2), bz(P3 + 20)), (ax(-29), bz(P3 + 20))], 'limit')
    text(ax(-29.5), bz(P3 + 20) + 14, T('panel of the ZVE 16.0–16.5', 'Slotblech ZVE 16,0–16,5'), 't', 'end')
    line([(ax(-3.2), bz(P4 + 2.5)), (ax(-29), bz(P4 + 2.5))], 'lead')
    text(ax(-29.5), bz(P4 + 2.5) + 2, T('panel closed at the bottom', 'Blende unten geschlossen'), 't', 'end')
    line([(ax(20), bz(13.5)), (ax(40), bz(13.5))], 'limit')
    text(ax(41), bz(13.5) + 6, T('highest part of the ZVE 13.5', 'höchstes Teil der ZVE 13,5'), 's', 'start')
    text(ax(41), bz(KES + .8) + 6, T('solder pins of the KES 36', 'Lötstifte der KES 36'), 's', 'start')
    text(40, bz(P3) + 40, T('Panel of the ZVE measured to 0.5 mm, its bent edge roughly. Position of the USB ports and latch of the RJ45 plug estimated.',
                            'Slotblech der ZVE auf 0,5 mm gemessen, die umgebogene Kante grob. Lage der USB-Anschlüsse und der Rastnase geschätzt.'), 's', 'start')
    return bz(P3) + 60, 1360


def reader():
    """USB card reader for the CF card behind the housing cover. Positions of cover, slit and screws taken from photos, about 3 mm accurate;
    USB socket and CF slot of the reader taken from the pictures in its data sheet."""
    s, x0, y1 = 5.0, 60, 150                 # mm to units, left edge, upper edge of the cover

    def qx(x):
        return x0 + (x - 34) * s

    def qy(y):                               # below the upper edge of the cover
        return y1 + y * s

    def box(x, y, w, h, cls, r=0):
        rect(qx(x), qy(y), w * s, h * s, cls, r)
    text(40, 36, T('1. From the rear, housing cover transparent', '1. Von hinten, Gehäusedeckel durchsichtig'), 'h', 'start')
    names = ('ABG', 'KGS', 'KES', T('new', 'neu'), 'ZVE')
    for n, name in enumerate(names):
        box(34, 16 + 20.32 * n, 212, 20, 'panel')
        text(qx(36), qy(16 + 20.32 * n + 10) + 6, f'{7 - n}: {name}', 'b', 'start')
    for x, y, w, label in ((86.5, 26, 16, 'VIDEO'), (78, 46, 39, 'PRINT'), (212, 46, 39, 'TABL'), (77.8, 107, 39, 'Centronics')):
        box(x - w / 2, y - 5, w, 10, 'busx', 6)
        text(qx(x), qy(y) + 6, label, 's')
    box(49.3, 78.5, 14, 14, 'con', 2)
    text(qx(56.3), qy(86) + 5, 'RJ45', 'w')
    for x in (68.5, 86.5):
        box(x, 82, 13.1, 5.7, 'con', 2)
    # cover: everything right of the large opening
    pts = [(112, 0), (246, 0), (246, 118.5), (112, 118.5)]
    out.append('<path fill-rule="evenodd" class="veil" d="M' + 'L'.join(f'{qx(x):.1f},{qy(y):.1f}' for x, y in pts) + 'Z' +
               'M' + 'L'.join(f'{qx(x):.1f},{qy(y):.1f}' for x, y in ((176, 41.6), (238, 41.6), (238, 60.6), (176, 60.6))) + 'Z"/>')
    text(qx(211), qy(76), T('housing cover', 'Gehäusedeckel'), 'b')
    text(qx(207), qy(65), T('opening for TABL', 'Öffnung für TABL'), 'b')
    box(112, 0, 1.5, 118.5, 'wall')          # edge of the large opening, bent inwards
    box(116.5, 0, 53, 1.6, 'cut')
    box(121.6, -14, 42.8, 36.4, 'cardcf', 3)
    text(qx(143), qy(-6), T('CF card', 'CF-Karte'), 'b')
    box(114.7, 2, 56.6, 43.5, 'pif', 4)
    text(qx(143), qy(15), T('USB card reader', 'USB-Kartenleser'), 'b')
    text(qx(143), qy(15) + 22, '56,6 × 43,5 × 13,2 mm' if DE else '56.6 × 43.5 × 13.2 mm', 't')
    box(114.7, 25, 5, 8, 'con', 2)
    text(qx(121), qy(29) + 6, 'Mini-B', 't', 'start')
    box(103.5, 23, 11, 20, 'limit', 5)
    line([(qx(98), qy(8)), (qx(106), qy(22.5))], 'lead')
    text(qx(110), qy(6), T('no space for a plug', 'kein Platz für einen Stecker'), 't', 'end')
    for x, y in ((118, 39.6), (176, 9)):
        out.append(f'<circle cx="{qx(x):.1f}" cy="{qy(y):.1f}" r="11" class="screw"/>')
    text(qx(180), qy(9) + 6, T('two present screws', 'zwei vorhandene Schrauben'), 's', 'start')
    # cable: plug angled upwards, under the edge of the cover, through the lower side of the reader to its board
    line([(qx(93), qy(72)), (qx(93), qy(69)), (qx(96), qy(66.5)), (qx(140), qy(66.5)), (qx(143), qy(63)), (qx(143), qy(45.5))], 'usb')
    box(86, 68, 14, 21, 'bodyf', 5)
    text(qx(84), qy(72) + 6, T('plug angled upwards', 'Stecker nach oben gewinkelt'), 't', 'end')
    text(qx(117), qy(72) + 4, T('USB cable', 'USB-Kabel'), 't', 'start')
    # section
    y0 = qy(118) + 230
    d0, k = 330, 9.0                         # position of the rear wall, mm to units

    def ax(d):                               # distance from the outer side of the rear wall towards the cards
        return d0 + d * k

    def az(y):
        return y0 + y * k

    def sb(d, y, w, h, cls, r=0):
        rect(ax(d), az(y), w * k, h * k, cls, r)
    text(40, y0 - 160, T('2. Section through the reader, seen from the side', '2. Schnitt durch den Kartenleser, von der Seite'), 'h', 'start')
    gap = 21.5
    for n, name in enumerate(names[:3]):
        y = 16 + 20.32 * n
        sb(gap, y, 2.5, 20, 'panel')
        sb(gap + 2.5, y + 15.5, 30, 1.6, 'pcb')
        text(ax(gap + 34), az(y + 16.5) + 6, f'{name}, ' + T('slot', 'Steckplatz') + f' {7 - n}', 'b', 'start')
    sb(0, 0, 1.5, 74, 'wall')
    sb(9.5, 0, 10.5, 1.5, 'wall')
    sb(5.35, -14, 3.3, 36.4, 'cardcf', 2)
    sb(1.5, 6, 1, 34, 'bead')
    sb(2.5, 2, 13.2, 43.5, 'pif', 5)
    line([(ax(8), az(29)), (ax(8), az(60)), (ax(11), az(63)), (ax(11), az(74))], 'usb')
    text(ax(12.3), az(14), T('reader', 'Leser'), 'b')
    text(ax(10.5), az(-10), T('CF card, inserted from above', 'CF-Karte, von oben gesteckt'), 't', 'start')
    text(ax(-2), az(1.5) + 5, T('present slit', 'vorhandener Schlitz'), 't', 'end')
    text(ax(-2), az(23) + 5, T('foam tape or holder', 'Klebepad oder Halter'), 't', 'end')
    text(ax(-2), az(48) + 5, T('cable, soldered to the board', 'Kabel, an die Platine gelötet'), 't', 'end')
    text(ax(-2), az(66) + 5, T('rear wall of the cover', 'Rückwand des Deckels'), 't', 'end')
    line([(ax(15.7), az(66)), (ax(gap), az(66))], 'dim')
    line([(ax(15.7), az(45.5)), (ax(15.7), az(68))], 'lead')
    text(ax(gap + 4), az(66) + 5, T('about 5 mm free (estimate)', 'etwa 5 mm frei (geschätzt)'), 't', 'start')
    text(40, az(74) + 50, T('Taken from photos: positions about 3 mm, depth behind the cover about 20 to 23 mm. Reader: pictures in the data sheet.',
                            'Aus Fotos entnommen: Lage auf etwa 3 mm, Tiefe hinter dem Deckel etwa 20 bis 23 mm. Leser: Bilder im Datenblatt.'), 's', 'start')
    return az(74) + 75, 1180


if sys.argv[2] == 'panel':
    panel_view()
    top_view()
    h, w = YT + D * S + 60, X0 * 2 + W * S
else:
    h, w = {'socket': socket_board, 'fitting': fitting, 'test': test_setup, 'pi4': pi4, 'plugs': plugs, 'reader': reader}[sys.argv[2]]()
CSS = '''text{font-family:"DejaVu Sans",Arial,sans-serif;fill:#1d2733}.t{font-size:17px}.h{font-size:24px;font-weight:bold}.s{font-size:16px;fill:#51606f}
.b{font-size:17px;font-weight:bold}text.w{font-size:16px;fill:#fff}.panel{fill:#d9d6cb;stroke:#77746a;stroke-width:1.5}.cover{fill:#f0e3c8;stroke:#b4541a;stroke-width:1.5}
.grip{fill:#2b2d30}.con,.part{fill:#28435e;stroke:#0f2236}.led{fill:#3f9c55}.screw{fill:#c9ccd0;stroke:#4b4f55;stroke-width:2}.hole{fill:#4b4f55}.plug{fill:#b4541a}.notch{fill:#fff;stroke:#b4541a;stroke-width:2}.lead{fill:none;stroke:#8592a0;stroke-width:1.2}
.card{fill:#dcebdc;stroke:#3a7a48;stroke-width:2}.pcb{fill:#5f9d6c;stroke:#2f6a3c}.ghost{fill:#dcebdc;stroke:#3a7a48;stroke-dasharray:6 4}.pin{fill:#a88b3a}
.bus{fill:#6a6f75}.busx{fill:#e6e8ea;stroke:#6a6f75}.sock{fill:#fbeedb;fill-opacity:.92;stroke:#b4541a;stroke-width:2}.cab{fill:#cfd5db}.cpu{fill:#aebac6}
.wire{fill:none;stroke:#8d9aa7;stroke-width:7}.wire2{fill:none;stroke:#7f8d9b;stroke-width:5}.arrow{fill:none;stroke:#b4541a;stroke-width:4;marker-end:url(#a)}.dim{fill:none;stroke:#b4541a;stroke-width:3}
.zve{fill:#f3f5f2;stroke:#9aa39a;stroke-width:1.5}.rail{fill:#9aa0a6}.bead{fill:#dd9a3a}.spare{fill:#7d92a8;stroke:#28435e}
.sock2{fill:#fbeedb;fill-opacity:.5;stroke:#b4541a;stroke-width:3}.limit{fill:none;stroke:#c0392b;stroke-width:2;stroke-dasharray:9 6}.tab{fill:none;stroke:#b4541a;stroke-width:9}.pi{fill:#cfe3f5;stroke:#2f6da3;stroke-width:2;fill-opacity:.93}.gap{fill:#77746a}.gapw{fill:#fff}.body{fill:none;stroke:#f0a060;stroke-width:3;stroke-dasharray:8 5}.bodyf{fill:#b4541a;fill-opacity:.16;stroke:#b4541a;stroke-width:2;stroke-dasharray:8 5}.cut{fill:#fff;stroke:#b4541a;stroke-width:2;stroke-dasharray:8 5}
.veil{fill:#3a4048;fill-opacity:.32;stroke:#1d2733;stroke-width:2}.wall{fill:#3a4048}.cardcf{fill:#f3c98b;stroke:#b4541a;stroke-width:2}.pif{fill:#cfe3f5;stroke:#2f6da3;stroke-width:2;fill-opacity:.88}.usb{fill:none;stroke:#2f6da3;stroke-width:10;stroke-linejoin:round}'''
MARK = '<defs><marker id="a" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="#b4541a"/></marker></defs>'
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.0f} {h:.0f}" width="{w:.0f}" height="{h:.0f}"><style>{CSS}</style>{MARK}'
      '<rect width="100%" height="100%" fill="#fff"/>\n' + '\n'.join(out) + '\n</svg>')
