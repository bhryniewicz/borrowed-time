"""Soczewka Projektora Sigili (../../boss_figures/MAT.md, krok 3): znak w szkle i zimne światło w gardzieli, płaskie plamy.
Moc światła, obrót znaku i jego jasność w każdej klatce – stare poses.json (`lens`, `sig`, `sig_glow`)."""
import json
import os

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
POZY = json.load(open(HERE + '/../../roj_25_12/trap_v3_sigil_projector/poses.json'))
SZKLO = ('#18304d', '#1f4470', '#3a75b4', '#5592d0')             # brzeg, środek, praca, błysk ciosu
ZNAK = ('#7f9a72', '#e9ecdf')                                     # spoczynek: przygaszona łaska; praca: kość
GARDZIEL = '#274d7c'
SNOP = ((0, '#2c5c94'), (2.6, '#4a84c4'), (6.2, '#82b3e2'), (11, '#c3dcef'))   # px taśmy od brzegu snopa → barwa


def farba(img, b, grupy, hx):
    t, i = b['klatka']
    p = POZY[t][i]
    L, mix = p['lens'] if t == 'work' else 0, lambda a, c, k: hx(a) * (1 - k) + hx(c) * k
    f = grupy['snop']
    if f.any():
        gl = cv2.GaussianBlur(cv2.distanceTransform(f.astype(np.uint8), cv2.DIST_L2, 5), (0, 0), 1.2 * b['K']) / b['K']
        sk = min(1, gl.max() / 13)                                # mały kłąb też ma jasny środek
        for px, kol in SNOP:
            img[f & (gl >= px * sk)] = hx(kol)
    m, r = grupy['soczewka'], b['r']
    if not m.any():
        return img
    k = np.nonzero(m)
    x, y = r[..., 0], r[..., 1]
    x0, x1, y0, y1 = (np.percentile(v[k], q) for v in (x, y) for q in (.5, 99.5))
    u, v = (x - (x0 + x1) / 2) / (x1 - x0) * 2, (y - (y0 + y1) / 2) / (y1 - y0) * 2
    d = np.hypot(u, v)
    img[m] = mix(SZKLO[0], SZKLO[2], L * .8)
    img[m & (d < .72)] = mix(SZKLO[1], SZKLO[2] if L < .9 else SZKLO[3], min(1, L * 1.1))
    a = np.radians(-p['sig'])
    c, s = u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
    kat = np.degrees(np.arctan2(s, c))
    znak = (d > .60) & (d < .84)
    if p['sig'] % 360:
        znak &= (kat + 30) % 120 > 30                             # trzy szczeliny: widać obrót
    znak |= (np.abs(c) < .105) & (np.abs(s) < .62)
    znak |= (np.abs(s - .16) < .11) & (np.abs(c) < .42)
    img[m & znak] = mix(ZNAK[0], ZNAK[1], .15 + .85 * L if t == 'work' else p['sig_glow'])
    g = grupy['gardziel']
    if L > .2 and g.any():
        img[g] = img[g] * (1 - .75 * L) + hx(GARDZIEL) * .75 * L
    return img
