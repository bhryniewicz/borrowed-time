#!/usr/bin/env python3
"""Raw 4x -> pliki gry (x2): malarskie wygladzenie, tusz, stany. python3 pack.py <raw> <wyjscie> <fragment.json>"""
import json, sys
import cv2
import numpy as np
from PIL import Image
RAW, OUT, FRAG = sys.argv[1:4]
SS = 4
INK = np.array([.045, .040, .050], np.float32)
BONE = np.array([.953, .847, .847], np.float32)
WARM = np.array([.937, .24, .14], np.float32)
G = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)


def load(n):
    a = np.asarray(Image.open(f'{RAW}/{n}.png').convert('RGBA')).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    return a


def kuwahara(a, r):  # pociagniecie pedzla: srednia najspokojniejszej cwiartki
    g = a[..., :3].mean(-1); f = lambda c: cv2.blur(c, (r + 1, r + 1)); best = bv = None
    m0, v0 = f(a), f(g * g) - f(g) ** 2; o = (r + 1) // 2
    for dy in (-o, o):
        for dx in (-o, o):
            m, v = np.roll(m0, (dy, dx), (0, 1)), np.roll(v0, (dy, dx), (0, 1))
            if best is None: best, bv = m, v
            else: k = v < bv; best = np.where(k[..., None], m, best); bv = np.minimum(v, bv)
    return best


def fbm(h, w, s, seed):
    r = np.random.RandomState(seed); o = np.zeros((h, w), np.float32)
    for i in range(4):
        k = 2 ** i; g = r.rand(int(h / s * k) + 3, int(w / s * k) + 3).astype(np.float32)
        o += .5 ** (i + 1) * cv2.resize(g, (w, h), interpolation=cv2.INTER_CUBIC)
    return o / .94


def paint(n, seed=1, noise=True):
    a, i = load(n + '_col'), load(n + '_id')
    a = kuwahara(kuwahara(a, 6), 4); al = a[..., 3:]
    c = np.clip(a[..., :3] / np.maximum(al, 1e-3), 0, 1)
    l = c @ np.array([.3, .59, .11], np.float32)
    # 6 miekkich tonow jak w ikonach zakladek: polowa plaska, polowa ciagla
    q = l ** .8 * 6; q = (np.floor(q) + np.clip((q - np.floor(q) - .5) * 4 + .5, 0, 1)) / 6
    t = (.35 * l + .65 * q ** 1.25); c = c * (t / np.maximum(l, .02))[..., None]
    if noise:
        f = fbm(*l.shape, 60, seed) - .5; c *= (1 + .5 * f)[..., None]
        c += (np.clip(f - .13, 0, 1) * .5 * np.clip(l - .2, 0, .4))[..., None] * np.array([1.0, .62, .58], np.float32)
    # tusz: granice bryl + faldy
    d = np.zeros(l.shape, np.float32)
    for ax in (0, 1): d = np.maximum(d, np.abs(np.roll(i, 1, ax) - np.roll(i, -1, ax)).max(-1))
    e = cv2.dilate((d > .02).astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    c = c * (1 - .80 * np.clip(G(e, 1.0), 0, 1))[..., None]
    c = np.clip(c, 0, 1); hard = (al[..., 0] > .5).astype(np.float32)
    rim = lambda px: np.clip(G(cv2.dilate(hard, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * px + 1,) * 2)), 1.6), 0, 1)
    k = rim(10); al2 = al[..., 0] * hard + (1 - hard) * 0; rgb = c * al2[..., None] + INK * (k * (1 - al2))[..., None]
    return np.concatenate([rgb, (al2 + k * (1 - al2))[..., None]], -1).astype(np.float32)


def grade(a, gam=1., sat=1., gain=1., lift=(0, 0, 0)):
    al = a[..., 3:]; c = np.clip(a[..., :3] / np.maximum(al, 1e-4), 0, 1) ** gam * gain
    l = (c @ np.array([.3, .59, .11], np.float32))[..., None]; c = l + (c - l) * sat
    return np.concatenate([np.clip(c + np.array(lift) * (1 - l), 0, 1) * al, al], -1).astype(np.float32)


def small(a, s=SS): return cv2.resize(a, (a.shape[1] // s, a.shape[0] // s), interpolation=cv2.INTER_AREA)


def save(a, n):
    al = a[..., 3:]; b = np.concatenate([a[..., :3] / np.maximum(al, 1e-4), al], -1)
    b = (np.clip(b, 0, 1) * 255 + .5).astype(np.uint8); b[b[..., 3] < 2] = 0
    Image.fromarray(b).save(f'{OUT}/{n}.png', optimize=True); return b.shape[1], b.shape[0]


def halo(a, w, blur, amt):  # kosciana obwodka + zar; do krawedzi pliku gasnie
    al = a[..., 3]; h, wd = al.shape
    r = np.clip(G(cv2.dilate((al > .5).astype(np.float32), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * w + 1,) * 2)), 1.8), 0, 1)
    y, x = np.mgrid[0:h, 0:wd]; f = np.clip(np.minimum.reduce([x, wd - 1 - x, y, h - 1 - y]) / (blur * 1.4), 0, 1)
    g = np.clip(G(r, blur) * 1.15, 0, 1) * f * amt * (1 - r); r = r * np.clip(f * 6, 0, 1)
    return np.concatenate([a[..., :3] + (WARM * g[..., None] + BONE * r[..., None]) * (1 - al)[..., None], (al + (g + r) * (1 - al))[..., None]], -1).astype(np.float32)


def tick(a, cx, cy, R):  # stempel "zalatwione" jak w route_event_done
    h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); X, Y = (x / SS - cx) / R, (y / SS - cy) / R; u = R * SS / 2
    def seg(ax, ay, bx, by):
        t = np.clip(((X - ax) * (bx - ax) + (Y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1); return np.hypot(X - ax - (bx - ax) * t, Y - ay - (by - ay) * t)
    s = lambda d: np.clip(.5 - d * u, 0, 1)[..., None]; r = np.hypot(X, Y)
    for m, c in ((s(r - 1.12), INK), (s(r - 1), np.array([.43, .09, .10])), (s(np.abs(r - .87) - .065), BONE * .9), (s(np.minimum(seg(-.42, .02, -.12, .34), seg(-.12, .34, .46, -.34)) - .125), BONE)):
        a = a * (1 - m) + np.concatenate([np.broadcast_to(c, a.shape[:2] + (3,)), np.ones(a.shape[:2] + (1,))], -1) * m
    return a.astype(np.float32)


TICK = {'battle': (118, 126), 'mini_boss': (118, 128), 'shop': (118, 126), 'boss': (124, 142)}
files = []


def put(name, a, anchor, **kw):
    s = save(a, name); files.append({'id': name, 'file': f'assets/sprites/v3/roj/{name}.png', 'size': list(s), 'anchor': list(anchor), 'display_scale': .5, 'filter': 'linear', **kw}); print(name, s)


for k, (n, pos) in enumerate(TICK.items()):
    a = paint(n, k + 3)
    put(f'route_nodes_a_{n}_done', small(tick(grade(a, 1.05, .20, .70), *pos, 21)), (80, 20))
    put(f'route_nodes_a_{n}_current', small(halo(grade(a, .92, 1.06, 1.10), 12, 26, .85)), (80, 20))
    put(f'route_nodes_a_{n}_next', small(grade(a, 1.0, .95, .94)), (80, 20))
    put(f'route_nodes_a_{n}_locked', small(grade(a, 1.0, .14, .46, (.055, .050, .075))), (80, 20))
a = small(paint('link', noise=False))[:, 64:128]
put('route_nodes_a_link', grade(a, 1.05, .8, .62), (0, 12), tile='x')
put('route_nodes_a_link_done', grade(a, .95, 1., 1.05), (0, 12), tile='x')
put('route_nodes_a_cap_l', small(paint('cap_l', 11)), (96, 20))
put('route_nodes_a_cap_r', small(paint('cap_r', 12)), (0, 20))
a = paint('here', 13); put('route_nodes_a_here', small(halo(a, 0, 14, .55)), (48, 24))
json.dump({'route_nodes_a': {'note': 'kotwica = punkt na osi liny, w px pliku; w grze skala 0.5, filtr liniowy', 'files': files}}, open(FRAG, 'w'), indent=1, ensure_ascii=False)
