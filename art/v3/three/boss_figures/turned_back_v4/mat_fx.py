#!/usr/bin/env python3
"""Kolec i reszta umiejętności Odwróconego w macie – rysowane wprost (bez renderu 3D), te same rozmiary i punkty zaczepienia co dawne pliki.
python3 -B mat_fx.py <katalog> [--gra]   → boss_fx_turned_back_{spike,ring,crack,rubble}.png; --gra zapisuje do assets/sprites/v3/cellar/.
Kolec: gra mnoży go przez LIGHT z scripts/ui/boss_fx/_turned_back_spike.gd, więc plik jest o tyle ciemniejszy. Dawne: art/v3/archiwum_bossy_przed_matem/turned_back/."""
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
sys.path.insert(0, HERE + '/../_mat')
from mat_look import blur, disk, hx  # noqa: E402

K, TUSZ = 4, hx('#0d0b12')
LIGHT = np.float32([1.35, 1.3, 1.35])
STAL, KREW = ['#3a3446', '#696078', '#a096ab'], ['#6a1424', '#a8283a', '#dc5058']
ZAR, KAMIEN = ['#8f2338', '#d23f4c', '#f0685f'], ['#332d3d', '#5a5168', '#8a8098']


class Plotno:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.img, s.ok, s.ink = np.zeros((h * K, w * K, 3), np.float32), np.zeros((h * K, w * K), bool), np.zeros((h * K, w * K), np.float32)

    def maska(s, pts):
        m = np.zeros(s.ok.shape, np.uint8)
        cv2.fillPoly(m, [np.round(np.float32(pts) * K).astype(np.int32)], 1)
        return m > 0

    def bryla(s, m, kolor, linia=2.4):
        """kolejny kształt na wierzch: barwa (h,w,3) w masce, kontur do środka"""
        d = cv2.distanceTransform(np.pad(m.astype(np.uint8), 1), cv2.DIST_L2, 5)[1:-1, 1:-1]
        g = np.minimum(linia * K, cv2.dilate(d, disk(int(linia * 1.5 * K))) * .5)
        s.img[m] = kolor[m] if kolor.ndim == 3 else kolor
        s.ink[m] = np.clip((g - d) / (.35 * K) + .5, 0, 1)[m]
        s.ok |= m

    def plik(s, dziel=1.):
        a = s.ok.astype(np.float32)
        c = (s.img * (1 - s.ink[..., None]) + TUSZ * s.ink[..., None]) * a[..., None]
        c, a = [cv2.resize(x, (s.w, s.h), interpolation=cv2.INTER_AREA) for x in (c, a)]
        c = np.where(a[..., None] > .004, c / np.maximum(a, .004)[..., None], TUSZ) / dziel
        return np.uint8(np.clip(np.dstack([c, a]), 0, 1) * 255 + .5)


def tony(t, kol, p=(.38, .70)):
    return np.stack([hx(c) for c in kol])[np.digitize(blur(t.astype(np.float32), 1.2 * K), p)]


def kolec():
    P, cx = Plotno(128, 515), 64
    yy, xx = np.mgrid[0:515 * K, 0:128 * K].astype(np.float32) / K

    def toczony(prof, kol=None):
        ys, rs = np.float32(prof).T
        m = P.maska([(cx - r, y) for y, r in prof] + [(cx + r, y) for y, r in prof[::-1]])
        u = (xx - cx) / np.maximum(np.interp(yy, ys, rs), 2)
        t = np.where(u < -.15, .9, np.where(u < .45, .55, .1))             # trzy graniaste ścianki, światło z lewej
        c = tony(t, STAL)
        if kol:                                                            # zakrwawione ostrze: jedna falista granica
            mokre = yy > 368 + 12 * np.sin((xx - cx) * .22) + 10 * np.sin((xx - cx) * .09 + 1)
            c = np.where(mokre[..., None], tony(t, KREW), c)
        P.bryla(m, c)
    toczony([(16, 1.5), (90, 8), (150, 12.5), (168, 13)])
    toczony([(168, 12), (200, 11), (262, 13)])
    toczony([(282, 19), (330, 21), (380, 20), (430, 15), (470, 8), (500, 1)], KREW)
    for y, r, g in ((166, 22, 9), (262, 23, 8), (279, 34, 10)):
        toczony([(y - g, r * .78), (y - g * .3, r), (y + g * .5, r), (y + g, r * .76)])
    return P.plik(LIGHT)


def obrecz():
    W, H = 400, 200
    P, cx, cy, a, b = Plotno(W, H), 200, 100, 168, 84
    th = np.linspace(0, 2 * np.pi, 361)
    kr = lambda q, dy=0: np.stack([cx + np.cos(th) * (a + q), cy + np.sin(th) * (b + q * .72)], 1)
    m = P.maska(kr(9)) & ~P.maska(kr(-9))
    for i in range(12):                                                    # kolce obręczy
        t = i / 12 * 6.283 + .13
        d, n = np.float32([np.cos(t), np.sin(t) * .6]), np.float32([-np.sin(t), np.cos(t) * .5])
        o, l = np.float32([cx + np.cos(t) * (a + 4), cy + np.sin(t) * (b + 3)]), 22 if i % 3 == 0 else 13
        m |= P.maska([o + n * 7, o + d * l, o - n * 7])
    yy, xx = np.mgrid[0:H * K, 0:W * K].astype(np.float32) / K
    r = np.hypot((xx - cx) / a, (yy - cy) / b)
    P.bryla(m, tony(np.where(r > 1.018, .1, .55) + np.where((r < .992) & (yy < cy), .4, 0), ZAR), 2.6)
    return P.plik()


def pekniecia():
    W, H = 420, 210
    P, g = Plotno(W, H), np.random.default_rng(12)
    S = np.float32([1, .5])
    ciemne, zar = np.zeros(P.ok.shape, bool), np.zeros(P.ok.shape, bool)
    for i in range(9):                                                     # dziewięć grubych, łamanych rys zamiast wielu nitek
        a, L = i / 9 * 6.283 + g.uniform(-.14, .14), g.uniform(118, 196)
        pts, kier = [np.float32([0, 0])], a
        for k in range(4):
            kier = a + (g.uniform(.18, .42) * (-1) ** (k + i) if k else 0)
            pts.append(pts[-1] + np.float32([np.cos(kier), np.sin(kier)]) * L / 4)
        for w, cel in ((11, ciemne), (5.5, zar)):
            lw, pr = [], []
            for k, p in enumerate(pts):
                n = pts[min(k + 1, 4)] - pts[max(k - 1, 0)]
                n = np.float32([-n[1], n[0]]) / max(np.hypot(*n), 1e-3) * w * (1 - k / 4) ** .8
                lw.append((p + n) * S + [W / 2, H / 2])
                pr.append((p - n) * S + [W / 2, H / 2])
            cel |= P.maska(lw + pr[::-1])
    th = np.linspace(0, 6.283, 15)[:-1]
    for R, cel in ((48, ciemne), (36, zar)):
        rr = R * (1 + .14 * np.cos(th * 5 + np.arange(14) % 2 * 2.2))
        cel |= P.maska(np.stack([W / 2 + np.cos(th) * rr, H / 2 + np.sin(th) * rr * .5], 1))
    yy, xx = np.mgrid[0:H * K, 0:W * K].astype(np.float32) / K
    d = np.hypot(xx - W / 2, (yy - H / 2) * 2)
    P.ok = ciemne
    P.img[:] = TUSZ
    P.img[zar] = tony(np.where(d < 16, .9, np.where(d < 92, .55, .1)), ZAR)[zar]
    return P.plik()


def gruz():
    W, H = 180, 84
    P = Plotno(W, H)
    for x, y, r, s in ((20, 62, 12, 3), (160, 62, 11, 5), (46, 53, 19, 1), (134, 54, 18, 2), (90, 42, 25, 4), (68, 64, 15, 6), (112, 65, 16, 7)):
        g = np.random.default_rng(s)
        an = np.linspace(0, 6.283, 7)[:-1] + g.uniform(-.25, .25, 6)
        obr = np.stack([x + np.cos(an) * r * 1.15, y + np.sin(an) * r * .78], 1)
        m, sr = P.maska(obr), np.float32([x - r * .12, y - r * .22])
        c = np.zeros((*m.shape, 3), np.float32) + hx(KAMIEN[1])
        c[P.maska((obr - [x, y]) * [.9, .55] + sr - [0, r * .16])] = hx(KAMIEN[2])   # górna ścianka
        c[P.maska([(x + r * .25, y + r * .1), (x + r * 1.4, y - r * .6), (x + r * 1.4, y + r), (x - r * .1, y + r)])] = hx(KAMIEN[0])
        P.bryla(m, c, 2.2)
    return P.plik()


OUT = {'spike': kolec(), 'ring': obrecz(), 'crack': pekniecia(), 'rubble': gruz()}
os.makedirs(sys.argv[1], exist_ok=True)
for n, o in OUT.items():
    for d in [sys.argv[1]] + ([ROOT + '/assets/sprites/v3/cellar'] if '--gra' in sys.argv else []):
        cv2.imwrite(f'{d}/boss_fx_turned_back_{n}.png', cv2.cvtColor(o, cv2.COLOR_RGBA2BGRA))
