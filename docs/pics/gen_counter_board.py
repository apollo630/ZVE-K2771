"""Draws the cable test with the counter board and the pull strap of the socket board (raspi-adapter-plan.md).

Usage: python3 gen_counter_board.py en|de > counter-board.svg"""
import sys

DE = sys.argv[1:] == ['de']
T = lambda en, de: de if DE else en
W, H = 1180, 1010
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
text(528, 78, T('CPU cable, 50 wires, 20 cm', 'CPU-Kabel, 50 Adern, 20 cm'), 16)
box(660, 164, 400, 12, 'board', 2)
text(860, 200, T('counter board, in the empty slot 4 on an insulating sheet', 'Gegenplatine, im leeren Steckplatz 4, isoliert'), 16)
box(690, 126, 66, 36, 'part')
box(830, 146, 180, 17, 'socket', 2)
box(822, 118, 196, 26, 'chip', 2)
text(920, 137, T('original 8086', 'originaler 8086'), 15, color='#fff')
text(860, 228, T('Later the new card takes the place of the counter board.', 'Später tritt die neue Karte an die Stelle der Gegenplatine.'), 15, color='#51606f')

# 2. counter board from above
title(350, T('2. Counter board from above, about 75 × 45 mm', '2. Gegenplatine von oben, etwa 75 × 45 mm'))
X, Y = 60, 376
out.append(f'<rect x="{X}" y="{Y}" width="640" height="370" rx="8" fill="{FILL["pcb"]}" stroke="{FILL["board"]}" stroke-width="2.5"/>')
box(X + 40, Y + 18, 560, 66, 'part', 4)
for i in range(25):
    for row in (0, 1):
        out.append(f'<circle cx="{X + 64 + i * 21.3:.1f}" cy="{Y + 40 + row * 22}" r="3.6" fill="#e2c15a"/>')
text(X + 320, Y + 104, T('box header for the CPU cable, 50 pins', 'Wanne für das CPU-Kabel, 50-polig'), 15)
for i in range(16):
    box(X + 44 + i * 35, Y + 118, 13, 34, 'res', 3)
text(X + 320, Y + 172, T('series resistors, as on the later card', 'Serienwiderstände wie auf der späteren Karte'), 15)
box(X + 40, Y + 190, 430, 118, 'chip', 6)
for i in range(20):
    for row in (0, 1):
        box(X + 50 + i * 21, Y + 184 + row * 122, 9, 8, 'cable', 1)
out.append(f'<path d="M{X + 40} {Y + 236} a13 13 0 0 1 0 26" fill="#dcebdc"/>')
text(X + 255, Y + 246, T('original 8086', 'originaler 8086'), 19, color='#fff', weight=700)
text(X + 255, Y + 270, T('in a 40-pin socket', 'in einem 40-poligen Sockel'), 15, color='#fff')
for i, name in enumerate(('CLK', 'NMI', 'READY', 'RESET', '+5 V')):
    y = Y + 196 + i * 24
    out.append(f'<circle cx="{X + 500}" cy="{y}" r="6" fill="#e2c15a" stroke="#1d2733"/><circle cx="{X + 520}" cy="{y}" r="6" fill="#1d2733"/>')
    text(X + 534, y + 5, name, 14, 'start')
out.append(f'<rect x="{X + 604}" y="{Y + 212}" width="20" height="66" rx="10" fill="none" stroke="#1d2733" stroke-width="6"/>')
text(X + 613, Y + 300, 'GND', 13, weight=700)
text(X + 320, Y + 340, T('two capacitors, no logic, only through-hole parts', 'dazu zwei Kondensatoren, keine Logik, nur bedrahtete Teile'), 15, color='#51606f')
N = [T('+5 V for the 8086 comes over the', '+5 V für den 8086 kommen über die'), T('one spare wire of the cable.', 'eine freie Ader des Kabels.'),
     T('A jumper on the socket board', 'Ein Jumper auf der Sockelplatine'), T('switches it on, only for this test.', 'schaltet sie nur für diesen Test ein.'), '',
     T('Black points beside the test', 'Die schwarzen Punkte neben den'), T('points are GND, for the short', 'Messpunkten sind Masse, für die'),
     T('ground spring of the probe.', 'kurze Massefeder am Tastkopf.')]
for i, s in enumerate(N):
    text(730, Y + 40 + 25 * i, s, 16, 'start')

# 3. pull strap
title(796, T('3. Pull strap of the socket board, from the side', '3. Zugschlaufe der Sockelplatine, von der Seite'))
for x0, up in ((60, 0), (620, 1)):
    base = 960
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
text(270, 866, T('in the machine: strap lies flat', 'im Rechner: Schlaufe liegt flach'), 16)
text(270, 888, T('about 1–2 mm high', 'etwa 1 bis 2 mm hoch'), 14, color='#51606f')
text(270, 1000, 'ZVE', 15)
text(830, 1000, T('on the table: hold the ZVE down, pull straight up', 'auf dem Tisch: ZVE festhalten, gerade nach oben ziehen'), 15)

print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="DejaVu Sans, Arial, sans-serif">'
      f'<rect width="{W}" height="{H}" fill="#ffffff"/>' + ''.join(out) + '</svg>')
