#!/usr/bin/env python3
"""python3 podglad.py <katalog PNG> <dzis.png|-> <podglad.png>"""
import os, sys
from PIL import Image, ImageDraw
D, SHOT, OUT = sys.argv[1:4]
A = lambda n: Image.open(f'{D}/done_badge_d_{n}.png').convert('RGBA')
im = Image.new('RGB', (1500, 1570), '#1b1a1d'); d = ImageDraw.Draw(im)
def put(a, x, y, s=1, f=Image.LANCZOS):
    a = a.resize((a.width * s, a.height * s), f); im.paste(a, (x, y), a)
d.rectangle((750, 0, 1500, 460), fill='#e9d9d4')
for i, n in enumerate(('1', '2', 'empty')):
    put(A(n), 10 + i * 245, 10, 2); put(A(n), 760 + i * 245, 10, 2)
    for ox in (0, 750):
        put(A(n + '_s'), ox + 30 + i * 60, 240); put(A(n), ox + 230 + i * 110, 225); put(A(n + '_s'), ox + 20 + i * 150, 340, 2, Image.NEAREST)
if os.path.exists(f'{D}/done_badge_d_2_gain.png'):
    put(A('2_gain'), 10, 470, 2); put(A('2_gain_s'), 1180, 470)
if os.path.exists(SHOT):
    s = Image.open(SHOT).convert('RGB'); w = s.crop((36, 660, 636, 830)); c = Image.new('RGB', (600, 60)); p = s.crop((60, 748, 612, 752)).resize((552, 60))
    w.paste(p, (24, 90))
    for i, n in enumerate(('1_s', '2_s', 'empty_s', '2_s', '1_s', '2_s')): a = A(n); w.paste(a, (85 + 76 * i, 92), a)
    im.paste(w, (10, 690)); im.paste(w.crop((60, 80, 360, 160)).resize((900, 240), Image.NEAREST), (10, 880))
    t = s.crop((640, 900, 1290, 1070))
    for i, n in enumerate(('1', '2', 'empty')): a = A(n); t.paste(a, (10 + 132 * i, 32), a)
    im.paste(t, (640, 690))
B = os.path.join(os.path.dirname(OUT), 'raw')
for i in (1, 2):
    f = f'{B}/big_{i}.png'
    if os.path.exists(f): put(Image.open(f), 100 + (i - 1) * 500, 1140)
im.save(OUT)
