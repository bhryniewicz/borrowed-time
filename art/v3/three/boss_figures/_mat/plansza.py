#!/usr/bin/env python3
"""Plansza PRZED/PO: python3 -B plansza.py <katalog bossa> <archiwum bossa> <plik.png> [idle:0 walk:6 attack:10 die:17]
Góra – taśmy z archiwum, dół – taśmy z gry; najpierw skala gry, potem ×3. Barwy, kontur i skala jak w shaders/creature.gdshader."""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

from mat_look import ROOT

boss, arch, out = [os.path.abspath(a) for a in sys.argv[1:4]]
fr = [(f.split(':')[0], int(f.split(':')[1])) for f in sys.argv[4:] or ['idle:0', 'walk:6', 'attack:10', 'die:17']]
ID = json.load(open(boss + '/mat.json')).get('id') or 'boss_fig_' + os.path.basename(boss).removesuffix('_v4')
D = {a['id']: a for a in json.load(open(ROOT + '/data/assets.json'))['assets']}
UI = json.load(open(ROOT + '/data/balance.json'))['ui']
C, K = {**UI['creature_look'], **{f'boss_{k}': v for k, v in D[ID].get('look', {}).items()}}, UI['creature_outline']
tok = {t['name']: np.array([int(t['value'][i:i + 2], 16) for i in (1, 3, 5)]) / 255 for t in json.load(open(ROOT + '/assets/palette/tokens.json'))['color']['tokens'] if t['value'].startswith('#')}
VOID, BONE, BG = tok['void'], tok['bone'], (38, 35, 48)


def ekran(im, k, z, pad=10):
    a = np.asarray(im.convert('RGBA'), np.float32) / 255
    a[..., :3] *= a[..., 3:]
    s, p = k * z, pad * z
    a = np.pad(cv2.resize(a, None, fx=s, fy=s, interpolation=cv2.INTER_LINEAR if s > 1 else cv2.INTER_AREA), ((p, p), (p, p), (0, 0)))
    al = a[..., 3]
    rgb = np.clip(a[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 1) ** C['boss_gamma'] * C['boss_gain']
    at = lambda dx, dy: cv2.warpAffine(al, np.float32([[1, 0, -dx], [0, 1, -dy]]), al.shape[::-1])
    line = edge = far = below = 0
    for i in range(8):
        c, q = np.cos(np.pi * i / 4), np.sin(np.pi * i / 4)
        f = lambda r: at(-c * r * z, -q * r * z)
        n = f(K['line_px'] + K['edge_px'])
        line, edge, below, far = line + f(K['line_px']), edge + n, below + n * q, far + f(K['halo_px'])
    u = np.clip((below + 1.2) / 2.4, 0, 1)
    up = K['edge_low'] + (1 - K['edge_low']) * u * u * (3 - 2 * u)
    li = np.maximum(np.minimum(edge * .5, 1) * K['edge_alpha'], (edge + far) / 16 * K['halo_alpha']) * up
    ink = np.minimum(line * .5, 1) * K['line_alpha']
    ba = ink + li * (1 - ink)
    bc = VOID * ink[..., None] + BONE * (li * (1 - ink))[..., None]
    A = al + ba * (1 - al)
    c = (rgb * al[..., None] + bc * (1 - al)[..., None]) / np.maximum(A, 1e-3)[..., None]
    return Image.fromarray(np.uint8(np.clip(np.dstack([c, A]), 0, 1) * 255))


def kadr(n, i, old):
    e = D[f'{ID}_{n}']
    im = Image.open(f"{arch}/{os.path.basename(e['file'])}" if old else f"{ROOT}/{e['file']}")
    (w, h), cols = e['size'], im.width // e['size'][0]
    return im.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h)), e['display_scale']


rows = [(z, old, [ekran(*kadr(n, i, old), z) for n, i in fr]) for z in (1, 3) for old in (1, 0)]
W = max(sum(i.width for i in r[2]) for r in rows)
P = Image.new('RGB', (W, sum(max(i.height for i in r[2]) + 26 for r in rows)), BG)
d, y, F = ImageDraw.Draw(P), 0, ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 17)
for z, old, ims in rows:
    x = 0
    for (n, i), im in zip(fr, ims):
        d.text((x + 8, y + 3), f"{'PRZED' if old else 'PO'} ×{z}  {n} {i}", font=F, fill=(230, 215, 205))
        P.paste(im, (x, y + 26), im)
        x += im.width
    y += max(i.height for i in ims) + 26
P.save(out)
