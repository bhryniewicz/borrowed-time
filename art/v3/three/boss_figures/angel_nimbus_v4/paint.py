#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji: płaskie plamy pędzla przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
nierówny tusz 1–3 px w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 928×672, stopy (448, 624); gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); FW, FH = 928, 672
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
    key = (who * 4096 + part)[ok]; _, inv = np.unique(key, return_inverse=True); o = np.zeros_like(t); o[ok] = (np.bincount(inv, t[ok]) / np.bincount(inv))[inv]; return o


def load(pre):
    if os.path.exists(pre + '.npz'): b = np.load(pre + '.npz')['b']
    else: b = np.fromfile(f'{pre}.f32', np.float32).reshape(FH, FW, 13)
    w = np.round(b[..., 12]).astype(int); return [b[..., k:k + 4].copy() for k in (0, 4, 8)], w, w > 0


def paint(pre, look=None):
    L = json.load(open(look or os.environ.get('LOOK', f'{HERE}/look.json'))); Q = L['farba']; (n, r, c), part, ok = load(pre); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], -12.).astype(np.float32)
    rx, ry, s, q, u = r[..., 0] * 32, r[..., 1] * 32, c[..., 0] * 32, c[..., 1] * 32, c[..., 2]; h, w = ok.shape; yy, xx = np.mgrid[0:h, 0:w]; cloth = np.isin(m, L['cloth']); fire = np.isin(m, (8, 13, 16)); quill = np.isin(m, (9, 10)); metal = np.isin(m, (6, 7, 11, 14))
    for i in range(3): n[..., i] = np.where(ok, n[..., i], 0)
    lam = np.clip(n[..., 0] * -.55 + n[..., 1] * .62 + n[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 26, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .7), -12.) - z - k * .012) * 5, 0, 1) * (1 - k / 34))
    ao = np.zeros((h, w), np.float32)
    for R in (3, 7, 14): f = np.where(ok, z, np.minimum(-3.2, z)); f = np.maximum(f, -3.4); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * .9, 0, 1) / 3
    streak = .6 * vn(s / 40, q / 10, 3) + .4 * vn(s / 22, q / 4.5, 4)                      # włókna materii wzdłuż płata
    t = .10 + .62 * lam * (1 - .62 * sh) + .16 * (1 - ao) - .34 * ao; t = np.where(cloth, t + (streak - .5) * .22 - .10 * np.clip(u - .45, 0, 1), t)
    tone = G[part % 512, 77]                                                               # każda lotka ma własny ton; ku końcowi jaśnieje, brzeg natarcia jasny
    t = np.where(quill, t + (tone - .5) * Q['lotka'] + .10 * np.clip(u - .3, 0, 1), t)
    big = dabs(t, rx, ry, part, ok, Q['plama'][0], 11); sm = dabs(t, rx, ry, part, ok, Q['plama'][1], 23)
    d = np.where(cloth, .58 * big + .30 * sm + .12 * t, np.where(quill, .45 * big + .20 * sm + .35 * t, .25 * big + .25 * sm + .50 * t)) + (vn(rx / 9, ry / 9, 6) - .5) * .08; d = np.where(fire, .2 * big + .8 * t, d)
    # łuna kryształu, oczu i laski na materii i metalu
    gl = np.isin(m, (8, 13)).astype(np.float32) * np.clip(c[..., 3], 0, 1.8); H8 = cv2.GaussianBlur(gl, (0, 0), 4) * 1.3 + cv2.GaussianBlur(gl, (0, 0), 11) * 2.4 + cv2.GaussianBlur(gl, (0, 0), 24) * 4.0; H8 = dabs(H8 * (.45 + .8 * lam) * (1 - .4 * ao), rx, ry, part, ok, 6, 41) + (streak - .5) * .15 * cloth
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .16) / .66 * 5).astype(int), 0, 4)][g]
    cry = np.clip(c[..., 3].max() if ok.any() else 1, 0, 1); img[fire] = img[fire] * cry + hx(L['zgasle']) * (.55 + .9 * t[fire])[:, None] * (1 - cry)   # gasnący kryształ, oczy i laska
    B = np.stack([hx(x) for x in L['light']]); p0, dp = Q['luna']; lit = ok & ~fire & (m != 4) & (H8 > p0); lv = np.clip(((H8 - p0) / dp).astype(int), 0, 3); mk = (.42 + .12 * lv)[..., None]; img[lit] = (B[lv] * mk + img * (1 - mk))[lit]
    # promienie lotki: krótkie skośne kreski od stosiny ku brzegowi; stosina jaśniejsza
    wob = vn(rx / 6, ry / 6, 15); bar = ((s - np.abs(q) * 1.5) / 7 + tone * 9) % 1 < .17; ray = quill & bar & (np.abs(q) > 1.6) & (vn(rx / 8, ry / 8, 71) > 1 - Q['promien'] * 1.6); img[ray] = (img * .62 + hx(L['soft']) * .38)[ray]
    sp = quill & (np.abs(q) < .75) & (u < .9) & (wob > .25); img[sp] = np.stack([hx(L['ramp'][k][3]) for k in ('9', '10')])[(m == 10).astype(int)][sp]
    # brzeg od światła: jasny błękit na materii i lotkach, przerywany; na metalu krótkie błyski
    out = ~ok; up = (shift(out, 1, 0, True) | shift(out, 0, 1, True) | shift(out, 1, 1, True)); up2 = up | shift(up, 1, 1, False); on = vn(rx / 13, ry / 13, 9)
    front = np.zeros((h, w), bool)
    for dy, dx in ((1, 0), (0, 1), (1, 1)): front |= (shift(part, dy, dx, 0) != part) & (shift(z, dy, dx, -12.) < z - .015)
    rim = ok & np.isin(m, (1, 2, 3, 5)) & ((up2 & (on > .60)) | (up & (on > .36))); img[rim] = np.where((on > .68)[..., None], hx(L['rim'][0]), np.where((m == 3)[..., None], hx(L['rim'][2]), hx(L['rim'][1])))[rim]
    qr = quill & front & (on > .38) & (sh < .75); img[qr] = np.where(((on > .66) & up)[..., None], hx(L['rim'][1]), hx(L['rim'][2]))[qr]
    mr = metal & front & (lam > .35) & (on > .42); K = {k: np.stack([hx(x) for x in L['ramp'][str(k)]]) for k in (6, 7, 11, 14)}
    for k in K: g = mr & (m == k); img[g] = K[k][4]
    # tusz: skok głębi (rysuje dalsza część), od strony cienia grubszy
    ink = np.zeros((h, w), bool); soft = ink.copy()
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn, mn = shift(z, dy, dx, -12.), shift(part, dy, dx, 0), shift(m, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > .008); e &= (wob > (.0, .18, .45, .66)[th]); both = cloth & np.isin(mn, L['cloth']); hand = (m == 5) & (mn == 5)
        ink |= e & ~fire & (~both | (zn - z > .22)) & ~((hand | (m == 15)) & (th != 1)); soft |= e & ~fine_(m) & both
    soft |= cloth & (m != 4) & (streak < .23) & (wob > .35) & (u > .12); soft &= ~ink
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); ink |= ok & (cloth | quill) & dn & (wob > .5)
    img[soft & (m != 4)] = hx(L['soft']); img[ink & (m != 4)] = hx(L['ink'])
    img += ((G[(ry.astype(int)) % 512, rx.astype(int) % 512] - .5) * Q['ziarno'])[..., None] * ((m != 4) & ~fire)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok.copy()
    for i in range(1, cn):
        if st[i, cv2.CC_STAT_AREA] < 14 and not fire[lab == i].any(): al[lab == i] = False
    ho, hl, hs, _ = cv2.connectedComponentsWithStats((~al).astype(np.uint8), connectivity=4)               # dziurki mniejsze niż kontur = tusz
    for i in range(1, ho):
        if hs[i, cv2.CC_STAT_AREA] < 14: k = hl == i; al[k] = True; img[k] = hx(L['ink'])
    o = np.zeros((h, w, 4), np.uint8); o[..., :3] = np.clip(img, 0, 255); o[..., 3] = al * 255; o[~al] = 0; return o


fine_ = lambda m: np.isin(m, (8, 13, 16))


def unshade(o):
    """Barwa na ekranie -> barwa w pliku gry (odwrotność shaders/creature.gdshader dla bossa)."""
    C = json.load(open(f'{HERE}/../../../../../data/balance.json'))['ui']['creature_look']; o = o.copy()
    o[..., :3] = np.round(np.clip(o[..., :3] / 255 / C['boss_gain'], 0, 1) ** (1 / C['boss_gamma']) * 255); return o


if __name__ == '__main__':
    pre, out, game = sys.argv[1:]; o = paint(pre); Image.fromarray(o).save(out); Image.fromarray(unshade(o)).save(game)
