#!/usr/bin/env python3
"""Matowy dym Pana Nadgodziny (../MAT.md): ciało z okrągłych, gładkich kłębów zamiast mgły z dym.py.
Każdy płat figury (figure.js) niesie rzędy kul: kotwica = pozycja płata w tej klatce, więc ruch taśm zostaje; kule płyną wzdłuż płata o całą liczbę miejsc
na pętlę, oddychają i odrywają się na końcach (obłoczki). Kule trafiają do tych samych buforów co lite części, potem farba z _mat/mat_look.py.
THREE_DIR=<pakiet three> [PX=128] [DALEJ=1] python3 -B mat_dym.py <wynik> [idle:0 …] | --gra   (argumenty jak _mat/tasmy.py)"""
import json
import os
import runpy
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE + '/../_mat')
import mat_look  # noqa: E402

TAU = 2 * np.pi
AX, AY, W, H = 272, 340, 544, 366
T = {'idle': (24, 10, 1), 'walk': (24, 12, 1), 'attack': (16, 14, 0), 'hit': (8, 24, 0), 'die': (24, 14, 0)}      # klatki, fps, pętla
WIATR = {'idle': (-20, 44), 'walk': (-95, 22), 'attack': (-40, 20), 'hit': (-30, 20), 'die': (-12, 30)}              # px taśmy/s dla oderwanych obłoczków (y w górę)
# skupisko = jeden obiekt dla konturu: numer części w buforze, materiał (grupa w mat.json), płaty, mnożnik promienia
SKUPISKA = {
    'tyl': (201, 20, [13, 14, 15, 16], 1.25), 'tyl_g': (202, 20, [12], .95),
    'pod_l': (203, 21, [17, 19, 20], 1.25), 'pod_p': (204, 21, [29, 31], 1.35),
    'smugi': (205, 20, [41, 43, 45, 47, 49, 51], 1.9), 'dalekie': (206, 21, [70, 71, 72, 73, 74], 1.9),
    'tors_l': (207, 22, [38], 1.3), 'tors_p': (208, 22, [40], 1.3),
    'ramie_l': (209, 23, [26], 1.0), 'ramie_p': (210, 23, [37], 1.0),
    'bark_l': (211, 23, [82], 1.05), 'bark_p': (212, 23, [83], 1.1), 'kaptur': (213, 24, [84], 1.0)}
GLADKIE = {84}                                                             # jeden rząd gęstych kul = gładka bryła
OBLOKI = [(13, .97), (14, .97), (15, .97), (16, .97), (17, .95), (18, .97), (18, .8), (19, .97), (20, .97), (29, .97), (30, .95), (31, .97), (38, .97), (40, .97)]
h1 = lambda *a: float(np.modf(abs(np.sin(sum(x * k for x, k in zip(a, (12.9898, 78.233, 37.719, 9.131))) + 1.7) * 43758.5453))[0])


def ss(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def falka(x, seed):
    """Gładki los z −1…1 po współrzędnej płata (okres 1 nie jest potrzebny: kule przesuwają się o całe miejsca)."""
    i = np.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    return (h1(i, seed) * (1 - f) + h1(i + 1, seed) * f) * 2 - 1


class Dym:
    def __init__(s, out):
        if not os.path.exists(out + '/kleby.json'):
            subprocess.run(['node', HERE + '/kleby.mjs', out], check=True)
        J = json.load(open(out + '/kleby.json'))
        s.nr = {n: k for k, n in enumerate(J['platy'])}
        s.kl = {n: k for k, n in enumerate(J['klatki'])}
        s.q = J['poza']
        s.P = np.fromfile(out + '/kleby.f32', np.float32).reshape(len(s.kl), len(s.nr), 31, 3, 3)

    def at(s, k, p, u):
        """Przekrój płata: lewy brzeg, środek, prawy brzeg."""
        f = np.clip(u, 0, 1) * 30
        i = min(int(f), 29)
        g = s.P[k, s.nr[p]]
        return g[i] + (g[i + 1] - g[i]) * (f - i)

    def kule(s, name, i):
        """Lista kul: x, y, z [j.], promień, spłaszczenie, nachylenie dużej formy (bx, by), część, materiał, położenie spoczynkowe."""
        n, fps, petla = T[name]
        k, q = s.kl[f'{name}:{i}'], s.q[s.kl[f'{name}:{i}']]
        faza = i / n
        o = []
        for cz, mat, platy, mn in SKUPISKA.values():
            for p in platy:
                r0 = s.P[0, s.nr[p]]
                w0 = np.linalg.norm(r0[:, 2, :2] - r0[:, 0, :2], axis=1) / 2
                dl = np.linalg.norm(np.diff(r0[:, 1, :2], axis=0), axis=1).sum()
                gl = p in GLADKIE
                rzedy = [0.] if gl or w0.max() < .3 else [-.45, .45]
                sr = np.mean(w0) * mn
                m = max(5, int(round(dl / max(sr * (.35 if gl else 1.15 if len(rzedy) == 1 else 1.5), .09))))
                for c, v in enumerate(rzedy):
                    for j in range(m + 1):
                        fl = 0 if gl else (faza if petla else i / 24) * (1 if name == 'walk' else -1)      # jedno miejsce na pętlę: w locie dym zostaje w tyle, w zawisie idzie w górę
                        u = (j + .5 * (c % 2) + fl) / m
                        if not 0 <= u <= 1:
                            continue
                        a = s.at(k, p, u)
                        w = np.linalg.norm(a[2, :2] - a[0, :2]) / 2
                        wr = w if len(rzedy) == 1 else max(w, .8 * w0.max() * ss(.35, .8, u)) * (1 + .25 * ss(.5, .95, u))      # dół się kłębi zamiast zwężać
                        e = np.minimum(1, (u * m + .35) / 1.1) * np.minimum(1, ((1 - u) * m + .2) / 1.3)      # końce rodzą się i znikają bez skoku
                        x = u * m
                        if len(rzedy) == 1:
                            r = wr * mn * (1 if gl else 1.12 + .32 * falka(x, p))
                        else:
                            r = wr * mn * .86 * (1 + .38 * falka(x, p * 3 + c))
                            r = max(r, .26)
                        r *= (1 if gl else e) * (1 + (0 if gl else .07) * np.sin(TAU * faza + h1(p, c) * 6.3 + u * 7))
                        t = v * .5 + .5
                        pt = a[0] * (1 - t) + a[2] * t if v else a[1]
                        z = a[1][2] - .12 * abs(v) - .1 * r - (.2 if gl else 0)
                        per = (a[2, :2] - a[0, :2]) / max(2 * w, 1e-3)
                        ry = np.array([r0[int(u * 30), 1, 0] + v * w0[int(u * 30)], r0[int(u * 30), 1, 1]])
                        o.append([pt[0], pt[1], z, r, .3, *(per * v), cz, mat, *ry, .75 * h1(p, round((x - fl) / 3)) + .25 * h1(p, c, round(x - fl))])
        # obłoczki: rodzą się na końcach płatów w dawnej pozie, odpływają z wiatrem, maleją
        obieg = 2 if petla else 1
        for c in range(2):
            for b, (p, u) in enumerate(OBLOKI):
                if petla:
                    wiek = (faza * obieg + h1(b, c, 5)) % 1
                    ile = wiek * n / fps / obieg
                    k0 = s.kl[f'{name}:{int(round(i - wiek * n / obieg)) % n}']
                else:
                    wiek = (i / 24 * 1.6 + h1(b, c, 5)) % 1
                    ile, k0 = wiek * 24 / fps / 1.6, k
                a = s.at(k, p, u)[1] * (1 - wiek) + s.at(k0, p, u)[1] * wiek
                wx, wy = WIATR[name]
                x = a[0] + (wx * ile * (.7 + .6 * h1(b, c)) + 7 * np.sin(wiek * 5 + b)) / 32
                y = a[1] + (wy * ile * (.5 + .9 * h1(b, c, 2)) - 4) / 32
                r = (.30 + .26 * h1(b, c, 3)) * np.sin(np.pi * min(1, wiek * .92 + .08) ** .6)
                if r > .07:
                    for d, (dx, dy, f) in enumerate(((0, 0, 1), (-.85, .25, .66), (.8, -.1, .55))):         # obłoczek = trzy sklejone kule
                        o.append([x + dx * r, y + dy * r, a[2] - .5, r * f, .42, 0, 0, 220 + b * 3 + c, 21, x + 3, y, h1(b, c, 7)])
        K = np.array(o, np.float32)
        return s.zdarzenie(K, name, i, q)

    def zdarzenie(s, K, name, i, q):
        x, y, los = K[:, 0] * 32 + AX, AY - K[:, 1] * 32, np.where(K[:, 7] == 213, .45, K[:, 11])
        if name in ('hit', 'die'):
            dx, dy = x - 285, y - (150 if name == 'hit' else 190)
            d = np.hypot(dx, dy) + 1
            if name == 'hit':                                                # cios rozrywa dym na boki, potem zbiera się z powrotem
                odl, sk = [26, 50, 60, 56, 44, 30, 16, 6][i], [.86, .70, .60, .62, .72, .84, .94, 1][i]
                g = odl * np.exp(-(d / 190) ** 2) * np.minimum(d / 34, 1) * (.55 + .9 * los)
                sk = np.clip(sk - (1 - sk) * (los - .45) * 1.1, 0, 1)
            else:                                                           # śmierć: od dołu ku górze kłęby odpływają i kurczą się do zera
                kk = q['dis'] - K[:, 1] / 11 + (los - .5) * .34
                g = 26 * ss(0, 1, kk) * (.5 + los) + 12 * max(0, 1 - i / 4)
                sk = 1 - ss(0, .85, kk)
                y -= 46 * ss(0, 1.2, kk) * (.4 + los)
            if name == 'hit':                                                # kaptur tylko się odchyla
                kap = K[:, 7] == 213
                g, sk = np.where(kap, g * .35, g), np.where(kap, .5 + .5 * sk, sk)
            x, y = x + dx / d * g, y + dy / d * g
            K[:, 3] *= sk
        for a, lim in ((x, W), (y, H)):                                       # brzeg kadru niczego nie ucina
            K[:, 3] = np.minimum(K[:, 3], np.maximum(0, np.minimum(a, lim - a) - 5) / 32)
        K[:, 0], K[:, 1] = (x - AX) / 32, (AY - y) / 32
        return K[K[:, 3] > .18]

    def dolej(s, b, name, i):
        """Kule do buforów: normalna, głębia, część, materiał; lite części zostają tam, gdzie są bliżej."""
        K, Q = b['K'], b['K'] * 32
        hh, ww = b['part'].shape
        z = np.where(b['part'] > 0, b['z'], -50.).astype(np.float32)
        for x, y, zc, r, sp, bx, by, cz, mat, rx, ry, _ in s.kule(name, i):
            cx, cy, R = x * Q + AX * K, AY * K - y * Q, r * Q
            x0, x1, y0, y1 = max(0, int(cx - R)), min(ww, int(cx + R) + 2), max(0, int(cy - R)), min(hh, int(cy + R) + 2)
            if x0 >= x1 or y0 >= y1:
                continue
            dx, dy = (np.arange(x0, x1) + .5 - cx)[None] / R, -(np.arange(y0, y1) + .5 - cy)[:, None] / R
            d2 = dx * dx + dy * dy
            nz = np.sqrt(np.maximum(1 - d2, 0))
            box = np.s_[y0:y1, x0:x1]
            zz = zc + sp * r * nz
            k = (d2 < 1) & (zz > z[box])
            z[box][k] = zz[k]
            N = np.stack(np.broadcast_arrays(dx * .66 + bx * .7, dy * .66 + by * .7 + .05, nz * .8 + .25), -1)[k]
            b['n'][box][k] = N / np.linalg.norm(N, axis=1, keepdims=True)
            b['part'][box][k], b['m'][box][k] = int(cz), int(mat)
            b['r'][box][k] = np.stack(np.broadcast_arrays(rx + dx * r, ry + dy * r), -1)[k]
            b['c'][box][k] = 0
        b['z'] = np.where(b['part'] > 0, z, 0).astype(np.float32)
        return b


if __name__ == '__main__':
    OUT = os.path.abspath(next(a for a in sys.argv[1:] if not a.startswith('--')))
    D, czytaj = Dym(OUT), mat_look.z_plikow
    mat_look.z_plikow = lambda *a, **k: D.dolej(czytaj(*a, **k), *k['klatka'])
    sys.argv = ['tasmy.py', HERE, *sys.argv[1:]]
    runpy.run_path(HERE + '/../_mat/tasmy.py', run_name='__main__')
