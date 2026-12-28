#!/usr/bin/env python3
"""Render fx.mjs → malowane grafiki umiejętności bossa 8 (2× rozmiaru na ekranie). python3 fx.py <raw> <repo>"""
import sys, os, numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'kit'))
from paint import brush, noise, gb, ss
raw, repo = sys.argv[1:]
OUT = f'{repo}/assets/sprites/v3/cellar'


def load(n, w):
    a = np.asarray(Image.open(f'{raw}/{n}.png').convert('RGBA')).astype(np.float32) / 255
    h = round(a.shape[0] * w / a.shape[1]); a[..., :3] *= a[..., 3:]
    return cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)


def save(n, p):
    al = np.clip(p[..., 3:], 0, 1); rgb = np.clip(p[..., :3] / np.maximum(al, .01), 0, 1)
    Image.fromarray((np.dstack([rgb, al]) * 255).round().astype(np.uint8)).save(f'{OUT}/{n}.png'); print(n, p.shape[1::-1])


def paint(p, seed, det=.35, ink=.8):
    """Pędzel na 2× i ciemny kontur jak na postaci."""
    p = cv2.resize(p, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); h, w = p.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); X, Y = xx / 60, yy / 60
    nz = noise(X, Y, 1.1, seed); p[..., :3] *= (.72 + .56 * nz)[..., None]
    q = cv2.remap(p, xx + (noise(X, Y, .5, seed + 1) - .5) * 8, yy + (noise(X, Y, .5, seed + 2) - .5) * 8, cv2.INTER_LINEAR)
    s = brush(np.clip(q, 0, 1).astype(np.float32), X, Y, seed); s = s * (1 - det) + q * det
    halo = np.clip(gb(s[..., 3], 5) * 2.2, 0, 1) * ink; k = np.array([.055, .04, .075], np.float32)
    o = np.dstack([np.broadcast_to(k, (h, w, 3)) * halo[..., None], halo]) * (1 - s[..., 3:]) + s
    return cv2.resize(o.astype(np.float32), (w // 2, h // 2), interpolation=cv2.INTER_AREA)


sp = load('spike', 116); sp = cv2.copyMakeBorder(sp, 6, 6, 6, 6, cv2.BORDER_CONSTANT)
sp[..., :3] = np.clip(sp[..., :3] * 1.25, 0, 1)
h = sp.shape[0]; yy = np.arange(h)[:, None] / h
wet = ss(.62, .80, yy + (noise(*np.meshgrid(np.arange(sp.shape[1]) / 9, np.arange(h) / 40), 1., 5) - .5) * .25)   # krew na ostrzu
red = np.array([.62, .05, .07], np.float32); lum = sp[..., :3].max(2, keepdims=True)
sp[..., :3] = sp[..., :3] * (1 - wet[..., None] * .75) + red * (.35 + 1.1 * lum) * sp[..., 3:] * wet[..., None] * .75
save('boss_fx_turned_back_spike', paint(sp, 3))

r = load('ring', 400); r = cv2.resize(r, (400, 200), interpolation=cv2.INTER_AREA)
save('boss_fx_turned_back_ring', paint(r, 9, .5, .55))

# pęknięcia posadzki pod kolcem: promieniste, z żarem na dnie
W, H = 420, 210; S = 2; m = np.zeros((H * S, W * S), np.float32); g = np.random.default_rng(8)
for i in range(15):
    a = i / 15 * 6.283 + g.uniform(-.2, .2); L = g.uniform(.45, .98); p = np.array([W, H], float); n = 9
    for k in range(n):
        a2 = a + g.uniform(-.55, .55); d = L * W / n * .95; q = p + [np.cos(a2) * d, np.sin(a2) * d * .5]
        cv2.line(m, tuple(int(v) for v in p), tuple(int(v) for v in q), 1., max(1, int(15 * (1 - k / n) ** 1.4)), cv2.LINE_AA)
        if k in (3, 5) and i % 2:
            b = q + [np.cos(a2 + .9) * d * 1.3, np.sin(a2 + .9) * d * .65]; cv2.line(m, tuple(int(v) for v in q), tuple(int(v) for v in b), 1., 3, cv2.LINE_AA)
        p = q
cv2.ellipse(m, (W, H), (52, 26), 0, 0, 360, 1., -1, cv2.LINE_AA); m = cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); d = np.hypot((xx - W / 2) / W * 2, (yy - H / 2) / H * 2)
core = gb(m, 1.2) * ss(.85, .1, d) * (.25 + .75 * ss(.02, .3, d)); glow = gb(m, 9) * ss(1., .2, d) * .75
p = np.zeros((H, W, 4), np.float32); p[..., 3] = np.clip(m * .95, 0, 1); p[..., :3] = np.array([.06, .04, .07]) * p[..., 3:]
p[..., :3] += np.array([.95, .20, .14]) * (core * .8)[..., None] + np.array([.62, .06, .08]) * (glow * (1 - core * .5))[..., None]; p[..., 3] = np.maximum(p[..., 3], glow * .7)
save('boss_fx_turned_back_crack', p)

# gruz przed kolcem: zasłania miejsce, w którym ostrze wchodzi w posadzkę
W, H = 180, 84; p = np.zeros((H * 2, W * 2, 4), np.float32)
for i in range(26):
    t = g.uniform(-1, 1); x = W + t * W * .8; y = H * (1.25 + .45 * (1 - t * t) * g.uniform(-.7, 1)); r0 = g.uniform(10, 27) * (1.15 - .7 * abs(t))
    n = g.integers(5, 8); an = np.sort(g.uniform(0, 6.283, n)); pts = np.stack([x + np.cos(an) * r0 * 1.25, y + np.sin(an) * r0 * .8], 1)
    c0 = np.array([.27, .23, .31]) * g.uniform(.7, 1.15); cv2.fillConvexPoly(p, cv2.convexHull(pts.astype(np.int32)), (*c0, 1.), cv2.LINE_AA)
    top = pts * [.8, .55] + [x * .2 - 2, y * .45 - r0 * .22]; cv2.fillConvexPoly(p, cv2.convexHull(top.astype(np.int32)), (*(c0 * 1.75), 1.), cv2.LINE_AA)
    if t > .1: cv2.line(p, (int(x + r0), int(y - r0 * .4)), (int(x + r0 * .9), int(y + r0 * .5)), (.6, .09, .12, 1.), 3, cv2.LINE_AA)
p = cv2.resize(p, (W, H), interpolation=cv2.INTER_AREA); p[..., :3] *= p[..., 3:]
save('boss_fx_turned_back_rubble', paint(p, 21, .4, .7))
