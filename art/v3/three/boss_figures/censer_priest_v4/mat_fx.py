#!/usr/bin/env python3
"""Efekty Kapelana w macie (płaskie tony, ciemny kontur): kłęby dymu kadzielnicy, znak leczenia, ikona kadzielnicy.
python3 mat_fx.py <katalog wyników> | --gra   Kontur kłębów rysuje gra (scripts/ui/boss_fx/censer_priest.gd)."""
import os
import sys

import cv2
import numpy as np

ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../../../..')
S, OUT, N = 1024, 256, 6
YY, XX = np.mgrid[0:S, 0:S].astype(np.float32)
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
DYM = [rgb(h) for h in ('#33283a', '#4f4050', '#77646c')]          # cień, środek, światło: ciepły popiół do winnego płaszcza
INK = rgb('#0d0b12')


def klab(ziarno):
    r, n = np.random.default_rng(ziarno), 6
    kule = [(S / 2, S / 2, S * .23)]
    for i in range(n):
        a = i / n * 2 * np.pi + r.uniform(-.25, .25)
        kule.append((S / 2 + np.cos(a) * S * .18, S / 2 + np.sin(a) * S * .12, S * r.uniform(.11, .18)))
    suma = lambda dx, dy: np.any([np.hypot(XX - x - dx, YY - y - dy) < q for x, y, q in kule], axis=0)
    c = np.zeros((S, S, 3), np.float32) + DYM[1]
    c[~suma(-S * .03, -S * .055)] = DYM[0]
    c[~suma(S * .022, S * .04)] = DYM[2]
    return zmniejsz(c, suma(0, 0), OUT)


def zmniejsz(c, m, bok):
    a = cv2.resize(m.astype(np.float32), (bok, bok), interpolation=cv2.INTER_AREA)
    k = cv2.resize(c * m[..., None].astype(np.float32), (bok, bok), interpolation=cv2.INTER_AREA) / np.maximum(a, 1e-3)[..., None]
    tlo = cv2.resize(c, (bok, bok), interpolation=cv2.INTER_AREA)
    return np.dstack([np.where(a[..., None] > .02, k, tlo), a * 255])


def znak(warstwy, kontur=44):
    """warstwy: [(maska, barwa)]; kontur wokół sumy i między warstwami."""
    c, m = np.zeros((S, S, 3), np.float32) + INK, np.zeros((S, S), bool)
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (kontur * 2 + 1,) * 2)
    for maska, barwa, obrys in warstwy:
        if obrys:
            d = cv2.dilate(maska.astype(np.uint8), k) > 0
            c[d] = INK
            m |= d
        c[maska] = rgb(barwa)
        m |= maska
    return zmniejsz(c, m, 96)


def w(*pts):
    o = np.zeros((S, S), np.uint8)
    cv2.fillPoly(o, [np.int32(np.array(pts) * S / 96)], 1)
    return o > 0


def kolo(x, y, r, r2=None):
    return np.hypot((XX - x * S / 96) / r, (YY - y * S / 96) / (r2 or r)) < S / 96


def leczenie():
    p = lambda a, b: (((abs(XX * 96 / S - 48) < a) & (abs(YY * 96 / S - 48) < b)) | ((abs(XX * 96 / S - 48) < b) & (abs(YY * 96 / S - 48) < a)))
    krzyz = p(11, 33)
    swiatlo = krzyz & ~np.roll(krzyz, (S // 22, S // 22), (0, 1))
    cien = krzyz & ~np.roll(krzyz, (-S // 22, -S // 22), (0, 1))
    return znak([(krzyz, '#d99a4a', True), (cien, '#a0622f', False), (swiatlo, '#ffd890', False)], 52)


def ikona():
    lancuch = [(kolo(48, 10, 8, 8) & ~kolo(48, 10, 3.4, 3.4), '#c4b4a0', True)]
    pokrywa = w((42, 17), (54, 17), (58, 26), (72, 36), (80, 46), (16, 46), (24, 36), (38, 26))
    zar = w((18, 46), (78, 46), (76, 60), (20, 60))
    czasza = kolo(48, 58, 37, 24) & (YY * 96 / S > 58) | w((40, 79), (56, 79), (48, 93))
    krata = w((34, 46), (39, 46), (39, 60), (34, 60)) | w((57, 46), (62, 46), (62, 60), (57, 60))
    lewo = XX * 96 / S < 44
    return znak(lancuch + [(zar, '#f4913f', True), (w((39, 46), (57, 46), (57, 60), (39, 60)), '#ffe6a0', False), (krata, '#38232a', False), (czasza, '#94602f', True), (czasza & lewo, '#c99247', False),
                           (pokrywa, '#94602f', True), (pokrywa & lewo, '#c99247', False)], 42)


if __name__ == '__main__':
    d = ROOT + '/assets/sprites/v3/boss_fx' if sys.argv[1] == '--gra' else sys.argv[1]
    for n, a in (('smoke', np.hstack([klab(11 * k + 3) for k in range(N)])), ('heal', leczenie()), ('icon', ikona())):
        a = np.uint8(np.clip(a + .5, 0, 255))
        cv2.imwrite(f'{d}/boss_fx_censer_priest_{n}.png', a[..., [2, 1, 0, 3]])
