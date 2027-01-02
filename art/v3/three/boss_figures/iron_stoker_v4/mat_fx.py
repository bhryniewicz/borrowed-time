#!/usr/bin/env python3
"""Matowa para Żelaznego palacza (boss_fx_iron_stoker_steam): 6 okrągłych kłębów, 3 płaskie tony, bez konturu – kontur
całej chmury rysuje scripts/ui/boss_fx/iron_stoker.gd. Wymiary i rozstaw jak w fx_steam.py (stary, malowany wygląd).
python3 mat_fx.py <katalog wyników> | --gra"""
import os
import sys

import cv2
import numpy as np

ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../../../..')
N, S, OUT = 6, 1024, 256
TONY = [(0x3c, 0x33, 0x47), (0x5b, 0x50, 0x67), (0x80, 0x72, 0x86)]          # cień, środek, światło: chłodny popiół (2.01.2027, do ciemnego Palacza)
YY, XX = np.mgrid[0:S, 0:S].astype(np.float32)


def klab(ziarno):
    r = np.random.default_rng(ziarno)
    kule = [(S / 2, S / 2, S * .22)]
    n = 6
    for i in range(n):
        a = i / n * 2 * np.pi + r.uniform(-.2, .2)
        kule.append((S / 2 + np.cos(a) * S * .17, S / 2 + np.sin(a) * S * .13, S * r.uniform(.115, .175)))
    suma = lambda dx, dy: np.any([np.hypot(XX - x - dx, YY - y - dy) < q for x, y, q in kule], axis=0)
    m = suma(0, 0)
    c = np.zeros((S, S, 3), np.float32) + TONY[1]
    c[~suma(-S * .03, -S * .055)] = TONY[0]
    c[~suma(S * .022, S * .04)] = TONY[2]
    return cv2.resize(np.dstack([c[..., ::-1] , m * 255.]).astype(np.float32), (OUT, OUT), interpolation=cv2.INTER_AREA)


out = ROOT + '/assets/sprites/v3/boss_fx' if '--gra' in sys.argv else sys.argv[1]
cv2.imwrite(out + '/boss_fx_iron_stoker_steam.png', np.uint8(np.clip(np.hstack([klab(7 * k + 2) for k in range(N)]) + .5, 0, 255)))
