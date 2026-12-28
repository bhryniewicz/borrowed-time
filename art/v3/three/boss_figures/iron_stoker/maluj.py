#!/usr/bin/env python3
"""iron_stoker: bufory z render.mjs -> cień i załamania z głębi, farba małych demonów (../../bossy/kit/toy.py), rozpad w popiół ->
klatki i meta.json dla ../../bossy/kit/pack_same.py. python3 maluj.py <raw> <klatki> [taśma:klatka …]"""
import json, os, sys
import cv2, numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f'{HERE}/../../bossy/kit')
import toy

ART, W, H, PX, FEET = 'boss_fig_iron_stoker', 972, 810, 64., (227, 380)        # bufor: 2 px na px taśmy, 64 px na jednostkę
L = json.load(open(f'{HERE}/look_toy.json')); YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)
at = lambda a, dx, dy, far: cv2.remap(a, XX + np.float32(dx), YY + np.float32(dy), cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT, borderValue=far)


def shade(n, z):
    """Załamania (jak AO kitu, 1 = otwarte) i światło z góry-lewej z cieniem rzuconym – z samej głębi."""
    occ = np.zeros((H, W), np.float32)
    for r in (.16, .38, .8):
        for k in range(10):
            a = (k + r * 3) / 10 * 2 * np.pi; dx, dy = np.cos(a) * r, np.sin(a) * r
            d = z - at(z, dx * PX, dy * PX, 99.); l = np.sqrt(r * r + d * d)
            v = (n[..., 0] * dx - n[..., 1] * dy + n[..., 2] * d) / l
            occ += np.clip(v - .12, 0, 1) * np.clip(1.6 - l / r / 2.2, 0, 1)
    S = np.array([-.55, .85, .55]) / np.linalg.norm([-.55, .85, .55]); sh = np.ones((H, W), np.float32)
    bx, by, bz = n[..., 0] * .05, n[..., 1] * .05, n[..., 2] * .05
    for t in np.linspace(.12, 2.4, 20):
        d = z - bz - S[2] * t - at(z, (bx + S[0] * t) * PX, -(by + S[1] * t) * PX, 99.)
        sh = np.where((d > .04) & (d < 1.4), 0, sh)
    return np.clip(1 - occ / 30 * 2.3, 0, 1), np.clip(n @ np.float32(S), 0, 1) * cv2.blur(sh, (5, 5))


def crumble(o, m, i):
    """Śmierć 10–13: żelazo kruszy się od góry w twarde grudki, brzeg żarzy się; stos popiołu (materiał 11) zostaje."""
    t = (i - 9) / 4; h, w = o.shape[0] // 2, o.shape[1] // 2; y, x = np.mgrid[0:h, 0:w].astype(np.float32); c = o[::2, ::2].copy()
    own = (c[..., 3] > 0) & (m != 11); r = np.where(own.any(1))[0]
    if len(r) == 0: return o
    top = r[0]; lv = (y - top) / max(1, FEET[1] / 2 - top) + (toy.noise(x, y, 9, 7) - .5) * .5 + (toy.noise(x, y, 3, 8) - .5) * .25
    e = t * 1.45 - .22 if i < 13 else 9; c[own & (lv < e)] = 0; ramp = [[int(v[k:k + 2], 16) for k in (1, 3, 5)] for v in L['ramp']['fire']]
    for a, b, q in ((0, .035, 3), (.035, .08, 1)): c[own & (lv >= e + a) & (lv < e + b), :3] = ramp[q]
    return np.repeat(np.repeat(c, 2, 0), 2, 1)


def frame(raw, meta, t, i):
    a, b = (np.fromfile(f'{raw}/{t}_{i}_{k}.f32', np.float32).reshape(H, W, 4)[::-1, ::-1].copy() for k in (0, 1))   # odbicie: zwrot w prawo
    a[..., 0] *= -1; mt = np.round(b[..., 0]).astype(int); solid = mt > 0; n = np.dstack([a[..., :3], solid.astype(np.float32)])
    z = np.where(solid, b[..., 1], 30.).astype(np.float32); ao, key = shade(n[..., :3], z); cold = meta['cold']
    P = {**L, 'lift': {str(k): L['lift'].get(str(k), 0) - (.22 * cold if k < 8 else 0) for k in range(1, 12)}}
    lit = [(a[..., 3] * L['power'][0] * (mt < 10), L['light_a']), (b[..., 3] * 1.6, L['heat'])]
    o = toy.paint(n, ao, key, mt, z, b[..., 2], lit, XX / PX - FEET[0] / 32, FEET[1] / 32 - YY / PX, P)
    if t == 'die' and i >= 10: o = crumble(o, mt[2:o.shape[0] * 2:4, 2:o.shape[1] * 2:4], i)
    return np.pad(o, ((0, H // 2 - o.shape[0]), (0, W // 2 - o.shape[1]), (0, 0)))


if __name__ == '__main__':
    raw, out, *only = sys.argv[1:]; os.makedirs(out, exist_ok=True); M = json.load(open(f'{raw}/meta.json')); E = toy.entries(); cv2.setNumThreads(2)
    T = {}
    for k in M: T[k.rsplit('_', 1)[0]] = T.get(k.rsplit('_', 1)[0], 0) + 1
    json.dump({'px': 64, 'tapes': [{'name': t, 'frames': n, 'origin': FEET} for t, n in T.items()]}, open(f'{out}/meta.json', 'w'))
    for t, i in [(j.split(':')[0], int(j.split(':')[1])) for j in only] or [(t, i) for t, n in T.items() for i in range(n)]:
        Image.fromarray(toy.unshade(frame(raw, M[f'{t}_{i}'], t, i), ART, E)).save(f'{out}/{t}_{i:02d}.png')
        g = M[f'{t}_{i}']['grate']; print(t, i, 'ruszt px ekranu', [round((g[k] - FEET[k]) * .785) for k in (0, 1)], flush=True)
