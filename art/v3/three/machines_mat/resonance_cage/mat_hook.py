"""Latarnia Klatki Rezonansu w macie: żar albo zieleń w szkle, światło latarni na obręczach, rozbłysk pierścieni w klatce ciosu.
Pozy (green, ghost, pulse, up, flash) z frames.json starej sceny – te same chwile co w dawnym pack.py."""
import json
import os

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
POZY = {f['name']: f for f in json.load(open(HERE + '/../../roj_25_12/trap_v3_resonance_cage/frames.json'))}
SZKLO = (('#4a1219', '#7d1b22'), ('#1c3624', '#35613e'))                    # tło szkła: brzeg, środek – żar | zieleń
OGIEN = (('#bb2a25', '#e25638', '#f2b98c'), ('#3f7a46', '#6fae6c', '#b9e0a8'))
SWIATLO = (('#6b2329', '#96322e'), ('#35573b', '#5a8a5a'))                  # światło na bryle: słabe, mocne
ROZBLYSK = ('#4f8f54', '#86c183', '#c3e8b4')
CY = 128.                                                                  # środek szkła, px taśmy nad podłożem


def farba(img, b, grupy, hx):
    f, K = POZY['%s%d' % b['klatka']], b['K']
    t, green, pulse = f['t'], f['green'], f['pulse']
    szklo = grupy['szklo']
    ys, xs = np.nonzero(szklo)
    if not len(ys):
        return img
    rx, ry = b['r'][..., 0] * 32, b['r'][..., 1] * 32
    cx, cy = np.median(xs - rx[szklo] * K), np.median(ys + (ry[szklo] - CY) * K)   # latarnia stoi, więc wystarczy przesunięcie
    Y, X = np.mgrid[:img.shape[0], :img.shape[1]].astype(np.float32)
    gx, gy = (X - cx) / K, (cy - Y) / K                                    # px taśmy od środka szkła, y w górę
    # szkło: dwa płaskie tony; zieleń wlewa się od dołu, a uchodzi górą
    fala = 1.6 * np.sin(gx / 5 + 2 * np.pi * t)
    poz = (gy + 22) / 44 if not f['up'] else (22 - gy) / 44
    zie = np.ones_like(gx, bool) if green >= 1 else poz + fala / 44 < green * 1.25 - .12 if green > 0 else np.zeros_like(gx, bool)
    for k, strefa in enumerate((~zie, zie)):
        img[szklo & strefa] = hx(SZKLO[k][0])
        img[szklo & strefa & (np.hypot(gx / 15, gy / 19) < 1 + .05 * pulse)] = hx(SZKLO[k][1])
    # płomień: krągła kropla z czubkiem; gaśnie, gdy rośnie duszek
    fs = 1 - min(f['ghost'] / .75, 1)
    if fs > .1:
        h, kol = 31 * (1 + .1 * pulse) * (.45 + .55 * fs), 1.5 * np.sin(2 * np.pi * t)
        u = (gy + 17) / h
        for s, i in ((1, 0), (.66, 1), (.34, 2)):
            v = u / (.3 + .7 * s) - .04 * (1 - s)
            w = 9.5 * (.5 + .5 * fs) * s * np.where(v < .3, np.sqrt(np.clip(1 - (1 - v / .3) ** 2, 0, 1)), np.clip((1 - v) / .7, 0, 1) ** .8)
            m = szklo & (v > 0) & (v < 1) & (np.abs(gx - kol * np.clip(v, 0, 1) ** 2) < w)
            for k, strefa in enumerate((~zie, zie)):
                img[m & strefa] = hx(OGIEN[k][i])
    # światło latarni: na ściankach zwróconych do szkła, dwa płaskie stopnie
    bryla = (b['part'] > 0) & ~szklo
    for g in ('duch', 'plotno', 'zar'):
        bryla &= ~grupy[g]
    d = np.hypot(gx, gy)
    n = b['n']
    lico = np.clip(-(n[..., 0] * gx + n[..., 1] * gy) / np.maximum(d, 1) * .9 + .12 * n[..., 2], 0, 1)
    for k, sila in enumerate((1 - green, green * (1 + .5 * f['flash']))):
        e = lico * sila * (1 + .1 * pulse) * np.clip(1.25 - d / 90, 0, 1)
        for p, c, w in ((.2, SWIATLO[k][0], .6), (.5, SWIATLO[k][1], .7)):
            m = bryla & (e > p) & ~(grupy['bordo'] & (k == 1))             # zieleń na bordo dawała brąz
            img[m] = img[m] * (1 - w) + hx(c) * w
    # rezonans: w klatce ciosu oba pierścienie stają się światłem
    if f['flash']:
        for g, w in (('pier_w', 1), ('pier_z', .72)):
            m = grupy[g]
            j = img[m] @ np.float32([.3, .59, .11])
            q1, q2 = np.quantile(j, [.25, .7]) if m.any() else (0, 0)
            c = np.where((j > q2)[:, None], hx(ROZBLYSK[2]), np.where((j > q1)[:, None], hx(ROZBLYSK[1]), hx(ROZBLYSK[0])))
            img[m] = img[m] * (1 - w) + c * w
    # duszek: trzy duże owale (oczy i usta), na ciosie szerzej otwarte
    if f['ghost']:
        s, e = f['ghost'], f['eye']
        for x, y, rx_, ry_ in ((-5.2, 5.5, 2.7, 3.7), (5.2, 5.5, 2.7, 3.7), (0, -4, 2.5, 3.1)):
            m = grupy['duch'] & (np.hypot((gx - x * s) / (rx_ * s * (.5 + .5 * e)), (gy - 1.96 * f['gy'] + 3.2 - y * s) / (ry_ * s * e)) < 1)
            img[m] = hx('#122016')
    return img
