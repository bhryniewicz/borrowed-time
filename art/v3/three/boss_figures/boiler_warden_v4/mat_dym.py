#!/usr/bin/env python3
"""Matowy Dozorca: dym jako płaska, rysowana chmura z grubym konturem (kłęby i ruch z dym.py, bez ziarna i przezroczystości) + części lite z ../_mat.
THREE_DIR=<pakiet three> [PX=128] [DALEJ=1] python3 -B mat_dym.py <wynik> [idle:0 walk:6 …]   → <wynik>/kl/<taśma>_<nr>.png (barwa pliku gry)
  --dym: części lite bierze z <wynik>/lite. Potem: python3 -B ../_mat/tasmy.py . <wynik> --gra"""
import json
import os
import re
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE + '/../_mat', HERE]
import mat_look
from dym import Dym, H, K, N1, N2, RUCH, TAU, W, key, sm

CFG = json.load(open(HERE + '/mat.json'))
D, P, hx = CFG['dym'], mat_look.preset('mat_b2', CFG), mat_look.hx
S = 4                                                                      # nadpróbkowanie względem px taśmy
TW, TH = CFG['kadr'][:2]
TAPES = {n: int(f) for n, f in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}
blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)


class Mat(Dym):
    def pola(s, tape, i):
        """Gładkie pola klatki w kratce 2 px: krycie, ton, zieleń, pustka kaptura (jak Dym.klatka, ze spokojniejszymi pasmami)."""
        C, T, Z = s.pole(tape, i)
        n, h = len(s.P[tape]), i / RUCH[tape]['zycie'] * TAU
        yy, xx = np.mgrid[0:H + 40, 0:W + 40].astype(np.float32)
        luz = 1 - sm(.35, .95, blur(C, 4))
        at = lambda N, f, a, b: N[((yy * f + b) % 512).astype(int) & 511, ((xx * f + a) % 512).astype(int) & 511] - .5
        ax = at(N1, 1.3, 26 * np.cos(h), 26 * np.sin(h)) * 15
        ay = at(N2, 1.3, 26 * np.cos(h + 1) + 90, 26 * np.sin(h + 1)) * 13
        k = .18 + .95 * luz
        C, T, Z = (cv2.remap(m, xx + blur(ax * k, 2), yy + blur(ay * k, 2), cv2.INTER_LINEAR)[20:20 + H, 20:20 + W] for m in (C, T, Z))
        yy, xx = yy[:H, :W], xx[:H, :W]
        C, T, Z = s.pasma(tape, i, n, h, xx, yy, C, T, Z)
        ra = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy])            # przed brzegiem kadru dym się kończy
        C, T, Z = (m * sm(3, 16, ra) for m in (C, T, Z))
        g = D['gladko']
        c = blur(C, g)
        T = blur(T, g) / np.maximum(c, .06)
        k = (s.mat == 4) & (s.y0 < 150)                                     # pustka: elipsa przez kłęby wnętrza kaptura
        p = s.poz(tape, i)[k][:, :2] / K
        m = p.mean(0)
        w, V = np.linalg.eigh(np.cov((p - m).T))
        d = np.stack([xx - m[0], yy - m[1]], -1) @ V / (np.sqrt(w) * (2.15, 2.0))
        d = np.hypot(d[..., 0], d[..., 1])
        x, y = (int(np.clip(v, 8, 200)) for v in m)
        zyw = float(np.clip(C[y - 8:y + 8, x - 8:x + 8].mean() * 1.5 - .15, 0, 1)) * (key(i, (9, 1), (13.5, 0)) if tape == 'die' else 1)
        gy, gx = np.gradient(blur(C, 2.5))
        for x, y, r, sila in s.swiatla(tape, i):                            # zielony odblask latarni i ognia
            dx, dy = x / K - xx, y / K - yy
            e = np.hypot(dx, dy) + 1
            f = np.exp(-(e * K / r) ** 2) * sila
            ku = np.clip(-(gx * dx + gy * dy) / e * 9, -.5, 1)
            Z, T = Z + f * (.75 + .5 * ku), T + f * (.20 + .22 * ku)
        by, bx = np.gradient(blur(C, 7))
        T = T + np.clip((bx * .6 + by * .8) * 6, -.16, .22)                  # światło z góry-lewej na całej bryle chmury
        return c, T, blur(Z, g), d, zyw


def dym(M, tape, i):
    """RGBA dymu i maska „przed metalem”, w S× taśmy."""
    c, T, Z, d, zyw = M.pola(tape, i)
    up = lambda a: cv2.resize(a.astype(np.float32), (TW * S, (TH + 1) * S), interpolation=cv2.INTER_CUBIC)[:TH * S]
    c, T, Z, d = up(c), up(T), up(Z), up(d)
    sil = (c > D['prog']).astype(np.uint8)
    for a, px in ((sil, D['okruch_px']), (None, D['dziura_px'])):            # bez okruchów i bez dziurek
        b = sil if a is not None else 1 - sil
        _, lab, st, _ = cv2.connectedComponentsWithStats(b, connectivity=4)
        small = (st[:, cv2.CC_STAT_AREA] < px * S * S)[lab] & (b > 0)
        sil[small] = 0 if a is not None else 1
    hole = (d < zyw * 1.02) & (zyw > .3)
    sil |= hole.astype(np.uint8)
    img = np.zeros((*sil.shape, 3), np.float32)
    ton = sum((T > p).astype(int) for p in D['progi'])
    for tony, k in ((D['tony'], Z <= D['zielen_progi'][0]), (D['zielen'], Z > D['zielen_progi'][0])):
        img[k] = np.stack([hx(x) for x in tony])[ton[k]]
    img = blur(img, .35 * S)
    dist = cv2.distanceTransform(sil, cv2.DIST_L2, 5)
    gr = cv2.dilate(dist, mat_look.disk(int(D['obrys_px'] * S * 1.5)))
    ink = dist < np.minimum(D['obrys_px'] * S, gr * .5)
    rim = (d < zyw * 1.02 + .16) & (zyw > .3)
    img[ink | (rim & ~hole)] = hx(P['kontur'])
    img[hole] = hx(D['pustka'])
    return img, sil


def zloz(M, tape, i, tyl, przod):
    img, sil = dym(M, tape, i)
    a = cv2.resize(sil.astype(np.float32), (TW, TH), interpolation=cv2.INTER_AREA)[..., None]
    c = cv2.resize(img * sil[..., None], (TW, TH), interpolation=cv2.INTER_AREA)
    o = np.zeros((TH, TW, 4), np.float32)
    for rgb, al in ((tyl[..., :3] / 255. * (tyl[..., 3:] / 255.), tyl[..., 3:] / 255.), (c, a), (przod[..., :3] / 255. * (przod[..., 3:] / 255.), przod[..., 3:] / 255.)):
        o = o * (1 - al) + np.dstack([rgb, al])
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3)
    o[o[..., 3] < .01] = 0
    return np.uint8(np.clip(o * 255 + .5, 0, 255))


def lite(out, jobs):
    """Części lite: maszyneria (tyl) i ogień z latarnią (przod) – wspólna bryła i farba, osobne obrazki."""
    d = out + '/raw_lite'
    r = subprocess.run(['node', HERE + '/../_mat/bufory.mjs', HERE, d, *[f'{n}:{i}' for n, i in jobs]], capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stderr[-1500:])
    J = json.load(open(d + '/meta.json'))
    for n, i in jobs:
        b = mat_look.z_plikow(f'{d}/{n}_{i}', TW, TH, J['px'] // 32, HEAT=J['poza'][f'{n}_{i}'].get('dim', 1.), klatka=(n, i))
        for w in ('tyl', 'przod'):
            q = {**b, 'part': np.where((b['part'] <= 43) == (w == 'tyl'), b['part'], 0)}
            Image.fromarray(mat_look.paint(q, CFG, P)).save(f'{out}/lite/{n}_{i:02d}_{w}.png')
    shutil.rmtree(d)


if __name__ == '__main__':
    A = [a for a in sys.argv[1:] if not a.startswith('--')]
    OUT = os.path.abspath(A[0])
    for x in ('kl', 'lite', 'raw'):
        os.makedirs(f'{OUT}/{x}', exist_ok=True)
    J = [(p[0], i) for a in (A[1:] or TAPES) for p in [a.split(':')] for i in (map(int, p[1].split(',')) if len(p) > 1 else range(TAPES[p[0]]))]
    if not os.path.exists(OUT + '/raw/die.zaczepy'):                         # zaczepy dymu wszystkich taśm, raz
        subprocess.run(['node', HERE + '/siatki.mjs', OUT + '/raw', '96', *TAPES], check=True)
        [os.remove(f'{OUT}/raw/{f}') for f in os.listdir(OUT + '/raw') if f.endswith('.siatka')]
    if '--dym' not in sys.argv:
        L = [(n, i) for n, i in J if not (os.environ.get('DALEJ') and os.path.exists(f'{OUT}/lite/{n}_{i:02d}_przod.png'))]
        [lite(OUT, L[k:k + 4]) for k in range(0, len(L), 4)]
    M = Mat(OUT + '/raw')
    for n, i in J:
        o = zloz(M, n, i, *[np.asarray(Image.open(f'{OUT}/lite/{n}_{i:02d}_{w}.png')).astype(np.float32) for w in ('tyl', 'przod')])
        e = o[..., 3] > 0
        if e[0].any() or e[-1].any() or e[:, 0].any() or e[:, -1].any():
            print(f'{n}:{i} dotyka brzegu kadru')
        Image.fromarray(mat_look.unshade(o)).save(f'{OUT}/kl/{n}_{i:02d}.png')
