#!/usr/bin/env python3
"""Dodatki Zatora w macie: twarz oderwana od bossa (taśma), ikony i kałuża – przemalowanie archiwalnych plików, bez renderu 3D.
python3 -B mat_fx.py <katalog> [--gra]   → boss_fx_the_clog_{face,icon,icon_dead,goo}.png; --gra zapisuje do assets/ (rozmiar, kadr i krycie bez zmian).
Źródło ruchu i kształtu: art/v3/archiwum_bossy_przed_matem/the_clog/ (render z ../../bossy/boss_6/fx/)."""
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(HERE + '/../../../../..')
SRC = ROOT + '/art/v3/archiwum_bossy_przed_matem/the_clog'
sys.path.insert(0, HERE + '/../_mat')
from mat_look import blur, disk, hx, kuwahara, ss  # noqa: E402

K = 4
CIALO, SZKLO, KREW = ['#382840', '#624560', '#8c6680', '#b98a9a'], ['#3a4a8c', '#5b7ccc', '#8db4f4'], ['#6e1526', '#a3283a']
CIEMNE = .145
SZARE = ['#2b2730', '#4c4650', '#6f6771', '#948a92']
TUSZ, OTWOR = '#0d0b12', '#130e18'


def plamy(k, n):
    """bez skrawków mniejszych niż n px pliku"""
    c, lab, st, _ = cv2.connectedComponentsWithStats(k.astype(np.uint8), connectivity=8)
    return k & (st[:, cv2.CC_STAT_AREA] >= n * K * K)[lab]


def mat(im, obrys=2.6, linia=1.5, progi=(.22, .42, .62), cialo=CIALO, gladko=3.0):
    """im: RGBA uint8 (h, w) → ten sam kadr, płaskie tony i kontur"""
    h, w = im.shape[:2]
    f = np.pad(im.astype(np.float32) / 255, ((8, 8), (8, 8), (0, 0)))
    f[..., :3] *= f[..., 3:]
    f = cv2.resize(f, None, fx=K, fy=K, interpolation=cv2.INTER_CUBIC)
    a = np.clip(f[..., 3], 0, 1)
    ok = plamy(a > .45, 6)
    if not ok.any():
        return im
    gora = a[ok].max()                                                     # wsiąkająca kałuża ma krycie < 1: zostaje
    rgb = kuwahara(np.clip(f[..., :3] / np.maximum(a, .05)[..., None], 0, 1), ok, 3 * K)
    r, g, b = [blur(rgb[..., i], .8 * K) for i in range(3)]
    lum = .35 * r + .45 * g + .2 * b
    krew = plamy(ok & (r > .22) & (g < .16) & (r > 2.0 * b), 3)
    szklo = plamy(ok & (b > r * 1.5) & (b > .24), 6)
    n, lab = cv2.connectedComponents(szklo.astype(np.uint8), connectivity=8)
    for i in range(1, n):                                                  # przygaszony błękit = oczodół, nie świecące usta
        if np.percentile(b[lab == i], 95) < .42:
            szklo[lab == i] = False
    ciemne = plamy(ok & ((lum < CIEMNE) | ((b > r * 1.4) & (lum < .25))) & ~krew & ~szklo, 22)
    w3 = (ok & ~ciemne & ~szklo & ~krew).astype(np.float32)
    t = blur(lum * w3, gladko * K) / np.maximum(blur(w3, gladko * K), 1e-3)
    img = np.zeros((*ok.shape, 3), np.float32) + hx(cialo[0])
    s = .012
    for p, c in zip(progi, cialo[1:]):
        img += (hx(c) - img) * ss(p - s, p + s, t)[..., None]
    for k, tony, v, pr in ((szklo, SZKLO, blur(b, K), (.50, .68)), (krew, KREW, blur(r, K), (.34,))):
        c = np.zeros_like(img) + hx(tony[0])
        for p, x in zip(pr, tony[1:]):
            c += (hx(x) - c) * ss(p - s, p + s, v)[..., None]
        m = blur(k.astype(np.float32), .3 * K)[..., None]
        img = img * (1 - m) + c * m
    m = blur(ciemne.astype(np.float32), .3 * K)[..., None]
    img = img * (1 - m) + hx(OTWOR) * m
    d = cv2.distanceTransform(ok.astype(np.uint8), cv2.DIST_L2, 5)
    grub = np.minimum(obrys * K, cv2.dilate(d, disk(int(obrys * 1.5 * K))) * .5)
    ink = np.clip((grub - d) / (.35 * K) + .5, 0, 1)
    lin = cv2.morphologyEx(szklo.astype(np.uint8), cv2.MORPH_GRADIENT, disk(max(1, int(linia * K / 2)))) > 0
    ink = np.maximum(ink, blur((lin & ok).astype(np.float32), .3 * K))[..., None]
    img = img * (1 - ink) + hx(TUSZ) * ink
    al = ok.astype(np.float32)
    c = cv2.resize(np.dstack([img * al[..., None], al]), (w + 16, h + 16), interpolation=cv2.INTER_AREA)[8:-8, 8:-8]
    A = c[..., 3:]
    c = np.dstack([np.where(A > .004, c[..., :3] / np.maximum(A, .004), hx(TUSZ)), A * gora])
    return np.uint8(np.clip(c, 0, 1) * 255 + .5)


def czytaj(n):
    return cv2.cvtColor(cv2.imread(f'{SRC}/boss_fx_the_clog_{n}.png', -1), cv2.COLOR_BGRA2RGBA)


face = czytaj('face')
OUT = {'face': np.hstack([mat(face[:, x:x + 296]) for x in range(0, face.shape[1], 296)]),
       'icon': mat(czytaj('icon'), 3.4, 2.4, (.34, .52, .76)), 'icon_dead': mat(czytaj('icon_dead'), 3.4, 2.4, (.22, .36, .52), SZARE),
       'goo': mat(czytaj('goo'), 2.6, 1.5, (.17, .30, .52), gladko=1.2)}
os.makedirs(sys.argv[1], exist_ok=True)
for n, o in OUT.items():
    for d in [sys.argv[1]] + ([ROOT + '/assets/sprites/v3/boss_fx'] if '--gra' in sys.argv else []):
        cv2.imwrite(f'{d}/boss_fx_the_clog_{n}.png', cv2.cvtColor(o, cv2.COLOR_RGBA2BGRA))
