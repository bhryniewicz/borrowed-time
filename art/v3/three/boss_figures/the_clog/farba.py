#!/usr/bin/env python3
"""Farba Zatora: bossy/kit/toy.py + twarde wyładowania, krople krwi i rozpad kałuży, wszystko w tej samej siatce komórek.
python3 farba.py <raw> <wyniki> [stan:klatka …]"""
import json, math, os, sys
import cv2, numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, f'{HERE}/../../bossy/kit')
import toy
ART, C = 'boss_fig_the_clog', toy.CELL
INK, BLUE, WHITE, RED, RED_L = [np.array(c, float) for c in ((16, 11, 18), (91, 140, 230), (228, 243, 255), (122, 22, 50), (190, 48, 76))]
HOLES = {('die', 9): .30, ('die', 10): .50, ('die', 11): .66}   # kałuża wsiąka w posadzkę


def bolt(rng, a, b, rough=.17, depth=4):
    p = [np.array(a, float), np.array(b, float)]
    for _ in range(depth):
        n = [p[0]]
        for u, v in zip(p, p[1:]): d = v - u; n += [(u + v) / 2 + np.array([-d[1], d[0]]) * rng.normal(0, rough), v]
        p = n
    return np.array(p)


def stamp(o, mask, col):
    """Maska komórek -> barwa z tuszem dookoła."""
    ring = cv2.dilate(mask.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    for m, c in ((ring & ~mask, INK), (mask, col)):
        big = np.repeat(np.repeat(m, C, 0), C, 1); o[big, :3] = c; o[big, 3] = 255


def arcs(o, p, seed):
    n = int(round(p['arcs'])); h, w = o.shape[0] // C, o.shape[1] // C; q = p['pts']
    if n < 1: return
    rng = np.random.default_rng(seed); core = np.zeros((h, w), np.uint8); hub = np.array(q['hub']); r = 1.6 * 36
    ways = [('pipeR', 'headR'), (None, 'handR'), (None, 'low'), ('pipeL', 'headL'), ('pipeR', 'head'), (None, 'handL')]
    order = [0, 1, 2, 3, 4] if n > 3 else [0, 2, 3] if n > 1 else [int(rng.choice([0, 2, 3]))]
    for k in order[:n + (n > 1)]:
        a, b = ways[k]; b = np.array(q[b])
        if a is None: t = math.atan2(*(b - hub)[::-1]) + rng.normal(0, .3); a = hub + r * np.array([math.cos(t), math.sin(t)])
        else: a = np.array(q[a])
        cv2.polylines(core, [np.round(bolt(rng, a, b + rng.normal(0, 5, 2)) / C).astype(np.int32)], False, 1, 1)
    core = core > 0; wide = core | toy.shift(core, (0, 1), False) | toy.shift(core, (1, 0), False)
    stamp(o, wide, BLUE); big = np.repeat(np.repeat(core, C, 0), C, 1); o[big, :3] = WHITE


def blood(o, p, seed):
    k = p['hurt']
    if k < .3: return
    rng = np.random.default_rng(seed); h, w = o.shape[0] // C, o.shape[1] // C; m, l = np.zeros((h, w), np.uint8), np.zeros((h, w), np.uint8)
    for src, n in (('headL', 4), ('chest', 7)):                                     # łzy krwi od rany na zewnątrz
        c = np.array(p['pts'][src])
        for j in range(n):
            a = -2.6 + 2.2 * (j + rng.uniform(0, .8)) / n; d = rng.uniform(34, 84) * (1.4 - .5 * k); u = np.array([math.cos(a), math.sin(a)])
            q0, q1 = [tuple(int(v) for v in (c + u * d * f + [0, 12 * f * f]) / C) for f in (.45, 1.)]; s = 1 + int(rng.integers(0, 3) * k)
            v = np.array([-u[1], u[0]]) * s; cv2.fillPoly(m, [np.round([q0, q1 + v, q1 - v]).astype(np.int32)], 1)
            cv2.circle(m, q1, s, 1, -1); l[min(h - 1, max(0, q1[1])), min(w - 1, max(0, q1[0]))] = 1
    e = 4; m[:e] = m[-e:] = 0; m[:, :e] = m[:, -e:] = 0
    stamp(o, m > 0, RED); big = np.repeat(np.repeat((l > 0) & (m > 0), C, 0), C, 1); o[big, :3] = RED_L


paint0, HOLE = toy.paint, [0.]
def paint(n, ao, key, mt, z, glow, lit, X, Y, L):
    if HOLE[0]: n = n.copy(); n[..., 3] *= toy.noise(X, Y * 1.6, .42, 3) * .75 + toy.noise(X, Y, .15, 4) * .25 > HOLE[0]
    return paint0(n, cv2.GaussianBlur(ao, (0, 0), 2.2), key, mt, z, glow, lit, X, Y, L)
toy.paint = paint

if __name__ == '__main__':
    raw, out, *only = sys.argv[1:]; os.makedirs(out, exist_ok=True); M = json.load(open(f'{raw}/meta.json')); E = toy.entries()
    for t, i in [(j.split(':')[0], int(j.split(':')[1])) for j in only] or [(t['name'], i) for t in M['tapes'] for i in range(t['frames'])]:
        p = next(x for x in M['tapes'] if x['name'] == t)['info'][i]; HOLE[0] = HOLES.get((t, i), 0.)
        o = toy.frame(HERE, raw, t, i); seed = i * 7 + len(t)
        blood(o, p, seed % 3); arcs(o, p, seed); Image.fromarray(toy.unshade(o, ART, E)).save(f'{out}/{t}_{i:02d}.png'); print(t, i, flush=True)
