#!/usr/bin/env python3
"""Farba Anioła Siarki (z iron_stoker_v4 i bell_bailiff_v4): płaskie plamy przyklejone do ciała, światło z góry-lewej, włókna i fałdy na materii,
łuna z klatki-paleniska, nierówny tusz w szczelinach i od strony cienia, detal co 1 px pliku.
[LOOK=<look.json>] python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> klatka FRAME z figure.js; gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
G = np.random.default_rng(7).random((512, 512)).astype(np.float32)
CLOTH, FIRE, FAR = (1, 2, 3, 4, 19), (8, 9, 10, 20), -12.


def vn(x, y, seed=0):
    x, y = x + seed * 37.7 + 900, y + seed * 17.3 + 900; i, j = np.floor(x).astype(int), np.floor(y).astype(int); f, g = x - i, y - j; f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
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
    key = (who * 4096 + part)[ok]; _, inv = np.unique(key, return_inverse=True); o = np.zeros_like(t); o[ok] = (np.bincount(inv, t[ok]) / np.bincount(inv))[inv]; return o


def load(pre):
    J = json.load(open(os.path.join(os.path.dirname(pre), 'meta.json'))); K = J['px'] // 32; FW, FH = J['frame'][:2]; n, i = os.path.basename(pre).rsplit('_', 1)
    b = [np.fromfile(f'{pre}_{k}.f32', np.float32).reshape(FH * K, FW * K, 4)[::-1] for k in range(4)]
    sp = lambda a: a.reshape(FH, K, FW, K, -1).transpose(0, 2, 1, 3, 4).reshape(FH, FW, K * K, -1); b = [sp(x) for x in b]; pt = np.round(b[1][..., 3]).astype(int); mt = np.round(b[0][..., 3])
    fine = np.select([mt == 8, np.isin(mt, (6, 13, 18, 16))], [1.8, 1.2], 1.)                                            # drobne części wygrywają piksel
    cnt = np.stack([((pt == pt[..., i:i + 1]) & (pt > 0)).sum(-1) * fine[..., i] * (pt[..., i] > 0) for i in range(K * K)], -1); win = np.take_along_axis(pt, cnt.argmax(-1)[..., None], -1)
    solid = ((pt > 0).sum(-1) >= K * K * .45); w = ((pt == win) & (pt > 0))[..., None].astype(np.float32); s = np.maximum(w.sum(2), 1); av = lambda a: (a * w).sum(2) / s
    return [av(x) for x in b], np.where(solid, win[..., 0], 0), solid, J['heat'][n][int(i)]


def paint(pre):
    L = json.load(open(os.environ.get('LOOK', f'{HERE}/look.json'))); F = L['farba']; (n, r, c, e), part, ok, (HEAT, FL) = load(pre); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], FAR).astype(np.float32)
    rx, ry = r[..., 0] * 32, r[..., 1] * 32; heat, bias, s, q, u = c[..., 0], c[..., 1], c[..., 2] * 32, c[..., 3] * 32, e[..., 0]; h, w = ok.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); fire = np.isin(m, FIRE) & ok; cloth = np.isin(m, CLOTH) & ok; steam = m == 14
    N = np.where(ok[..., None], n[..., :3], 0); N = N / np.maximum(np.linalg.norm(N, axis=-1), .2)[..., None]; lam = np.clip(N[..., 0] * -.56 + N[..., 1] * .62 + N[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 30, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .8), FAR) - z - k * .020) * 3, 0, 1) * (1 - k / 40))
    ao = np.zeros((h, w), np.float32)
    for R in (3, 7, 14): f = np.where(ok, z, -2.); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * 1.0, 0, 1) / 3
    t = .08 + .68 * lam * (1 - .60 * sh) - .30 * ao + bias; t -= .08 * np.clip((yy - (h - 186)) / 150, 0, 1)
    # materia: włókna wzdłuż płata, wytłoczone fałdy
    streak = .6 * vn(s / 40, q / 10, 3) + .4 * vn(s / 22, q / 4.5, 4); fo = lambda a, b: .65 * vn(a / 5.2, b / 34, 31) + .35 * vn(a / 2.8, b / 16, 32)
    cr = (fo(q, s) - fo(q - 1.1, s - .3)) * 1.05 + (vn(q / 13, s / 6.5, 33) - vn(q / 13, s / 6.5 - .3, 33)) * .30; t = np.where(cloth, t + (streak - .5) * .24 - .08 * np.clip(u - .35, 0, 1) + cr * np.where(m == 19, .4, 1), t)
    t = np.where(~cloth & ~fire, t + (vn(rx / 24, ry / 28, 3) - .5) * .10, t)               # metal: duże spokojne wytarcia, bez rdzawego szumu
    ar = m == 5; t = np.where(ar, t + (vn(rx / 7, ry / 5, 12) - .5) * .20 - .16 * (vn(rx / 9, ry / 2.2, 14) > .80), t)      # pancerz: kute, nierówne płaszczyzny i krótkie nacięcia (bez gładkiego połysku)
    t = np.where(m == 12, .17 + .34 * (1 - .5 * ao) * (.3 + 1.1 * vn(rx / 13, ry / 13, 5)) + (HEAT - 1) * .30, t)      # wnętrze klap: tli się samo
    t = np.where(steam, .30 + .55 * lam - .18 * ao, t)
    # żar: płomień idzie w górę, najjaśniej nisko pośrodku; pętla bez skoku
    U = FL % 1; fl_ = lambda sx, sy, a, sd: vn(rx / sx, ry / sy - a * U, sd) * (1 - U) + vn(rx / sx, ry / sy - a * (U - 1), sd) * U; lick = np.clip(.5 + (fl_(6, 12, 5, 8) * .55 + fl_(3, 6, 9, 9) * .45 - .5) * 1.5, 0, 1)
    core = np.isin(m, (9, 10)) & ok; FY, FX = (np.median(yy[core]), np.median(xx[core])) if core.any() else (h * .55, w * .5); mid = np.exp(-(((xx - FX) / 17) ** 2 + ((yy - FY - 9) / 19) ** 2)); t = np.where(m == 9, .10 + .42 * mid + .40 * lick + (HEAT - 1) * .4, t); t = np.where(m == 10, .10 + .30 * lam + .42 * mid + (HEAT - 1) * .3, t); t = np.where(m == 8, .30 + bias + .5 * (HEAT - 1), t)
    t = np.where(m == 20, .06 + .72 * heat + .16 * (lam - .6), t)                          # wyrzucony żar stygnie w locie
    big, sm = dabs(t, rx, ry, part, ok, F['plama'][0], 11), dabs(t, rx, ry, part, ok, F['plama'][1], 23); mix = lambda g, k: np.where(g, k[0] * big + k[1] * sm + k[2] * t, 0); d = mix(cloth, F['tkanina']) + mix(~cloth & ~fire, F['metal']) + mix(fire, (.10, .25, .65)); d = np.where(m == 8, t, d)
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .10) / .70 * 5).astype(int), 0, 4)][g]
    # łuna z klatki na prętach, brzuchu, dłoni i spodzie narzuty; oczy świecą na twarz
    fl = core.astype(np.float32); H8 = cv2.GaussianBlur(fl, (0, 0), 7) * .85 + cv2.GaussianBlur(fl, (0, 0), 20) * .75 + cv2.GaussianBlur((m == 8).astype(np.float32), (0, 0), 3) * 1.5; near = np.clip(.75 - .45 * N[..., 1], .25, 1.2)
    H8 = dabs((H8 * near * HEAT + heat * .35 * HEAT) * (1 - .3 * ao), rx, ry, part, ok, F['plama'][1], 41); B = np.stack([hx(x) for x in L['hot']]); p0, dp = F['luna']; lit = ok & ~fire & (m != 11) & ~steam & (H8 > p0); lv = np.clip(((H8 - p0) / dp).astype(int), 0, 3); mk = np.clip(.38 + lv * .15, 0, .9)[..., None]; img[lit] = (B[lv] * mk + img * (1 - mk))[lit]
    # popielaty brzeg od światła (przerywany)
    on = vn(rx / 11, ry / 11, 9); front = lambda dy, dx, g=.35: shift(z, dy, dx, FAR) < z - g; up = front(1, 0) | front(0, 1) | front(1, 1); body = ok & ~fire & ~steam & ~np.isin(m, (11, 12, 17))
    e1 = body & up & (on > .44) & ~(cloth & ((u > .8) | (ry < 50))); img[e1] = np.where((on > .66)[..., None], hx(L['rim'][0]), np.where(np.isin(m, (1, 3, 4))[..., None], hx(L['rim'][2]), hx(L['rim'][1])))[e1]
    # tusz: dalsza część dostaje linię przy bliższej, od strony cienia grubszą
    ink = np.zeros((h, w), bool); soft = ink.copy(); wob = vn(rx / 6, ry / 6, 15)
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, FAR), shift(part, dy, dx, 0), shift(m, dy, dx, 0); g = ok & (pn != part) & (pn > 0) & (zn - z > (.035, .04, .15, .3)[th]); both = cloth & np.isin(mn, CLOTH); st = steam & (mn == 14); g &= ~st | ((zn - z > .10) & (wob > .55))
        ink |= g & ~both & (wob > (.05, .12, .42, .62)[th]); ink |= g & both & (zn - z > .20) & (wob > (.0, .18, .45, .66)[th]); soft |= g & both
    ink &= ~np.isin(m, (8, 9, 20)) & ~((m == 10) & (wob < .5)); soft |= cloth & (streak < .23) & (wob > .35) & (u > .12); soft &= ~ink; out = ~ok; dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= body & dn & (wob > .45)
    img[soft] = hx(L['soft']); img[ink & (m != 11)] = hx(L['ink']); pi = ink & steam; img[pi] = hx(L['ramp']['14'][0]) * .6
    img += ((G[ry.astype(int) % 512, rx.astype(int) % 512] - .5) * F['ziarno'])[..., None] * (~fire)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok.copy()
    for i in range(1, cn):
        if st[i, cv2.CC_STAT_AREA] < 14: al[lab == i] = False
    ho, hl, hs, _ = cv2.connectedComponentsWithStats((~al).astype(np.uint8), connectivity=4)               # dziurki mniejsze niż kontur = tusz
    for i in range(1, ho):
        if hs[i, cv2.CC_STAT_AREA] < 20: k = hl == i; al[k] = True; img[k] = hx(L['ink'])
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(img, 0, 255); o[..., 3] = al * 255; o[~al] = 0; return o


def unshade(o):
    """Barwa na ekranie -> barwa w pliku gry (odwrotność shaders/creature.gdshader dla bossa)."""
    C = json.load(open(f'{HERE}/../../../../../data/balance.json'))['ui']['creature_look']; o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / C['boss_gain'], 0, 1) ** (1 / C['boss_gamma']) * 255); return o


if __name__ == '__main__':
    pre, out, game = sys.argv[1:]; o = paint(pre); Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
    ys, xs = np.nonzero(o[..., 3]); print('obrys', xs.min(), xs.max(), ys.min(), ys.max())
