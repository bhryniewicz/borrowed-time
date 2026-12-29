#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji: płaskie plamy pędzla przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
nierówny tusz 1–3 px w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 576×400, stopy (288, 390); gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); W0, H0 = 576, 400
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
    H, W = H0 * K, W0 * K; b = [np.fromfile(f'{pre}_{k}.f32', np.float32).reshape(H, W, 4)[::-1] for k in range(3)]
    sp = lambda a: a.reshape(H0, K, W0, K, -1).transpose(0, 2, 1, 3, 4).reshape(H0, W0, K * K, -1); b = [sp(x) for x in b]; pt = np.round(b[1][..., 3]).astype(int)
    fine = np.isin(np.round(b[0][..., 3]), (7, 9, 11, 14)); cnt = np.stack([((pt == pt[..., i:i + 1]) & (pt > 0)).sum(-1) * np.where(fine[..., i], 1.35, 1.) * (pt[..., i] > 0) for i in range(K * K)], -1); win = np.take_along_axis(pt, cnt.argmax(-1)[..., None], -1)
    solid = ((pt > 0).sum(-1) >= K * K * .45); w = ((pt == win) & (pt > 0))[..., None].astype(np.float32); s = np.maximum(w.sum(2), 1); av = lambda a: (a * w).sum(2) / s
    return [av(b[0]), av(b[1]), av(b[2])], np.where(solid, win[..., 0], 0), solid


def symbole():
    """Wzory bębna (40×48 px, ×8): siódemka, kreska „bar”, moneta. Zwraca maski 0..1: ciemny kształt i jasny brzeg."""
    from PIL import ImageDraw
    out = []
    for k in range(3):
        im = Image.new('L', (320, 384), 0); d = ImageDraw.Draw(im); P = lambda *p: [(x * 8, y * 8) for x, y in p]
        if k == 0: d.polygon(P((7, 9), (10, 7), (12, 10), (17, 8), (23, 11), (28, 10), (31, 7), (33, 8), (32, 17), (26, 25), (23, 32), (23, 40), (13, 40), (13, 33), (17, 25), (24, 17), (18, 16), (12, 18), (10, 21), (7, 20)), fill=255)
        if k == 1: d.polygon(P((6, 20), (34, 19), (35, 30), (34, 41), (6, 41), (5, 30)), fill=255); d.polygon(P((10, 24), (30, 23), (30, 28), (10, 29)), fill=120); d.polygon(P((10, 32), (30, 32), (30, 37), (10, 37)), fill=120)
        if k == 2: d.ellipse(P((9, 13), (31, 35)), fill=255); d.ellipse(P((14, 18), (26, 30)), fill=120)
        a = np.asarray(im).astype(np.float32) / 255; b = cv2.dilate(a, np.ones((17, 17))); out.append((a, np.roll(b, (8, 6), (0, 1))))
    return out


def bebny(img, g, s, q, blur, t, L, lit=True):
    """Bębny: żar z jaśniejszym środkiem, przegrody między polami, symbole; blur > 0 = pionowe smugi biegu."""
    S = symbole(); R = np.stack([hx(x) for x in L['ramp']['8']]); C = {k: hx(v) for k, v in L['sym'].items()}
    n = np.round(s); f = s - n; k = (n % 3).astype(int); x = np.clip((q * 34 + 20) * 8, 0, 319).astype(int); y = np.clip((24 - f * 48) * 8, 0, 383).astype(int); col = R[np.clip((t * 5).astype(int), 0, 4)]
    a, e = np.zeros_like(s), np.zeros_like(s)
    for i in range(3): w = k == i; a[w] = S[i][0][y[w], x[w]]; e[w] = S[i][1][y[w], x[w]]
    still = blur < .3; col = np.where((np.abs(f) > .47)[..., None] & still[..., None], R[np.clip((t * 5).astype(int) - 2, 0, 4)], col); col = np.where(((e > .5) & (a < .25) & (k == 0) & still)[..., None], C['edge'], col)
    for i, (c1, c2) in enumerate((('seven', 'seven'), ('bar', 'bar2'), ('coin', 'coin2'))): w = (k == i) & still; col = np.where((w & (a > .7))[..., None], C[c1], col); col = np.where((w & (a > .3) & (a <= .7))[..., None], C[c2], col)
    sm = vn(q * 11, s * .8, 31) ; run = ~still; col = np.where((run & (sm > .58) & (np.abs(q) < .45))[..., None], C['seven'], col); col = np.where((run & (sm < .30) & (np.abs(q) < .45))[..., None], R[4], col)
    if not lit: w = (k == 0) & still; col = np.where((w & (a > .7))[..., None], hx('#e08f7c'), np.where((w & (a <= .7) & (e > .5))[..., None], hx('#2c0c15'), col))   # zgaszony bęben: jasna cyfra na ciemnym
    img[g] = col[g]


def paint(pre):
    L = json.load(open(f'{HERE}/look.json')); (n, r, c), part, ok = load(pre); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], -9.).astype(np.float32)
    rx, ry, s, q, u, sd = r[..., 0] * 32, r[..., 1] * 32, c[..., 0] * 32, c[..., 1] * 32, c[..., 2], c[..., 3]; h, w = ok.shape; cloth = np.isin(m, L['cloth']); rag = np.isin(m, (1, 2, 3, 4, 17)); IN = lambda *k: np.isin(m, k)
    for i in range(3): n[..., i] = np.where(ok, n[..., i], 0)
    lam = np.clip(n[..., 0] * -.55 + n[..., 1] * .62 + n[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 26, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .7), -9.) - z - k * .012) * 5, 0, 1) * (1 - k / 34))
    ao = np.zeros((h, w), np.float32)
    for R in (3, 7, 14): f = np.where(ok, z, -2.5); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * .9, 0, 1) / 3
    streak = .6 * vn(s / 40, q / 10, 3) + .4 * vn(s / 22, q / 4.5, 4)                      # włókna szaty wzdłuż płata
    t = .10 + .62 * lam * (1 - .62 * sh) + .16 * (1 - ao) - .34 * ao; t = np.where(rag, t + (streak - .5) * .30 - .13 * np.clip(u - .35, 0, 1), t)
    # blacha: zacieki i otarcia pionowe na skrzyni, przetarty blask na miedzi
    t = np.where(IN(6), t + (vn(rx / 5, ry / 34, 51) - .5) * .30 + .10 * np.clip((ry - 60) / 200, 0, 1) - .06, t); t = np.where(IN(7, 16), t * 1.02 + (vn(rx / 5, ry / 5, 19) - .5) * .34 - .02, t)
    ref = np.stack([n[..., 0] * -.45 + n[..., 1] * .60 + n[..., 2] * .66], -1)[..., 0]     # kula dźwigni: ciemny środek, czerwony odblask od dołu, blik
    t = np.where(IN(10), .30 + .22 * lam + .42 * (ref > .955) + .30 * np.clip(-n[..., 1] * .8 + .35 * n[..., 0], 0, 1) - .20 * ((n[..., 0] - .05) ** 2 / .45 + (n[..., 1] + .12 + (vn(rx / 5, ry / 5, 71) - .5) * .25) ** 2 / .09 < 1), t)
    t = np.where(IN(7) & (n[..., 1] < -.5), t - .10, t)
    t = np.where(IN(11) & (sd >= 30), t * 1.1 + .24, t)                                      # wypłata: żetony rozgrzane żarem
    big = dabs(t, rx, ry, part, ok, 14, 11); sm = dabs(t, rx, ry, part, ok, 6, 23); d = np.where(rag, .50 * big + .36 * sm + .14 * t, np.where(IN(5), .30 * big + .40 * sm + .30 * t, np.where(IN(6), .30 * big + .35 * sm + .35 * t, np.where(IN(10), t, .15 * big + .25 * sm + .60 * t)))) + np.where(IN(10), 0, (vn(rx / 9, ry / 9, 6) - .5) * .09)
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .16) / .66 * 5).astype(int), 0, 4)][g]
    # światła własne: bębny, żar wypłaty, trzy zielone lampy, lampki belek
    glow, ember = json.load(open(os.path.join(os.path.dirname(pre), 'meta.json'))).get('light', {}).get(os.path.basename(pre), [1, 1]); g = m == 8
    if g.any():
        cy = np.abs(ry - 5.75 * 32) / 44; tt = (.94 - .60 * np.clip(cy, 0, 1.3) ** 1.6 - .30 * np.clip(np.abs(c[..., 1]) / .57, 0, 1) ** 4 + (vn(rx / 7, ry / 7, 33) - .5) * .22) * (1 - .30 * np.clip(sh * (n[..., 1] > .3), 0, 1)) * (.25 + .75 * glow); bebny(img, g, c[..., 0], c[..., 1], u, dabs(tt.astype(np.float32), rx, ry, part, ok, 5, 61) * .6 + tt * .4, L, glow > .9)
    g = m == 12; e = (.95 - np.hypot(s / 26, q / 17) * .75 + (vn(rx / 4, ry / 6, 35) - .5) * .5) * (.15 + .85 * ember); ramp = np.stack([hx(x) for x in L['ramp']['12']]); img[g] = np.where((e < .30)[..., None], hx('#2a0f18'), ramp[np.clip((e * 5).astype(int), 0, 4)])[g]
    g = m == 9; e = 1.05 - np.hypot(s / 5.5, q / 13) * .85; ramp = np.stack([hx(x) for x in L['ramp']['9']]); img[g] = np.where((sd > .5)[..., None], ramp[np.clip((e * 5).astype(int), 0, 4)], ramp[0] * np.clip(sd * 1.2 + .35, 0, 1)[..., None])[g]
    g = m == 14; lit = np.where(sd > .05, .35 + .65 * sd, .16) * (1 - .35 * np.hypot(s, q) / 3) + .12 * lam; ramp = np.stack([hx(x) for x in L['ramp']['14']]); img[g] = ramp[np.clip((lit * 5).astype(int), 0, 4)][g]
    # odblask żaru i zieleni na sąsiednich częściach
    def halo(src, a, b, cols, on, th, k, siz=6):
        H = cv2.GaussianBlur(src.astype(np.float32), (0, 0), a) * k + cv2.GaussianBlur(src.astype(np.float32), (0, 0), b) * k * .8; H = dabs(H * (.40 + .85 * lam) * (1 - .45 * ao), rx, ry, part, ok, siz, 41) + (vn(rx / 6, ry / 6, 42) - .5) * .16
        ramp = np.stack([hx(x) for x in cols]); hit = on & (H > th); lv = np.clip(((H - th) / .24).astype(int), 0, 3); img[hit] = (ramp[lv] * .62 + img * .38)[hit]
    halo(IN(8) * glow + IN(12) * ember * .9, 12, 4, L['red'], IN(1, 2, 3, 6, 7, 11, 13, 16), .30, 1.15); halo(IN(9) & (sd > .5), 7, 3, L['green'], IN(1, 2, 4, 5), .30, 1.7, 5)
    lip = IN(5) & (sd == 1) & (np.abs(q) > 27) & (np.abs(u - .25) < .135 + .05 * vn(rx / 5, ry / 5, 44)) & (IN(9) & (sd > .5)).any(); GR = np.stack([hx(x) for x in L['green']])   # rondo podświetlone zielenią lamp
    img[lip] = GR[np.clip((3.9 - np.abs(u - .25) * 19 + (vn(rx / 4, ry / 4, 45) - .5) * 1.2).astype(int), 0, 3)][lip]
    # jasny brzeg od światła, przerywany (szata, kapelusz, blacha)
    out = ~ok; up = (shift(out, 1, 0, True) | shift(out, 0, 1, True) | shift(out, 1, 1, True)); up2 = up | shift(up, 1, 1, False); on = vn(rx / 13, ry / 13, 9)
    for k, col in L['rim'].items(): g = (m == int(k)) & ~lip & ((up2 & (on > .60)) | (up & (on > .36))); img[g] = np.where((on > .62)[..., None], hx(col), hx(col) * .78)[g]
    # tusz: skok głębi, od strony cienia grubszy
    ink = np.zeros((h, w), bool); soft = ink.copy(); wob = vn(rx / 6, ry / 6, 15)
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, -9.), shift(part, dy, dx, 0), shift(m, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > .05); e &= (wob > (.0, .18, .45, .66)[th]); both = cloth & np.isin(mn, L['cloth'])
        fine = IN(9, 14); ink |= e & ~fine & (~both | (zn - z > .42)); soft |= e & ~fine & both
    soft |= rag & (m != 4) & (streak < .23) & (wob > .35) & (u > .12)
    zc = z - .5 * (shift(z, 2, 0, -9.) + shift(z, -2, 0, -9.)); crease = IN(7) & (shift(part, 1, 0, 0) == part) & (shift(n[..., 1], 1, 0, 0) - n[..., 1] < -.35) & (wob > .15); soft |= crease; soft &= ~ink   # rowki profilu belek
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= ok & cloth & dn & (wob > .5)
    img[soft & (m != 4)] = hx(L['soft']); img[ink & (m != 4)] = hx(L['ink'])
    img += ((G[(ry.astype(int)) % 512, rx.astype(int) % 512] - .5) * 7)[..., None] * (~IN(4, 8, 9))[..., None]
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
    pre, out, game = sys.argv[1:]; o = paint(pre); Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
