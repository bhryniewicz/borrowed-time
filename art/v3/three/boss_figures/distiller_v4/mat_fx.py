#!/usr/bin/env python3
"""Matowe efekty umiejętności destylatora (boss_fx_distiller_*): szkło, mapa kolby, oprawa, ssawka, wąż, opar, rozprysk. Płaskie tony i gruby kontur jak na taśmach.
THREE_DIR=<pakiet three> python3 -B mat_fx.py <katalog wyników> [--gra] [--bez-mapy]   Rozmiary, klatki i tor ruchu jak w starym fx.py.
--gra: assets/sprites/v3/boss_fx/ i `map` w data/boss_fx/distiller.json. Mapa liczy się z tych samych brył co taśmy – powtórz po każdej zmianie mat.json lub póz."""
import json
import math
import os
import re
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, HERE + '/../_mat']
import mat_look                                                             # noqa: E402
from mat_hook import POZA, flask                                            # noqa: E402

ROOT, ID, hx = mat_look.ROOT, 'boss_fx_distiller', mat_look.hx
CFG = json.load(open(HERE + '/mat.json'))
W, H, AX, AY = CFG['kadr']
CELL, COLS = 176, 8
USED = {'idle': 24, 'walk': 24, 'attack': 16, 'hit': 8, 'die': 9}           # śmierć: tylko do pęknięcia kolby
INK = CFG.get('kontur', '#0d0b12')
WAZ = CFG['grupy']['waz']['tony']
ZIEL = ('#5fb85c', '#a6e89b', '#cff8c2')
S = 4                                                                       # nadpróbkowanie
disk = mat_look.disk


def bufory(boss, d, jobs, px, **env):
    subprocess.run(['node', HERE + '/../_mat/bufory.mjs', boss, d, *jobs], check=True, stdout=subprocess.DEVNULL, env={**os.environ, 'PX': str(px), **env})


def maly(c, a, n=S):
    """Nadpróbkowane barwy 0…1 i krycie → RGBA uint8, barwa sąsiadów pod przezroczystością."""
    h, w = a.shape[0] // n, a.shape[1] // n
    a = a.astype(np.float32)
    c, a = cv2.resize(c * a[..., None], (w, h), interpolation=cv2.INTER_AREA), cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    c, m = c / np.maximum(a, 1e-3)[..., None], (a > .004).astype(np.float32)
    s = cv2.GaussianBlur(c * m[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(m, (0, 0), 2), 1e-3)[..., None]
    return np.uint8(np.clip(np.dstack([np.where(m[..., None] > 0, c, s), a]), 0, 1) * 255 + .5)


def szklo(pelna):
    n = 256 * S
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = ((xx + .5) / n * 2 - 1) * 1.04, -((yy + .5) / n * 2 - 1) * 1.04
    r = np.hypot(x, y)
    c = flask(x, y, dict(level=1.6 if pelna else 0, slosh=0, ph=.6, boil=0, flow=0, crack=0, pelna=pelna), hx)
    if not pelna:                                                           # puste: sam osad na dnie
        c[y < -.80] = hx('#27592a')
    c[r > .945] = hx(INK)
    return maly(c, r <= 1.015)


def mapa(out):
    """Który punkt szkła widać w pikselu taśmy; brzeg cofnięty o kontur, żeby wywar nie zalewał linii."""
    raw, cells, spots = out + '/raw_mapa', [], {}
    for t, n in USED.items():
        spots[t] = []
        bufory(HERE, raw, [f'{t}:{i}' for i in range(n)], 32)
        for i in range(n):
            b = mat_look.z_plikow(f'{raw}/{t}_{i}', W, H, 1)
            gx, gy = b['c'][..., 2] / 1.768, b['c'][..., 3] / 2.34
            gy = gy - POZA[f'{t}_{i}']['slosh'] * gx
            a = b['m'] == 9
            _, lab, st, _ = cv2.connectedComponentsWithStats((~a).astype(np.uint8), connectivity=4)
            a |= st[lab, cv2.CC_STAT_AREA] < 4                              # pojedyncze dziurki
            a = (cv2.erode(a.astype(np.uint8), disk(2)) > 0) & (b['m'] == 9)
            y, x = np.where(a)
            x0, y0 = int(x.min() + x.max() + 1) // 2 - CELL // 2, int(y.min() + y.max() + 1) // 2 - CELL // 2
            c = np.zeros((CELL, CELL, 4), np.float32)
            c[..., 2] = 1
            c[y - y0, x - x0] = np.stack([gx[y, x] * .5 + .5, gy[y, x] * .5 + .5, np.ones(len(x)), np.ones(len(x))], 1)
            A = np.stack([x, y, np.ones(len(x))], 1)
            f = [np.linalg.lstsq(A, g[y, x], rcond=None)[0] for g in (gx, gy)]
            at = lambda u, v: np.linalg.solve([f[0][:2], f[1][:2]], [u - f[0][2], v - f[1][2]]) - (AX, AY)
            n_, m_ = at(-.2, 1.08), at(0, 0)
            spots[t].append([round(float(v), 1) for v in (x0 - AX, y0 - AY, *n_, *m_)])
            cells.append(c)
        shutil.rmtree(raw)
    o = np.zeros((math.ceil(len(cells) / COLS) * CELL, COLS * CELL, 4), np.float32)
    for k, c in enumerate(cells):
        o[k // COLS * CELL:(k // COLS + 1) * CELL, k % COLS * CELL:(k % COLS + 1) * CELL] = c
    return np.round(np.clip(o, 0, 1) * 255).astype(np.uint8), spots


def bryla(out, nazwa, kontur):
    raw = out + '/raw_' + nazwa
    bufory(HERE + '/mat_oprawa', raw, [nazwa + ':0'], 128, GADGET=nazwa)
    P = {**mat_look.preset('mat_b2', CFG), 'obrys_px': kontur, 'linia_px': kontur * .75}
    o = mat_look.paint(mat_look.z_plikow(f'{raw}/{nazwa}_0', 256, 256, 4), CFG, P)
    shutil.rmtree(raw)
    a = o[..., 3] / 255
    return maly(o[..., :3] / np.float32(255), a, 1)


def kontur(c, a, r):
    d = cv2.dilate(a.astype(np.uint8), disk(int(r * S))) > 0
    c[d & ~a] = hx(INK)
    return c, d


def waz():
    """Odcinek węża, okres 96 px: miękkie karby co 32 px."""
    n = 3
    yy, xx = np.mgrid[0:60 * S, 0:96 * S * n].astype(np.float32) / S
    b = np.abs(((xx + 16) % 32) - 16) / 16
    h, v = 24 - 4.5 * b ** 3, (yy - 29.5) / 25
    c = np.zeros(xx.shape + (3,), np.float32)
    c[:] = hx(WAZ[1])
    c[v < -.42] = hx(WAZ[2])
    c[v > .36] = hx(WAZ[0])
    c[b > .90] = hx(INK)
    c, a = kontur(c, np.abs(yy - 29.5) < h, 4)
    return maly(c, a)[:, 96:192]


def tony(c, m, t, dx, dy):
    """Trzy płaskie tony: środek, cień od dołu z prawej, światło z góry z lewej (przesunięcie dx, dy px)."""
    c[m] = hx(t[1])
    for s, col in ((-1, t[0]), (1, t[2])):
        q = cv2.warpAffine(m.astype(np.uint8), np.float32([[1, 0, s * dx * S], [0, 1, s * dy * S]]), m.shape[::-1], flags=cv2.INTER_NEAREST) > 0
        c[m & ~q] = hx(col)


def opar(i):
    """Opar z dzioba przy zakrztuszeniu: gładkie kłęby w prawo i w górę, na końcu rozpadają się na małe."""
    n, t = 192 * S, i / 7
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    m = np.zeros((n, n), bool)
    for dx, dy, r in ((0, 0, .9), (.3, -.2, .85), (.52, .06, 1), (.78, -.28, .95), (.98, .02, .8), (.62, -.46, .6)):
        q = r * (.09 + .15 * t ** .7) * (1 - .78 * max(0, t - .3) / .7) * .92
        m |= np.hypot(xx - max(.14 + dx * (.18 + .52 * t ** .6), q + .045), yy - (.6 + dy * (.3 + .6 * t) - .2 * t * t)) < q
    m &= (xx > .035) & (yy > .035) & (xx < .965) & (yy < .965)
    c = np.zeros((n, n, 3), np.float32)
    tony(c, m, ZIEL, 4, 6)
    return maly(*kontur(c, m, 2.6))


def rozprysk(i):
    """Rozbita pełna kolba: chlust, krople i duże gładkie odłamki z (0,5; 0,42) kadru; tor lotu jak w starym fx.py."""
    n, r = 352, np.random.default_rng(9)
    u, t, fl = 35., .05 + i * .075, -4.6
    P = lambda x, y: (n / 2 + x * u, n * .42 - y * u)
    c, al = np.zeros((n * S, n * S, 3), np.float32), np.zeros((n * S, n * S), bool)

    def kladz(m, t3, dx, dy, gr):
        nonlocal al
        d = cv2.dilate(m.astype(np.uint8), disk(int(gr * S))) > 0
        c[d] = hx(INK)
        tony(c, m, t3, dx, dy)
        al |= d

    if i < 3:                                                               # pierwszy chlust: plama o nierównych, obłych ramionach
        yy, xx = np.mgrid[0:n * S, 0:n * S].astype(np.float32) / S
        x, y = xx - n / 2, yy - n * .42
        an, rr = np.arctan2(y, x), np.hypot(x, y) / (u * (1.5 + i * .8))
        kladz((rr < .72 + .13 * np.cos(an * 9 + .5) + .12 * np.cos(an * 5 + 2) + .07 * np.cos(an * 2 + 1)) & (rr > -.35 + .42 * i), ZIEL, 4, 6, 3)
    maska = np.zeros((n * S, n * S), np.uint8)
    for j in range(90):
        a, v, q = r.uniform(-.5, 3.6), r.uniform(1.5, 8), r.uniform(.03, .11) * u
        y = math.sin(a) * v * t - 14 * t * t
        vx, vy = math.cos(a) * v * 1.2, math.sin(a) * v - 28 * t
        land, p = y < fl, P(vx * t, max(fl, y))
        q *= max(0, 1 - .22 * max(0, i - 4)) * 1.35
        if q > 1.6 and j % 2 == 0:                                          # co druga kropla, za to większa
            cv2.ellipse(maska, (int(p[0] * S), int(p[1] * S)), (int(q * (1.8 if land else 1.5) * S), int(q * (.5 if land else .85) * S)), 0 if land else math.degrees(math.atan2(-vy, vx)), 0, 360, 1, -1)
    kladz(maska > 0, ('#5fb85c', '#84d67c', '#cff8c2'), 1, 1.5, 2.2)
    for j in range(26):
        a, v, q = r.uniform(0, math.tau), r.uniform(2, 7.5), r.uniform(.16, .42) * u * (1 - .12 * max(0, i - 4)) * 1.15
        x, y = P(math.cos(a) * v * t * 1.3, max(fl, .2 + math.sin(a) * v * t - 13 * t * t))
        b = r.uniform(0, 6) + i * .8
        if j % 2:
            continue
        m = np.zeros((n * S, n * S), np.uint8)
        cv2.fillPoly(m, [np.array([[(x + math.cos(b + e) * q * z) * S, (y + math.sin(b + e) * q * z) * S] for e, z in ((0, 1.2), (2.1, .7), (3.6, .9))], np.int32)], 1)
        kladz(m > 0, CFG['grupy']['szklo']['tony'], 1, 1.6, 2.2)
    return maly(c, al)


if __name__ == '__main__':
    out, gra = os.path.abspath(next(a for a in sys.argv[1:] if not a.startswith('--'))), '--gra' in sys.argv
    os.makedirs(out, exist_ok=True)
    dst = ROOT + '/assets/sprites/v3/boss_fx' if gra else out
    R = dict(glass=np.concatenate([szklo(0), szklo(1)], 1), mount=bryla(out, 'mount', 3.2), cup=bryla(out, 'cup', 3)[64:192, 64:192], hose=waz(),
             puff=np.concatenate([opar(i) for i in range(8)], 1), burst=np.concatenate([rozprysk(i) for i in range(8)], 1))
    if '--bez-mapy' not in sys.argv:
        R['map'], spots = mapa(out)
    for k, a in R.items():
        Image.fromarray(a).save(f'{dst}/{ID}_{k}.png')
        print(k, a.shape)
    if 'map' in R:
        json.dump(spots, open(out + '/spots.json', 'w'))
        if gra:
            f = ROOT + '/data/boss_fx/distiller.json'
            d = json.load(open(f))
            d['map']['spots'] = spots
            open(f, 'w').write(re.sub(r'\[\s+([-\d.,\s]+?)\s+\]', lambda m: '[' + re.sub(r'\s+', ' ', m[1]) + ']', json.dumps(d, ensure_ascii=False, indent=2)) + '\n')
