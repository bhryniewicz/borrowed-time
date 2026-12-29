#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji: płaskie plamy pędzla przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
nierówny tusz 1–3 px w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 616×449, stopy (308, 386); kadr spoczynkowy jak w grze = kolumny 94–522 (428×449, stopy 214, 386); gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); CUT = (94, 522)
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
    b = np.fromfile(f'{pre}.f32', np.float32).reshape(449, 616, 13); w = np.round(b[..., 12]).astype(int); return [b[..., k:k + 4].copy() for k in (0, 4, 8)], w, w > 0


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
    lr = np.maximum(np.hypot(s, q), 1); ringy = np.isin(m, (7, 8)) & (lr > 20)                 # obręcze: światło krąży po okręgu, przetarcia i wyszczerbienia
    t = np.where(ringy & (m == 7), t * .62 + .30 * (-.6 * s + .8 * q) / lr + .10 + (vn(rx / 4, ry / 4, 19) - .5) * .34, np.where(ringy, .46 + .34 * (.45 * s - .75 * q) / lr + (vn(rx / 5, ry / 5, 18) - .5) * .5, t))
    dim = c[..., 3]; t = np.where(np.isin(m, (8, 9, 13)), t - .55 * (1 - dim), t)                 # gasnące światło latarni
    big = dabs(t, rx, ry, part, ok, 14, 11); sm = dabs(t, rx, ry, part, ok, 6, 23); d = np.where(cloth, .50 * big + .36 * sm + .14 * t, .25 * big + .30 * sm + .45 * t) + (vn(rx / 9, ry / 9, 6) - .5) * .09
    # światło latarni i ognia w piersi na materii: zieleń z ilustracji
    gl = np.isin(m, (8, 13)) & (dim > .15); H8 = cv2.GaussianBlur(gl.astype(np.float32), (0, 0), 13) * 3.2 + cv2.GaussianBlur(gl.astype(np.float32), (0, 0), 5) * 1.6 + cv2.GaussianBlur(gl.astype(np.float32), (0, 0), 26) * 8; H8 = dabs(H8 * (.45 + .8 * lam) * (1 - .5 * ao), rx, ry, part, ok, 6, 41) + (streak - .5) * .22
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .16) / .66 * 5).astype(int), 0, 4)][g]
    B = np.stack([hx(x) for x in L['light']]); lit = np.isin(m, (1, 2, 3, 5, 6, 12)) & (H8 > .25); lv = np.clip(((H8 - .25) / .30).astype(int), 0, 3); img[lit] = (B[lv] * .8 + img * .2)[lit]
    # srebrno-błękitny brzeg od światła (tylko materia i kości, przerywany)
    out = ~ok; up = (shift(out, 1, 0, True) | shift(out, 0, 1, True) | shift(out, 1, 1, True)); up2 = up | shift(up, 1, 1, False); on = vn(rx / 13, ry / 13, 9)
    rim = ok & np.isin(m, (1, 2, 3, 5)) & ((up2 & (on > .60)) | (up & (on > .36))); img[rim] = np.where((on > .68)[..., None], hx(L['rim'][0]), np.where((m == 3)[..., None], hx(L['rim'][2]), hx(L['rim'][1])))[rim]
    # tusz: skok głębi (rysuje dalsza część), od strony cienia grubszy
    ink = np.zeros((h, w), bool); soft = ink.copy(); wob = vn(rx / 6, ry / 6, 15)
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, -9.), shift(part, dy, dx, 0), shift(m, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > .05); e &= (wob > (.0, .18, .45, .66)[th]); both = cloth & np.isin(mn, L['cloth'])
        fine = np.isin(m, (8, 10, 13)); ink |= e & ~fine & (~both | (zn - z > .22)); soft |= e & ~fine & both
    soft |= cloth & (m != 4) & (streak < .23) & (wob > .35) & (u > .12); soft &= ~ink
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= ok & cloth & dn & (wob > .5)
    img[soft & (m != 4)] = hx(L['soft']); img[ink & (m != 4)] = hx(L['ink'])
    img += ((G[(ry.astype(int)) % 512, rx.astype(int) % 512] - .5) * 7)[..., None] * (m != 4)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok.copy()
    for i in range(1, cn):
        if st[i, cv2.CC_STAT_AREA] < 14: al[lab == i] = False
    ho, hl, hs, _ = cv2.connectedComponentsWithStats((~al).astype(np.uint8), connectivity=4)               # dziurki mniejsze niż kontur = tusz
    for i in range(1, ho):
        if hs[i, cv2.CC_STAT_AREA] < 22: k = hl == i; al[k] = True; img[k] = hx(L['ink'])
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(img, 0, 255); o[..., 3] = al * 255; o[~al] = 0; return o


def unshade(o):
    """Barwa na ekranie -> barwa w pliku gry (odwrotność shaders/creature.gdshader dla bossa)."""
    C = json.load(open(f'{HERE}/../../../../../data/balance.json'))['ui']['creature_look']; o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / C['boss_gain'], 0, 1) ** (1 / C['boss_gamma']) * 255); return o


if __name__ == '__main__':
    pre, out, game = sys.argv[1:]; o = paint(pre); o = o[:, CUT[0]:CUT[1]]; Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
