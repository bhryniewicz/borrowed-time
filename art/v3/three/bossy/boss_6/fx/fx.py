#!/usr/bin/env python3
"""Malowanie efektów bossa 6: python3 fx.py RAW paint.png → assets/sprites/v3/boss_fx/boss_fx_the_clog_*.png
  face – taśma twarzy: walk 0–11, attack 12–16, hit 17, die 18–23, fly 24; stopy (128, 186) w kadrze 296 × 196
  icon / icon_dead – sama twarz 96 × 96; goo – kałuża szlamu (malowana tu)."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import paint as P  # noqa: E402

RAW, OUT = Path(sys.argv[1]), Path(__file__).resolve().parents[6] / "assets/sprites/v3/boss_fx"
W, H, SS, FX, FY = 296, 196, 2, 128, 186
ORDER = [("walk", 12), ("attack", 5), ("hit", 1), ("die", 6), ("fly", 1)]
OUT.mkdir(parents=True, exist_ok=True)
T = cv2.imread(sys.argv[2], 0).astype(np.float32) / 255
T = np.clip((cv2.resize(T[:800, :1024], (W * SS, H * SS)) - 0.5) * 1.3 + 0.5, 0, 1)


def shrink(rgb, al, size):
    pm = cv2.resize(np.dstack([np.clip(rgb, 0, 1) * al[..., None], al]), size, interpolation=cv2.INTER_AREA)
    a = pm[..., 3:]
    c = np.where(a > 0.004, pm[..., :3] / np.maximum(a, 0.004), 0)
    return (np.clip(np.dstack([c[..., ::-1], a]), 0, 1) * 255 + 0.5).astype(np.uint8)


def load(name):
    im = cv2.imread(str(RAW / f"{name}.png"), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    al = im[..., 3]
    return np.where(al[..., None] > 0.02, im[..., 2::-1], 0), al, json.loads((RAW / f"{name}.json").read_text())


def daub(rgb, al):
    rgb = P.kuwahara(rgb, al, 4)
    rgb = P.dabs(rgb, al, 21, 11, 2600, T)
    rgb = P.dabs(rgb, al, 22, 6, 4200, T)
    rgb = P.kuwahara(rgb, al, 2)
    soft = np.clip((P.blur(al, 1.8) + (T - 0.5) * 0.36 - 0.40) / 0.34, 0, 1)
    return rgb, P.blur(soft, 0.7)


def figure(name):
    rgb, al, p = load(name)
    rgb, al = daub(rgb, al)
    yy, xx = np.mgrid[0:al.shape[0], 0:al.shape[1]].astype(np.float32)
    if not name.startswith("fly"):
        fy = (FY * SS - yy) / SS
        al = al * np.clip((fy + 2 + (P.blur(T, 3) - 0.5) * 8) / 5, 0, 1)
    if p["hurt"] > 0.1:  # bryzgi z głowy
        rng, m = np.random.default_rng(4), np.zeros_like(al)
        for _ in range(34):
            a, d = rng.uniform(-3.0, 0.1), rng.gamma(2.2, 13)
            q = (np.array([FX + 5, FY - 95 * (1 - 0.7 * p["melt"])]) + d * np.array([np.cos(a), np.sin(a)])) * SS
            s = 1 + 6 * rng.uniform() ** 2.2
            cv2.ellipse(m, (int(q[0]), int(q[1])), (int(s * 1.5) + 1, int(s) + 1), np.degrees(a), 0, 360, 1.0, -1, cv2.LINE_AA)
        m = P.blur(m, 0.8)[..., None] * min(1, p["hurt"] * 1.3)
        rgb = rgb * (1 - m) + (P.BLOOD * 1.3) * m
        al = np.maximum(al, m[..., 0])
    if name == "die_05":  # kałuża wsiąka dziurami
        holes = cv2.resize(np.random.default_rng(3).random((14, 28), np.float32), al.shape[::-1], interpolation=cv2.INTER_CUBIC)
        al = al * np.clip((holes - 0.35) / 0.35 + 0.5, 0, 1) * 0.7
    return shrink(rgb, al, (W, H))


strip = np.hstack([figure(f"{s}_{i:02d}") for s, n in ORDER for i in range(n)])
cv2.imwrite(str(OUT / "boss_fx_the_clog_face.png"), strip)

# ikona: przód twarzy, obrys ciemny, żeby czytała się w 28 px
rgb, al, _ = load("icon_00")
rgb, al = daub(rgb, al)
ys, xs = np.where(al > 0.5)
cx, cy, r = (xs.min() + xs.max()) // 2, (ys.min() + ys.max()) // 2, max(np.ptp(xs), np.ptp(ys)) // 2 + 8
pad = 60
rgb, al = (np.pad(a, [(pad, pad), (pad, pad)] + [(0, 0)] * (a.ndim - 2)) for a in (rgb, al))
sl = np.s_[cy + pad - r:cy + pad + r, cx + pad - r:cx + pad + r]
rgb, al = rgb[sl], al[sl]
big = cv2.dilate(al, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
void = np.array([0.106, 0.102, 0.114])


def icon(name, c):
    c = c * al[..., None] + void * (1 - al[..., None])
    cv2.imwrite(str(OUT / name), shrink(c, P.blur(big, 0.8), (96, 96)))


icon("boss_fx_the_clog_icon.png", np.clip(rgb * 1.35, 0, 1))
g = (rgb @ np.array([0.3, 0.5, 0.2], np.float32))[..., None]
icon("boss_fx_the_clog_icon_dead.png", g * np.array([0.62, 0.50, 0.56]) * 1.1)

# kałuża szlamu widziana z góry pod kątem: nierówny brzeg, gruby rant, bąble, połysk z lewej-góry
w, h = 640, 320
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
u, v = (xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)
ang, rad = np.arctan2(v, u), np.hypot(u, v)
rng = np.random.default_rng(9)
edge = 0.72 + sum(rng.uniform(0.01, 0.045) * np.sin(k * ang + rng.uniform(0, 6.28)) for k in range(2, 11))
hgt = np.clip((edge - rad) / 0.16, 0, 1)
for _ in range(12):  # odpryski
    a, d = rng.uniform(0, 6.28), rng.uniform(0.86, 0.97)
    hgt = np.maximum(hgt, np.clip((rng.uniform(0.02, 0.05) - np.hypot(u - d * np.cos(a), v - d * np.sin(a))) / 0.02, 0, 1))
bub = np.zeros_like(hgt)
for _ in range(26):
    a, d, s = rng.uniform(0, 6.28), 0.6 * np.sqrt(rng.uniform()), rng.uniform(0.025, 0.085)
    bub = np.maximum(bub, np.sqrt(np.clip(1 - ((u - d * np.cos(a)) ** 2 + (v - d * np.sin(a)) ** 2) / s ** 2, 0, 1)) * s * 9)
nz = cv2.resize(rng.random((9, 14), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
swirl = np.sin(ang * 2 + rad * 9 + nz * 3) * 0.5 + 0.5
z = np.sqrt(hgt) * 0.8 + bub * 0.55 * (hgt > 0.9) + swirl * 0.20
z = z.astype(np.float32)
gx, gy = cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=5) / 12, cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=5) / 12
light = (np.clip(0.42 + (gx * 0.55 + gy) * 2.6, 0, 1.2) * (0.75 + 0.5 * nz)).astype(np.float32)
stops = np.array([[0.05, 0.035, 0.07], [0.17, 0.105, 0.19], [0.32, 0.19, 0.31], [0.56, 0.33, 0.42], [0.86, 0.62, 0.64]])
c = np.dstack([np.interp(light, [0, 0.25, 0.5, 0.8, 1.1], stops[:, k]) for k in range(3)]).astype(np.float32)
T = cv2.resize(T, (w, h))
al = np.clip(hgt * 6, 0, 1).astype(np.float32)
c = P.kuwahara(c, al, 4)
c = P.dabs(c, al, 5, 12, 2600, T)
al = P.blur(np.clip((P.blur(al, 2) + (T - 0.5) * 0.4 - 0.4) / 0.34, 0, 1), 0.8)
cv2.imwrite(str(OUT / "boss_fx_the_clog_goo.png"), shrink(c, al, (w // 2, h // 2)))
