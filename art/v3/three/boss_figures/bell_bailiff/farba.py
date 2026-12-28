#!/usr/bin/env python3
"""Farba figury Komornika: toy.py (../../bossy/kit) + krew trafienia i rozpad w popiół, też z twardych komórek.
python3 farba.py <raw> <wyniki> [taśma:klatka …]"""
import json, os, sys
import cv2, numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f'{HERE}/../../bossy/kit')
import toy
ART, BLOOD, ASH = 'boss_fig_bell_bailiff', 10, 11
ASH_FROM = 7            # klatka śmierci, od której postać się sypie (tak samo w scripts/ui/boss_fx/bell_bailiff.gd)


def drops(X, Y, at, drift, t, n, seed):
    """Maska kropel krwi z punktu `at` (jednostki kitu, 32 px taśmy): lecą w stronę `drift`, spadają na posadzkę."""
    r = np.random.default_rng(seed); m = np.zeros(X.shape, bool)
    for _ in range(n):
        a, v, s = r.normal(drift, .55), r.uniform(.8, 4.2), r.uniform(.07, .19)
        for u, k in ((t, 1.), (t * .86, .8), (t * .73, .55)):
            x, y = at[0] + np.cos(a) * v * u, max(.05, at[1] + np.sin(a) * v * u - 2.4 * u * u); m |= np.hypot(X - x, Y - y) < s * k
    return m


def frame(raw, name, i, L):
    M = json.load(open(f'{raw}/meta.json')); T = next(t for t in M['tapes'] if t['name'] == name); v, S = T['view'], M['px']
    q = M['sample']; W, H = round((v[2] - v[0]) * q), round((v[3] - v[1]) * q); up = S // q   # próbka bryły -> px bufora
    n, m, e = (np.fromfile(f'{raw}/{name}_{i}_{k}.f32', np.float32).reshape(H, W, 4)[::-1].repeat(up, 0).repeat(up, 1) for k in range(3)); W, H = W * up, H * up
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); X, Y = xx / S + v[0], v[3] - yy / S
    mt, z = np.round(m[..., 2]).astype(int), m[..., 3]; body = n[..., 3] > .5; keyz = m[..., 1]

    def put(mask, k, tone, near=True):
        mask = mask if near else mask & ~body
        z[mask & ~body] = 30.; mt[mask] = k; n[mask] = (0, .3, .9, 1); m[mask, 0] = .75; keyz[mask] = np.broadcast_to(tone, X.shape)[mask]; e[mask] = 0

    shine = .35 + .5 * toy.noise(X, Y, .30, 12)
    if name == 'hit': put(drops(X, Y, (-.6, 6.3), 2.6, (.3, .55, .8, 1.05)[i], (13, 16, 13, 7)[i], 11), BLOOD, shine)
    if name == 'die':
        if i >= 4:                                                                # kałuża pod ciałem, za nim
            g = min(1., (i - 3) / 3) * (1 if i < 10 else .8); w = np.hypot((X - .2) / (3.7 * g), (Y - .02) / (.42 * g))
            put((w + (toy.noise(X, Y * 3, .5, 71) - .5) * .5 < 1) & (Y > -.44), BLOOD, .15 + .3 * toy.noise(X, Y * 3, .7, 73), False); body = n[..., 3] > .5
        if i <= 6: put(drops(X, Y, (-.3, 6.3 - .6 * i), 1.9, .3 + .14 * i, 17 if i < 5 else 10, 23), BLOOD, shine)
        if i >= ASH_FROM:
            g = (i - ASH_FROM + 1) / 5; own = body & (mt != BLOOD); f = toy.noise(X, Y, .62, 91) * .55 + toy.noise(X, Y, .22, 92) * .25 + .55 * (1 - np.clip(Y / 5, 0, 1))
            cut = g * 1.45 - .08; gone = own & (f < cut); rim = own & ~gone & (f < cut + .17)
            n[gone] = 0; mt[gone] = 0; z[gone] = 30.; mt[rim] = ASH
            r = np.random.default_rng(5)                                           # płatki lecą w górę
            fl = np.zeros(X.shape, bool)
            for _ in range(95):
                x, y, s, t0 = r.normal(.3, 1.9), r.uniform(.6, 5.), r.uniform(.07, .17), r.uniform(0, .75); d = g - t0
                if 0 <= d < .55: fl |= np.maximum(abs(X - x - d * 1.6 - .25 * np.sin(x * 5 + g * 5)), abs(Y - y - d * 5.5)) < s * (1.15 - d)
            put(fl & ~body, ASH, .55)
            h = .95 * g * np.exp(-((X - .5) / 1.9) ** 2) * (.75 + .5 * toy.noise(X, Y * 0, .45, 33)) - .10 * (abs(X - .5) > 3.1)   # kopczyk popiołu
            heap = (Y < h) & (Y > -.12) & (abs(X - .5) < 3.2); put(heap, ASH, np.clip(.25 + .8 * Y / np.maximum(h, .1), 0, 1) * .8 + .2 * toy.noise(X, Y, .25, 8))
    lit = [(e[..., 0] * L['power'][0], L['light_a'])]
    return toy.paint(n, m[..., 0], keyz, mt, z, e[..., 2], lit, X, Y, L)


if __name__ == '__main__':
    raw, out, *only = sys.argv[1:]; os.makedirs(out, exist_ok=True); L = json.load(open(f'{HERE}/look_toy.json')); E = toy.entries()
    tapes = json.load(open(f'{raw}/meta.json'))['tapes']
    for t, i in [(j.split(':')[0], int(j.split(':')[1])) for j in only] or [(t['name'], i) for t in tapes for i in range(t['frames'])]:
        Image.fromarray(toy.unshade(frame(raw, t, i, L), ART, E)).save(f'{out}/{t}_{i:02d}.png'); print(t, i, flush=True)
