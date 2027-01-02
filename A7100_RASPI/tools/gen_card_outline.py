#!/usr/bin/env python3
"""Draws the former and the new outline of the Raspberry Pi card, with a full right side behind the CPU socket (../plan.md).

Usage: python3 gen_card_outline.py en|de > ../pics/card-outline.svg
Positions as in gen_slot4_panel.py: x in mm from the left end of the panel, y in mm from the panel towards the backplane."""
import sys

DE = sys.argv[1:] == ['de']
T = lambda en, de: de if DE else en
S, out = 3.6, []


def rect(x, y, w, h, fill, stroke='#1d2733', extra=''):
    out.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" stroke="{stroke}" {extra}/>')


def text(x, y, s, size=17, anchor='middle', color='#1d2733', weight=400):
    for i, l in enumerate(s.split('|')):
        out.append(f'<text x="{x:.1f}" y="{y + i * (size + 4):.1f}" font-size="{size}" text-anchor="{anchor}" fill="{color}" font-weight="{weight}">{l}</text>')


def top(x0, y0, new, title):
    X = lambda x: x0 + (x - 10) * S
    Y = lambda y: y0 + (160 - y) * S               # backplane at the top
    box = lambda x, y, w, h, f, **k: rect(X(x), Y(y + h), w * S, h * S, f, **k)
    text(x0, y0 - 44, title, 20, 'start', weight=700)
    for rx in (11.2, 245):                          # guide rails of slot 4
        box(rx, 0, 5.5, 160, '#c9ced4', stroke='none')
    right = [(168, 16), (168, 85), (247.5, 85), (247.5, 160)] if new else [(168, 16), (168, 160)]
    pts = [(14.2, 0), (46.8, 0), (46.8, 22.5), (101.2, 22.5), (101.2, 0), (247.5, 0), (247.5, 16)] + right + [(14.2, 160)]
    out.append('<polygon points="' + ' '.join(f'{X(a):.1f},{Y(b):.1f}' for a, b in pts) + '" fill="#dcebdc" stroke="#2f7d43" stroke-width="2.5"/>')
    if new:
        out.append('<polygon points="' + ' '.join(f'{X(a):.1f},{Y(b):.1f}' for a, b in ((168, 85), (247.5, 85), (247.5, 160), (168, 160))) + '" fill="#a9d6ae" stroke="none"/>')
    box(17, 149, 92, 9, '#28435e')
    text(X(63), Y(151.5), 'X1', 15, color='#fff')
    box(46, 3, 56, 85, '#d0e3f3', stroke='#2a6aa8')
    text(X(74), Y(50), 'Raspberry Pi 4B', 16)
    box(170, 28, 73, 40, '#fbeedd', stroke='#b4541a')
    text(X(206.5), Y(48), T('socket board|on the ZVE', 'Sockelplatine|auf der ZVE'), 15)
    box(171, 62, 71, 16, '#b4541a')
    if new:
        box(174.5, 78, 64, 36, '#aeb9c5', stroke='none')
        box(168, 112, 77, 14, '#28435e')
        text(X(206.5), Y(117), T('CPU cable at the card', 'CPU-Kabel an der Karte'), 15, color='#fff')
        text(X(206.5), Y(100), T('cable, straight', 'Kabel, gerade'), 15)
        text(X(206.5), Y(142), T('new area', 'neue Fläche'), 17, weight=700)
        text(X(132), Y(74), T('notch|16 to 85 mm', 'Ausschnitt|16 bis 85 mm'), 15, color='#51606f')
        out.append(f'<path d="M{X(149):.1f},{Y(72):.1f} L{X(167):.1f},{Y(72):.1f}" stroke="#51606f" stroke-width="2"/>')
    else:
        box(158, 78, 10, 73, '#28435e')
        out.append('<polygon points="' + ' '.join(f'{X(a):.1f},{Y(b):.1f}' for a, b in ((174.5, 78), (238.5, 78), (238.5, 146), (168, 146), (168, 82), (174.5, 82))) + '" fill="#aeb9c5"/>')
        text(X(205), Y(112), T('cable, folded|by 90°', 'Kabel, um 90°|gefaltet'), 15)
    box(8, -4, 244, 3.5, '#d9d6c8')
    text(X(130), Y(-4) + 24, T('panel (rear of the machine)', 'Slotblech (Rückseite des Rechners)'), 15, color='#51606f')
    text(X(130), Y(160) - 14, T('backplane', 'Rückverdrahtung'), 15, color='#51606f')


def section(x0, y0, title):
    s = 7.0
    X = lambda y: x0 + y * s                        # panel at the left
    Z = lambda z: y0 + (40 - z) * s
    box = lambda y, z, d, h, f, **k: rect(X(y), Z(z + h), d * s, h * s, f, **k)
    text(x0 - 20, y0 - 30, title, 20, 'start', weight=700)
    box(0, 39, 160, 1.6, '#609d6d')
    text(X(30), Z(36) + 20, T('KES, slot 5 (solder pins down to 36 mm)', 'KES, Steckplatz 5 (Lötstifte bis 36 mm)'), 14, color='#51606f')
    out.append(f'<path d="M{X(0)},{Z(36)} L{X(160)},{Z(36)}" stroke="#b03030" stroke-dasharray="7 5"/>')
    box(0, -1.6, 160, 1.6, '#609d6d')
    text(X(120), Z(3), T('ZVE, slot 3', 'ZVE, Steckplatz 3'), 15)
    box(49.7, 0, 25, 9, '#e5e7ea')
    text(X(62.2), Z(3.8), 'EPROMs', 14)
    for k, n in enumerate((T('CPU socket', 'CPU-Sockel'), T('spare 1', 'Schonsockel 1'), T('spare 2', 'Schonsockel 2'))):
        box(29.5, 4.3 * k, 18.3, 4.2, '#5d7389')
        text(X(38.6), Z(4.3 * k + 1.3), n, 13, color='#fff')
    for y in (31, 46.3):
        box(y - 1.2, 13, 2.4, 3.5, '#8091aa')
    box(28, 16.5, 40, 1.6, '#609d6d')
    box(58, 18.1, 9, 9.2, '#28435e')
    box(64, 19.2, 14, 7, '#b4541a')
    box(0, 18.7, 16, 1.6, '#2f7d43')
    box(85, 18.7, 75, 1.6, '#2f7d43')
    text(X(138), Z(14.8), T('card, slot 4', 'Karte, Steckplatz 4'), 15)
    box(112, 21.4, 14, 7, '#b4541a')
    box(123, 20.3, 9, 9.2, '#28435e')
    out.append(f'<path d="M{X(78)},{Z(22.7)} C{X(90)},{Z(22.7)} {X(86)},{Z(33.5)} {X(95)},{Z(33.5)} S{X(100)},{Z(24.9)} {X(112)},{Z(24.9)}" fill="none" stroke="#7f8b99" stroke-width="7"/>')
    text(X(104), Z(32), T('loop for about 1 cm of movement', 'Schlaufe für etwa 1 cm Bewegung'), 14, 'start')
    out.append(f'<path d="M{X(16)},{Z(-4)} L{X(85)},{Z(-4)}" stroke="#2f7d43" stroke-width="3"/>')
    text(X(56), Z(-7.5), T('notch in the card, 69 mm: room for socket board, plug, fingers and the offset of the cards', 'Ausschnitt in der Karte, 69 mm: Platz für Sockelplatine, Stecker, Finger und den Versatz der Karten'), 14)


top(40, 90, False, T('1. Until 2027-01-02', '1. Bis 02.01.2027'))
top(1000, 90, True, T('2. New outline: full right side behind the socket', '2. Neuer Umriss: rechte Seite hinter dem Sockel voll'))
section(300, 830, T('3. New outline in section at the CPU socket', '3. Neuer Umriss im Schnitt am CPU-Sockel'))
W, H = 1930, 1210
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="DejaVu Sans,Arial,sans-serif">'
      '<rect width="100%" height="100%" fill="#fff"/>\n' + '\n'.join(out) + '\n</svg>')
