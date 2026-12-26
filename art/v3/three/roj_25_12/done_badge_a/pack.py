#!/usr/bin/env python3
"""Surowe rendery 1536x1664 -> odznaki 96x104 (x2) i 48x52 (_s), puste miejsce, taśma zdobycia. pack.py <raw> <podglad.png>"""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(HERE + '/../../../../..')
OUT = ROOT + '/assets/sprites/v3/roj/done_badge_a'; RAW, PREV = sys.argv[1:3]
W, H = 48, 52
hexc = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)
VOID, BONE, SHADE, FLESHD = map(hexc, ('#1b1a1d', '#f3d8d8', '#d8b5b5', '#8a6a6c'))
def load(n): return np.asarray(Image.open(f'{RAW}/{n}_r.png').convert('RGBA'), float) / 255
def down(a, k):  # premultiplikacja, uśrednienie pola, zwrot (rgb 0..255, alfa 0..1)
    f = a.shape[1] // (W * k); p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
    p = p.reshape(H * k, f, W * k, f, 4).mean((1, 3)); al = p[..., 3]
    return p[..., :3] / np.maximum(al, 1e-4)[..., None] * 255, al
def sharp(rgb, al, amt, s):  # wyostrzenie tylko wewnątrz bryły (bez jasnej obwódki)
    b = np.dstack([nd.gaussian_filter(rgb[..., i] * al, s) for i in range(3)]) / np.maximum(nd.gaussian_filter(al, s), 1e-3)[..., None]
    return np.clip(rgb + (rgb - b) * amt * al[..., None], 0, 255)
def over(top, ta, bot, ba):
    a = ta + ba * (1 - ta); return (top * ta[..., None] + bot * (ba * (1 - ta))[..., None]) / np.maximum(a, 1e-4)[..., None], a
def contour(al, r): # miękki kontur o grubości r px
    n = int(np.ceil(r)) + 1; y, x = np.mgrid[-n:n + 1, -n:n + 1]; k = np.clip(r + .5 - np.hypot(x, y), 0, 1); o = np.zeros_like(al)
    for dy, dx, w in zip(y.ravel(), x.ravel(), k.ravel()):
        if w > 0: o = np.maximum(o, nd.shift(al, (dy, dx), order=0) * w)
    return o
def dot(rgb, al, x, y, c, a, k, r=.55):  # ręczny blik: punkt w jednostkach 48x52
    yy, xx = np.mgrid[0:H * k, 0:W * k]; m = np.clip(r * k + .5 - np.hypot(xx + .5 - x * k, yy + .5 - y * k), 0, 1) * a
    return over(np.broadcast_to(c, rgb.shape), m, rgb, al)
def line(rgb, al, p0, p1, c, a, k, w=.8, clip=None):
    S = 8; im = Image.new('L', (W * k * S, H * k * S)); d = ImageDraw.Draw(im); d.line([p0[0] * k * S, p0[1] * k * S, p1[0] * k * S, p1[1] * k * S], fill=255, width=int(w * k * S))
    m = np.asarray(im.resize((W * k, H * k), Image.BOX), float) / 255 * a
    if clip is not None: m = m * clip
    return over(np.broadcast_to(c, rgb.shape), m, rgb, al)
def img(rgb, al): return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).round().astype('uint8'), 'RGBA')
u = lambda x, y: ((x + 1.2) * 20, (1.34 - y) * 20)   # jednostki sceny -> 48x52

def iron(n, k):
    rgb, al = down(load(n), k); L = rgb.mean(-1, keepdims=True)
    # jednobarwnie: skala void-deep -> panel -> ash-light; wyraźny relief, bez fioletowych plam
    t = np.clip(L / 255, 0, 1); ramp = np.array([0, .075, .16, .32, .55, .9]); cols = np.array([hexc(c) for c in ('#0d0c0f', '#141317', '#1f1e23', '#353441', '#5a5969', '#a9adb8')])
    keep = np.clip((rgb.max(-1) - rgb.min(-1) - 34) / 20, 0, 1)[..., None]           # zielony płomyk w klatce 0 zostaje
    mono = np.dstack([np.interp(t[..., 0], ramp, cols[:, i]) for i in range(3)])
    rgb = sharp(mono * (1 - keep) + rgb * keep, al, .9 if k == 1 else .7, .8)
    return rgb, al, keep[..., 0]
def finish_iron(rgb, al, k):  # cieniutki jasny rąbek: na papierze niewidoczny, na ciemnym tle odcina sylwetkę
    return over(rgb, al, np.broadcast_to(SHADE, rgb.shape), contour(al, 1.3 if k == 2 else 1.0) * .8)
def lux(n, k):
    rgb, al = down(load(n), k); rgb = sharp(rgb, al, .9 if k == 1 else .75, .8)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]   # czerwień w zielonym świetle żółknie: na odznakach nie ma złota
    rgb = np.dstack([r, np.where(r > g, np.minimum(g, b * 1.05 + 4), g), b])
    l = rgb.mean(-1, keepdims=True); rgb = np.clip(l + (rgb - l) * 1.12, 0, 255); return np.clip((rgb - 10) * 1.05, 0, 255), al
def retouch2(rgb, al, k):  # bliki kładzione ręką
    c = (al > .9).astype(float)
    for s in (-1, 1): rgb, al = dot(rgb, al, *u(s * .26, .09), np.array([232, 255, 224.]), .95, k, .8)     # źrenice
    rgb, al = line(rgb, al, u(-.28, .42), u(-.16, .485), np.array([255, 246, 240.]), .75, k, .55, c)          # czoło
    rgb, al = line(rgb, al, u(-.235, -.78), u(-.13, -.70), np.array([255, 176, 170.]), .8, k, .5, c)          # lak
    rgb, al = line(rgb, al, u(-.885, .80), u(-.875, .95), np.array([235, 241, 250.]), .7, k, .5, c)           # róg
    return rgb, al
def finish_lux(rgb, al, k): return over(rgb, al, np.broadcast_to(VOID, rgb.shape), contour(al, 1.1 if k == 2 else .7) * .92)

def level1(k): rgb, al, _ = iron('1', k); return finish_iron(rgb, al, k)
def level2(k): return finish_lux(*retouch2(*lux('2', k), k), k)
def empty(k):
    _, al = down(load('1'), k); e = np.clip(al - nd.minimum_filter(nd.gaussian_filter(al, .3), 3), 0, 1)
    return np.broadcast_to(FLESHD, al.shape + (3,)), np.clip(e * .42 + al * .10, 0, .5)
def sparks(rgb, al, k, f):
    g = np.array([150, 236, 140.]); P = [(-.45, .95, -.35, 1.2), (.42, 1.0, .3, .9), (-.75, .35, -1, .3), (.8, .3, 1, .25), (-.6, -.72, -.8, -.6), (.62, -.7, .9, -.55), (.12, 1.1, .1, .4), (-.98, .02, -.6, .1), (1.0, -.1, .5, -.1)]
    r = {1: 0, 2: .09, 3: .17, 4: .24}[f]
    for i, (x, y, dx, dy) in enumerate(P):
        x, y = x + dx * r, y + dy * r - r * r * 1.5; tl = .10 * (1 - f / 6)
        rgb, al = line(rgb, al, u(x - dx * tl, y - dy * tl), u(x, y), BONE if i % 3 == 0 else g, {1: .9, 2: 1, 3: .85, 4: .45}[f], k, .8 if f < 4 else .55)
    return rgb, al
def star(rgb, al, x, y, r, a, k):
    c = np.array([255, 250, 246.])
    for dx, dy, q in ((r, 0, 1), (0, r, 1), (r * .4, r * .4, .7), (r * .4, -r * .4, .7)): rgb, al = line(rgb, al, u(x - dx, y - dy), u(x + dx, y + dy), c, a * q, k, .6)
    return dot(rgb, al, *u(x, y), c, a, k, 1.0)
def gain(k):
    fr = []; rgb, al, _ = iron('g0', k); fr.append(finish_iron(rgb, al, k))
    for f in (1, 2, 3, 4):
        rgb, al = lux(f'g{f}', k)
        if f >= 3: rgb, al = retouch2(rgb, al, k)
        if f == 1: rgb = rgb * .30 + np.array([255, 243, 238.]) * .70            # błysk uderzenia stempla
        if f == 2: rgb = rgb * .80 + np.array([214, 255, 206.]) * .20
        rgb, al = finish_lux(rgb, al, k); rgb, al = sparks(rgb, al, k, f)
        if f == 3: rgb, al = star(rgb, al, -.89, .88, .20, .95, k)
        if f == 4: rgb, al = star(rgb, al, .93, -.35, .16, .9, k)
        fr.append((rgb, al))
    fr.append(level2(k)); t = Image.new('RGBA', (W * k * 6, H * k))
    for i, f in enumerate(fr): t.paste(img(*f), (i * W * k, 0))
    return t
made = {}
for k, suf in ((2, ''), (1, '_s')):
    for n, f in (('1', level1), ('2', level2), ('empty', empty)): made[n + suf] = img(*f(k))
    if os.path.exists(f'{RAW}/g4_r.png'): made['2_gain' + suf] = gain(k)
for n, im in made.items(): im.save(f'{OUT}_{n}.png')

# --- podgląd ---
B = Image.new('RGB', (1920, 1500), '#1b1a1d'); d = ImageDraw.Draw(B); paper = Image.open(os.path.dirname(PREV) + '/../dzis.png').convert('RGB') if os.path.exists(os.path.dirname(PREV) + '/../dzis.png') else None
def put(n, x, y, z=1): i = made[n]; i = i.resize((i.width * z, i.height * z), 0); B.paste(i, (x, y), i)
d.rectangle([960, 0, 1920, 560], fill='#e9dcd8')
for x0 in (0, 960):
    for i, n in enumerate(('empty', '1', '2')): put(n, x0 + 20 + i * 312, 20, 3)
    for i, n in enumerate(('empty', '1', '2')): put(n + '_s', x0 + 40 + i * 70, 350); put(n, x0 + 280 + i * 110, 350)
    for i, n in enumerate(('empty', '1', '2')): put(n + '_s', x0 + 620 + i * 104, 350, 2)
if '2_gain' in made: put('2_gain', 20, 570, 2); put('2_gain_s', 1200, 600); d.rectangle([1200, 680, 1900, 780], fill='#e9dcd8'); put('2_gain', 1200, 680)
if paper:
    c = paper.copy(); import itertools
    for i, x in enumerate((144, 221, 297, 373, 449, 525)):   # zakrycie dzisiejszych znaków czystym papierem i wklejenie 1:1
        q = c.crop((560, 752, 598, 806)).resize((74, 62)); mk = Image.new('L', (74, 62), 0); ImageDraw.Draw(mk).rectangle([6, 4, 67, 57], fill=255); c.paste(q, (x - 37, 747), mk.filter(ImageFilter.GaussianBlur(2)))
        a = made[('2_s', '1_s', 'empty_s')[i % 3]]; c.paste(a, (x - 24, 752), a)
    c = c.crop((30, 520, 640, 840)); B.paste(c, (20, 800)); B.paste(c.crop((60, 215, 560, 300)).resize((1500, 255), 0), (400, 1180)); B.paste(c.crop((60, 215, 560, 300)).resize((1000, 170), 0), (660, 900))
B.save(PREV)
