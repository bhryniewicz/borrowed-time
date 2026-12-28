#!/usr/bin/env python3
"""Malowanie podmalówki alchemika: python3 maluj.py <katalog renderu> <katalog klatek> [taśma:klatka …]
Plamy (kierunkowe uśrednianie sektorami), kładzione płasko pociągnięcia, miękki obrys, mgła u dołu płaszcza oraz
rozpryski: trafienie (krew), cios (opar z kolby), śmierć (szkło, płyn, rozejście w popiół). Bez losowości w czasie."""
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np

COUNT = {"idle": 8, "walk": 16, "attack": 9, "hit": 4, "die": 12}
SCALE = 41.0  # px taśmy na jednostkę
SMOKE, GREEN, PALE, BLOOD, ASH = (88, 66, 92), (104, 150, 104), (186, 206, 172), (104, 18, 28), (60, 46, 62)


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


def paint(src: Path, dst: Path, meta: dict, s: str, i: int):
    im = cv2.imread(str(src / f"{s}_{i}.png"), cv2.IMREAD_UNCHANGED).astype(np.float32)
    c, a = im[:, :, 2::-1].copy(), im[:, :, 3] / 255
    h, w = a.shape
    u = float(meta["px"])
    vw, vh, cx, cy = meta[f"{s}{i}"]["view"]
    X = lambda x: (x - cx + vw / 2) * u  # noqa: E731
    Y = lambda y: h - (y - cy) * u  # noqa: E731
    pad = cv2.GaussianBlur(c * a[..., None], (0, 0), 4) / np.maximum(cv2.GaussianBlur(a, (0, 0), 4), 1e-3)[..., None]
    c = np.where(a[..., None] > 0.5, c, pad)
    big = kuwahara(c, a, max(4, round(0.12 * u)))
    small = kuwahara(c, a, max(2, round(0.055 * u)))
    lum = cv2.GaussianBlur(c.mean(2), (0, 0), 0.05 * u)
    detail = sm(6, 22, np.abs(c.mean(2) - lum))[..., None]
    c = big * (1 - 0.7 * detail - 0.3) + small * (0.7 * detail + 0.3)
    root = meta[f"{s}{i}"]["root"]
    gx, gy = int(root[0] * u), int(-root[1] * u)
    tooth = np.roll(fbm(h, w, 0.09 * u, 7), (gy, gx), (0, 1))
    c *= (0.9 + 0.2 * tooth)[..., None]
    # miękki obrys: zjedzony plamami brzeg i półprzezroczysta krawędź
    soft = cv2.GaussianBlur(a, (0, 0), 0.035 * u)
    a = sm(0.24, 0.86, soft + (tooth - 0.5) * 0.42)
    # mgła przy posadzce
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    up = (Y(0) - yy) / u  # wysokość nad posadzką w jednostkach
    if s != "die":
        fog = np.roll(fbm(h, w, 0.8 * u, 31), int(gx + 0.8 * u * (meta[f"{s}{i}"]["t"] * 0 + 0)), 1)
        k = sm(1.5, -0.1, up) * (0.25 + 0.5 * fog)
        c = c * (1 - k[..., None] * 0.55) + np.array(SMOKE, np.float32) * 0.62 * k[..., None] * 0.55
    if s == "attack" and i >= 3:
        c, a = vapor(c, a, meta[f"{s}{i}"], i, u, X, Y, h, w)
    if s == "hit":
        r = np.random.default_rng(5)
        pts = []
        for _ in range(26):
            an, v = r.uniform(-2.5, 0.4), r.uniform(1.2, 4.2)
            t = 0.12 + 0.2 * i
            pts.append((X(0.9 + math.cos(an) * v * t * 1.6), Y(5.2 - math.sin(an) * v * t * 1.4 - 5.5 * t * t),
                        r.uniform(0.05, 0.13) * u * (1 - 0.2 * i), math.cos(an) * v, math.sin(an) * v + 9 * t))
        if i < 3:
            c, a = drops(c, a, pts, BLOOD, u)
    if s == "die":
        c, a = death(c, a, i, u, X, Y, h, w, up, xx)
    out = np.dstack([c[:, :, ::-1], a * 255])
    pm = np.dstack([out[:, :, :3] * a[..., None], out[:, :, 3]])
    size = (round(vw * SCALE / 2) * 2, round(vh * SCALE))
    pm = cv2.resize(pm, size, interpolation=cv2.INTER_AREA)
    al = np.maximum(pm[:, :, 3:], 1e-3) / 255
    # poza krawędzią barwa ciała, żeby filtr liniowy nie wciągał czerni
    rgb = np.where(pm[:, :, 3:] > 1, pm[:, :, :3] / al, 40)
    cv2.imwrite(str(dst / f"{s}_{i}.png"), np.clip(np.dstack([rgb, pm[:, :, 3]]), 0, 255).round().astype(np.uint8))


def vapor(c, a, m, i, u, X, Y, h, w):
    """Opar z kolby ciągnie się za dłonią i rozchodzi przy celu."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    n = fbm(h, w, 0.7 * u, 50 + i)
    tip = m["L"][3]
    k = {3: 0.4, 4: 1.0, 5: 0.8, 6: 0.5, 7: 0.25, 8: 0.1}[i]
    grow = {3: 0.45, 4: 0.8, 5: 1.05, 6: 1.25, 7: 1.4, 8: 1.5}[i]
    puffs = [(tip[0], tip[1], 1.0)] if i <= 3 else [(4.0, 2.9 + 0.1 * i, 1.35), (4.7, 2.1 + 0.12 * i, 1.0), (3.6, 4.2 + 0.1 * i, 0.9), (3.2, 1.4 + 0.1 * i, 1.0)]
    mask = np.zeros((h, w), np.float32)
    for x, y, r in puffs:
        d = np.hypot(xx - X(x), (yy - Y(y)) * 1.25) / (r * grow * u)
        mask = np.maximum(mask, sm(1.05, 0.1, d + (n - 0.5) * 1.7))
    c, a = over(c, a, np.array(GREEN, np.float32) * (0.62 + 0.6 * n)[..., None], mask * k * 0.7)
    if i == 4:  # jasny łuk po dłoni
        t = np.linspace(0, 1, 40)
        pts = np.stack([X(-2.6 + 7.2 * t), Y(9.3 + 0.7 * np.sin(t * 3) - 4.8 * t ** 2.2)], 1)
        lay = np.zeros((h, w), np.float32)
        for j in range(39):
            cv2.line(lay, tuple(int(v * 8) for v in pts[j]), tuple(int(v * 8) for v in pts[j + 1]), float(t[j]),
                     max(1, int(0.42 * u * t[j] ** 1.3)), cv2.LINE_AA, 3)
        c, a = over(c, a, PALE, cv2.GaussianBlur(lay, (0, 0), 0.07 * u) * (0.2 + 0.8 * n) * 0.45)
    return c, a


def death(c, a, i, u, X, Y, h, w, up, xx):
    r = np.random.default_rng(9)
    n, f = fbm(h, w, 0.5 * u, 70), fbm(h, w, 0.16 * u, 80)
    if i >= 4:  # kałuża z kolby pod stertą
        g = {4: 0.45, 5: 0.75, 6: 0.95}.get(i, 1.0)
        ell = np.hypot((xx - X(0.7)) / (4.6 * g * u), (up + 0.12) / (0.62 * g + 0.05)) + (n - 0.5) * 0.55
        k = sm(1.0, 0.82, ell) * (1 - 0.13 * max(0, i - 7))
        col = np.array(GREEN, np.float32) * (0.4 + 0.3 * n + 0.12 * f)[..., None]
        col += np.array(PALE, np.float32) * (sm(0.6, 0.8, n) * 0.28)[..., None]
        under = 1 - a
        c = (c * a[..., None] + col * (k * under)[..., None]) / np.maximum(a + k * under, 1e-4)[..., None]
        a = a + k * under
    if 4 <= i <= 7:  # szkło i chlust
        t = (i - 3) * 0.16
        pts, gl = [], []
        for _ in range(84):
            an, v = r.uniform(0.1, 3.04), r.uniform(1.5, 7)
            y = 3.8 + math.sin(an) * v * t - 13 * t * t
            if y > -0.2:
                pts.append((X(0.6 + math.cos(an) * v * t * 1.3), Y(y), r.uniform(0.03, 0.095) * u, math.cos(an) * v, 26 * t - math.sin(an) * v))
        c, a = drops(c, a, pts[:58], GREEN, u)
        c, a = drops(c, a, pts[58:], PALE, u)
        for _ in range(16):
            an, v, q = r.uniform(0, math.tau), r.uniform(1.5, 6), r.uniform(0.09, 0.24) * u
            x, y = X(0.6 + math.cos(an) * v * t * 1.4), Y(max(0.05, 3.9 + math.sin(an) * v * t * 0.9 - 12 * t * t))
            b = r.uniform(0, 6) + i
            gl.append(np.array([[x + math.cos(b + e) * q * z, y + math.sin(b + e) * q * z] for e, z in ((0, 1.2), (2.3, .6), (3.6, .9))]))
        lay = np.zeros((h, w), np.float32)
        for p in gl:
            cv2.fillPoly(lay, [(p * 8).astype(np.int32)], 1.0, cv2.LINE_AA, 3)
        c, a = over(c, a, (150, 172, 156), lay * 0.7)
    if i >= 8:  # rozejście: popiół od góry, resztki mgły
        q = {8: 0.2, 9: 0.4, 10: 0.52, 11: 0.64}[i]
        edge = f * 0.55 + n * 0.45 - 0.12 * np.clip(up / 3, 0, 1)
        keep = sm(q - 0.1, q + 0.06, edge * 0.75 + 0.2)
        mist = a * (1 - keep) * (1 - q) * 0.55
        c = c * keep[..., None] + np.array(ASH, np.float32) * (1 - keep)[..., None]
        a = a * keep + mist
        for _ in range(50):
            x, y = r.uniform(-3.4, 3.8), r.uniform(0.2, 2.2) + (i - 7) * r.uniform(0.25, 0.8)
            c, a = over(c, a, ASH, dot(h, w, X(x), Y(y), r.uniform(0.03, 0.09) * u) * (1 - q * 0.8))
    return c, a


def dot(h, w, x, y, r):
    lay = np.zeros((h, w), np.float32)
    cv2.circle(lay, (int(x * 8), int(y * 8)), int(r * 8), 1.0, -1, cv2.LINE_AA, 3)
    return lay


def main():
    src, dst = Path(sys.argv[1]), Path(sys.argv[2])
    dst.mkdir(parents=True, exist_ok=True)
    meta = json.loads((src / "meta.json").read_text())
    jobs = []
    for p in sys.argv[3:] or list(COUNT):
        s, _, k = p.partition(":")
        jobs += [(s, int(k))] if k else [(s, i) for i in range(COUNT[s])]
    for s, i in jobs:
        paint(src, dst, meta, s, i)


if __name__ == "__main__":
    main()
