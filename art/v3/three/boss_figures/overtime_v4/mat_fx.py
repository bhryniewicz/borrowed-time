#!/usr/bin/env python3
"""Matowe znaki umiejętności Pana Nadgodziny (boss_fx_overtime_{dial,hand,pend,icon}), rysowane wprost: te same kadry, osie i wymiary co w
bossy/boss_3/fx/. Barwy bez przeliczania – te pliki nie idą przez creature.gdshader; tarcza świeci też na posadzce (boss_fx_overtime_dial.gdshader).
python3 -B mat_fx.py <katalog> [--gra]"""
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
sys.path.insert(0, HERE + '/../_mat')
from mat_look import blur, hx, ss  # noqa: E402

S, TUSZ = 4, '#0d0b12'
OBRECZ, TARCZA, KOLO = ['#3c4166', '#565d8a', '#7881ae'], ['#1b1d38', '#23264a'], '#333a68'
SWIATLO, SZKLO, PRET = ['#8db7ff', '#c8deff', '#f0f6ff'], ['#1f2a5c', '#2f4486', '#4a6cbc'], ['#3c4166', '#565d8a', '#7881ae']


class Plotno:
    def __init__(s, w, h):
        s.w, s.h = w, h
        s.y, s.x = (np.mgrid[0:h * S, 0:w * S].astype(np.float32) + .5) / S
        s.c, s.a = np.zeros((h * S, w * S, 3), np.float32), np.zeros((h * S, w * S), np.float32)

    def wiel(s, p):
        m = np.zeros(s.a.shape, np.uint8)
        cv2.fillPoly(m, [np.round(np.float32(p) * S).astype(np.int32)], 1)
        return m > 0

    def kolo(s, x, y, r):
        return np.hypot(s.x - x, s.y - y) < r

    def kladz(s, m, tony, v=None, o=4.):
        """Maska m w tonach wg v 0…1, kontur o px na zewnątrz."""
        if o:
            d = cv2.distanceTransform((~m).astype(np.uint8), cv2.DIST_L2, 5) / S
            k = np.clip(o - d + .5, 0, 1)
            s.c += (hx(TUSZ) - s.c) * k[..., None]
            s.a = np.maximum(s.a, k)
        f = np.zeros_like(s.c) + hx(tony[0])
        for i, t in enumerate(tony[1:]):
            p = (i + 1) / len(tony)
            f += (hx(t) - f) * ss(p - .01, p + .01, v)[..., None]
        k = blur(m.astype(np.float32), .3 * S)[..., None]
        s.c += (f - s.c) * k
        s.a = np.maximum(s.a, k[..., 0])

    def swiatlo(s, x, y, r):
        """0…1 od góry-lewej."""
        return .5 - ((s.x - x) * .5 + (s.y - y) * .75) / (2 * r)

    def plik(s):
        c = cv2.resize(np.dstack([s.c * s.a[..., None], s.a]), (s.w, s.h), interpolation=cv2.INTER_AREA)
        A = c[..., 3:]
        return np.uint8(np.clip(np.dstack([np.where(A > .004, c[..., :3] / np.maximum(A, .004), hx(TUSZ)), A]), 0, 1) * 255 + .5)


def obroc(p, x, y, a):
    c, s = np.cos(a), np.sin(a)
    return [(x + u * c - v * s, y + u * s + v * c) for u, v in p]


def tarcza(P, x, y, R, o, drobne=True):
    P.kladz(P.kolo(x, y, R - o), OBRECZ, P.swiatlo(x, y, R), o)
    P.kladz(P.kolo(x, y, R * .76), TARCZA, P.swiatlo(x, y, R), o * .7)
    if drobne:                                                             # jedno koło zębate w głębi tarczy
        th = np.arctan2(P.y - y - R * .1, P.x - x + R * .1)
        d = np.hypot(P.x - x + R * .1, P.y - y - R * .1)
        P.kladz((d < R * (.40 + .05 * np.tanh(4 * np.cos(th * 10)))) & (d > R * .17), [KOLO], o=0)
    for k in range(4):                                                     # cztery kreski, na dwunastej grot
        b = R * .075 if k else R * .13
        kr = [(-b, -R * .74), (b, -R * .74), (b, -R * .56), (-b, -R * .56)] if k else [(-b, -R * .86), (0, -R * .76), (b, -R * .86), (0, -R * .52)]
        P.kladz(P.wiel(obroc(kr, x, y, k * np.pi / 2)), SWIATLO[1:], np.full_like(P.x, .9), o * .5)


def wskazowka(P, x, y, L, g, a=0., o=4.):
    p = [(-g, L * .44), (-g, -L * .62), (-g * 3.1, -L * .60), (0, -L), (g * 3.1, -L * .60), (g, -L * .62), (g, L * .44)]
    m = P.wiel(obroc(p, x, y, a)) | P.kolo(x, y, g * 2.6)
    P.kladz(m, SWIATLO, .9 - ((P.x - x) * np.cos(a) + (P.y - y) * np.sin(a) > g * .2) * .4, o)
    P.kladz(P.kolo(x, y, g * 1.0), [TARCZA[0]], o=0)


dial = Plotno(384, 384)
tarcza(dial, 192, 192, 184, 7)
hand = Plotno(384, 384)
wskazowka(hand, 192, 192, 132, 7, o=5)
pend = Plotno(384, 384)
pend.kladz(pend.wiel([(185, 7), (199, 7), (199, 250), (185, 250)]), PRET, .9 - (pend.x > 192) * .4, 5)
pend.kladz(pend.wiel([(176, 206), (208, 206), (212, 244), (172, 244)]), PRET, pend.swiatlo(192, 225, 24), 5)
pend.kladz(pend.kolo(192, 304, 67), SWIATLO, pend.swiatlo(192, 304, 67), 5)
pend.kladz(pend.kolo(192, 304, 46), SZKLO, pend.swiatlo(192, 304, 46), 4)
icon = Plotno(96, 96)
tarcza(icon, 48, 48, 46, 3.6, False)
wskazowka(icon, 48, 48, 27, 2.6, -.62, 2.4)
os.makedirs(sys.argv[1], exist_ok=True)
for n, p in dict(dial=dial, hand=hand, pend=pend, icon=icon).items():
    for d in [sys.argv[1]] + ([ROOT + '/assets/sprites/v3/boss_fx'] if '--gra' in sys.argv else []):
        cv2.imwrite(f'{d}/boss_fx_overtime_{n}.png', cv2.cvtColor(p.plik(), cv2.COLOR_RGBA2BGRA))
