"""Karbowany wąż Separatora dusz: żeliwne żebra, między nimi szkło; łyk ektoplazmy płynie do Maszyny (−x). Kafel 96, żebro co 12 px."""
from farba import *
W, H, N = 96, 34, 6
TASMY = {'a': dict(n=N, fps=18, kadr=(W, H), anchor=(0, H // 2), still=0)}


def klatka(t, i, n):
    x, y = siatka(W, H)
    y = y - H / 2
    lyk = np.maximum(0, np.cos(2 * np.pi * (x / W + i / n) * 1)) ** 4        # jedno zgrubienie na kafel
    zeb = (x % 12) / 12
    r = 6 + 4.5 * lyk
    c, a = pusty(W, H)
    ksztalt(c, a, np.abs(y) < r, ['#26242d', '#3b3946', '#4d4a59'], .55 - y / r / 2)
    pl = (np.abs(y) < r - .5) & (lyk > .12)
    ksztalt(c, a, pl, ['#3d6b50', '#6aa878', '#c9eac2'], .5 - y / r / 2 + .22 * lyk)
    ksztalt(c, a, (np.abs(y) < r + 2) & (np.abs(zeb - .5) < .24), ['#35333f', '#625f6e', '#96939f'], .55 - y / (r + 2) / 2)
    return obraz(*kontur(c, a, 2))
