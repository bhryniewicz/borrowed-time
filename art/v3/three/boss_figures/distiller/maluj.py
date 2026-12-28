#!/usr/bin/env python3
"""Farba „jak małe demony” (../../bossy/kit/toy.py) na bufory z render.py + twarde okruchy: opar ciosu, krew, płyn, szkło,
rozpad w popiół. python3 maluj.py <raw> <klatki> [taśma | taśma:klatka …]"""
import json, math, sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / 'bossy/kit'))
import toy  # noqa: E402

ART, U, GLASS = 'boss_fig_distiller', 41, 5
COUNT = {'idle': 8, 'walk': 16, 'attack': 9, 'hit': 4, 'die': 12}
L = json.loads((HERE / 'look_toy.json').read_text())
RGB = lambda s: np.array([int(s[i:i + 2], 16) for i in (1, 3, 5)], np.float32)  # noqa: E731
RAMP = {k: np.array([RGB(c) for c in v]) for k, v in L['ramp'].items()}
INK = RGB(L['ink'])


def load(raw, t, i):
    b = np.load(Path(raw) / f'{t}_{i}.npz')['b'].astype(np.float32)
    v = next(x for x in json.loads((Path(raw) / 'meta.json').read_text())['tapes'] if x['name'] == t)['view']
    return b, v


def put(o, mask, col):
    o[mask, :3] = col[mask] if col.ndim == 3 else col; o[mask, 3] = 255


def lump(o, field, ramp, tone, ink=True, under=False):
    """Twarda bryłka: field > 0 = środek, `tone` 0–1 wybiera barwę rampy, obrys tuszem."""
    s = field > 0
    if under: s &= o[..., 3] < 128
    col = ramp[np.clip((tone * len(ramp)).astype(int), 0, len(ramp) - 1)]; put(o, s, col)
    if ink:
        e = cv2.erode(s.astype(np.uint8), np.ones((3, 3), np.uint8), borderValue=0) == 0
        put(o, s & e & ~(tone > .78), INK)


def drops(o, pts, ramp, C, R):
    for x, y, r, vx, vy in pts:
        n = max(1e-3, math.hypot(vx, vy)); ax, ay = vx / n, vy / n; dx, dy = C - x, R - y; a = dx * ax + dy * ay; b = -dx * ay + dy * ax
        s = np.where(a > 0, np.hypot(a, b) - r, np.hypot(a * .42, b) - r * np.clip(1 + a / (r * 4), .3, 1)); s = s < .4
        if s.any(): put(o, s, ramp[2]); put(o, s & (b < -r * .1) & (a > -r * 2), ramp[3])


def effects(o, t, i, C, R, X, Y, pose):
    n, f = toy.noise(X, Y, .5, 21), toy.noise(X, Y, .17, 22); cx = lambda x: (x - X[0, 0]) * U / 2; cy = lambda y: (Y[0, 0] - y) * U / 2  # noqa: E731
    G, B = RAMP['green'], RAMP['blood']
    if t == 'attack' and i >= 3:  # opar ciosu: kłęby z twardych płatów, na końcu rwą się na strzępy
        tip = pose['L'][3]; q = {3: .5, 4: 1., 5: 1.1, 6: 1., 7: .8, 8: .5}[i]
        puffs = [(tip[0], tip[1] - .2, .55)] if i == 3 else [(4.5, 2.7 + .12 * i, 1.25), (5.2, 2.2 + .14 * i, .8), (4.0, 3.9 + .12 * i, .85), (5.3, 3.5 + .16 * i, .8), (4.2, 1.6 + .1 * i, .8)]
        d = np.max([1 - np.hypot(X - x, (Y - y) * 1.1) / (r * q) for x, y, r in puffs], 0) + (n - .5) * .9 + (f - .5) * .35
        d -= {7: .15, 8: .3}.get(i, 0) + (f < {6: .25, 7: .42, 8: .5}.get(i, 0)) * 1.
        lump(o, d, G[:4], np.clip(.12 + d * .55 + .16 * (Y - 3) * (i > 3) + (n - .5) * .7 + (f - .5) * .3, 0, .77), under=i > 3)
        if i == 4:  # łuk po dłoni
            s = np.linspace(0, 1, 160)
            for k, x, y in zip(s, -2.4 + 6.4 * s, 9.2 + .7 * np.sin(s * 3) - 4.6 * s ** 2.2):
                m = np.hypot(X - x, Y - y) < .05 + .17 * k ** 1.3
                if k > .25: put(o, m & (o[..., 3] < 128), G[4] if k > .6 else G[3])
    if t == 'hit' and i < 3:
        r = np.random.default_rng(5); pts = []
        for _ in range(20):
            a, v = r.uniform(-2.5, .4), r.uniform(1.4, 4.4); s = .14 + .2 * i
            pts.append((cx(.9 + math.cos(a) * v * s * 1.7), cy(5.3 - math.sin(a) * v * s * 1.4 - 5.5 * s * s), r.uniform(1.4, 3.4) * (1 - .2 * i), math.cos(a) * v, math.sin(a) * v + 9 * s))
        drops(o, pts, RAMP['red'], C, R)
    if t == 'die' and i >= 4:
        q = {4: .5, 5: .78, 6: .95}.get(i, 1.) * (1 - .1 * max(0, i - 9)); e = 1 - np.hypot((X - .5) / (4.6 * q), (Y + .1) / (.55 * q + .06)) + (n - .5) * .35
        e -= (f < {10: .3, 11: .5}.get(i, 0)) * 2.; lump(o, e, G[:4], np.clip(.2 + .5 * n + .5 * (f - .3), 0, .76), under=True)
        r = np.random.default_rng(9); s = (i - 3) * .16
        if i <= 7:
            pts = []
            for _ in range(46):
                a, v = r.uniform(.1, 3.04), r.uniform(1.5, 7); y = 3.8 + math.sin(a) * v * s - 13 * s * s
                if y > -.1: pts.append((cx(.6 + math.cos(a) * v * s * 1.3), cy(y), r.uniform(1.1, 2.5), math.cos(a) * v, 26 * s - math.sin(a) * v))
            drops(o, pts, G, C, R)
        for _ in range(15):  # odłamki szkła, leżą do końca
            a, v, z = r.uniform(0, math.tau), r.uniform(1.5, 6), r.uniform(4, 8); s2 = min(s, .75)
            x, y = cx(.6 + math.cos(a) * v * s2 * 1.4), cy(max(-.1 + .3 * r.random(), 3.9 + math.sin(a) * v * s2 * .9 - 12 * s2 * s2)); b = r.uniform(0, 6) + min(i, 7)
            if i >= 10 and r.random() < .5: continue
            p = np.array([[x + math.cos(b + w) * z * k, y + math.sin(b + w) * z * k] for w, k in ((0, 1.1), (2.3, .6), (3.6, .9))]); m = np.zeros(X.shape, np.uint8); cv2.fillPoly(m, [np.round(p).astype(np.int32)], 1)
            put(o, cv2.dilate(m, np.ones((3, 3), np.uint8)) > 0, INK); put(o, m > 0, np.float32([190, 226, 204])); put(o, (m > 0) & (R > y), np.float32([110, 160, 138]))


def dissolve(o, i, X, Y):
    """Sterta rozpada się od góry w popiół: twardy próg szumu, resztki lecą w górę jako okruchy."""
    if i < 8: return
    n, f = toy.noise(X, Y, .42, 31), toy.noise(X, Y, .13, 32); q = {8: .22, 9: .4, 10: .56, 11: .74}[i]; e = n * .6 + f * .4 + .3 - .13 * np.clip(Y, 0, 3)
    s = o[..., 3] > 128; o[s & (e < q), 3] = 0; put(o, s & (e >= q) & (e < q + .035), RAMP['cape'][3])
    r = np.random.default_rng(12)
    for _ in range(46):
        x, y, z = r.uniform(-3.4, 3.8), r.uniform(.2, 2.) + (i - 7) * r.uniform(.25, .75), r.uniform(.03, .1) * (1.25 - .15 * (i - 7)); put(o, np.maximum(abs(X - x), abs(Y - y)) < z, RAMP['robe'][r.integers(1, 5)])


def screen(raw, t, i):
    """Klatka w barwach EKRANU, 1 px = komórka, i dane do mapy szkła (krycie, punkt na szkle)."""
    b, v = load(raw, t, i); up = lambda a: np.repeat(np.repeat(a, 2, 0), 2, 1); n, m, e = (up(x) for x in b); h, w = m.shape[:2]  # noqa: E731
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); mt = np.round(m[..., 2]).astype(int); gl = mt == GLASS; p = next(x for x in json.loads((Path(raw) / 'meta.json').read_text())['tapes'] if x['name'] == t)['info'][i]
    # szkło w pliku: ciemne, z odrobiną płynu; pełne napełnienie kładzie gra
    gx, gy = e[..., 2] * 2 - 1, e[..., 3] * 2 - 1; own = np.where(gy < -.25, .7, .35) - .3 * (np.hypot(gx, gy) > .86) + .5 * (np.hypot((gx + .4) * .8, gy - .55) < .17)
    glow = np.where(gl, own, e[..., 2]); K = dict(L); lit = [(e[..., 0] * L['power'][0] * min(1.4, p['glass'][2]) * (p['glass'][3] < .99), L['light_a'])]
    o = toy.paint(n, m[..., 0], m[..., 1], mt, m[..., 3], glow, lit, xx / 82 + v[0], v[3] - yy / 82, K)[::2, ::2].copy()
    H, W = o.shape[:2]; R, C = np.mgrid[0:H, 0:W].astype(np.float32); X, Y = (C + .5) * 2 / U + v[0], v[3] - (R + .5) * 2 / U
    if t == 'die': dissolve(o, i, X, Y)
    effects(o, t, i, C, R, X, Y, p)
    return o, b, v


if __name__ == '__main__':
    raw, out, *pick = sys.argv[1:]; Path(out).mkdir(parents=True, exist_ok=True); E = toy.entries()
    M = json.loads((Path(raw) / 'meta.json').read_text()); M['px'] = 2 * U; (Path(out) / 'meta.json').write_text(json.dumps(M))  # pack_same liczy 2 px bufora na px taśmy
    for a in pick or COUNT:
        t, _, k = a.partition(':')
        for i in [int(k)] if k else range(COUNT[t]):
            if (Path(raw) / f'{t}_{i}.npz').exists():
                o = screen(raw, t, i)[0]; Image.fromarray(toy.unshade(np.repeat(np.repeat(o, 2, 0), 2, 1), ART, E)).save(f'{out}/{t}_{i:02d}.png')
