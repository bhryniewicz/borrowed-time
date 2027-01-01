"""Kolba Kompresora Mgły (../../boss_figures/MAT.md, krok 3): poziom mgły, lustro, bąble i blik szkła – płaskie plamy.
POZIOM = część szkła od góry bez mgły, klatka po klatce jak FRAMES w starym pack.py (work 5 = kolba pełna, cios)."""
import numpy as np

POZIOM = {'idle': (.62, .61, .595, .59, .60, .61), 'work': (.62, .54, .45, .35, .25, .13, .27, .46)}
MGLA = ('#2f5f43', '#4f8c5c', '#86b983')                       # brzeg, środek, lustro i bąble
CIOS = ('#3a7350', '#64a46b', '#bcd6aa')
BABLE = ((-.32, .1, 2.6, 1), (.3, .55, 2.0, 1), (.02, .8, 1.7, 2))  # x −1…1, start, promień px taśmy, obiegi na pętlę


def farba(img, b, grupy, hx):
    m = grupy['szklo']
    if not m.any():
        return img
    K, (t, i) = b['K'], b['klatka']
    ys, xs = np.nonzero(m)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]].astype(np.float32)
    ph = i / len(POZIOM[t])
    u, top = (xx - (x0 + x1) / 2) / (x1 - x0) * 2, y0 + POZIOM[t][i] * (y1 - y0)
    lustro = top + 1.4 * K * np.sin(u * 2.6 + 2 * np.pi * ph) + 3 * K * np.sqrt(np.clip(1 - u * u, 0, 1))
    barwy = [hx(c) for c in (CIOS if (t, i) == ('work', 5) else MGLA)]
    s = m & (yy > lustro)
    img[s] = barwy[0]
    img[s & (np.abs(u + .12) < .62)] = barwy[1]
    img[m & (np.abs(yy - lustro) < 1.5 * K) & (np.abs(u) < .92)] = barwy[2]
    for bu, st, r, n in BABLE:
        by = y1 - 4 * K - ((st + ph * n) % 1) * (y1 - top - 9 * K)
        img[s & (np.hypot(xx - (x0 + x1) / 2 - bu * (x1 - x0) / 2, yy - by) < r * K)] = barwy[2]
    h = (yy - y0) / (y1 - y0)
    img[m & (np.abs(u + .6) < .1) & (h > .1) & (h < .5)] = hx('#8f9a90')
    return img
