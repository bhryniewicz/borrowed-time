"""Łyk przy wlocie: krótkie smużki zbiegają się spiralą do środka i znikają (zieleń – Separator, mgła – Kompresor)."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__) + '/..')
from plaskie import *          # noqa: E402,F403
W = H = 76
T = {'zielen': ['#3d6b50', '#6aa878', '#b9e2b2'], 'mgla': ['#47555a', '#788d88', '#b9c9bc']}
TASMY = {t: dict(n=6, fps=16, kadr=(W, H), anchor=(38, 38), still=1) for t in T}


def klatka(t, i, n):
    q = i / n
    m = np.zeros((H * S, W * S), bool)
    for k in range(5):
        u = np.linspace(0, 1, 12)
        r = (32 - (k % 2) * 5) * (1 - q) ** .8 * (1 - .5 * u)
        f = k * 1.257 + q * 1.8 + u * .8
        m |= smuga(W, H, np.stack([38 + r * np.cos(f), 38 + r * np.sin(f)], 1), 7.5 * (1 - .55 * q))
    c, a = pusty(W, H)
    galareta(c, a, m, T[t], 1.8)
    return obraz(*kontur(c, a, 1.8))
