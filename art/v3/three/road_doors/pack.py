#!/usr/bin/env python3
# python3 -B pack.py <bufory z render.mjs> [--gra]  → podgląd <bufory>/plansza.png, a z --gra taśmy assets/sprites/v3/cellar/road_doors/
# Farba mat_b2 (../boss_figures/MAT.md): trzy płaskie tony na materiał, pędzel, ciemny kontur między bryłami i grubszy wokół całości.
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '../../../..'))
K = json.load(open(os.path.join(HERE, 'kadry.json')))
S = K['gestosc'] * K['probki']
MATS = ['kamien', 'zelazo', 'okucie', 'czern', 'zar', 'lampa', 'czerwien', 'stopien']
TONY = {
    'kamien': ['#35303f', '#565062', '#7b7486'], 'zelazo': ['#23242f', '#3b3d4d', '#565a6d'],
    'okucie': ['#3c3e4d', '#626679', '#8d92a4'], 'czern': ['#0c0a10', '#0e0c13', '#121018'],
    'zar': ['#2a0f16', '#3d141a', '#4e1a1d'], 'lampa': ['#b8322f', '#e0503f', '#f59a76'],
    'czerwien': ['#4e151c', '#7c2126', '#a33432'], 'stopien': ['#221e29', '#353040', '#4b4556'],
}
PROGI, MIEKKO, KONTUR = (0.42, 0.74), 0.035, np.array([13, 11, 18]) / 255
LINIA, OBRYS = 1.1, 2.0  # px świata


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)]) / 255


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def szum(shape, px, seed):
    n = nd.gaussian_filter(np.random.default_rng(seed).standard_normal(shape), (px * 0.25, px), mode='wrap')
    return n / (np.abs(n).max() + 1e-6)


def farba(raw, kind, i):
    rd = lambda n: np.asarray(Image.open(f'{raw}/{kind}_{i}_{n}.png').convert('RGBA')).astype(float)
    lit, idm, nrm = rd('lit'), rd('idm'), rd('nrm')
    on = idm[..., 3] > 127
    mat = np.where(on, np.round(idm[..., 1] / 20).astype(int), 0)
    num = np.where(on, np.round(idm[..., 0]).astype(int), 0)
    lum = nd.gaussian_filter(lit[..., 0] / 255, 0.9 * S / 2) + 0.10 * szum(on.shape, 5 * S, 3)
    img = np.zeros(on.shape + (3,))
    for m, name in enumerate(MATS, 1):
        a, b, c = map(rgb, TONY[name])
        t1 = smooth(PROGI[0] - MIEKKO, PROGI[0] + MIEKKO, lum)[..., None]
        t2 = smooth(PROGI[1] - MIEKKO, PROGI[1] + MIEKKO, lum)[..., None]
        img = np.where((mat == m)[..., None], (a + (b - a) * t1) * (1 - t2) + c * t2, img)
    edge = np.zeros(on.shape, bool)
    swell = np.isin(mat, [MATS.index('zar') + 1, MATS.index('czern') + 1])
    for ax in (0, 1):
        d = np.diff(num, axis=ax) != 0
        both = swell & np.roll(swell, -1, ax)
        d &= ~(both[:-1] if ax == 0 else both[:, :-1])
        edge |= np.pad(d, ((0, 1), (0, 0)) if ax == 0 else ((0, 0), (0, 1)))
    near = nd.distance_transform_edt(~edge)
    line = 1 - smooth(LINIA * S / 2 - 1, LINIA * S / 2 + 1, near)
    img = img * (1 - line[..., None]) + KONTUR * line[..., None]
    # łuna lampy na sąsiadach
    lamp = nd.gaussian_filter((mat == MATS.index('lampa') + 1).astype(float), 7 * S)
    img += (lamp / (lamp.max() + 1e-6) * 0.30 * (mat != MATS.index('lampa') + 1))[..., None] * np.array([1, 0.28, 0.2])
    far = nd.distance_transform_edt(~on)
    alpha = 1 - smooth(OBRYS * S - 1, OBRYS * S + 1, far)
    img = np.where(on[..., None], img, KONTUR)
    # cień na posadzce: rozmyta sylwetka zsunięta w prawo i w dół, tylko przy stopie
    c = K[kind]
    rows = np.arange(on.shape[0]) / S - c['fy']
    foot = (alpha > 0.5) & (rows[:, None] > -26)
    sh = nd.gaussian_filter(nd.shift(foot.astype(float), (4 * S, 5 * S), order=0), 4.5 * S) * 0.62
    a2 = alpha + sh * (1 - alpha)
    img = (img * alpha[..., None] + np.array([8, 6, 12]) / 255 * (sh * (1 - alpha))[..., None]) / np.maximum(a2, 1e-6)[..., None]
    q = K['probki']
    pre = np.dstack([img * a2[..., None], a2])
    pre = pre.reshape(pre.shape[0] // q, q, pre.shape[1] // q, q, 4).mean((1, 3))
    out = np.dstack([pre[..., :3] / np.maximum(pre[..., 3:], 1e-6), pre[..., 3]])
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA')


def main():
    raw, game = sys.argv[1], '--gra' in sys.argv
    kinds = [k for k in ('top', 'left', 'right', 'bottom') if os.path.exists(f'{raw}/{k}_0_lit.png')]
    n, tapes = len(K['otwarcie']), {}
    for k in kinds:
        fr = [farba(raw, k, i) for i in range(n)]
        t = Image.new('RGBA', (fr[0].width * n, fr[0].height))
        for i, f in enumerate(fr):
            t.paste(f, (i * f.width, 0))
        tapes[k] = t
    board = Image.new('RGBA', (max(t.width for t in tapes.values()), sum(t.height for t in tapes.values())), (58, 54, 70, 255))
    y = 0
    for t in tapes.values():
        board.alpha_composite(t, (0, y)); y += t.height
    board.convert('RGB').save(f'{raw}/plansza.png')
    if game:
        d = f'{ROOT}/assets/sprites/v3/cellar/road_doors'
        os.makedirs(d, exist_ok=True)
        for k, t in tapes.items():
            t.save(f'{d}/road_door_{k}.png', optimize=True)


main()
