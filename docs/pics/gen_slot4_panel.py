#!/usr/bin/env python3
"""Draw the slot 4 card of the Raspberry Pi plan to scale.

Usage: gen_slot4_panel.py en|de panel|steps > file.svg
panel: panel, view from above, section at the CPU socket. steps: fitting the card, seen from the rear.
All positions in mm: x from the left end of the panel (seen from the rear), y from the panel into the machine,
z above the component side of the ZVE. The size of the panel is measured, the holes follow the standard for
6 U panels, connector sizes are typical values, the handles are taken from photos. Measure before use
(task A5 of raspi-adapter-plan.md).
"""
import sys

DE = sys.argv[1] == 'de'
S = 5.0                                  # pixels per mm
X0, YP, YT, YS = 60, 180, 440, 1375      # left margin, top of panel view, of the view from above, of the section
W, H, D = 262.0, 20.0, 160.0             # panel width and height, depth of the card
SPLIT = 146.0                            # border between the panel of the card and the cover
HOLES = (3.0, 258.9)                     # screws of the panel, 255.85 mm apart (standard for 6 U)
HANDLES = (13.5, 231.0)                  # left ends of the handles, 17.5 mm wide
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
        (36, 4, 7, 4, T('boot button', 'Boot-Taster'), 1),
        (44, 10, 7.5, 3, 'LEDs', 0),
        (57, 10, bot, 3.5, 'USB-C', 1),
        (71, 14.5, bot, 7, 'USB-A', 0),
        (90, 15.5, bot, 6.5, 'HDMI', 1),
        (110, 16.5, bot, 13.5, 'RJ45', 0),
        (134, 8, 6, 8, T('antenna', 'Antenne'), 1),
        (149, 9, H - 4, 4, T('CF supply', 'CF-Strom'), 0),
        (162, 68, H - 4, 4, T('slot for CF cable and measuring cable', 'Schlitz für CF-Kabel und Messkabel'), 1),
    ]
    for x, w, z, h, s, row in items:
        if s == 'LEDs':
            for k in range(3):
                out.append(f'<circle cx="{px(x + 1.5 + 3.5 * k):.1f}" cy="{pz(z + h / 2):.1f}" r="{1.5 * S}" class="led"/>')
        elif h == w:
            out.append(f'<circle cx="{px(x + w / 2):.1f}" cy="{pz(z + h / 2):.1f}" r="{w / 2 * S}" class="con"/>')
        else:
            rect(px(x), pz(z + h), w * S, h * S, 'con' if z < 10 else 'notch', 2)
        yl = (120, 90)[row]
        text(px(x + w / 2), yl, s)
        line([(px(x + w / 2), yl + 7), (px(x + w / 2), pz(z + h) - 2)], 'lead')
    text(px(SPLIT + 55), pz(7), T('cover, removable', 'Deckblech, abnehmbar'), 'b')
    text(px(SPLIT / 2), pz(0) + 26, T('panel of the card, about 146 mm', 'Blende der Karte, etwa 146 mm'), 's')
    text(px((SPLIT + W) / 2), pz(0) + 26, T('about 116 mm', 'etwa 116 mm'), 's')
    text(px(0), pz(0) + 56, T('Total 262 × 20 mm, screws 255.85 mm apart.', 'Gesamt 262 × 20 mm, Schraubenabstand 255,85 mm.'), 's', 'start')


def top_view():
    def py(y):
        return YT + (D - y) * S
    text(X0, YT - 60, T('2. Slot 4 from above', '2. Steckplatz 4 von oben gesehen'), 'h', 'start')
    rect(px(16), py(D) - 38, 95 * S, 34, 'bus')
    text(px(63.5), py(D) - 15, T('X1 of the backplane', 'X1 der Rückverdrahtung'), 'w')
    rect(px(148), py(D) - 38, 95 * S, 34, 'busx')
    text(px(195.5), py(D) - 15, T('X2, not used', 'X2, bleibt frei'))
    rect(px(14.2), py(D), 120 * S, D * S, 'card', 4)
    # cables first, the connectors cover their ends; flat cables with their real width
    rect(px(131), py(154), 82 * S, 51 * S, 'cab')
    rect(px(162), py(154), 51 * S, 154 * S, 'cab')
    rect(px(131), py(92.5), 86 * S, 63.5 * S, 'cpu')
    rect(px(153.5), py(92.5), 63.5 * S, 88 * S, 'cpu')
    text(px(172), py(128), T('CF cable, 40 wires', 'CF-Kabel, 40-polig'))
    text(px(174), py(62), T('CPU cable, 50 wires, about 15 cm', 'CPU-Kabel, 50-polig, etwa 15 cm'), 'b')
    parts = [                            # left, distance from the panel, width, depth, label
        (18, 146, 91, 11, T('connector X1: +5 V, GND, system bus', 'Stecker X1: +5 V, Masse, Systembus')),
        (20, 106, 80, 24, T('level shifters 5 V / 3.3 V', 'Pegelwandler 5 V / 3,3 V')),
        (70, 58, 30, 30, 'FPGA'),
        (20, 34, 40, 55, 'CM4'),
        (107, 72, 9, 71, None),
        (122, 99, 12, 58.5, None),
        (122, 25, 12, 71, None),
    ]
    for x, y, w, h, s in parts:
        rect(px(x), py(y + h), w * S, h * S, 'part', 3)
        if s:
            text(px(x + w / 2), py(y + h / 2) + 5, s, 'w')
    vtext(px(111.5) + 5, py(107), T('measuring header', 'Messleiste'))
    vtext(px(128) + 5, py(128), T('CF card', 'CF-Karte'))
    vtext(px(128) + 5, py(60), T('CPU cable', 'CPU-Kabel'))
    rect(px(30), py(18), 97 * S, 18 * S, 'part', 3)
    text(px(78), py(9) + 5, T('panel connectors', 'Anschlüsse an der Blende'), 'w')
    text(px(62), py(98) + 5, T('new card, 120 × 160 mm', 'neue Karte, 120 × 160 mm'), 'b')
    rect(px(147), py(49), 86 * S, 27 * S, 'sock', 3)
    text(px(190), py(42) + 5, T('socket board on the ZVE,', 'Sockelplatine auf der ZVE,'), 'b')
    text(px(190), py(37) + 5, T('one slot below', 'einen Steckplatz tiefer'), 'b')
    rect(px(154), py(29), 71 * S, 11 * S, 'part', 3)
    text(px(189.5), py(23.5) + 5, T('plug, pushed in from the rear', 'Stecker, von hinten gesteckt'), 'w')
    rect(px(0), py(0), SPLIT * S - 2, 14, 'panel')
    rect(px(SPLIT) + 2, py(0), (W - SPLIT) * S - 2, 14, 'cover')
    text(px(70), py(0) + 36, T('panel of the card', 'Blende der Karte'), 's')
    text(px(204), py(0) + 36, T('cover', 'Deckblech'), 's')


def section():
    s, x0 = 9.0, 620                     # own scale, x of the panel plane

    def qx(y):
        return x0 + y * s

    def qz(z):
        return YS + (54 - z) * s

    def box(y, z, d, h, cls, r=0):
        rect(qx(y), qz(z + h), d * s, h * s, cls, r)
    text(X0, YS - 60, T('3. Section at the CPU socket, cover removed', '3. Schnitt am 8086-Sockel, Deckblech abgenommen'), 'h', 'start')
    text(X0, YS - 30, T('Rear of the machine on the left', 'Die Rückseite des Rechners ist links'), 's', 'start')
    for z, name in ((0, T('ZVE, slot 3', 'ZVE, Steckplatz 3')), (40.6, T('KES, slot 5', 'KES, Steckplatz 5'))):
        box(0, z - 1.6, 72, 1.6, 'pcb')
        box(-2.5, z - 4.5, 2.5, 20 if z == 0 else 17, 'panel')
        text(qx(54), qz(z - 1.6) + 24 if z == 0 else qz(z) - 10, name, 'b')
    box(48, 18.7, 24, 1.6, 'ghost')
    text(qx(50), qz(21.5), T('new card (left half, behind)', 'neue Karte (linke Hälfte, dahinter)'), 's', 'start')
    box(0, 0, 11, 12.5, 'busx')
    text(qx(5.5), qz(5.5), 'D-Sub', 's')
    box(28, 0, 17, 4.5, 'con')
    text(qx(36.5), qz(1.5), T('CPU socket', '8086-Sockel'), 'w')
    box(30, 8.7, 2, 4.3, 'pin')
    box(41, 8.7, 2, 4.3, 'pin')
    box(28, 4.5, 17, 4.2, 'con')
    text(qx(36.5), qz(6), T('spare socket', 'Schonsockel'), 'w')
    box(22, 13, 27, 1.6, 'pcb')
    text(qx(50), qz(12.8), T('socket board', 'Sockelplatine'), 't', 'start')
    box(22, 14.6, 12, 9.4, 'con')
    text(qx(28), qz(18.6), T('box header', 'Wanne'), 'w')
    box(-24, 16, 15, 7, 'con', 3)
    text(qx(-16.5), qz(18.8), T('plug', 'Stecker'), 'w')
    line([(qx(-7.5), qz(19.5)), (qx(20), qz(19.5))], 'arrow')
    out.append(f'<path d="M{qx(-24):.1f},{qz(19.5):.1f} C{qx(-34):.1f},{qz(19.5):.1f} {qx(-34):.1f},{qz(29):.1f} {qx(-22):.1f},{qz(29):.1f} L{qx(48):.1f},{qz(29):.1f}" class="wire"/>')
    text(qx(6), qz(30.5), T('CPU cable', 'CPU-Kabel'), 't', 'start')
    line([(qx(-5), qz(15.8)), (qx(-5), qz(35.8))], 'dim')
    text(qx(-6.5), qz(32.5), T('20 mm open', '20 mm offen'), 's', 'end')
    text(X0, qz(-9), T('Panel size measured, screws after the standard. All other sizes: typical values or from photos.',
                       'Blendengröße gemessen, Schrauben nach Norm. Alle anderen Maße: Richtwerte oder aus Fotos.'), 's', 'start')
    return qz(-9) + 30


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
        T('2. Push in the new card. The right part stays open, the CPU cable hangs out.',
          '2. Neue Karte einschieben. Rechts bleibt es offen, das CPU-Kabel hängt heraus.'),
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
                text(qx(100), yy + 42, name)
        for x, w in ((34, 56), (164, 56)):
            rect(qx(x), y3 + 10, w * k, 12.5 * k, 'busx', 5)
        text(qx(127), y3 + 42, T('slot 3: ZVE', 'Steckplatz 3: ZVE'))
        rect(qx(0), y4, W * k - 1, H * k, 'hole')
        if n < 4:                        # box header of the socket board, seen through the opening
            rect(qx(154), y4 + 11.8 * k, 71 * k, 8.2 * k, 'con', 2)
        if n == 1:
            text(qx(189.5), y4 + 11.8 * k + 20, T('header, socket board', 'Wanne der Sockelplatine'), 'w')
            text(qx(70), y4 + 42, T('slot 4: open', 'Steckplatz 4: offen'), 'w')
        else:
            panel(0, y4, SPLIT)
            handle(HANDLES[0], y4)
            screw(HOLES[0], y4)
            for x, w, h in ((57, 10, 3.5), (71, 14.5, 7), (90, 15.5, 6.5), (110, 16.5, 13.5)):
                rect(qx(x), y4 + (15.5 - h) * k, w * k, h * k, 'con', 2)
            text(qx(58), y4 + 16, T('new card', 'neue Karte'), 's', 'start')
        if n == 2:
            rect(qx(158), y4 + 4 * k, 63.5 * k, 30 * k, 'cpu')
            rect(qx(154), y4 + 34 * k, 71 * k, 7 * k, 'plug', 2)
            text(qx(189.5), y4 + 34 * k + 18, T('CPU plug', 'CPU-Stecker'), 'w')
            text(qx(189.5), y4 + 24 * k, T('CPU cable', 'CPU-Kabel'))
        if n == 3:
            rect(qx(158), y4 + 4 * k, 63.5 * k, 10 * k, 'cpu')
            rect(qx(154), y4 + 11.8 * k, 71 * k, 8.2 * k, 'plug', 2)
            text(qx(189.5), y4 + 11.8 * k + 20, T('CPU plug, connected', 'CPU-Stecker, gesteckt'), 'w')
        if n == 4:
            panel(SPLIT, y4, W - SPLIT, 'cover')
            screw(HOLES[1], y4)
            screw(SPLIT + 3.5, y4)
            rect(qx(160), y4, 68 * k, 4 * k, 'hole')
            rect(qx(169), y4 - 9 * k, 51 * k, 12 * k, 'cab')
            text(qx(194.5), y4 - 3.5 * k, T('CF cable', 'CF-Kabel'))
            text(qx(196), y4 + 46, T('cover', 'Deckblech'), 'b')
        y = y3 + H * k + 34
    return y - 14, x0 * 2 + W * k


if sys.argv[2] == 'steps':
    h, w = steps()
else:
    panel_view()
    top_view()
    h, w = section(), X0 * 2 + W * S
CSS = '''text{font-family:"DejaVu Sans",Arial,sans-serif;fill:#1d2733}.t{font-size:17px}.h{font-size:24px;font-weight:bold}.s{font-size:16px;fill:#51606f}
.b{font-size:17px;font-weight:bold}text.w{font-size:16px;fill:#fff}.panel{fill:#d9d6cb;stroke:#77746a;stroke-width:1.5}.cover{fill:#f0e3c8;stroke:#b4541a;stroke-width:1.5}
.grip{fill:#2b2d30}.con,.part{fill:#28435e;stroke:#0f2236}.led{fill:#3f9c55}.screw{fill:#c9ccd0;stroke:#4b4f55;stroke-width:2}.hole{fill:#4b4f55}.plug{fill:#b4541a}.notch{fill:#fff;stroke:#b4541a;stroke-width:2}.lead{fill:none;stroke:#8592a0;stroke-width:1.2}
.card{fill:#dcebdc;stroke:#3a7a48;stroke-width:2}.pcb{fill:#5f9d6c;stroke:#2f6a3c}.ghost{fill:#dcebdc;stroke:#3a7a48;stroke-dasharray:6 4}.pin{fill:#a88b3a}
.bus{fill:#6a6f75}.busx{fill:#e6e8ea;stroke:#6a6f75}.sock{fill:#fbeedb;fill-opacity:.92;stroke:#b4541a;stroke-width:2}.cab{fill:#cfd5db}.cpu{fill:#aebac6}
.wire{fill:none;stroke:#8d9aa7;stroke-width:7}.arrow{fill:none;stroke:#b4541a;stroke-width:4;marker-end:url(#a)}.dim{fill:none;stroke:#b4541a;stroke-width:3}'''
MARK = '<defs><marker id="a" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="5" markerHeight="5" orient="auto"><path d="M0,0L10,5L0,10z" fill="#b4541a"/></marker></defs>'
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.0f} {h:.0f}" width="{w:.0f}" height="{h:.0f}"><style>{CSS}</style>{MARK}'
      '<rect width="100%" height="100%" fill="#fff"/>\n' + '\n'.join(out) + '\n</svg>')
