"""Piec oczyszczenia na celu: slad – piętno (koło z krzyżem) stygnące na posadzce, plomien – niskie języki ognia przy stopach."""
from farba import *
TASMY = {'slad': dict(n=10, fps=12, kadr=(112, 56), anchor=(56, 28), still=2), 'plomien': dict(n=7, fps=12, kadr=(112, 56), anchor=(56, 46), still=2)}
# barwy piętna: [brzeg, rdzeń, grubość rdzenia, krycie, poświata]
STYG = [('#e2552f', '#ffd9a0', .5, 1, .5), ('#e2552f', '#ffc070', .6, 1, .45), ('#cc3a2c', '#f79a52', .9, 1, .35), ('#b32c28', '#f0703a', 1.2, 1, .25), ('#8f1f24', '#d3432f', 1.5, 1, .12),
        ('#6a1a20', '#a32b28', 1.7, 1, 0), ('#45161c', '#77211f', 1.9, .95, 0), ('#33141a', '#4f1a1c', 2, .8, 0), ('#2a1218', None, 0, .55, 0), ('#241017', None, 0, .28, 0)]
# języki: x, wysokość, szerokość, faza
JEZYKI = [(17, 25, 15, 0), (34, 15, 11, 2), (78, 17, 11, 1), (94, 28, 15, 3)]
SILA = [.55, .95, 1, .85, .7, .45, .22]


def klatka(t, i, n):
    w, h = TASMY[t]['kadr']
    x, y = siatka(w, h)
    c, a = pusty(w, h)
    if t == 'slad':
        brz, rdz, gr, kr, lu = STYG[i]
        X, Y = x - 56, (y - 28) / .42
        r = np.hypot(X, Y)
        pas = lambda g: (np.abs(r - 41) < g) | ((np.abs(X) < g) & (r < 41)) | ((np.abs(Y) < g * 1.5) & (r < 41))
        m = pas(4.2)
        ksztalt(c, a, m, [brz])
        if rdz:
            ksztalt(c, a, pas(4.2 - gr - .7), [rdz])
        kontur(c, a, 1.6)
        if lu:
            luna(c, a, m, '#b8432f', 5, lu)
        return obraz(c, a * kr)
    s, u = SILA[i], i * 1.1
    for px, wys, szer, f in JEZYKI:
        H, B = wys * s, szer * min(1, s + .25) / 2
        q = np.linspace(0, 1, 24)
        prof = B * np.sqrt(np.maximum(1 - q, 0)) * (1 - .35 * q) * (.55 + .9 * np.sqrt(q) * (1 - q) + .45 * (1 - q))
        gn = np.sin(q * 3.2 + u + f) * q * 4.5
        for k, b in ((1, '#a5281f'), (.68, '#ee6a34'), (.36, '#ffc676')):
            yy = 46 - q * H * (k if k < 1 else 1)
            pt = np.concatenate([np.c_[px + gn * k - prof * k, yy], np.c_[px + gn * k + prof * k, yy][::-1]])
            ksztalt(c, a, wielokat(w, h, pt), [b])
    m = a > .5
    kontur(c, a, 1.8)
    return obraz(*luna(c, a, m, '#b8432f', 5, .22 * s))
