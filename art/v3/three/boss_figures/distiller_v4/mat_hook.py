"""Matowe wnętrze kolby Głównego destylatora (../MAT.md, krok 3): płaskie plamy, twarde granice, bez połysku.
`flask` maluje też szkło dla shadera (mat_fx.py), więc wywar dolewany w grze ma te same barwy i te same granice tonów co taśma.
Układ szkła: gx, gy −1…1, y w górę; poziom, przechył i struga jak w starym paint.py."""
import json
import os
import subprocess

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
POZA = json.loads(subprocess.run(['node', HERE + '/poza.mjs'], capture_output=True, text=True, check=True).stdout)
DNO, TYL, KOPULA, KOPULA_J = '#1a3a20', '#25522b', '#3f6a45', '#6a9a68'      # puste szkło: cień, środek; czapa nad lejkiem: środek, światło
PAS, LEJEK, RANT = '#122818', '#a3b795', '#86a37c'                          # cień pod lejkiem, brzeg lejka, brzeg szkła od prawej
PLYN = ('#3f8a40', '#5fb85c', '#84d67c')                                    # wywar: cień, środek, światło (rampa ECT z panelu bojowego)
LUSTRO, RYSA = '#cff8c2', '#ecffe4'
BABLE = [(-.42, .00, .085), (.10, .37, .07), (.38, .62, .095), (-.16, .81, .06), (-.62, .55, .06), (.58, .18, .06), (.24, .10, .05)]


def flask(gx, gy, Q, hx):
    o = np.zeros(gx.shape + (3,), np.float32)
    ph, top = Q['ph'], -.78 + 1.3 * Q['level'] + Q['slosh'] * gx + .025 * np.sin(gx * 6 + Q['ph'] * 2)
    ring = .48 - .10 * gx ** 2 - .06 * gx
    up = gy > ring
    o[:] = hx(TYL)
    o[(gx - .30) ** 2 + (gy + .02) ** 2 * .8 < .30] = hx(DNO)                # wklęsły tył: jeden ciemniejszy owal
    o[(gy <= ring) & (gy > ring - .15)] = hx(PAS)
    # wywar: trzy płaskie tony o granicach stałych względem szkła
    wet = gy < top
    o[wet] = hx(PLYN[1])
    o[wet & (np.hypot(gx + .16, gy - .16) > 1.02)] = hx(PLYN[0])
    o[wet & (np.hypot((gx + .36) / .34, (gy + .12) / .62) < 1)] = hx(PLYN[2])
    o[up & ~wet] = hx(KOPULA)
    o[up & ~wet & (np.hypot((gx + .32) / .36, (gy - .74) / .15) < 1)] = hx(KOPULA_J)
    if Q['boil'] > 0:
        for i, (x, f, r) in enumerate(BABLE[:int(round(2 + 5 * min(1, Q['boil'])))]):
            u = (f + ph / 6.28319) % 1
            y = -.95 + u * (1.3 * Q['level'] + .17)
            d = np.hypot(gx - x - .03 * np.sin(ph * 2 + i), (gy - y) * 1.32)
            k = wet & (gy < top - .03)
            o[k & (d < r)] = hx(LUSTRO)
            o[k & (d < r * .55)] = hx(PLYN[1])
    fl, cx = Q['flow'], -.06
    if fl > .02:                                                            # struga: nić od lejka do lustra, u dołu szersza
        w = (.040 + .085 * np.exp(-((gy - ring) / .08) ** 2) + .13 * np.exp(-((gy - top) / .10) ** 2)) * min(fl, 1.1)
        o[(np.abs(gx - cx) < w) & (gy < ring) & (gy > top - .02)] = hx(PLYN[2])
        o[(np.abs(gx - cx + .012) < w * .42) & (gy < ring) & (gy > top)] = hx(LUSTRO)
    o[(np.abs(gy - top) < .026)] = hx(LUSTRO)
    o[(np.abs(gy - ring) < .026) & ~wet] = hx(LEJEK)
    rr = np.hypot(gx, gy)
    if not Q.get('pelna'):
        o[(rr > .87) & (rr < .955) & (gx > .30) & (gy > -.45) & (gy < .72)] = hx(RANT)
    c = Q.get('crack', 0)
    if c > 0:                                                               # pęknięcia: 7 łamanych promieni i jeden pierścień
        kx, ky = gx - .1, gy - .05
        r, a = np.hypot(kx, ky), np.arctan2(ky, kx) / 6.28319 * 7 + .3
        zyg = .16 * (np.abs(((r * 2.6) % 1) * 2 - 1) - .5)
        ray = np.abs((a + zyg * np.cos(np.floor(a) * 2.1 + 1)) % 1 - .5) * r * 6.28319 / 7
        net = np.abs(r - .42 - .07 * np.abs(((a % 1) * 2) - 1))
        o[(np.minimum(ray, net) < .021) & (r < c * 1.5)] = hx(RYSA)
    return o


def farba(img, b, grupy, hx):
    m = grupy['kolba']
    if m.any():
        c = b['c']
        img[m] = flask(c[..., 2] / 1.768, c[..., 3] / 2.34, POZA['%s_%d' % b['klatka']], hx)[m]
    return img
