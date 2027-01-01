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
from dym import Dym, H, K, RUCH, W, key, sm

CFG = json.load(open(HERE + '/mat.json'))
D, P, hx = CFG['dym'], mat_look.preset('mat_b2', CFG), mat_look.hx
S = 4                                                                      # nadpróbkowanie względem px taśmy
TW, TH = CFG['kadr'][:2]
TAPES = {n: int(f) for n, f in re.findall(r"name: '(\w+)', frames: (\d+)", open(HERE + '/ruch.js').read())}
blur = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)


class Mat(Dym):
    def __init__(s, raw):
        super().__init__(raw)
        p, ok = s.poz('idle', 0)[:, :2], ~(((s.mat == 4) & (s.y0 < 150)) | (s.mat == 12))
        s.nr, d = [], np.where(ok, 1e9, -1)                                 # kłęby rysowane: równo rozsiane po ciele, zawsze te same
        gest = np.where(s.y0 < 165, D['gesciej'], 1.)                       # kaptur, barki i ręce drobniej niż suknia
        while len(s.nr) < D['klebow']:
            k = int(np.argmax(d * gest))
            s.nr.append(k)
            d = np.where(ok, np.minimum(d, np.hypot(*(p - p[k]).T)), -1)
        s.id = {float(s.r1[k]): k for k in s.nr}

    def pola(s, tape, i):
        """Pola klatki w kratce 2 px: wypukłość chmury h, krycie F, ton, zieleń; do tego pustka kaptura."""
        o = np.array([q for q in s.kleby(tape, i) if float(np.float32(q[10])) in s.id or len(q) and q[8] > .2], np.float32)
        y, x = np.mgrid[0:H, 0:W].astype(np.float32)
        F, h, T, w, E = np.zeros((H, W)), np.full((H, W), -30.), np.zeros((H, W)), np.full((H, W), 1e-3), np.zeros((H, W))
        for o_ in o:
            cx, cy, z, r, dl, kat, a, ton, zie = o_[:9]
            szpon = zie > .2
            r = r / K * (1.3 if szpon else D['promien'] * (D['kaptur_k'] if s.y0[s.id[float(np.float32(o_[10]))]] < 150 else 1)) * np.clip(a / (.35 if szpon else .5), 0, 1) ** .5
            if r < 2:
                continue
            cx, cy, dl = cx / K, cy / K, 1 + (dl - 1) * D['ciag']
            R = int(r * dl * 1.3) + 2
            q = np.s_[max(0, int(cy) - R):max(0, int(cy) + R + 1), max(0, int(cx) - R):max(0, int(cx) + R + 1)]
            dx, dy, c, n = x[q] - cx, y[q] - cy, np.cos(kat), np.sin(kat)
            if not dx.size:
                continue
            u, v = (dx * c + dy * n) / dl, -dx * n + dy * c
            v = v * (1 + .55 * (dl - 1) * np.clip(u / r, 0, 1))             # smuga zwęża się ku końcowi
            b = 1 - (u * u + v * v) / (r * r)
            F[q] += np.clip(b + .25, 0, None) ** 2
            g = np.where(b > 0, r * np.sqrt(np.clip(b, 0, 1)) + z * D['glebia'], -30)
            k = np.exp(np.clip((g - h[q]) / 1.6, -30, 30))                  # miękkie maksimum: sąsiednie kłęby zlewają się w grzbiety
            k = k / (1 + k)
            h[q] = np.maximum(h[q], g) + .8 * np.exp(-np.abs(g - h[q]) / 1.6) * (g > -30) * (h[q] > -30)
            T[q], E[q] = T[q] * (1 - k) + ton * k, E[q] * (1 - k) + zie * k
        ra = np.minimum.reduce([x, W - 1 - x, y, H - 1 - y])                # przed brzegiem kadru dym się kończy
        F = F * sm(2, 12, ra)
        f = blur(F, 1.)
        h = blur(np.maximum(h, -14), D['gladko'])
        ny, nx = np.gradient(h)
        nz = 1 / np.sqrt(1 + nx * nx + ny * ny)
        lam = (.50 * nx + .66 * ny + .56) * nz
        T = .5 * lam + .22 + blur(T, 4) * .6 - np.clip(blur(h, 6) - h, 0, 4) * D['szpary'] + .16 * (1 - sm(40, 150, y))
        T, Z = blur(T, D['ton_gladko']), blur(E, 1.5) * 1.7
        for px, py, r, sila in s.swiatla(tape, i):                          # zielone światło: bok kłębu zwrócony do ognia i latarni
            dx, dy = px / K - x, py / K - y
            e = np.hypot(dx, dy) + 1
            g = np.exp(-(e * K / (r * D['zasieg'])) ** 2) * sila
            ku = np.clip(-(nx * dx + ny * dy) / e * nz * .9 + .35 * nz, 0, 1)
            Z, T = Z + g * (.25 + 1.1 * ku), T + g * .45 * ku
        k = (s.mat == 4) & (s.y0 < 150)                                     # pustka: elipsa przez kłęby wnętrza kaptura
        p = s.poz(tape, i - .12 * RUCH[tape]['zycie'])[k][:, :2] / K    # kłęby kaptura spóźniają się tak samo
        m = p.mean(0) + np.float32(D['pustka_xy']) / K
        w_, V = np.linalg.eigh(np.cov((p - m).T))
        d = np.stack([x - m[0], y - m[1]], -1) @ V / (np.sqrt(w_) * D['pustka_k'])
        X, Y = (int(np.clip(v, 8, 200)) for v in m)
        zyw = float(np.clip(f[Y - 6:Y + 6, X - 6:X + 6].mean() * 1.2 - .2, 0, 1)) * (key(i, (9, 1), (13.5, 0)) if tape == 'die' else 1)
        return f, T, Z, np.hypot(d[..., 0], d[..., 1]), zyw


def plamy(m):
    """Maska tonu bez cętek: wyspy i dziurki mniejsze niż plama_px (px² taśmy) znikają."""
    m = m.astype(np.uint8)
    for pelne in (1, 0):
        b = (m == pelne).astype(np.uint8)
        _, lab, st, _ = cv2.connectedComponentsWithStats(b, connectivity=4)
        m[(st[:, cv2.CC_STAT_AREA] < D['plama_px'] * S * S)[lab] & (b > 0)] = 1 - pelne
    return m > 0


def dym(M, tape, i):
    """Barwa i maska dymu w S× taśmy."""
    c, T, Z, d, zyw = M.pola(tape, i)
    up = lambda a: cv2.resize(a.astype(np.float32), (TW * S, (TH + 1) * S), interpolation=cv2.INTER_CUBIC)[:TH * S]
    c, T, Z, d = up(c), up(T), up(Z), up(d)
    sil = (c > D['prog']).astype(np.uint8)
    for pelne, px in ((1, D['okruch_px']), (0, D['dziura_px'])):            # bez okruchów i bez dziurek
        b = (sil == pelne).astype(np.uint8)
        _, lab, st, _ = cv2.connectedComponentsWithStats(b, connectivity=4)
        sil[(st[:, cv2.CC_STAT_AREA] < px * S * S)[lab] & (b > 0)] = 1 - pelne
    hole = (d < 1) & (zyw > .3) & (sil > 0)
    img = np.zeros((*sil.shape, 3), np.float32)
    ton = sum(plamy(T > p).astype(int) for p in D['progi'])
    ziel = plamy(Z > D['zielen_prog'])
    for tony, k in ((D['tony'], ~ziel), (D['zielen'], ziel)):
        img[k] = np.stack([hx(x) for x in tony])[ton[k]]
    img = blur(img, .35 * S)
    dist = cv2.distanceTransform(sil, cv2.DIST_L2, 5)
    gr = cv2.dilate(dist, mat_look.disk(int(D['obrys_px'] * S * 1.5)))
    img[hole] = hx(D['pustka'])
    img[dist < np.minimum(D['obrys_px'] * S, gr * .5)] = hx(P['kontur'])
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
