#!/usr/bin/env python3
"""Efekty umiejętności Głównego destylatora: python3 fx.py <katalog z render.mjs> [--gra]
Maluje ssawkę, węża i oprawę plamami, z pędzla robi opar i rozprysk kolby (taśmy po 8 klatek). --gra: pliki do assets/."""
import math
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
ROOT, ID = HERE.parents[5], "boss_fx_distiller"
N, PUFF, BURST = 8, 192, 352


GREEN, PALE = (104, 150, 104), (186, 206, 172)


def noise(h, w, cell, seed, ang=0.0, stretch=1.0):
    r = np.random.default_rng(seed)
    gh, gw = int(h / cell) + 4, int(w / cell) + 4
    n = cv2.resize(r.random((gh, gw)).astype(np.float32), None, fx=cell, fy=cell, interpolation=cv2.INTER_CUBIC)
    return n[int(cell):int(cell) + h, int(cell):int(cell) + w]


def fbm(h, w, cell, seed):
    return sum(noise(h, w, max(2, cell / 2 ** i), seed + i) * 0.5 ** (i + 1) for i in range(3)) / 0.875


def sm(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def kuwahara(img, a, r, sectors=8):
    """Plama = średnia z najspokojniejszych sektorów wokół piksela, liczona tylko po ciele (waga = krycie)."""
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    ang, d2 = np.arctan2(yy, xx), (xx ** 2 + yy ** 2) / (r * r)
    num, den = np.zeros_like(img), np.zeros(a.shape, np.float32)
    lum = img.mean(2)
    for k in range(sectors):
        c = math.tau * k / sectors
        da = np.abs((ang - c + math.pi) % math.tau - math.pi)
        ker = (np.exp(-2.2 * d2) * np.clip(1.2 - da / (math.tau / sectors), 0, 1) * (d2 <= 1)).astype(np.float32)
        ker[r, r] = 1
        w = cv2.filter2D(a, -1, ker) + 1e-4
        m = cv2.filter2D(img * a[..., None], -1, ker) / w[..., None]
        v = np.maximum(cv2.filter2D(lum * lum * a, -1, ker) / w - (cv2.filter2D(lum * a, -1, ker) / w) ** 2, 0)
        q = 1 / (1 + (np.sqrt(v) / 3.0) ** 8) + 1e-5
        q *= np.minimum(w / ker.sum() * 1.6, 1)
        num += m * q[..., None]
        den += q
    return num / den[..., None]


def over(c, a, col, k):
    """Kładzie kolor `col` z kryciem `k` na (c, a) – barwa nieprzemnożona."""
    k = np.clip(k, 0, 1)
    out = k + a * (1 - k)
    col = np.asarray(col, np.float32)
    c = (col * k[..., None] + c * (a * (1 - k))[..., None]) / np.maximum(out, 1e-4)[..., None]
    return c, out


def drops(c, a, pts, col, u):
    for x, y, r, vx, vy in pts:  # kropla wydłużona po torze
        lay = np.zeros(a.shape, np.float32)
        n = max(1e-3, math.hypot(vx, vy))
        for j in range(7):  # ogon cienieje
            t = j / 6
            q = r * (1 - 0.8 * t)
            cv2.circle(lay, (int((x - vx / n * r * 3.6 * t) * 8), int((y - vy / n * r * 3.6 * t) * 8)), max(4, int(q * 6)), 1.0,
                       -1, cv2.LINE_AA, 3)
        c, a = over(c, a, col, cv2.GaussianBlur(lay, (0, 0), 0.02 * u) * 0.95)
    return c, a


def load(p):
    im = cv2.imread(str(p), cv2.IMREAD_UNCHANGED).astype(np.float32)
    return im[:, :, 2::-1].copy(), im[:, :, 3] / 255


def save(p, c, a):
    cv2.imwrite(str(p), np.clip(np.dstack([c[:, :, ::-1], a * 255]), 0, 255).round().astype(np.uint8))


def shrink(c, a, size):
    pm = cv2.resize(np.dstack([c * a[..., None], a]), size, interpolation=cv2.INTER_AREA)
    k = pm[:, :, 3:]
    return np.where(k > 0.004, pm[:, :, :3] / np.maximum(k, 1e-4), 40), pm[:, :, 3]


def daub(c, a, r, edge=0.3):
    pad = cv2.GaussianBlur(c * a[..., None], (0, 0), 5) / np.maximum(cv2.GaussianBlur(a, (0, 0), 5), 1e-3)[..., None]
    c = np.where(a[..., None] > 0.5, c, pad)
    c = kuwahara(c, a, r) * 0.7 + kuwahara(c, a, max(2, r // 2)) * 0.3
    n = fbm(*a.shape, r * 1.6, 7)
    c *= (0.86 + 0.28 * n)[..., None]
    return c, sm(0.24, 0.86, cv2.GaussianBlur(a, (0, 0), r * 0.35) + (n - 0.5) * edge)


def outline(c, a, r):
    """Ciemny, miękki obrys – czytelny na każdej posadzce i na panelu."""
    dark = np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((r, r))), (0, 0), r * 0.45), 0, 1) * 0.92
    out = a + dark * (1 - a)
    return (c * a[..., None] + np.float32([24, 16, 26]) * (dark * (1 - a))[..., None]) / np.maximum(out, 1e-3)[..., None], out


def puff(i):
    """Opar z ust: rusza w prawo z lewego brzegu, rośnie, rzednie i unosi się."""
    n, t = PUFF * 2, i / (N - 1)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    f = fbm(n, n, 60, 50 + i // 2) * 0.5 + fbm(n, n, 34, 90) * 0.5
    m = np.zeros((n, n), np.float32)
    for dx, dy, r in ((0.0, 0.0, 0.9), (0.3, -0.2, 0.85), (0.52, 0.06, 1.0), (0.78, -0.28, 0.95), (0.98, 0.02, 0.8), (0.62, -0.46, 0.6)):
        x, y = 0.14 + dx * (0.18 + 0.52 * t ** 0.6), 0.6 + dy * (0.3 + 0.6 * t) - 0.2 * t * t
        d = np.hypot(xx - x, (yy - y) * 1.2) / (r * (0.09 + 0.17 * t ** 0.7))
        m = np.maximum(m, sm(1.1, 0.1, d + (f - 0.5) * 1.7))
    c = np.float32(GREEN) * (0.72 + 0.75 * f)[..., None]
    c = c * 0.8 + cv2.GaussianBlur(c, (0, 0), 5) * 0.2
    a = m * (0.95 if t < 0.35 else 0.95 * (1 - (t - 0.35) / 0.72))
    return shrink(c, a, (PUFF, PUFF))


def burst(i):
    """Kolba pęka: odłamki i krople z jednego punktu, spadają na posadzkę."""
    n, r, u = BURST * 2, np.random.default_rng(9), 70.0
    c, a = np.zeros((n, n, 3), np.float32) + 40, np.zeros((n, n), np.float32)
    t, X, Y, floor = 0.05 + i * 0.075, lambda x: n / 2 + x * u, lambda y: n * 0.42 - y * u, -4.6
    if i < 3:  # błysk
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
        d = np.hypot(xx - X(0), yy - Y(0)) / (u * (1.6 + i * 0.7))
        c, a = over(c, a, PALE, sm(1.0, 0.0, d + (fbm(n, n, 60, 3) - 0.5) * 0.8) * (0.8 - 0.26 * i))
    fade = 1 if i < 5 else 1 - (i - 4) * 0.25
    pts = []
    for _ in range(110):
        an, v = r.uniform(-0.5, 3.6), r.uniform(1.5, 8)
        y = math.sin(an) * v * t - 14 * t * t
        pts.append((X(math.cos(an) * v * t * 1.2), Y(max(floor, y)), r.uniform(0.03, 0.12) * u * (0.6 if y < floor else 1),
                    math.cos(an) * v, 28 * t - math.sin(an) * v))
    c, a = drops(c, a, pts[:70], GREEN, u)
    c, a = drops(c, a, pts[70:], PALE, u)
    for _ in range(30):
        an, v, q = r.uniform(0, math.tau), r.uniform(2, 7.5), r.uniform(0.14, 0.42) * u
        x, y = X(math.cos(an) * v * t * 1.3), Y(max(floor, 0.2 + math.sin(an) * v * t - 13 * t * t))
        b = r.uniform(0, 6) + i * 0.8
        p = np.array([[x + math.cos(b + e) * q * z, y + math.sin(b + e) * q * z] for e, z in ((0, 1.2), (2.3, 0.6), (3.6, 0.9))])
        for grow, col, k in ((1.0, (40, 52, 50), 0.9), (0.72, (150, 178, 160), 0.95)):
            lay = np.zeros((n, n), np.float32)
            cv2.fillPoly(lay, [((p.mean(0) + (p - p.mean(0)) * grow) * 8).astype(np.int32)], 1.0, cv2.LINE_AA, 3)
            c, a = over(c, a, col, lay * k)
    return shrink(c, a * fade, (BURST, BURST))


def strip(f):
    cs, as_ = zip(*[f(i) for i in range(N)])
    return np.concatenate(cs, 1), np.concatenate(as_, 1)


def main():
    src, game = Path(sys.argv[1]), "--gra" in sys.argv
    out = ROOT / "assets/sprites/v3/boss_fx" if game else src
    for n, size, box in (("cup", (128, 128), None), ("mount", (256, 256), None), ("hose", (96, 60), (192, 576, 264, 504))):
        c, a = load(src / f"{n}.png")
        if box:  # okres: cztery żebra; plamy liczone na całości, więc szew się zgadza
            c, a = np.tile(c[:, 192:576], (1, 3, 1)), np.tile(a[:, 192:576], (1, 3))
        c, a = daub(c * 1.05, a, 9)
        c, a = outline(c, a, 21 if n != "mount" else 13)
        if box:
            m = (box[0] + box[1]) // 2
            c, a = c[box[2]:box[3], m:m + 384], a[box[2]:box[3], m:m + 384]
        save(out / f"{ID}_{n}.png", *shrink(c, a, size))
    save(out / f"{ID}_puff.png", *strip(puff))
    save(out / f"{ID}_burst.png", *strip(burst))


if __name__ == "__main__":
    main()
