#!/usr/bin/env python3
"""Taśma płomienia: klatki 0–3 zapalenie, 4–11 pętla drgania. python3 tape.py <katalog wyniku>"""
import sys
import cv2, numpy as np
FW, FH, N, IGN, BASE = 200, 240, 12, 4, .845          # klatka, liczba, ile klatek zapala, wysokość knota w klatce (ułamek FH)
C = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)
BONE, ROSE, ALARM, BLOOD, SCAB = C('#f3d8d8'), C('#e58a82'), C('#ef1a1a'), C('#ac1717'), C('#6e1719')     # róż = mieszanka bone + alarm
step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def noise(u, v, seed):                                 # gładki szum o okresie 8 w v (pętla)
    g = np.random.default_rng(seed).random((8, 64)).astype(np.float32); iu, iv = np.floor(u).astype(int), np.floor(v).astype(int); a, b = step(0, 1, u - iu), step(0, 1, v - iv)
    q = lambda i, j: g[j % 8, i % 64]; return (q(iu, iv) * (1 - a) + q(iu + 1, iv) * a) * (1 - b) + (q(iu, iv + 1) * (1 - a) + q(iu + 1, iv + 1) * a) * b - .5

def flame(i, w=FW, h=FH, zoom=1.0):
    """RGBA float; płomień malowany plamami: otoczka czerwona, środek różowy, rdzeń kości; brzeg postrzępiony pędzlem."""
    k = 3; Y, X = np.mgrid[0:h * k, 0:w * k].astype(np.float32); x = (X / k - w / 2) / zoom; y = (h * BASE - Y / k) / zoom      # px od knota w górę
    t = (i - IGN) % 8; grow = [.16, .48, 1.22, .86][i] if i < IGN else 1.0; wide = [.42, .7, 1.08, .92][i] if i < IGN else 1.0
    ph = t * np.pi / 4; Hh = 100 * grow * (1 + .06 * np.sin(ph) + .045 * np.sin(2 * ph + 1)); Ww = 19 * wide * (1 - .04 * np.sin(ph))
    v = (y + 9) / (Hh + 9); lean = (np.sin(ph + .6) * 11 + np.sin(2 * ph) * 5) * grow
    cx = lean * np.clip(v, 0, 1.2) ** 1.8 + np.sin(v * 5 - ph) * 2.4 * np.clip(v, 0, 1)
    prof = np.where((v > 0) & (v < 1), np.clip(v, 1e-4, 1) ** .62 * np.clip(1 - v, 0, 1) ** 1.55 * 2.75, 0)
    rag = noise(y / 9 + 20, np.full_like(y, t) + .5 * (x > cx), 7) * 4.4 * np.clip(v, 0, 1) + noise(x / 2.2 + 30, y / 30 % 8, 9) * 1.2
    d = np.abs(x - cx) / np.maximum(Ww * prof + rag * .5, .01); inside = (v > 0) & (v < 1); d = np.where(inside, d, 9)
    d = cv2.GaussianBlur(np.minimum(d, 3).astype(np.float32), (0, 0), 1.6 * k * zoom)
    hair = noise(x / 1.3 + 40 + v * 3, np.full_like(y, t * 1.0), 11) * .22; q = d + hair                                       # włosie pędzla wzdłuż płomienia
    a = (1 - step(.80, 1.14, q)) * step(-.02, .13, v); top = np.clip(v - .35, 0, 1); q = q + np.clip(.2 - v, 0, 1) * 1.1; col = BLOOD + (ALARM - BLOOD) * step(1.05, .66, q)[..., None]
    col = col + (ROSE - col) * step(.82, .38, q + top * .7)[..., None]; col = col + (BONE - col) * step(.46, .12, q + top * 1.0)[..., None]
    root = step(.17, .02, v) * inside; col = col * (1 - .6 * root[..., None]) + SCAB * (.6 * root)[..., None]
    r = np.hypot(x - lean * .3, (y - Hh * .42) * .8); glow = np.exp(-(r / (40 * (.45 + .55 * grow))) ** 2) * (.50 + .06 * np.sin(ph)) * min(1, grow + .1)
    glow *= .8 + .5 * noise(x / 13 + 20, (y / 13 + t * .0) % 8, 13)
    edge = np.minimum(np.minimum(X, w * k - 1 - X), np.minimum(Y, h * k - 1 - Y)) / k; glow *= step(0, 30, edge)
    al = a + glow * (1 - a); rgb = (col * a[..., None] + ALARM * .92 * (glow * (1 - a))[..., None]) / np.maximum(al, 1e-4)[..., None]
    for j in range(5 if i in (1, 2) else 2):                                                                                       # iskry
        g = np.random.default_rng(100 + (i if i < IGN else 0) * 9 + j); f = (t / 8 + j * .5) % 1 if i >= IGN else g.random() * .7
        sx, sy = (g.random() - .5) * (62 if i < IGN else 34) + np.sin(f * 6 + j) * 5, 40 + f * 100 if i >= IGN else 12 + g.random() * 110 * grow
        o = np.exp(-(((x - sx) / 1.5) ** 2 + ((y - sy) / 2.4) ** 2) ** 2) * (1 - f) * np.clip(f * 6, 0, 1) * (sy < h * .74); rgb = rgb + (ROSE - rgb) * o[..., None]; al = np.maximum(al, o)
    pm = cv2.resize(np.dstack([rgb * al[..., None], al]).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
    pm[:, :, :3] /= np.maximum(pm[:, :, 3:], 1e-4); return np.clip(pm, 0, 1)

if __name__ == '__main__':
    t = np.concatenate([flame(i) for i in range(N)], 1); cv2.imwrite(f'{sys.argv[1]}/studio_b_anim.png', (t[:, :, [2, 1, 0, 3]] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
