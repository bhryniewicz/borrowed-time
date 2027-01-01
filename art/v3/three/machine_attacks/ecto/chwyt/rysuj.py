"""Pochwycenie: trzy ramiona wiru zaciskają się na stworze i rozpryskują w krople."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__) + '/..')
from plaskie import *          # noqa: E402,F403
W = H = 168
TASMY = {'a': dict(n=8, fps=20, kadr=(W, H), anchor=(84, 84), still=3)}


def klatka(t, i, n):
    q = i / (n - 1)
    R, c, a = 74 - 46 * min(1, q * 1.5), *pusty(W, H)
    m = np.zeros(a.shape, bool)
    if q < .8:
        g = 9 * (1 - .75 * max(0, (q - .4) / .4))
        for k in range(3):
            u = np.linspace(0, 1, 26)
            f, r = k * 2.094 + u * 1.75 - q * 4.2, R * (1 - .3 * u)
            m |= linia(W, H, np.stack([84 + r * np.cos(f), 84 + r * .82 * np.sin(f)], 1), list(1.2 + g * np.sin(np.pi * u[1:]) ** .8))
    if q > .35:
        v = (q - .35) / .65
        for k in range(9):
            f, r = k * .698 + .3, 34 + (30 + 9 * (k % 3)) * v
            x, y = siatka(W, H)
            m |= np.hypot(x - 84 - r * np.cos(f), y - 84 - r * .8 * np.sin(f) - 14 * v * v) < (4.6 - (k % 2) * 1.2) * (1 - v * .8)
    galareta(c, a, m, ['#4f8560', '#83bd86', '#c9eac2'], 2)
    return obraz(*kontur(c, a, 2))
