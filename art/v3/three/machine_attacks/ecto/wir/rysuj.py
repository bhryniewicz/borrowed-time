"""Wiązka ssąca Klatki rezonansu: dwa skręcone pasma ektoplazmy, każde widać tylko jako sierp z przodu i cień z tyłu, w środku cienki
strumień; pasma mają różną rozpiętość, żeby nie wyszła drabinka; wzór jedzie do Maszyny (−x). Kafel 128, okres 64."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__) + '/..')
from plaskie import *          # noqa: E402,F403
W, H, N = 128, 48, 8
TASMY = {'a': dict(n=N, fps=20, kadr=(W, H), anchor=(0, H // 2), still=0)}


def klatka(t, i, n):
    x, y = siatka(W * 3, H)                                                  # trzy kafle, wycinamy środkowy: kontur i światło bez szwu
    y = y - H / 2
    f = 2 * np.pi * (x / 64 + i / n)
    c, a = pusty(W * 3, H)
    pas = [(np.abs(y - (15 if p else 9) * np.sin(f + p * 1.15)) < np.maximum(0, zn * np.cos(f + p) - .12) ** .7 * g) for zn, g in ((-1, 5.5), (1, 6.5)) for p in (0, np.pi)]
    ksztalt(c, a, pas[0] | pas[1], ['#2f5140'])
    ksztalt(c, a, np.abs(y) < 3.6 + 1.3 * np.sin(2 * f + 1), ['#4f8560'])
    ksztalt(c, a, np.abs(y + .6) < 1.5 + .7 * np.sin(2 * f + 1), ['#b9e2b2'])
    kontur(c, a, 1.7)
    for m in pas[2:]:
        d = cv2.distanceTransform((~m).astype(np.uint8), cv2.DIST_L2, 5)
        k = ~m & (d <= 1.7 * S)
        c[k], a[k] = hx(INK), 1
        galareta(c, a, m, ['#4f8560', '#83bd86', '#c9eac2'], 1.7)
    return obraz(c, a)[:, W * S:2 * W * S]
