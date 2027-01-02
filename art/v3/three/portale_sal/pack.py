#!/usr/bin/env python3
# python3 -B pack.py <bufory z render.mjs> [--gra]  → podgląd <bufory>/plansza.png; --gra = assets/sprites/v3/cellar/road_portals/
# Plik portalu = trzy pola obok siebie: 0 kamień (farba mat_b2), 1 współrzędne mgły (R, G) i odległość od brzegu otworu (B),
# 2 maska mgły (R), światło mgły na kamieniu (G), łuna na posadzce (B). Mgłę i barwę daje shaders/road_portal.gdshader.
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '../../../..'))
K = json.load(open(os.path.join(HERE, 'kadry.json')))
Q = K['probki']
S = K['gestosc'] * Q
MATS = ['kamien', 'jasny', 'stopien', 'mgla']
TONY = {'kamien': ['#35303f', '#565062', '#7b7486'], 'jasny': ['#3d3848', '#625b6e', '#8a8294'],
        'stopien': ['#221e29', '#353040', '#4b4556'], 'mgla': ['#0c0a10', '#0e0c13', '#121018']}
PROGI, MIEKKO, KONTUR = (0.42, 0.74), 0.035, np.array([13, 11, 18]) / 255
LINIA, OBRYS, BRZEG = 1.1, 2.0, 32.0  # px świata; BRZEG = odległość od brzegu, przy której B dochodzi do 1


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def szum(shape, px, seed):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(shape), (px * 0.25, px), mode='wrap')
    return n / (np.abs(n).max() + 1e-6)


def mniej(a):
    return a.reshape(a.shape[0] // Q, Q, a.shape[1] // Q, Q, -1).mean((1, 3))


def farba(raw, kind):
    rd = lambda n: np.asarray(Image.open(f'{raw}/{kind}_{n}.png').convert('RGBA')).astype(float)
    lit, idm, uvm, bl = rd('lit'), rd('idm'), rd('uvm'), rd('blask')
    on = idm[..., 3] > 127
    mat = np.where(on, np.round(idm[..., 1] / 20).astype(int), 0)
    num = np.where(on, np.round(idm[..., 0]).astype(int), 0)
    mgla = mat == MATS.index('mgla') + 1
    lum = nd.gaussian_filter(lit[..., 0] / 255, 0.9 * S / 2) + 0.10 * szum(on.shape, 5 * S, 3)
    img = np.zeros(on.shape + (3,))
    for m, name in enumerate(MATS, 1):
        a, b, c = map(rgb, TONY[name])
        t1 = smooth(PROGI[0] - MIEKKO, PROGI[0] + MIEKKO, lum)[..., None]
        t2 = smooth(PROGI[1] - MIEKKO, PROGI[1] + MIEKKO, lum)[..., None]
        img = np.where((mat == m)[..., None], (a + (b - a) * t1) * (1 - t2) + c * t2, img)
    edge = np.zeros(on.shape, bool)
    for ax in (0, 1):
        d = np.diff(num, axis=ax) != 0
        edge |= np.pad(d, ((0, 1), (0, 0)) if ax == 0 else ((0, 0), (0, 1)))
    line = 1 - smooth(LINIA * S / 2 - 1, LINIA * S / 2 + 1, nd.distance_transform_edt(~edge))
    img = img * (1 - line[..., None]) + KONTUR * line[..., None]
    alpha = 1 - smooth(OBRYS * S - 1, OBRYS * S + 1, nd.distance_transform_edt(~on))
    img = np.where(on[..., None], img, KONTUR)
    c = K[kind]
    rows = np.arange(on.shape[0]) / S - c['fy']
    foot = (alpha > 0.5) & (rows[:, None] > -26)
    sh = nd.gaussian_filter(nd.shift(foot.astype(float), (4 * S, 5 * S), order=0), 4.5 * S) * 0.62
    a2 = alpha + sh * (1 - alpha)
    img = (img * alpha[..., None] + np.array([8, 6, 12]) / 255 * (sh * (1 - alpha))[..., None]) / np.maximum(a2, 1e-6)[..., None]
    pre = mniej(np.dstack([img * a2[..., None], a2]))
    stone = np.dstack([pre[..., :3] / np.maximum(pre[..., 3:], 1e-6), pre[..., 3]])
    # współrzędne: poza płaszczyzną wartość najbliższego piksela, żeby filtr liniowy nie ciągnął zera
    near = nd.distance_transform_edt(uvm[..., 3] < 127, return_distances=False, return_indices=True)
    uv = uvm[..., :2][near[0], near[1]] / 255
    dist = np.clip(nd.distance_transform_edt(mgla) / S / BRZEG, 0, 1)
    data = mniej(np.dstack([uv, dist]))
    light = np.clip(nd.gaussian_filter(bl[..., 0] / 255, 1.2 * S) * (on & ~mgla), 0, 1) * (1 - 0.75 * line)
    m = mgla.astype(float)
    wide = nd.gaussian_filter(m, 11 * S)
    low = nd.gaussian_filter(nd.shift(m * (rows[:, None] > -34), (24 * S, 0), order=0), (6 * S, 11 * S)) if kind != 'bottom' else wide * 0.8
    halo = np.clip(1.5 * wide + 1.6 * low, 0, 1) * (1 - alpha)
    # łuna gaśnie przed brzegiem kadru
    h, w = on.shape
    yy, xx = np.mgrid[0:h, 0:w]
    halo *= smooth(0, 16 * S, np.minimum.reduce([yy, xx, h - 1 - yy, w - 1 - xx]))
    aux = mniej(np.dstack([m * (1 - line * 0.6), light, halo]))
    one = np.ones(data.shape[:2] + (1,))
    tape = np.hstack([stone, np.dstack([data, one]), np.dstack([aux, one])])
    return Image.fromarray((np.clip(tape, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA')


def main():
    raw = sys.argv[1]
    tapes = {k: farba(raw, k) for k in ('top', 'left', 'right', 'bottom') if os.path.exists(f'{raw}/{k}_lit.png')}
    board = Image.new('RGBA', (max(t.width for t in tapes.values()), sum(t.height for t in tapes.values())), (58, 54, 70, 255))
    y = 0
    for t in tapes.values():
        board.alpha_composite(t, (0, y))
        y += t.height
    board.convert('RGB').save(f'{raw}/plansza.png')
    if '--gra' in sys.argv:
        d = f'{ROOT}/assets/sprites/v3/cellar/road_portals'
        os.makedirs(d, exist_ok=True)
        for k, t in tapes.items():
            t.save(f'{d}/road_portal_{k}.png', optimize=True)
            n, c = t.width // 3, K[k]
            a = np.asarray(t)[:, :n, 3] > 200
            ys, xs = np.nonzero(a)
            g = K['gestosc']
            print(k, 'size', [n, t.height], 'anchor', [c['fx'] * g, c['fy'] * g], 'box',
                  [int(xs.min() / g - c['fx']), int(ys.min() / g - c['fy']), int(np.ptp(xs) / g) + 1, int(np.ptp(ys) / g) + 1])


main()
