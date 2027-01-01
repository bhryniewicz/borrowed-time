#!/usr/bin/env python3
"""Matowe pioruny anioła: zamiast cienkich, postrzępionych nitek z render.mjs – proste łamane kliny (kontur, niebieski, jasny rdzeń) i gwiazda klinów w posadzce.
THREE_DIR=<pakiet three> python3 -B piorun.py <taśmy z ../../_mat/tasmy.py --gra> <katalog roboczy> [--gra]
  Kształt, długość i chwile bierze z pozy (ruch.js, figure.js: części 206–228), więc ruch i hit_frame zostają. Stare nitki znikają po masce
  z tej samej siatki. <roboczy>/kl/ – klatki bez piorunów (pełny kadr, dla aura.py), <roboczy>/*.png – taśmy; --gra – także do plików gry.
Źródło taśm sprzed tej zmiany: art/v3/archiwum_bossy_przed_matem/angel_nimbus/fx/mat_31_12/."""
import json
import os
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE + '/../../_mat')
import mat_look  # noqa: E402

ROOT, ID, (W, H, AX, AY) = mat_look.ROOT, 'boss_fig_angel_nimbus', (928, 672, 448, 624)
S, KONTUR, RDZEN = 4, 2.6, '#e2eefb'
CIALO = '#4a84c8'                                                          # niebieski kryształu, przygaszony
# część siatki (poświata) → (punkty łamanej po uproszczeniu, połowa szerokości u nasady w px, rdzeń)
PROMIENIE = {206: (5, 6.5, True), 208: (4, 6.2, True), 210: (3, 4.6, False), 212: (3, 4.6, False), 216: (4, 12, True)}
ISKRY = range(222, 229)                                                     # kliny w posadzce; odnóg 214, 215, 218, 220 już nie rysujemy
JS = """import { registerHooks } from 'node:module'; import { pathToFileURL } from 'node:url';
registerHooks({ resolve: (s, c, n) => s === 'three' ? { url: pathToFileURL(process.env.THREE_DIR + '/build/three.module.js').href, shortCircuit: true } : n(s, c) });
const F = await import('./figure.js'), o = {};
for (const t of F.TAPES) for (let i = 0; i < t.frames; i++) o[t.name + ':' + i] = Object.fromEntries(F.build(t.name, i).L.filter((m) => m.b[1] >= 206 && m.b[1] <= 228).map((m) => [m.b[1], Array.from(m.pos)]));
console.log(JSON.stringify(o));"""
MAN = {a['id']: a for a in json.load(open(ROOT + '/data/assets.json'))['assets'] if a['id'].startswith(ID)}


def maska(rysuj):
    im = Image.new('L', (W * S, H * S), 0)
    rysuj(ImageDraw.Draw(im))
    return np.asarray(im)


def lamana(p, n):
    """Zygzak o n punktach między końcami starej łamanej: równe, ostre załamania na przemian, strona jak w starej (zmienia się co klatkę)."""
    a, b = p[0], p[-1]
    d, L = b - a, np.linalg.norm(b - a)
    nn = np.array([-d[1], d[0]]) / max(L, 1e-3)
    s = 1 if ((p[1:-1] - a) @ nn).sum() >= 0 else -1
    return np.stack([a + d * u + nn * (0 if i in (0, n - 1) else s * (-1) ** i * min(.13 * L, 17)) for i, u in enumerate(np.linspace(0, 1, n))])


def klin(p, w):
    """Łamany klin: u nasady 2w, na końcu ostrze; narożniki ścięte na dwusiecznej."""
    d = np.diff(p, axis=0)
    d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-3)
    nn = np.stack([-d[:, 1], d[:, 0]], 1)
    L, R = [], []
    for i in range(len(p)):
        a, b = nn[max(0, i - 1)], nn[min(len(nn) - 1, i)]
        m = a + b
        m = m / max(np.linalg.norm(m), .6)
        k = w * (1 - i / (len(p) - 1)) ** .8 * min(1 / max(m @ a, .55), 1.5)
        L.append(p[i] + m * k)
        R.append(p[i] - m * k)
    return [tuple(q * S) for q in L + R[::-1]]


def maluj(g):
    """Warstwa piorunów (barwa na ekranie, rgba) i maska starych nitek."""
    P = {int(k): np.stack([AX + np.float64(v[0::3]) * 32, AY - np.float64(v[1::3]) * 32], 1) for k, v in g.items()}
    P = {k: v for k, v in P.items() if v[0, 0] < W}                         # (90, 90) = w tej klatce nie ma
    stare = maska(lambda d: [d.polygon([tuple(q * S) for q in (v[i], v[i + 1], v[i + 3], v[i + 2])], fill=255) for v in P.values() for i in range(0, len(v) - 2, 2)])
    oś = {k: (v[0::2] + v[1::2]) / 2 for k, v in P.items()}
    cialo, srodek = [], []
    for k, (n, w, rdz) in PROMIENIE.items():
        if k not in oś:
            continue
        p = lamana(oś[k], n)
        dl = np.linalg.norm(np.diff(p, axis=0), axis=1).sum()
        if dl < 9:
            continue
        sila = np.linalg.norm(P[k][0] - P[k][1]) / 2 / (.13 * 1.9 * 32) if k >= 216 else 1   # uderzenie gaśnie przez `strike`
        w = min(w * sila, max(3.4, dl * .2))
        cialo.append(klin(p, w))
        if rdz and w > 4.4:
            srodek.append(klin(p, w * .38))
    if 216 in oś:                                                            # gwiazda w miejscu trafienia: proste kliny po posadzce
        c = np.mean([oś[k][0] for k in ISKRY], axis=0)
        sila = np.linalg.norm(P[216][0] - P[216][1]) / 2 / (.13 * 1.9 * 32)
        for k in ISKRY:
            e = oś[k][-1]
            cialo.append(klin(np.stack([c, e]), 7.5 * (.45 + .55 * sila)))
            srodek.append(klin(np.stack([c, c + (e - c) * .5]), 3.6 * sila))
    m = maska(lambda d: [d.polygon(q, fill=255) for q in cialo])
    r = int(KONTUR * S)
    ink = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1)))
    s = maska(lambda d: [d.polygon(q, fill=255) for q in srodek])
    o = np.zeros((H * S, W * S, 4), np.float32)
    o[ink > 0] = [*mat_look.hx('#0d0b12'), 1]
    o[m > 0, :3] = mat_look.hx(CIALO)
    o[(s > 0) & (m > 0), :3] = mat_look.hx(RDZEN)
    o = cv2.resize(o, (W, H), interpolation=cv2.INTER_AREA)
    o[..., :3] /= np.maximum(o[..., 3:], 1e-3)
    return o, cv2.resize(stare, (W, H), interpolation=cv2.INTER_AREA) > 3


def wymaz(im, m):
    """Stare nitki → najbliższa barwa obok (figura albo nic)."""
    m = cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    _, lab = cv2.distanceTransformWithLabels(m.astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    src = np.zeros(lab.max() + 1, np.int64)
    src[lab[~m]] = np.flatnonzero(~m)
    out = im.copy()
    out[m] = im.reshape(-1, 4)[src[lab[m]]]
    a = out[..., 3]                                                         # jednopikselowe resztki brzegu po wymazaniu
    out[..., 3] = np.where(cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0, np.minimum(a, cv2.medianBlur(a, 5)), a)
    return out


def main():
    zrodlo, out = sys.argv[1], sys.argv[2]
    os.makedirs(out + '/kl', exist_ok=True)
    geo = json.loads(subprocess.run(['node', '--input-type=module', '-e', JS], cwd=HERE, check=True, capture_output=True, text=True).stdout)
    for n in ('idle', 'walk', 'attack', 'hit', 'die'):
        e = MAN[f'{ID}_{n}']
        (w, h), (ax, ay) = e['size'], e['anchor']
        T = np.asarray(Image.open(f'{zrodlo}/{ID}_{n}.png').convert('RGBA')).copy()
        cols = T.shape[1] // w
        for i in range(e['frames']):
            box = np.s_[i // cols * h:i // cols * h + h, i % cols * w:i % cols * w + w]
            x0, y0 = AX - ax, AY - ay
            f = np.zeros((H + 2 * h, W + 2 * w, 4), np.uint8)
            f[y0 + h:y0 + 2 * h, x0 + w:x0 + 2 * w] = T[box]
            f = f[h:h + H, w:w + W]
            nowe, m = maluj(geo[f'{n}:{i}'])
            if m.any():
                f = wymaz(f, m)
            Image.fromarray(f).save(f'{out}/kl/{n}_{i:02d}.png')
            if not m.any():
                continue
            b = np.dstack([nowe[..., :3], nowe[..., 3]])
            b8 = mat_look.unshade(np.clip(b * 255, 0, 255).round().astype(np.uint8), MAN[ID].get('look')).astype(np.float32)
            k, d = b8[..., 3:] / 255, f.astype(np.float32)
            a = k + d[..., 3:] / 255 * (1 - k)
            c = np.where(a > 0, (b8[..., :3] * k + d[..., :3] * d[..., 3:] / 255 * (1 - k)) / np.maximum(a, 1e-3), d[..., :3])
            g = np.dstack([c, a * 255]).round().clip(0, 255).astype(np.uint8)
            p = np.pad(g, ((h, h), (w, w), (0, 0)))[y0 + h:y0 + 2 * h, x0 + w:x0 + 2 * w]
            if p[..., 3].astype(int).sum() != g[..., 3].astype(int).sum():
                print(f'{n}:{i} piorun nie mieści się w kadrze gry')
            s = (p[..., 3] > 0).astype(np.float32)                           # barwa sąsiadów pod przezroczystością
            q = cv2.GaussianBlur(p[..., :3] * s[..., None], (0, 0), 2) / np.maximum(cv2.GaussianBlur(s, (0, 0), 2), 1e-3)[..., None]
            p[..., :3] = np.where(s[..., None] > 0, p[..., :3], q.clip(0, 255))
            T[box] = p
        for cel in [out] + ([f'{ROOT}/assets/anim/boss/{ID}'] if '--gra' in sys.argv else []):
            Image.fromarray(T).save(f'{cel}/{ID}_{n}.png', optimize=True)
        print(n, 'ok', flush=True)


main()
