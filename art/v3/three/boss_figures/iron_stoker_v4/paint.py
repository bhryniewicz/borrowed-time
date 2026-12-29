#!/usr/bin/env python3
"""Farba „kreską małych demonów” w barwach ilustracji palacza: płaskie plamy przyklejone do ciała (układ spoczynkowy), światło z góry-lewej,
łuna paleniska z brył, nierówny tusz w szczelinach i od strony cienia, detal co 1 px pliku, ledwo widoczne ziarno.
python3 paint.py <raw>/<taśma>_<klatka> <ekran.png> <gra.png>  -> 486×405, stopy (227, 380); gra.png: jasność pod creature.gdshader, bez konturu"""
import json, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); FW, FH = 486, 405
hx = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)
G = np.random.default_rng(7).random((512, 512)).astype(np.float32)
FIRE = (8, 9, 10)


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
    if os.path.exists(pre + '.npz'): q = np.load(pre + '.npz'); return [q[k].copy() for k in 'nrc'], q['part'], q['solid'], q['ht']   # bufor z tasmy.py (BUF=…): sama farba bez renderu
    J = json.load(open(os.path.join(os.path.dirname(pre), 'meta.json'))); K = J['px'] // 32; n, i = os.path.basename(pre).rsplit('_', 1)
    b = [np.fromfile(f'{pre}_{k}.f32', np.float32).reshape(FH * K, FW * K, 4)[::-1] for k in range(3)]
    sp = lambda a: a.reshape(FH, K, FW, K, -1).transpose(0, 2, 1, 3, 4).reshape(FH, FW, K * K, -1); b = [sp(x) for x in b]; pt = np.round(b[1][..., 3]).astype(int); mt = np.round(b[0][..., 3])
    fine = np.select([np.isin(mt, (8, 13)), np.isin(mt, (6, 7, 15))], [1.6, 1.25], 1.)                                  # drobne części wygrywają piksel
    cnt = np.stack([((pt == pt[..., i:i + 1]) & (pt > 0)).sum(-1) * fine[..., i] * (pt[..., i] > 0) for i in range(K * K)], -1); win = np.take_along_axis(pt, cnt.argmax(-1)[..., None], -1)
    solid = ((pt > 0).sum(-1) >= K * K * .45); w = ((pt == win) & (pt > 0))[..., None].astype(np.float32); s = np.maximum(w.sum(2), 1); av = lambda a: (a * w).sum(2) / s
    return [av(x) for x in b], np.where(solid, win[..., 0], 0), solid, J['heat'][n][int(i)]


def paint(pre):
    L = json.load(open(os.environ.get('LOOK', f'{HERE}/look.json'))); Q = L['farba']; (n, r, c), part, ok, (HEAT, FL) = load(pre); m = np.where(ok, np.round(n[..., 3]).astype(int), 0); z = np.where(ok, r[..., 2], -12.).astype(np.float32)
    m = np.where(np.isin(m, (1, 3)) & ~np.isin(part, Q['blachy']), 18, m)                             # łuski na rękach, nogach i boku kotła: barwa skorupy, nie kotła – duże spokojne plamy
    rx, ry = r[..., 0] * 32, r[..., 1] * 32; heat, bias = c[..., 0], c[..., 1]; h, w = ok.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); fire = np.isin(m, FIRE) & ok
    for i in range(3): n[..., i] = np.where(ok, n[..., i], 0)
    ln = np.maximum(np.linalg.norm(n[..., :3], axis=-1), .2)[..., None]; N = n[..., :3] / ln; lam = np.clip(N[..., 0] * -.56 + N[..., 1] * .62 + N[..., 2] * .55, 0, 1)
    sh = np.zeros((h, w), np.float32)                                                      # cień rzucony: marsz po głębi w stronę światła
    for k in range(2, 30, 2): sh = np.maximum(sh, np.clip((shift(z, k, int(k * .8), -12.) - z - k * .022) * 3, 0, 1) * (1 - k / 40))
    ao = np.zeros((h, w), np.float32)
    for R in (2, 6, 14): f = np.where(ok, z, -1.5); ao += np.clip((cv2.GaussianBlur(f.astype(np.float32), (0, 0), R) - z) * (.9 if R > 2 else 1.6), 0, 1) / 3
    t = .06 + .72 * lam * (1 - .60 * sh) - .30 * ao + bias
    t -= .10 * np.clip((yy - 250) / 120, 0, 1)                                                # dół ciemniejszy, jak na ilustracji
    wear = vn(rx / 26, ry / 30, 3); t += (wear - .5) * Q['wytarcia']                                    # duże, spokojne wytarcia; bez rdzawego szumu i zacieków
    metal = ~fire & (m != 11) & (m != 14)
    # żar: pulsujące plamy, najjaśniejsze pośrodku paleniska
    y0, x0 = (np.array(np.nonzero(m == 9)).mean(1) if (m == 9).any() else (200, 200)); U = FL % 1; fl_ = lambda sx, sy, a, sd: vn(rx / sx, ry / sy - a * U, sd) * (1 - U) + vn(rx / sx, ry / sy - a * (U - 1), sd) * U; lick = fl_(7, 11, 5, 8) * .55 + fl_(3.5, 5, 9, 9) * .45   # płomień idzie w górę i zapętla się bez skoku
    lick = np.clip(.5 + (lick - .5) * (1 + 1.1 * U * (1 - U)), 0, 1)
    big_f = np.isin(m, (9, 10)); FY, FX = (np.median(yy[big_f]), np.median(xx[big_f])) if big_f.any() else (200, 200); core = np.exp(-(((xx - FX) / 17) ** 2 + ((yy - FY - 1) / 19) ** 2))
    t = np.where(m == 9, -.02 + .62 * core + .42 * lick + (HEAT - 1) * .5, t); t = np.where((m == 9) & (np.hypot(xx - FX, yy - FY) > 50), .55 + (HEAT - 1) * .4, t); t = np.where(m == 10, .02 + .34 * lam + .45 * core + .25 * (lick - .5) + (HEAT - 1) * .4, t); ek = cv2.GaussianBlur((m == 8).astype(np.float32), (0, 0), 1.3); t = np.where(m == 8, -.12 + .95 * ek + bias + (.5 if HEAT > 1 else 1.0) * (HEAT - 1), t)
    big = dabs(t, rx, ry, part, ok, Q['plama'][0], 11); sm = dabs(t, rx, ry, part, ok, Q['plama'][1], 23); mix = lambda g, w3: np.where(g, w3[0] * big + w3[1] * sm + w3[2] * t, 0); hull = np.isin(m, (1, 2, 3, 5, 14, 16, 18)); d = mix(hull, Q['kadlub']) + mix(~hull & ~fire, Q['okucia']) + mix(fire, (.12, .28, .60)); d = np.where(m == 8, t, d)
    img = np.zeros((h, w, 3), np.float32)
    for k, ramp in L['ramp'].items():
        g = m == int(k)
        if g.any(): img[g] = np.stack([hx(x) for x in ramp])[np.clip(((d + L['bias'].get(k, 0) - .10) / .72 * 5).astype(int), 0, 4)][g]
    # łuna: od żaru na pobliskim żelazie (blisko mocno, dalej słabo) + rozgrzane części (komin, bębny, wnętrze obręczy)
    fl = big_f.astype(np.float32); H8 = cv2.GaussianBlur(fl, (0, 0), 9) * .9 + cv2.GaussianBlur(fl, (0, 0), 22) * .7 + cv2.GaussianBlur((m == 8).astype(np.float32), (0, 0), 3) * 2.2; down = np.clip(.65 - .5 * N[..., 1], .2, 1.2)
    H8 = dabs((H8 * down * HEAT + heat * Q['rozgrzane'] * HEAT) * (1 - .3 * ao), rx, ry, part, ok, Q['plama'][1], 41)
    B = np.stack([hx(x) for x in L['hot']]); p0, dp = Q['luna']; lit = metal & ok & (H8 > p0); lv = np.clip(((H8 - p0) / dp).astype(int), 0, 3); mixk = np.clip(.45 + lv * .15, 0, .9)[..., None]; img[lit] = (B[lv] * mixk + img * (1 - mixk))[lit]
    # brzeg: kurz światła od góry-lewej (przerywany), od dołu-prawej czerwony odblask huty
    out = ~ok; on = vn(rx / 11, ry / 11, 9); front = lambda dy, dx: (shift(z, dy, dx, -12.) < z - .35); up = front(1, 0) | front(0, 1) | front(1, 1); body = metal & ok & np.isin(m, (1, 2, 3, 4, 5, 6, 7, 15, 16, 18))
    e1 = body & up & (on > .40); img[e1] = np.where((on > .62)[..., None], hx(L['rim'][0]), hx(L['rim'][1]))[e1]
    dn = shift(out, -1, 0, True) | shift(out, 0, -1, True); dn2 = shift(dn, -1, -1, False) & ok; e2 = body & dn2 & ~dn & (vn(rx / 10, ry / 10, 21) > Q['odblask']); img[e2] = (hx(L['rimhot']) * .75 + img * .25)[e2]
    # tusz: część leżąca dalej dostaje linię przy bliższej, od strony cienia grubszą
    ink = np.zeros((h, w), bool); wob = vn(rx / 6, ry / 6, 15); small = np.isin(m, (13, 12))
    for dy, dx, th in ((0, 1, 1), (1, 0, 1), (0, -1, 0), (-1, 0, 0), (1, 1, 2), (2, 1, 2), (2, 2, 3)):
        zn, pn = shift(z, dy, dx, -12.), shift(part, dy, dx, 0); e = ok & (pn != part) & (pn > 0) & (zn - z > (.035, .035, .16, .3)[th]); crag = np.isin(m, (1, 2, 3, 18)) & np.isin(shift(m, dy, dx, 0), (1, 2, 3, 18)); e &= ~crag | ((zn - z > .10) & (wob > .35)); e &= ~((m == 1) & (shift(m, dy, dx, 0) == 3)); ink |= e & (wob > (.12, .10, .40, .62)[th])
    ink &= ~np.isin(m, (8, 9, 13)) & ~((m == 10) & (wob < .5)); ink |= body & dn & (wob > .42); img[ink & (m != 11)] = hx(L['ink'])
    # nieliczne odpryski na jasnych płaszczyznach
    glint = np.isin(m, (1, 3, 16, 7)) & ~ink & (lam > .74) & (sh < .3) & (vn(rx / 2.6, ry / 2.2, 33) > Q['odpryski']); img[glint] = img[glint] * .6 + hx(L['ramp']['3'][4]) * .4
    img += ((G[ry.astype(int) % 512, rx.astype(int) % 512] - .5) * Q['ziarno'])[..., None] * (~fire)[..., None]
    cn, lab, st, _ = cv2.connectedComponentsWithStats(ok.astype(np.uint8), connectivity=8); al = ok.copy()
    for i in range(1, cn):
        if st[i, cv2.CC_STAT_AREA] < 10 and not fire[lab == i].any(): al[lab == i] = False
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
    a = o[..., 3] > 0; ys, xs = np.nonzero(a); print('obrys', xs.min(), xs.max(), ys.min(), ys.max())
