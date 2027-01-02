"""Draws the cable test with the counter board (sample of the card) and the pull strap of the socket board (../plan.md).

Usage: python3 gen_counter_board.py en|de > ../pics/counter-board.svg"""
import sys

DE = sys.argv[1:] == ['de']
T = lambda en, de: de if DE else en
W, H = 1180, 1110
out = []
FILL = {'board': '#2f7d43', 'zve': '#d9dee4', 'part': '#28435e', 'socket': '#5d7389', 'cable': '#aeb9c5', 'res': '#c9a15a', 'gnd': '#1d2733',
        'strap': '#c2571a', 'pcb': '#dcebdc', 'chip': '#3a3f46'}


def box(x, y, w, h, kind, r=3, extra=''):
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{FILL[kind]}" {extra}/>')


def text(x, y, s, size=17, anchor='middle', color='#1d2733', weight=400):
    out.append(f'<text x="{x}" y="{y}" font-size="{size}" text-anchor="{anchor}" fill="{color}" font-weight="{weight}">{s}</text>')


def line(x1, y1, x2, y2, color='#51606f', w=1.5):
    out.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" stroke-width="{w}"/>')


def title(y, s):
    text(36, y, s, 22, 'start', weight=700)


# 1. chain from the side
title(44, T('1. Cable test (task D3), from the side', '1. Kabeltest (Aufgabe D3), von der Seite'))
box(60, 250, 440, 12, 'zve', 2)
text(280, 286, T('ZVE, in slot 3', 'ZVE, in Steckplatz 3'))
for i, name in enumerate((T('CPU socket', '8086-Sockel'), T('spare socket 1', 'Schonsockel 1'), T('spare socket 2', 'Schonsockel 2'))):
    y = 228 - 24 * i
    box(150, y, 180, 21, 'socket', 2)
    text(240, y + 16, name, 14, color='#fff')
box(120, 164, 250, 12, 'board', 2)
text(112, 175, T('socket board', 'Sockelplatine'), 15, 'end')
box(300, 126, 66, 36, 'part')
out.append(f'<path d="M366 144 C 470 80, 600 80, 690 144" fill="none" stroke="{FILL["cable"]}" stroke-width="11"/>')
text(528, 78, T('CPU cable, 50 wires', 'CPU-Kabel, 50 Adern'), 16)
box(660, 164, 400, 12, 'board', 2)
text(860, 200, T('counter board (sample of the card), plugged into slot 4', 'Gegenplatine (Maßmuster), im Steckplatz 4 gesteckt'), 16)
box(690, 126, 66, 36, 'part')
box(830, 146, 180, 17, 'socket', 2)
box(822, 118, 196, 26, 'chip', 2)
text(920, 137, T('8086 of the ZVE', '8086 der ZVE'), 15, color='#fff')
text(860, 228, T('Later the new card takes the place of the counter board.', 'Später tritt die neue Karte an die Stelle der Gegenplatine.'), 15, color='#51606f')

# 2. counter board from above, outline and positions as in gen_slot4_panel.py (pi4)
title(350, T('2. Counter board from above, a sample of the later card: 233 × 160 mm', '2. Gegenplatine von oben, Maßmuster der späteren Karte: 233 × 160 mm'))
K, X0, Y0 = 2.9, 20, 376


def qx(x):
    return X0 + x * K


def qy(y):
    return Y0 + (160 - y) * K


def part(x, y, w, d, kind, label='', size=14, color='#fff', up=False, extra=''):
    box(round(qx(x), 1), round(qy(y + d), 1), round(w * K, 1), round(d * K, 1), kind, 3, extra)
    cx, cy = round(qx(x + w / 2), 1), round(qy(y + d / 2), 1)
    if up:
        out.append(f'<text transform="translate({cx + 5},{cy}) rotate(-90)" font-size="{size}" text-anchor="middle" fill="{color}">{label}</text>')
    elif label:
        text(cx, cy + 5, label, size, color=color)


out.append('<polygon points="' + ' '.join(f'{qx(x):.1f},{qy(y):.1f}' for x, y in ((14.2, 0), (247.5, 0), (247.5, 16), (168, 16), (168, 85), (247.5, 85), (247.5, 160), (14.2, 160)))
           + f'" fill="{FILL["pcb"]}" stroke="{FILL["board"]}" stroke-width="2.5"/>')
part(18, 146, 91, 11, 'part', T('X1: +5 V, GND, bridge, /INIT', 'X1: +5 V, Masse, Brücke, /INIT'))
part(170, 112, 73, 12, 'part', T('CPU cable', 'CPU-Kabel'))
part(172, 127, 69, 3, 'res')
part(180, 135, 53, 15, 'chip', T('8086 of the ZVE', '8086 der ZVE'))
for i in range(20):
    for y in (133.4, 150.2):
        part(182 + i * 2.54, y, 1, 1.4, 'cable')
text(round(qx(206), 1), round(qy(50), 1), T('notch above the', 'Ausschnitt über dem'), 14, color='#51606f')
text(round(qx(206), 1), round(qy(50) + 18, 1), T('CPU socket', '8086-Sockel'), 14, color='#51606f')
for i, name in enumerate(('CLK', 'NMI', 'READY', 'RESET', '+5 V')):
    x, y = qx(118), qy(134 - i * 9)
    out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="#e2c15a" stroke="#1d2733"/><circle cx="{x + 14:.1f}" cy="{y:.1f}" r="5" fill="#1d2733"/>')
    text(round(x - 12, 1), round(y + 5, 1), name, 13, 'end')
out.append(f'<rect x="{qx(118):.1f}" y="{qy(84):.1f}" width="14" height="38" rx="7" fill="none" stroke="#1d2733" stroke-width="5"/>')
text(round(qx(118) - 12, 1), round(qy(78) + 5, 1), 'GND', 13, 'end')
out.append(f'<rect x="{qx(45):.1f}" y="{qy(25.5):.1f}" width="{58 * K:.1f}" height="{25.5 * K:.1f}" fill="#fff" stroke="#c2571a" stroke-width="2" stroke-dasharray="7 5"/>')
out.append(f'<rect x="{qx(46):.1f}" y="{qy(90):.1f}" width="{56 * K:.1f}" height="{85 * K:.1f}" rx="6" fill="#cfe3f5" fill-opacity="0.85" stroke="#2a6aa8" stroke-width="2"/>')
part(47, 32, 5, 51, 'part')
text(round(qx(77), 1), round(qy(62), 1), 'Raspberry Pi 4B', 14, weight=700)
text(round(qx(77), 1), round(qy(62) + 20, 1), T('upside down', 'kopfüber'), 14)
text(round(qx(74), 1), round(qy(24), 1), T('cut-out', 'Aussparung'), 14, color='#51606f')
part(16, 0, 13.5, 13, 'chip', T('handle', 'Griff'), 11)
part(233.5, 0, 13.5, 13, 'chip', T('handle', 'Griff'), 11)
for x in (104.2, 212):
    part(x, 0, 8, 8, 'socket')
text(round(qx(140), 1), round(qy(28), 1), T('empty: no FPGA,', 'leer: kein FPGA,'), 14, color='#51606f')
text(round(qx(140), 1), round(qy(28) + 18, 1), T('no level shifters', 'keine Pegelwandler'), 14, color='#51606f')
text(round(qx(201.5), 1), round(qy(7), 1), T('strip', 'Streifen'), 14, color='#51606f')
part(128, 1, 63.5, 8, 'part', T('measuring header', 'Messleiste'), 13)
part(24, 126, 12, 12, 'chip', '/INIT', 12)
text(round(qx(30), 1), round(qy(120), 1), T('reset button', 'Reset-Taster'), 13)
part(50, 131, 17, 6, 'res', '', 12)
part(72, 131, 12, 6, 'chip', '', 12)
text(round(qx(67), 1), round(qy(125), 1), T('fuse, protective diode', 'Sicherung, Schutzdiode'), 13)
N = [T('Same outline, holes and connector', 'Umriss, Löcher und Steckerplätze sind'), T('positions as the later card.', 'wie bei der späteren Karte.'), '',
     T('+5 V for 8086 and Raspberry Pi', '+5 V für 8086 und Raspberry Pi'), T('come from X1, as later. Fuse and diode', 'kommen aus X1. Sicherung und Schutz-'), T('protect the Raspberry Pi.', 'diode schützen den Raspberry Pi.'), '',
     T('The button pulls /INIT to GND: this', 'Der Taster zieht /INIT auf Masse und'), T('proves the reset of the later card.', 'erprobt so den Reset der Karte.'), '',
     T('Black points beside the test points', 'Die schwarzen Punkte neben den Mess-'), T('are GND, for the short ground', 'punkten sind Masse, für die kurze'), T('spring of the probe.', 'Massefeder am Tastkopf.'), '',
     T('2 layers, only through-hole parts.', '2 Lagen, nur bedrahtete Teile.')]
for i, line_text in enumerate(N):
    text(760, 400 + 25 * i, line_text, 16, 'start')

# 3. pull strap
title(896, T('3. Pull strap of the socket board, from the side', '3. Zugschlaufe der Sockelplatine, von der Seite'))
for x0, up in ((60, 0), (620, 1)):
    base = 1060
    box(x0, base, 420, 12, 'zve', 2)
    box(x0 + 110, base - 22, 200, 21, 'socket', 2)
    y = base - 36 - 26 * up
    if up:
        for i in range(20):
            box(x0 + 118 + i * 9.8, y + 12, 2, 10, 'res', 0)
        out.append(f'<path d="M{x0 + 88} {y + 16} C {x0 + 88} {y - 74}, {x0 + 332} {y - 74}, {x0 + 332} {y + 16}" fill="none" stroke="{FILL["strap"]}" stroke-width="6"/>')
        line(x0 + 210, y - 60, x0 + 210, y - 88, '#1d2733', 3)
        out.append(f'<path d="M{x0 + 202} {y - 82} L{x0 + 210} {y - 98} L{x0 + 218} {y - 82} Z" fill="#1d2733"/>')
    else:
        out.append(f'<path d="M{x0 + 88} {y + 16} V{y - 6} H{x0 + 332} V{y + 16}" fill="none" stroke="{FILL["strap"]}" stroke-width="6"/>')
    box(x0 + 70, y, 280, 12, 'board', 2)
text(270, 966, T('in the machine: strap lies flat', 'im Rechner: Schlaufe liegt flach'), 16)
text(270, 988, T('about 1–2 mm high', 'etwa 1 bis 2 mm hoch'), 14, color='#51606f')
text(270, 1100, 'ZVE', 15)
text(830, 1100, T('on the table: hold the ZVE down, pull straight up', 'auf dem Tisch: ZVE festhalten, gerade nach oben ziehen'), 15)

print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="DejaVu Sans, Arial, sans-serif">'
      f'<rect width="{W}" height="{H}" fill="#ffffff"/>' + ''.join(out) + '</svg>')
