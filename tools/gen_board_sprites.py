"""Generuje PNG z map pikseli planszy stylu (design/styl/zrodlo/sprites_board.json).
Uzycie: python tools/gen_board_sprites.py  -> assets/sprites/board/*.png (1x) + _podglad_x4.png
Mapa: kazdy znak = kolor z palety P, '.' = przezroczysty. Nie projektuj nowych kolorow.
SKIP: sprite'y z planszy zastapione w grze (kat -> helpers/helper_executioner_icon.png, 2026-10-24)."""
import json, os, sys
from PIL import Image
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
d = json.load(open(os.path.join(root, 'design/styl/zrodlo/sprites_board.json')))
P = {k: tuple(int(v[i:i+2], 16) for i in (1, 3, 5)) + (255,) for k, v in d['P'].items()}
out = os.path.join(root, 'assets/sprites/board'); os.makedirs(out, exist_ok=True)
SKIP = {'kat'}
ims = {}
for name, rows in d['S'].items():
    if name in SKIP: continue
    w = max(len(r) for r in rows); h = len(rows)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in P: im.putpixel((x, y), P[c])
    im.save(os.path.join(out, f'{name}.png')); ims[name] = im
# arkusz podgladu x4
S4 = 4; pad = 8; cols = 7
cw = max(i.width for i in ims.values()) * S4 + pad; ch = max(i.height for i in ims.values()) * S4 + pad
rows_n = (len(ims) + cols - 1) // cols
sheet = Image.new('RGBA', (cols * cw + pad, rows_n * ch + pad), P['V'])
for n, (k, im) in enumerate(ims.items()):
    big = im.resize((im.width * S4, im.height * S4), Image.NEAREST)
    sheet.alpha_composite(big, (pad + (n % cols) * cw, pad + (n // cols) * ch))
sheet.save(os.path.join(out, '_podglad_x4.png'))
print(len(ims), 'sprite(ow) ->', out)
