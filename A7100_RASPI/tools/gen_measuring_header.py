#!/usr/bin/env python3
"""Draws the measuring header of the Raspberry Pi card, seen from the rear.

Usage: gen_measuring_header.py en|de > ../pics/measuring-header.svg
"""
import sys

DE = sys.argv[1] == 'de'
PODS = [
    (1, '2 ns', 'CLK READY RESET /S0 /S1 /S2 /BHE /LOCK'.split()),
    (2, '4 ns', [f'AD{i}' for i in range(8)]),
    (3, '10 ns', [f'AD{i}' for i in range(8, 16)]),
    (4, '10 ns', ['A16', 'A17', 'A18', 'A19', '/BUSY', 'INTR', 'NMI', '/TEST']),
    (5, '2 ns', ['FPGA 1', 'FPGA 2', 'FPGA 3', '/XACK', '/MRDC', '/MWTC', '/IORC', '/IOWC']),
]
FILL = ['#cfe3f5', '#fbe3c0', '#d5ecd2', '#e6dcf3', '#f8d3d0']
P, X0, Y1, Y2, R = 52, 76, 262, 324, 19   # pitch, first column, rows, radius of a pin
W, H = 2 * X0 + 29.84 * P, 536


def t(en, de):
    return de if DE else en


out = []


def text(x, y, s, size=18, weight=400, anchor='middle', color='#1d2733', turn=False):
    pos = f'transform="translate({x} {y}) rotate(-90)"' if turn else f'x="{x}" y="{y}"'
    out.append(f'<text {pos} font-size="{size}" font-weight="{weight}" text-anchor="{anchor}" fill="{color}">{s}</text>')


def pin(x, y, label, gnd):
    out.append(f'<circle cx="{x}" cy="{y}" r="{R}" fill="{"#1d2733" if gnd else "#ffffff"}" stroke="#1d2733" stroke-width="2"/>')
    text(x, y + (5 if gnd else 7), label, 13 if gnd else 20, 700, color='#ffffff' if gnd else '#1d2733')


text(X0 - 40, 40, t('Measuring header, seen from the rear of the machine', 'Messleiste, von der Rückseite des Rechners gesehen'), 26, 700, 'start')
text(X0 - 40, 68, t('2 × 25 pins, square 0.64 mm, pitch 2.54 mm. Signals of the pods: draft, fixed in task E3',
                    '2 × 25 Stifte, vierkant 0,64 mm, Raster 2,54 mm. Verteilung der Signale: Entwurf, festgelegt in Aufgabe E3'), 17, 400, 'start', '#51606f')
for n, (pod, step, sig) in enumerate(PODS):
    x = X0 + 5 * n * P
    out.append(f'<rect x="{x - P / 2 + 2}" y="92" width="{5 * P - 4}" height="352" rx="8" fill="{FILL[n]}"/>')
    text(x + 2 * P, 120, f'Pod {pod}', 22, 700)
    text(x + 2 * P, 142, t(f'step {step}', f'Schritt {step}'), 15, color='#51606f')
    for bit, name in enumerate(sig):
        px, up = x + bit // 2 * P, bit % 2 == 0
        pin(px, Y1 if up else Y2, str(bit), False)
        text(px + 6, Y1 - 30 if up else Y2 + 30, name, 18, 600, 'start' if up else 'end', turn=True)
    for y in (Y1, Y2):
        pin(x + 4 * P, y, 'GND', True)
for gx in (X0 + 25.9 * P, X0 + 29.84 * P):
    out.append(f'<rect x="{gx - 22}" y="{Y1 - 22}" width="44" height="{Y2 - Y1 + 44}" rx="22" fill="none" stroke="#1d2733" stroke-width="9"/>')
    text(gx, Y1 - 48, 'GND', 18, 700)
gx = X0 + 27.87 * P
text(gx, Y2 + 52, t('one loop per channel', 'je ein Bügel pro Kanal'), 15, color='#51606f')
text(gx, Y2 + 71, t('of the oscilloscope', 'des Oszilloskops'), 15, color='#51606f')
a, b, y = X0, X0 + 24 * P, 470
out.append(f'<path d="M{a} {y}H{b}M{a} {y - 7}v14M{b} {y - 7}v14" stroke="#51606f" stroke-width="2" fill="none"/>')
text((a + b) / 2, y + 24, t('60.96 mm between the first and the last pin, slot in the panel about 82 × 7 mm with the GND loops',
                            '60,96 mm vom ersten bis zum letzten Stift, Öffnung im Slotblech etwa 82 × 7 mm mit Massebügeln'), 17, color='#51606f')
text((a + b) / 2, y + 48, t('Both pins of the last column of each pod are GND, one GND lead is enough, two are better',
                            'Beide Stifte der letzten Spalte jedes Pods sind GND, eine Masseleitung genügt, zwei sind besser'), 17, color='#51606f')
print(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" font-family="DejaVu Sans, Arial, sans-serif">'
      f'<rect width="{W}" height="{H}" fill="#ffffff"/>' + ''.join(out) + '</svg>')
