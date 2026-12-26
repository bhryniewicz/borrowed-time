#!/usr/bin/env python3
"""python3 podglad.py <katalog png> <zrzut gry> <wynik>"""
import sys
import cv2
import numpy as np
from PIL import Image, ImageDraw
D, SHOT, OUT = sys.argv[1:4]
P = D + '/route_nodes_a_'
L = lambda n: Image.open(f'{P}{n}.png').convert('RGBA')
def half(i):  # skala 0.5 na premultiplied (jak filtr liniowy)
    a = np.asarray(i).astype(np.float32) / 255; a = a.copy(); a[..., :3] *= a[..., 3:]; a = cv2.resize(a, (i.width // 2, i.height // 2), interpolation=cv2.INTER_AREA)
    a[..., :3] /= np.maximum(a[..., 3:], 1e-4); return Image.fromarray((a * 255 + .5).astype(np.uint8))
def bar(S, x0, y, step, seq, here):
    N = len(seq); x = x0 - step // 2 - 6; end = x0 + (N - 1) * step + step // 2 + 6; cur = x0 + here * step
    li, ld = half(L('link')), half(L('link_done')); t = x
    while t < end: k = ld if t < cur else li; w = min(32, end - t); S.alpha_composite(k.crop((0, 0, w, 12)), (t, y - 6)); t += 32
    S.alpha_composite(half(L('cap_l')), (x - 48, y - 10)); S.alpha_composite(half(L('cap_r')), (end, y - 10))
    for i, (k, s) in enumerate(seq): S.alpha_composite(half(L(f'{k}_{s}')), (x0 + i * step - 40, y - 10))
    S.alpha_composite(half(L('here')), (cur - 24, y - 12))
g = Image.open(SHOT).convert('RGB'); a = np.asarray(g).copy()
m = np.zeros(a.shape[:2], np.uint8); m[24:128, 425:990] = 1                 # stara tabliczka zamalowana tylko w podgladzie
r = cv2.inpaint(cv2.resize(a, None, fx=.25, fy=.25), cv2.resize(m, None, fx=.25, fy=.25, interpolation=0), 6, cv2.INPAINT_TELEA)
r = cv2.resize(r, (a.shape[1], a.shape[0])); a[m > 0] = r[m > 0]
g = Image.fromarray(a).convert('RGBA')
seq = [('battle', 'done'), ('battle', 'done'), ('mini_boss', 'done'), ('battle', 'current'), ('shop', 'next'), ('mini_boss', 'locked'), ('battle', 'locked'), ('boss', 'locked')]
bar(g, 700 - 7 * 52, 20, 104, seq, 3)
S = Image.new('RGBA', (1920, 1080 + 260 + 1010), (27, 26, 29, 255)); S.alpha_composite(g)
z = g.crop((230, 0, 1190, 124)).resize((1920, 248), Image.LANCZOS); S.alpha_composite(z, (0, 1086))
d = ImageDraw.Draw(S)
for j, s in enumerate(('done', 'current', 'next', 'locked')):
    y = 1370 + j * 182; d.text((10, y), s, fill=(216, 181, 181))
    for i, k in enumerate(('battle', 'mini_boss', 'shop', 'boss')): im = L(f'{k}_{s}'); S.alpha_composite(im, (90 + i * 270, y)); S.alpha_composite(half(im), (255 + i * 270, y + 40))
for n, x, y in (('cap_l', 1250, 1380), ('cap_r', 1400, 1380), ('here', 1560, 1380), ('link', 1560, 1490), ('link_done', 1560, 1540)): S.alpha_composite(L(n), (x, y)); d.text((x, y - 14), n, fill=(216, 181, 181))
# najciasniej: 12 wezlow co 88 px
q = Image.new('RGBA', (1150, 110), (27, 26, 29, 255)); bar(q, 92, 18, 88, [('battle', 'done'), ('battle', 'done'), ('shop', 'done'), ('battle', 'done'), ('mini_boss', 'current'), ('battle', 'next'), ('battle', 'locked'), ('shop', 'locked'), ('battle', 'locked'), ('mini_boss', 'locked'), ('battle', 'locked'), ('boss', 'locked')], 4)
S.alpha_composite(q, (10, 2110))
q = Image.new('RGBA', (560, 480), (53, 52, 65, 255)); bar(q, 100, 30, 100, [('battle', 'current'), ('mini_boss', 'next'), ('shop', 'next'), ('boss', 'next')], 0)
for i, n in enumerate(('machines-stone', 'shop-stone', 'alembic-stone')): q.alpha_composite(Image.open(f'/home/user/borrowed-time/assets/ui/side_panel/v6/tabs/tab-{n}.png').convert('RGBA'), (90 + i * 110, 150))
S.alpha_composite(q.crop((0, 0, 560, 240)).resize((1120 // 2, 240)), (1230, 1700))
S.convert('RGB').save(OUT)
