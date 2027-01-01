"""Marks the contacts for the continuity test of the CPU socket in the photo of a ZVE K2771.50 (../cpu-socket.md).

Usage: python3 gen_cpu_socket.py en|de <output.jpg>      (needs Pillow)"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

DE = sys.argv[1] == 'de'
HERE = os.path.dirname(os.path.abspath(__file__))
im = Image.open(os.path.join(HERE, '../../original/pics/ZVE-K2771.50_front.jpg')).convert('RGB')
# The coordinates below belong to the photo reduced to 2000 pixels; the picture shows a part of it, twice as large.
K = im.width / 2000
X0, Y0, X1, Y1 = 360, 170, 1710, 1010
S = 2
im = im.crop([int(v * K) for v in (X0, Y0, X1, Y1)]).resize(((X1 - X0) * S, (Y1 - Y0) * S), Image.LANCZOS)
d = ImageDraw.Draw(im)
font = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', n)
P = lambda x, y: ((x - X0) * S, (y - Y0) * S)

# name, box, first and last pin of the lower or upper row (x), row (y), number of the first pin and step, wanted pins
CHIPS = [
    ('A', (1530, 384, 1684, 426), 'bottom', 1, 10, range(1, 9)),
    ('B', (1332, 443, 1484, 487), 'bottom', 1, 10, range(1, 9)),
    ('C', (1530, 443, 1684, 487), 'bottom', 1, 10, range(1, 9)),
    ('D', (785, 442, 894, 481), 'top', 14, 7, (11,)),
    ('E', (953, 325, 1083, 365), 'bottom', 1, 9, (5, 8)),
    ('F', (380, 768, 584, 845), 'bottom', 15, 14, (17,)),
    ('G', (596, 768, 886, 847), 'bottom', 21, 20, (35,)),
]
for name, (a, b, c, e), side, first, count, want in CHIPS:
    d.rectangle([*P(a, b), *P(c, e)], outline='#ffd400', width=5)
    d.rectangle([P(a, b)[0], P(a, b)[1], P(a, b)[0] + 50, P(a, b)[1] + 52], fill='#ffd400')
    d.text((P(a, b)[0] + 25, P(a, b)[1] + 26), name, font=font(42), fill='black', anchor='mm')
    step = (c - a - 16) / (count - 1)
    for i in range(count):
        pin = first + i if side == 'bottom' else first - i
        if pin in want:
            x, y = P(a + 8 + i * step, e + 7 if side == 'bottom' else b - 7)
            d.ellipse([x - 13, y - 13, x + 13, y + 13], fill='#e00000', outline='white', width=2)
            d.text((x, y), str(pin), font=font(16), fill='white', anchor='mm')
a, b, c, e = 1350, 770, 1656, 856
d.rectangle([*P(a, b), *P(c, e)], outline='#00e5ff', width=6)
for n, x, y in ((1, c - 12, b - 6), (20, a + 12, b - 6), (21, a + 12, e + 6), (40, c - 12, e + 6)):
    x, y = P(x, y)
    d.ellipse([x - 20, y - 20, x + 20, y + 20], fill='#00e5ff', outline='black', width=2)
    d.text((x, y), str(n), font=font(22), fill='black', anchor='mm')
x, y = P(1390, 890)
t = 'CPU-Sockel' if DE else 'CPU socket'
w = d.textlength(t, font=font(34))
d.rectangle([x - 8, y - 24, x + w + 8, y + 24], fill='#00e5ff')
d.text((x, y), t, font=font(34), fill='black', anchor='lm')
im.save(sys.argv[2], quality=85)
