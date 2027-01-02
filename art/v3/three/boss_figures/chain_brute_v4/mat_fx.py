#!/usr/bin/env python3
"""Walnięcie pięścią Naczelnika pieczęci w macie – rysowane wprost, jak ../turned_back_v4/mat_fx.py (klasa Plotno i tony stamtąd).
python3 -B mat_fx.py <katalog> [--gra]  → boss_fx_chain_brute_{wave,crack,icon,icon_rush}.png; --gra zapisuje do assets/sprites/v3/boss_fx/.
wave: 4 wyrwane płyty posadzki obok siebie (gra wysuwa je z podłogi od dołu), crack: pęknięcie z niebieskim światłem, icon*: znaki w zapowiedzi."""
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
sys.path.insert(0, HERE + '/../_mat')
from mat_look import blur, disk, hx  # noqa: E402

K, TUSZ = 4, hx('#0d0b12')
KAMIEN = ['#242233', '#4a475e', '#84809c']
SKORA, KOSC = ['#1c1a29', '#353350', '#565577'], ['#4b4352', '#877c8b', '#b9aeb6']
PRAD = ['#3553b8', '#7fa2ff', '#e4eeff']


class Plotno:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.img, s.ok, s.ink = np.zeros((h * K, w * K, 3), np.float32), np.zeros((h * K, w * K), bool), np.zeros((h * K, w * K), np.float32)

    def maska(s, pts):
        m = np.zeros(s.ok.shape, np.uint8)
        cv2.fillPoly(m, [np.round(np.float32(pts) * K).astype(np.int32)], 1)
        return m > 0

    def kolo(s, x, y, rx, ry, kat=0):
        m = np.zeros(s.ok.shape, np.uint8)
        cv2.ellipse(m, (round(x * K), round(y * K)), (round(rx * K), round(ry * K)), kat, 0, 360, 1, -1)
        return m > 0

    def bryla(s, m, kolor, linia=2.6):
        """kolejny kształt na wierzch: barwa w masce, kontur do środka"""
        d = cv2.distanceTransform(np.pad(m.astype(np.uint8), 1), cv2.DIST_L2, 5)[1:-1, 1:-1]
        g = np.minimum(linia * K, cv2.dilate(d, disk(int(linia * 1.5 * K))) * .5)
        s.img[m] = kolor[m] if getattr(kolor, 'ndim', 1) == 3 else kolor
        s.ink[m] = np.clip((g - d) / (.35 * K) + .5, 0, 1)[m]
        s.ok |= m

    def swiatlo(s, m, kol):
        """świecąca łamana: bez konturu, jasny środek"""
        d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5)
        k = d / max(d.max(), 1e-3)
        s.img[m], s.ink[m] = np.stack([hx(c) for c in kol])[np.digitize(k, [.3, .62])][m], 0
        s.ok |= m

    def plik(s):
        a = s.ok.astype(np.float32)
        c = (s.img * (1 - s.ink[..., None]) + TUSZ * s.ink[..., None]) * a[..., None]
        c, a = [cv2.resize(x, (s.w, s.h), interpolation=cv2.INTER_AREA) for x in (c, a)]
        c = np.where(a[..., None] > .004, c / np.maximum(a, .004)[..., None], TUSZ)
        return np.uint8(np.clip(np.dstack([c, a]), 0, 1) * 255 + .5)


def lamana(P, pts, w, zweza=True):
    """gruba łamana o zwężających się końcach"""
    pts, l, r = np.float32(pts), [], []
    n = len(pts)
    for k, p in enumerate(pts):
        t = pts[min(k + 1, n - 1)] - pts[max(k - 1, 0)]
        q = np.float32([-t[1], t[0]]) / max(np.hypot(*t), 1e-3) * w * ((1 - k / (n - 1)) ** .7 if zweza else 1)
        l.append(p + q)
        r.append(p - q)
    return P.maska(l + r[::-1])


def plyty():
    """ścięta kostka: wierzch (światło), przód (środek), bok (cień); podstawa na dole kadru"""
    W, H, n = 128, 128, 4
    P = Plotno(W * n, H)
    KSZ = [[(20, 128), (30, 44), (58, 20), (98, 34), (108, 128), (74, 62)], [(16, 128), (22, 62), (64, 30), (104, 50), (112, 128), (66, 82)],
           [(22, 128), (36, 24), (70, 12), (92, 30), (104, 128), (72, 48)], [(14, 128), (26, 72), (54, 48), (106, 58), (114, 128), (70, 92)]]
    for i, (a, b, c, d, e, m) in enumerate(KSZ):
        o = lambda *p: [(x + i * W, y) for x, y in p]                      # noqa: B023
        dol = (m[0] - 2, 128)
        P.bryla(P.maska(o(a, b, m, dol)), hx(KAMIEN[1]))
        P.bryla(P.maska(o(dol, m, d, e)), hx(KAMIEN[0]))
        P.bryla(P.maska(o(b, c, d, m)), hx(KAMIEN[2]))
        for z, (x, y, r) in enumerate([(a[0] + 2, 117, 15), (e[0] - 4, 119, 13)]):  # gruz u podstawy
            P.bryla(P.maska(o((x - r, 128), (x - r * .8, y - r * .4), (x + r * .1, y - r), (x + r, y - r * .2), (x + r, 128))), hx(KAMIEN[1 - z]))
    return P.plik()


def pekniecie():
    W, H, S = 560, 280, np.float32([1, .5])
    P, g, mid = Plotno(W, H), np.random.default_rng(5), np.float32([280, 140])
    ciemne, zar = np.zeros(P.ok.shape, bool), np.zeros(P.ok.shape, bool)
    for i in range(10):
        a, L = i / 10 * 6.283 + g.uniform(-.13, .13), g.uniform(165, 262)
        pts, kier = [np.float32([0, 0])], a
        for k in range(5):
            kier = a + (g.uniform(.2, .45) * (-1) ** (k + i) if k else 0)
            pts.append(pts[-1] + np.float32([np.cos(kier), np.sin(kier)]) * L / 5)
        p = [q * S + mid for q in pts]
        ciemne |= lamana(P, p, 11)
        zar |= lamana(P, p[:4], 5)
    th = np.linspace(0, 6.283, 17)[:-1]
    for R, cel in ((74, ciemne), (58, zar)):
        rr = R * (1 + .15 * np.cos(th * 5 + np.arange(16) % 2 * 2.2))
        cel |= P.maska(np.stack([mid[0] + np.cos(th) * rr, mid[1] + np.sin(th) * rr * .5], 1))
    yy, xx = np.mgrid[0:H * K, 0:W * K].astype(np.float32) / K
    d = np.hypot(xx - mid[0], (yy - mid[1]) * 2)
    P.ok = ciemne
    P.img[:] = TUSZ
    P.img[zar] = np.stack([hx(c) for c in PRAD[::-1] + ['#22315f']])[np.digitize(d, [30, 74, 132])][zar]
    P.img[(d < 52) & zar] = hx('#15172a')                                  # wgniecenie po kuli, światło tylko na jego brzegu
    return P.plik()


def znak(rush):
    P = Plotno(96, 96)
    if rush:                                                               # trzy groty w prawo: stwory przyspieszają
        for x, t in ((6, 0), (30, 1), (54, 2)):
            P.bryla(P.maska([(x, 16), (x + 16, 16), (x + 38, 48), (x + 16, 80), (x, 80), (x + 20, 48)]), hx(PRAD[t] if t < 2 else '#c9d8ff'), 3.4)
        return P.plik()
    J = ['#474566', '#7c7a9e', '#b3b0d2']                                  # jaśniej niż figura: czytelna przy 30 px na ciemnej płytce
    for p in ([(48, 74), (28, 80), (18, 75), (1, 90)], [(48, 74), (68, 80), (78, 75), (95, 90)], [(48, 76), (43, 85), (52, 88), (47, 96)]):
        P.bryla(lamana(P, p, 9), TUSZ)
        P.swiatlo(lamana(P, p, 5.5), PRAD)
    P.bryla(P.maska([(24, 0), (72, 0), (76, 24), (20, 24)]), hx(J[0]), 3.4)               # przedramię z góry
    P.bryla(P.maska([(17, 9), (79, 9), (80, 20), (16, 20)]), hx(KOSC[2]), 3.4)            # obręcz
    P.bryla(P.maska([(10, 30), (20, 22), (76, 22), (86, 30), (90, 58), (80, 74), (16, 74), (6, 58)]), hx(J[1]), 3.8)
    for i in range(4):                                                     # palce zaciśniętej pięści
        x = 7 + i * 20.5
        P.bryla(P.maska([(x + 2, 47), (x + 18, 47), (x + 20, 62), (x + 16, 77), (x + 4, 77), (x, 62)]), hx(J[2]), 3.4)
    return P.plik()


OUT = {'wave': plyty(), 'crack': pekniecie(), 'icon': znak(False), 'icon_rush': znak(True)}
for n, o in OUT.items():
    for d in [sys.argv[1]] + ([ROOT + '/assets/sprites/v3/boss_fx'] if '--gra' in sys.argv else []):
        os.makedirs(d, exist_ok=True)
        cv2.imwrite(f'{d}/boss_fx_chain_brute_{n}.png', cv2.cvtColor(o, cv2.COLOR_RGBA2BGRA))
