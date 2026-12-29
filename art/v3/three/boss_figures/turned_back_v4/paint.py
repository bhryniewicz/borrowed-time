#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji: płaskie plamy pędzla przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
nierówny tusz 1–3 px w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 544×398, stopy (272, 392); gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); RING = (.151 * 32, 7.93 * 32)  # środek obręczy w układzie spoczynkowym, px
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
G = np.random.default_rng(7).random((512, 512)).astype(np.float32)


def vn(x, y, seed=0):
    x, y = x + seed * 37.7 + 100, y + seed * 17.3 + 100; i, j = np.floor(x).astype(int), np.floor(y).astype(int); f, g = x - i, y - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    at = lambda a, b: G[(j + b) % 512, (i + a) % 512]
    return (at(0, 0) * (1 - f) + at(1, 0) * f) * (1 - g) + (at(0, 1) * (1 - f) + at(1, 1) * f) * g


def shift(a, dy, dx, fill):
    o = np.full_like(a, fill); h, w = a.shape[:2]; o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]; return o


def dabs(t, x, y, part, ok, size, seed):
    """Średni ton w nieregularnej plamie (komórka w układzie ciała), osobno dla każdej części."""
    x = x + (vn(x * 3.1 / size, y * 3.1 / size, seed) - .5) * size * .9; y = y + (vn(x * 3.1 / size, y * 3.1 / size, seed + 1) - .5) * size * .9
    ci, cj = np.floor(x / size).astype(int), np.floor(y / size).astype(int); best = np.full(t.shape, 1e9); who = np.zeros(t.shape, np.int64)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            i, j = ci + a, cj + b; sx, sy = i + G[(j + seed) % 512, i % 512], j + G[(i + 91 + seed) % 512, j % 512]; d = (x / size - sx) ** 2 + (y / size - sy) ** 2; k = d < best; best[k] = d[k]; who[k] = ((i + 500) * 1000 + j + 500)[k]
    key = (who * 128 + part)[ok]; _, inv = np.unique(key, return_inverse=True); o = np.zeros_like(t); o[ok] = (np.bincount(inv, t[ok]) / np.bincount(inv))[inv]; return o


def load(pre):
    K = json.load(open(os.path.join(os.path.dirname(pre), 'meta.json')))['px'] // 32
    H, W = 398 * K, 544 * K; b = [np.fromfile(f'{pre}_{k}.f32', np.float32).reshape(H, W, 4)[::-1] for k in range(3)]
    sp = lambda a: a.reshape(398, K, 544, K, -1).transpose(0, 2, 1, 3, 4).reshape(398, 544, K * K, -1); b = [sp(x) for x in b]; pt = np.round(b[1][..., 3]).astype(int)
    fine = np.isin(np.round(b[0][..., 3]), (6, 8, 9)); cnt = np.stack([((pt == pt[..., i:i + 1]) & (pt > 0)).sum(-1) * np.where(fine[..., i], 1.35, 1.) * (pt[..., i] > 0) for i in range(K * K)], -1); win = np.take_along_axis(pt, cnt.argmax(-1)[..., None], -1)
    solid = ((pt > 0).sum(-1) >= K * K * .45); w = ((pt == win) & (pt > 0))[..., None].astype(np.float32); s = np.maximum(w.sum(2), 1); av = lambda a: (a * w).sum(2) / s
    return [av(b[0]), av(b[1]), av(b[2])], np.where(solid, win[..., 0], 0), solid


def paint(pre):
    L = json.load(open(f'{HERE}/look.json')); (n, r, c), part, ok = load(pre); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], -9.).astype(np.float32)
    rx, ry, s, q, u = r[..., 0] * 32, r[..., 1] * 32, c[..., 0] * 32, c[..., 1] * 32, c[..., 2]; h, w = ok.shape; yy, xx = np.mgrid[0:h, 0:w]; cloth = np.isin(m, L['cloth'])
    for i in range(3): n[..., i] = np.where(ok, n[..., i], 0)
    lam = np.clip(n[..., 0] * -.55 + n[..., 1] * .62 + n[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 26, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .7), -9.) - z - k * .012) * 5, 0, 1) * (1 - k / 34))
    ao = np.zeros((h, w), np.float32)
    for R in (3, 7, 14): zz = np.where(ok, z, np.nan); f = np.where(ok, z, -2.5); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * .9, 0, 1) / 3
    streak = .6 * vn(s / 40, q / 10, 3) + .4 * vn(s / 22, q / 4.5, 4)                      # włókna materii wzdłuż płata
    t = .10 + .62 * lam * (1 - .62 * sh) + .16 * (1 - ao) - .34 * ao; t = np.where(cloth, t + (streak - .5) * .30 - .13 * np.clip(u - .35, 0, 1), t)
    lr = np.maximum(np.hypot(s, q), 1); ringy = m == 7                                    # obręcz: światło po okręgu, przetarcia
    t = np.where(ringy, .40 + .26 * (-.55 * s + .75 * q) / lr + (vn(rx / 5, ry / 5, 19) - .5) * .55 - .4 * (1 - c[..., 3]), t)
    big = dabs(t, rx, ry, part, ok, 14, 11); sm = dabs(t, rx, ry, part, ok, 6, 23); d = np.where(cloth, .50 * big + .36 * sm + .14 * t, .25 * big + .30 * sm + .45 * t) + (vn(rx / 9, ry / 9, 6) - .5) * .09
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .16) / .66 * 5).astype(int), 0, 4)][g]
    g = m == 12                                                                              # smuga ostrza: jasna przy czubku, gaśnie ku ogonowi
    if g.any(): img[g] = np.stack([hx(x) for x in L['ramp']['12']])[np.clip(((1 - u) * 5.2 + (vn(xx / 9, yy / 5, 31) - .5) * 1.6).astype(int), 0, 4)][g]
    # brzeg od światła: z bliska obręczy bordo z łuny za plecami, dalej zgaszone mauve; przerywany
    out = ~ok; up = (shift(out, 1, 0, True) | shift(out, 0, 1, True) | shift(out, 1, 1, True)); up2 = up | shift(up, 1, 1, False); on = vn(rx / 13, ry / 13, 9)
    near = np.hypot(rx - RING[0], ry - RING[1]) + (on - .5) * 90 < 165; rim = ok & np.isin(m, (1, 2, 3, 5, 6, 8, 10, 11)) & ((up2 & (on > .66)) | (up & (on > .42)))
    img[rim] = np.where(near[..., None], np.where((on > .66)[..., None], hx(L['rim'][1]), hx(L['rim'][0])), hx(L['rim'][2]))[rim]
    # tusz: skok głębi (rysuje dalsza część), od strony cienia grubszy
    ink = np.zeros((h, w), bool); soft, knot = ink.copy(), ink.copy(); wob = vn(rx / 6, ry / 6, 15)
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, -9.), shift(part, dy, dx, 0), shift(m, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > .05); e &= (wob > (.0, .18, .45, .66)[th]); both = cloth & np.isin(mn, L['cloth'])
        hand = np.isin(m, (8, 9)) & np.isin(mn, (8, 9)); joint = hand & ((dy != 0) & (dx == 0) | (zn - z < .10))       # stawy i ścięgna: miękko; między palcami tusz
        ink |= e & ~hand & (~both | (zn - z > .22)) | e & hand & ~joint & (th < 2); soft |= e & ~hand & both; knot |= e & joint & (th < 2)
    soft |= cloth & (m != 4) & (streak < np.where(np.isin(m, (2, 5)), .30, .25)) & (wob > .33) & (u > .10); soft &= ~ink
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= ok & cloth & dn & (wob > .5)
    img[knot & ~ink] = hx(L['ramp']['8'][0])
    soft &= m != 12; ink &= m != 12; img[soft & (m != 4)] = hx(L['soft']); img[ink & (m != 4)] = hx(L['ink'])
    img += ((G[(ry.astype(int)) % 512, rx.astype(int) % 512] - .5) * 7)[..., None] * (m != 4)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok.copy()
    for i in range(1, cn):
        if st[i, cv2.CC_STAT_AREA] < 14: al[lab == i] = False
    ho, hl, hs, _ = cv2.connectedComponentsWithStats((~al).astype(np.uint8), connectivity=4)               # dziurki mniejsze niż kontur = tusz
    for i in range(1, ho):
        if hs[i, cv2.CC_STAT_AREA] < 22: k = hl == i; al[k] = True; img[k] = hx(L['ink'])
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(img, 0, 255); o[..., 3] = al * 255; o[~al] = 0; return o


def unshade(o):
    """Barwa na ekranie -> barwa w pliku gry (odwrotność shaders/creature.gdshader); gain i gamma z wpisu `look` bossa w data/assets.json, a bez niego domyślne bossa."""
    R = f'{HERE}/../../../../..'; C = json.load(open(f'{R}/data/balance.json'))['ui']['creature_look']; K = next(x for x in json.load(open(f'{R}/data/assets.json'))['assets'] if x['id'] == 'boss_fig_turned_back').get('look', {}); o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / K.get('gain', C['boss_gain']), 0, 1) ** (1 / K.get('gamma', C['boss_gamma'])) * 255); return o


if __name__ == '__main__':
    pre, out, game = sys.argv[1:]; o = paint(pre); Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
