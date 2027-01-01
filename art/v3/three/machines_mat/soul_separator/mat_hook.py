"""Latarnia Separatora Dusz w macie: szkło z płomieniem, światło latarni i duszy na bryle, okna dużego pierścienia (dawne znaki).
Wartości na klatkę jak w dawnym pack.py: zieleń okien rośnie do ciosu (work 4), żar w latarni przygasa, gdy dusza się odrywa."""
import numpy as np

CY = 107.8                                                                  # środek szkła w spoczynku, px taśmy nad podłożem (x = 0)
SZKLO = ('#4a1219', '#7d1b22')
OGIEN = ('#bb2a25', '#e25638', '#f2b98c')
CZERW, ZIEL = ('#6b2329', '#96322e'), ('#35573b', '#5a8a5a')
OKNA = {'idle': ['#6b1c22', '#5e1a20', '#50171e', '#45151b', '#50171e', '#5e1a20'],
        'work': ['#6b1c22', '#50171e', '#35573b', '#5d9a5f', '#b4dfa8', '#86c183', '#4f8f54', '#35573b']}
ZAR = {'idle': [1, 1.05, 1.12, 1.08, 1.0, .96], 'work': [1.05, 1.1, 1.16, 1.2, .62, .7, .84, .96]}
MOC = {'idle': [0] * 6, 'work': [0, .2, .45, .75, 1.15, .7, .3, 0]}         # zielone światło duszy


def farba(img, b, grupy, hx):
    (tasma, i), K = b['klatka'], b['K']
    zar, moc = ZAR[tasma][i], MOC[tasma][i]
    img[grupy['okno']] = hx(OKNA[tasma][i])
    gx, gy = b['r'][..., 0] * 32, b['r'][..., 1] * 32 - CY                  # położenie na szkle w spoczynku: płomień kołysze się z latarnią
    szklo = grupy['szklo']
    img[szklo] = hx(SZKLO[0])
    img[szklo & (np.hypot(gx / 10.5, (gy + 3) / 15) < zar)] = hx(SZKLO[1])
    n = 6 if tasma == 'idle' else 8
    h, kol = 29 * zar, 1.3 * np.sin(2 * np.pi * i / n)
    u = (gy + 16) / h
    for s, c in zip((1, .66, .34), OGIEN):
        v = u / (.3 + .7 * s) - .04 * (1 - s)
        w = 8 * (.4 + .6 * zar) * s * np.where(v < .3, np.sqrt(np.clip(1 - (1 - v / .3) ** 2, 0, 1)), np.clip((1 - v) / .7, 0, 1) ** .8)
        img[szklo & (v > 0) & (v < 1) & (np.abs(gx - kol * np.clip(v, 0, 1) ** 2) < w)] = hx(c)
    # światło na ściankach zwróconych do źródła: dwa płaskie stopnie
    bryla = b['part'] > 0
    for g in ('szklo', 'duch', 'oczy', 'zar', 'okno'):
        bryla &= ~grupy[g]
    Y, X = np.mgrid[:img.shape[0], :img.shape[1]].astype(np.float32)
    N = b['n']
    for maska, sila, barwy, zasieg in ((szklo, zar * .7, CZERW, 62), (grupy['duch'], moc, ZIEL, 85)):
        if not maska.any() or sila <= 0:
            continue
        ys, xs = np.nonzero(maska)
        dx, dy = (X - xs.mean()) / K, (ys.mean() - Y) / K
        d = np.hypot(dx, dy)
        e = np.clip(-(N[..., 0] * dx + N[..., 1] * dy) / np.maximum(d, 1) * .9 + .12 * N[..., 2], 0, 1) * sila * np.clip(1.25 - d / zasieg, 0, 1)
        for p, c, w in ((.2, barwy[0], .6), (.5, barwy[1], .7)):
            m = bryla & (e > p) & ~(grupy['bordo'] & (barwy is ZIEL))
            img[m] = img[m] * (1 - w) + hx(c) * w
    return img
