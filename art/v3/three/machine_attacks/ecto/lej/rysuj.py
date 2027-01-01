"""Lej pod stopami: płaski wir na posadzce, z którego ssawka wyciąga duszę. Kręci się w pętli, idzie pod stworem."""
from farba import *
W, H = 136, 56
TASMY = {'a': dict(n=6, fps=16, kadr=(W, H), anchor=(68, 28), still=2)}


def klatka(t, i, n):
    x, y = siatka(W, H)
    x, y = (x - 68) / 60, (y - 28) / 22
    r, f = np.hypot(x, y), np.arctan2(y, x)
    c, a = pusty(W, H)
    ksztalt(c, a, r < .93 + .05 * np.sin(5 * f + 2 * np.pi * i / n), ['#1d2b27'])
    ramie = np.cos(3 * f + 7.5 * r ** .7 - 2 * np.pi * i / n)
    ksztalt(c, a, (a > .5) & (ramie > .12) & (r > .2), ['#335c46'])
    ksztalt(c, a, (a > .5) & (ramie > .62) & (r > .26) & (r < .86), ['#5b9468'])
    return obraz(*kontur(c, a, 2))
