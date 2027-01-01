"""Kolby i kocioł Destylatora (../../boss_figures/MAT.md, krok 3): lustro płynu, blik szkła i błysk ektoplazmy przy ciosie – płaskie plamy."""
import os

import numpy as np

CIOS = {6: ('#7dbb7c', '#b4dfa4', '#e6f2d2'), 7: ('#549058', '#7bb878', '#b4dba4')}

KOLBA = os.environ.get('ECTO_KOLBA')                                       # poziom 0…5 zielonej cieczy w dużej kolbie (kolba.py)
BABLE = ((-.3, .2, 2.4), (.34, .42, 3.2), (-.1, .62, 2.2), (.3, .8, 2.6))  # x −1…1, wysokość 0…1, promień px taśmy


def destylat(img, m, u, xx, yy, K, hx):
    """Kolba z ładunkiem umiejętności: puste szkło, słupek zielonej cieczy, przy pełnej jaśniej."""
    n, ys, xs = int(KOLBA), *np.nonzero(m)
    y0, y1, c = ys.min() + 4 * K, ys.max(), (xs.min() + xs.max()) / 2
    lustro = y1 - (y1 - y0) * n / 5
    ciemny, srodek, jasny = [hx(q) for q in (('#3f7f4c', '#66ad6b', '#d3ecc0') if n == 5 else ('#2f5f3d', '#4a8a57', '#9ccb8f'))]
    rdzen = np.abs(u + .1) < .66
    img[m] = hx('#18211f')
    img[m & rdzen] = hx('#22302b')
    if n:
        pod = m & (yy > lustro)
        img[pod] = ciemny
        img[pod & rdzen] = srodek
        for bu, h, r in BABLE:
            by = y1 - h * (y1 - y0)
            if by > lustro + 5 * K:
                img[pod & (np.hypot(xx - c - bu * (xs.max() - xs.min()) / 2, yy - by) < r * K)] = jasny
        img[m & (np.abs(yy - lustro) < 1.8 * K)] = jasny
    img[m & (np.abs(u + .58) < .1) & (yy > ys.min() + 9 * K) & (yy < ys.min() + (y1 - ys.min()) * .55)] = hx('#8f9a90')


def farba(img, b, grupy, hx):
    K, (t, i) = b['K'], b['klatka']
    rx = b['r'][..., 0] * 32
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]].astype(np.float32)
    praca = t == 'work'
    ph = 2 * np.pi * i / (8 if praca else 6)
    for lewa in (True, False):
        strona = (rx < 0) == lewa
        plyn, szklo = grupy['plyn'] & strona, grupy['szklo'] & strona
        if KOLBA is not None and not lewa and (plyn | szklo).any():
            m = plyn | szklo
            xs = np.nonzero(m)[1]
            destylat(img, m, (xx - (xs.min() + xs.max()) / 2) / max(xs.max() - xs.min(), 1) * 2, xx, yy, K, hx)
            continue
        if not plyn.any() or not szklo.any():
            continue
        m = plyn | szklo
        ys, xs = np.nonzero(m)
        x0, x1 = xs.min(), xs.max()
        u = (xx - (x0 + x1) / 2) / max(x1 - x0, 1) * 2
        top = np.nonzero(plyn & (np.abs(u) < .2))[0].min() + 1.5 * K
        fala = top - (2.6 if praca else 1.3) * K * np.sin(ph) * np.sin(u * 2.4 + (.6 if lewa else 0))
        pod = m & (yy > fala)
        nad = m & ~pod
        img[pod] = hx('#5f161d')
        img[pod & (np.abs(u + .1) < .66)] = hx('#842127' if not praca else '#96262a')
        img[nad] = hx('#1f171f')
        img[nad & (np.abs(u + .1) < .66)] = hx('#2e1e27')
        img[m & (np.abs(yy - fala) < 1.5 * K)] = hx('#c9503f')
        img[m & (np.abs(u + .58) < .1) & (yy > ys.min() + 9 * K) & (yy < ys.min() + (ys.max() - ys.min()) * .55)] = hx('#8f7780')
    if praca and i in CIOS:                                                # kropla wpadła: lustro kotła jaśnieje
        m = grupy['ekto']
        if m.any():
            j = img[m] @ np.float32([.3, .59, .11])
            q = np.array([hx(c) @ np.float32([.3, .59, .11]) for c in ('#4f8d59', '#7eb57a')])
            img[m] = np.array([hx(c) for c in CIOS[i]])[np.digitize(j, q)]
    return img
