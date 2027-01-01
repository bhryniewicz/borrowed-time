"""Łata: pęcherz pęka na Maszynie, galareta rozlewa się po pęknięciu, ścieka i wsiąka; „mala” – samo pęknięcie małego pęcherza.
Bez jasnej linii rysy: zygzak czytał się jak piorun."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__) + '/..')
from plaskie import *          # noqa: E402,F403
TASMY = {'duza': dict(n=11, fps=15, kadr=(88, 92), anchor=(44, 38), still=3), 'mala': dict(n=5, fps=16, kadr=(44, 44), anchor=(22, 22), still=1)}
R = [12, 20, 23, 22, 21, 20, 19, 17, 14, 10, 6]                              # promień łaty po klatkach


def klatka(t, i, n):
    w, h = TASMY[t]['kadr']
    x, y = siatka(w, h)
    cx, cy, q = *TASMY[t]['anchor'], i / (n - 1)
    m = np.zeros(x.shape, bool)
    duza = t == 'duza'
    if duza:
        r = R[i]
        f = np.arctan2(y - cy, x - cx)
        m |= np.hypot((x - cx) * .86, (y - cy) * 1.3) < r * (1 + .12 * np.sin(3 * f + 1) + .07 * np.sin(5 * f + 2))
        for dx, dl, g in ((-13, 17, 5.5), (1, 29, 7), (14, 21, 5)):          # zacieki
            sx, e = cx + dx * r / 21, dl * min(1, q * 2.2)
            k = min(1, r / 17)
            m |= linia(w, h, [(sx, cy + r * .4), (sx, cy + r * .4 + e)], g * k)
            m |= np.hypot(x - sx, y - cy - r * .4 - e) < g * k * .74
    krop = 1 - q * (2.4 if duza else 1)
    if krop > .05:
        for j in range(7):
            fi, r = j * .898 + .4, (17 + 18 * min(1, q * (2.4 if duza else 1.1))) * (1 if duza else .5)
            m |= np.hypot(x - cx - r * np.cos(fi), y - cy - r * np.sin(fi) * .9) < (3.9 if j % 2 else 2.9) * (krop + .2) * (1 if duza else .9)
    c, a = pusty(w, h)
    galareta(c, a, m, ['#3d6b50', '#5b9a68', '#a6d6a2'], 2.4 if duza else 1.6)
    if duza and i < 9:
        ksztalt(c, a, (np.hypot((x - cx + R[i] * .45) / 1.7, y - cy + R[i] * .28) < R[i] * .11) & m, ['#dff5d6'])
    return obraz(*kontur(c, a, 1.8))
