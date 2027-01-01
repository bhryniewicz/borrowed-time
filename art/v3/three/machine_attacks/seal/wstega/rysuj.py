"""Wstęga Rozdzielacza klątw: kafel w x (fala 96 px). Jedno odtworzenie = luźna → napięta → drgnięcie → luźna."""
from farba import *
W, H, F = 96, 34, 2 * np.pi / 96
AMP = [5, 6, 5.5, 4, 2, .3, -1.6, 1.2, -.7, .3, 0, .6, 1.8, 3.2, 4.4, 5]
TASMY = {'napina': dict(n=16, fps=10, kadr=(W, H), anchor=(0, 17), still=10)}


def klatka(t, i, n):
    x, y = siatka(W, H)
    c, a = pusty(W, H)
    A = AMP[i]
    sr = 17 + A * np.sin(x * F)
    pol = 6.2 - .18 * abs(A) * (1 + np.cos(x * F * 2)) * .5          # luźna skręca się i zwęża na zboczach
    d = (y - sr) / pol
    m = np.abs(d) < 1
    jasno = .55 - .3 * d + .05 * A * np.cos(x * F)                     # światło z góry, zbocza fali na zmianę
    ksztalt(c, a, m, ['#5c131d', '#93202a', '#bb3a38'], jasno, (.34, .74))
    u = x % 24                                                          # druk: kreska, krzyżyk
    druk = (np.abs(y - sr) < 1.1) & ((u < 9) | (np.abs(u - 16.5) < 3)) | (np.abs(u - 16.5) < 1.1) & (np.abs(y - sr) < 3)
    ksztalt(c, a, druk & m, ['#dcc3a8'])
    return obraz(*kontur(c, a, 2.2))
