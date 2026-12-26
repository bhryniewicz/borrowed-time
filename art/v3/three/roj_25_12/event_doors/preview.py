#!/usr/bin/env python3
"""python3 preview.py <katalog wyniku> <podglad.png> – oboje drzwi: zamknięte, otwarte na kantorek, z kłódką."""
import sys
from pathlib import Path
from PIL import Image
D, R = Path(sys.argv[1]), Path(__file__).resolve().parents[5] / 'assets/sprites/v3/roj'
im = Image.new('RGBA', (924 * 2, 850 * 2), (27, 26, 29, 255))
for j, m in enumerate(('heaven', 'hell')):
    for k, st in enumerate((0, 2 + j * 2)):
        c = Image.new('RGBA', (924, 850), (13, 12, 15, 255)); b = Image.open(R / f'deal_{m}_booth.png').convert('RGBA').resize((1050, 810)); c.alpha_composite(b, (232, 20) if m == 'heaven' else (0, 20), (0, 0) if m == 'heaven' else (62, 0))
        r = Image.open(R / f'deal_{m}_rep.png').convert('RGBA').crop((0, 0, 520, 640)).resize((416, 512)); c.alpha_composite(r, (254, 150))
        c.alpha_composite(Image.open(D / f'deal_{m}_door_leaf.png').crop((432 * st, 0, 432 * st + 432, 600)), (246, 40)); c.alpha_composite(Image.open(D / f'deal_{m}_door_frame.png'))
        im.paste(c, (924 * j, 850 * k))
im.convert('RGB').save(sys.argv[2])
