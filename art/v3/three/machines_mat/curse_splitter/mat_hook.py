"""Rozdzielacz Klątw: płyn w słojach, czerwone pole i kreski zegarów, rozpalanie pieczęci i węzła – płaskie plamy.
Poziom płynu, żar i rozpalenie w każdej klatce – stare frames.json (`full`, `turn`, `slosh`, `mark`, `jar`, `node`)."""
import json
import os

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
POZY = json.load(open(HERE + '/../../roj_25_12/trap_v3_curse_splitter/frames.json'))
POZIOM = (.42, .58, .30), (.86, .94, .78)                          # spoczynek, pełne (jak w pack.py)
ZAR = ('#4e151b', '#6a1a20', '#8a2024', '#a82626', '#c42f29', '#db4631', '#ec6d49', '#f5a67f')
COS, SIN = np.cos(.25), np.sin(.25)
NA_Y = lambda y, z: (y - 52.5) * COS - z * SIN                     # scena → wysokość na ekranie (1 j. = 2 px taśmy)


def farba(img, b, grupy, hx):
    t, i = b['klatka']
    p = POZY[f'{t}_{i}']
    mix = lambda a, c, k: hx(a) * (1 - k) + hx(c) * k
    X, Y = b['r'][..., 0] * 16 - 1.25, (b['r'][..., 1] * 32 - 236 + 120) / 2       # x sceny, wysokość na ekranie od środka kadru
    full = p.get('full', 0)
    # słoje: ciemne szkło, płyn w dwóch tonach z jasną taflą, kilka dużych bąbli, jeden blik
    for j, cx in enumerate((-36, 0, 36)):
        g = grupy['szklo'] & (np.abs(X - cx) < 12)
        if not g.any():
            continue
        u = np.clip((X - cx) / 7.8, -1, 1)
        top = POZIOM[0][j] * (1 - full) + POZIOM[1][j] * full + p.get('slosh', 0) * (1, -1, 1)[j] * u
        tafla, luk = NA_Y(14.5 + 14.5 * top, 15), 7.8 * SIN * np.sqrt(1 - u * u)
        plyn = g & (Y < tafla + luk)
        img[plyn] = mix('#5c161c', '#b82824', full)
        img[plyn & (u > .3)] = mix('#43121a', '#93201f', full)
        img[plyn & (Y > tafla - luk)] = mix('#8e2427', '#f0805a', full)
        for k, (bx, by, r) in enumerate(((-.05, .2, 1.1), (.42, .6, .85), (-.2, .85, .8))[:2 + (full > .3)]):
            v = (by + p.get('turn', 0) + j * .3) % 1
            y = NA_Y(14.5 + 14.5 * float(np.median(top)) * v, 22)
            img[plyn & (Y < tafla - luk - .6) & (np.hypot(X - cx - bx * 7.8, Y - y) < r)] = mix('#8e2427', '#ee7c55', full)
        img[g & (u > -.66) & (u < -.44) & (Y > NA_Y(18, 22)) & (Y < NA_Y(26.5, 22))] = mix('#8b7a7a', '#e6c4b2', full)
    # zegary: trzy kreski i czerwone pole przy prawym końcu
    igla = grupy['tarcza']
    for cx in (-18.5, 18.5):
        dx, dy = X - cx, (Y - NA_Y(82.6, 6.6)) / COS
        d, kat = np.hypot(dx, dy), np.arctan2(dx, dy)
        m = igla & (d < 12)
        img[m & (d > 4.5) & (d < 6.6) & (kat > 1.0) & (kat < 2.2)] = hx('#b02a28')
        for a in (-1.9, -.95, 0.):
            img[m & (d > 4.7) & (d < 6.5) & (np.abs(np.sin(kat - a) * d) < .62) & (np.cos(kat - a) > 0)] = hx('#15121a')
    # pieczęć i węzeł: rozpalenie całymi tonami
    w = p.get('mark', 1)
    img[grupy['znak']] = hx(ZAR[w])
    q = {3: 3, 4: 6, 5: 7, 6: 4, 7: 2}.get(i, 0) if t == 'work' else 0
    if q:
        k = grupy['wezel']
        img[k] = hx(ZAR[max(q - 2, 0)])
        img[k & (np.hypot(X, (Y - NA_Y(79, 7)) / COS) < 2.3)] = hx(ZAR[q])
    # błyskawica: czerwony brzeg, wąski jasny rdzeń
    k = grupy['klatwa']
    if k.any():
        gl = cv2.GaussianBlur(cv2.distanceTransform(k.astype(np.uint8), cv2.DIST_L2, 5), (0, 0), .5 * b['K']) / b['K']
        for px, kol in (0, '#c42a26'), (1., '#e8482f'), (1.9, '#f7bf9c'):
            img[k & (gl >= px)] = hx(kol)
    # pełne słoje oświetlają cokół i nogi jednym płaskim tonem
    s = min(1, p.get('jar', 0))
    if s:
        L = cv2.GaussianBlur(grupy['szklo'].astype(np.float32), (0, 0), 7 * b['K'])
        bok = (L > .13) & (grupy['kamien'] | grupy['nogi'] | grupy['pokrywy'] | grupy['wneka'])
        img[bok] += (hx('#7e2a2c') - img[bok]) * .45 * s
    return img
