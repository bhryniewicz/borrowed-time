#!/usr/bin/env python3
"""Malowanie podmalówki bossa 6: plamy pędzla, mgła u dołu, pioruny, krew → klatki RGBA w skali taśmy.

  python3 paint.py RAW_DIR OUT_DIR paint.png [stan ...]
"""
import glob
import json
import math
import sys
from pathlib import Path

import cv2
import numpy as np

SS = 2  # podmalówka jest 2× większa niż kadr taśmy
W, H, FX, FY = 552, 400, 242, 384
BLUE, WHITE = np.array([0.36, 0.52, 1.0]), np.array([0.80, 0.90, 1.0])
BLOOD, BLOOD_L = np.array([0.23, 0.03, 0.09]), np.array([0.48, 0.08, 0.15])


def blur(a, s):
    return cv2.GaussianBlur(a, (0, 0), s)


def kuwahara(rgb, al, r):
    """Uogólniony filtr Kuwahary (8 sektorów): płaskie plamy farby z ostrym spotkaniem tonów."""
    n = 2 * r + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    ang, rad = np.arctan2(yy, xx), np.hypot(xx, yy)
    g = np.exp(-(rad / (r * 0.62)) ** 2) * (rad <= r + 0.3)
    num, den = np.zeros_like(rgb), np.zeros(al.shape, np.float32)
    pm, lum = rgb * al[..., None], rgb @ np.array([0.3, 0.5, 0.2], np.float32)
    for k in range(8):
        d = np.abs((ang - k * math.pi / 4 + math.pi) % (2 * math.pi) - math.pi)
        w = (g * np.clip(1.25 - d / (math.pi / 5), 0, 1)).astype(np.float32)
        w /= w.sum()
        a = cv2.filter2D(al, -1, w) + 1e-4
        m = cv2.filter2D(pm, -1, w) / a[..., None]
        l1, l2 = cv2.filter2D(lum * al, -1, w) / a, cv2.filter2D(lum * lum * al, -1, w) / a
        q = a / (1 + (np.maximum(l2 - l1 * l1, 0) * 900)) ** 4
        num += m * q[..., None]
        den += q
    return num / den[..., None]


def dabs(rgb, al, seed, size, n, tex):
    """Maźnięcia: krótkie, w poprzek światła, z suchym brzegiem. Ziarno stałe – farba nie migocze między klatkami."""
    rng = np.random.default_rng(seed)
    lum = blur((rgb @ np.array([0.3, 0.5, 0.2], np.float32)) * al, 3.5)
    gx, gy = cv2.Sobel(lum, cv2.CV_32F, 1, 0), cv2.Sobel(lum, cv2.CV_32F, 0, 1)
    out, h, w = rgb.copy(), *al.shape
    xs, ys = rng.uniform(0, w, n), rng.uniform(0, h, n)
    jit, ln = rng.normal(0, 0.28, n), rng.uniform(0.8, 1.7, n)
    tone = rng.normal(1, 0.055, n)
    for x, y, j, l, t in zip(xs, ys, jit, ln, tone):
        xi, yi = int(x), int(y)
        if al[yi, xi] < 0.5:
            continue
        a = math.atan2(gy[yi, xi], gx[yi, xi]) + math.pi / 2 + j if math.hypot(gx[yi, xi], gy[yi, xi]) > 0.01 else 1.35 + j
        R = int(size * l) + 2
        x0, x1, y0, y1 = max(0, xi - R), min(w, xi + R + 1), max(0, yi - R), min(h, yi + R + 1)
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        u, v = (xx - x) * math.cos(a) + (yy - y) * math.sin(a), -(xx - x) * math.sin(a) + (yy - y) * math.cos(a)
        m = np.clip(1.6 * (1 - (u / (size * l)) ** 2 - (v / (size * 0.36)) ** 2), 0, 1) * (0.42 + 0.5 * tex[y0:y1, x0:x1])
        # plama nie przechodzi przez mocną krawędź
        d = np.abs(rgb[y0:y1, x0:x1] - rgb[yi, xi]).sum(2)
        m = (m * np.clip(1.5 - d * 5.5, 0, 1))[..., None]
        out[y0:y1, x0:x1] = out[y0:y1, x0:x1] * (1 - m) + rgb[yi, xi] * t * m
    return out


def bolt(rng, a, b, rough=0.2, depth=5):
    pts = [np.array(a, float), np.array(b, float)]
    for _ in range(depth):
        nxt = [pts[0]]
        for p, q in zip(pts, pts[1:]):
            d = q - p
            nxt += [(p + q) / 2 + np.array([-d[1], d[0]]) * rng.normal(0, rough), q]
        pts = nxt
    return np.array(pts)


def arcs(p, seed):
    """Warstwa piorunów (krycie rdzenia, krycie łuny) w układzie podmalówki."""
    rng = np.random.default_rng(seed)
    core = np.zeros((H * SS, W * SS), np.float32)
    n = int(round(p["arcs"]))
    hub, r = np.array(p["hub"]), p["r"]
    ways = [(p["pipeR"], p["headR"]), (p["pipeL"], p["headL"]), (p["pipeR"], p["head"]), (None, p["low"]), (p["pipeL"], p["head"]),
            (None, p["handR"]), (None, p["handL"])]
    order = [0, 5, 3, 1, 2, 4, 6] if n > 3 else [0, 1, 3, 2, 4, 5, 6] if n > 1 else [int(rng.integers(0, 4))]
    for k in order[:n + (n > 1)]:
        a, b = ways[k]
        if a is None:
            t = math.atan2(b[1] - hub[1], b[0] - hub[0]) + rng.normal(0, 0.3)
            a = hub + r * np.array([math.cos(t), math.sin(t)])
        b = np.array(b) + rng.normal(0, 5, 2)
        pts = bolt(rng, a, b)
        for q, wd in [(pts, 2)] + [(bolt(rng, pts[i], pts[i] + rng.normal(0, 15, 2) + [0, 5], 0.25, 3), 1) for i in rng.integers(4, len(pts) - 4, 2)]:
            cv2.polylines(core, [np.round(q * SS * 8).astype(np.int32)], False, 1.0, wd, cv2.LINE_AA, 3)
    return core


def splat(rgb, al, p, seed):
    """Krew z trafienia: bryzgi od brzucha i szyi."""
    rng, k = np.random.default_rng(seed), p["hurt"]
    m, l = np.zeros((H * SS, W * SS), np.float32), np.zeros((H * SS, W * SS), np.float32)
    for src, n in (("chest", 44), ("headL", 22)):
        o = np.array(p[src])
        for _ in range(n):
            a, d = rng.uniform(-2.9, 0.2), rng.gamma(2.2, 17) * (1.35 - 0.6 * k)
            q = o + d * np.array([math.cos(a), math.sin(a)]) + [0, (1 - k) * d * 0.9]
            s = 0.9 + 4.6 * rng.uniform(0, 1) ** 2.2 * (0.6 + 0.6 * k)
            ax = (max(1, int(s * SS * rng.uniform(1.0, 1.9))), max(1, int(s * SS * 0.7)))
            c = tuple(int(v * SS) for v in q)
            cv2.ellipse(m, c, ax, math.degrees(a), 0, 360, 1.0, -1, cv2.LINE_AA)
            cv2.ellipse(l, (c[0] - 1, c[1] - 1), (max(1, ax[0] // 2), 1), math.degrees(a), 0, 360, 1.0, -1, cv2.LINE_AA)
    m, l = blur(m, 0.8) * min(1, k * 1.4), blur(l, 0.8)
    c = BLOOD + (BLOOD_L - BLOOD) * l[..., None]
    na = np.maximum(al, m)
    return rgb * (1 - m[..., None]) + c * m[..., None], na


def paint(src: Path, tex, seed):
    im = cv2.imread(str(src), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    p = json.loads(src.with_suffix(".json").read_text())
    rgb, al = im[..., 2::-1], im[..., 3]
    h, w = al.shape
    rgb = np.where(al[..., None] > 0.02, rgb, 0)
    rgb = kuwahara(rgb, al, 5)
    rgb = dabs(rgb, al, 11, 15, 5200, tex)
    rgb = dabs(rgb, al, 12, 8, 9000, tex)
    rgb = kuwahara(rgb, al, 3)
    # brzeg: postrzępiony suchym pędzlem i miękki, nie wycięty nożyczkami
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    soft = blur(al, 2.6)
    al = np.clip((soft + (tex - 0.5) * 0.42 - 0.40) / 0.34, 0, 1)
    al = blur(al, 0.8)
    # mgła: dół masy rozpływa się w ciemną śliwę
    fy = (FY * SS - yy) / SS
    fog = np.clip(1 - fy / 58, 0, 1) ** 1.4 * (0.55 + 0.6 * blur(tex, 5))
    fog = np.clip(fog, 0, 0.8)[..., None]
    rgb = rgb * (1 - fog) + np.array([0.115, 0.085, 0.14]) * fog
    al = al * np.clip((fy + 3 + (blur(tex, 3) - 0.5) * 16) / 9, 0, 1)
    if p["hurt"] > 0.1:
        rgb, al = splat(rgb, al, p, 5)
    # światło okna rozlane po ciele i pioruny
    glow = np.exp(-(np.hypot(xx / SS - p["hub"][0], (yy / SS - p["hub"][1]) / max(0.25, 1 - p["melt"])) / (p["r"] * 1.35)) ** 2)[..., None]
    rgb = rgb + BLUE * glow * 0.10 * p["glow"] * (1 - 0.6 * p["melt"])
    if round(p["arcs"]) > 0:
        core = arcs(p, seed)
        halo = blur(core, 9) * 3.2 + blur(core, 3) * 0.9
        halo, core = np.clip(halo, 0, 0.62), np.clip(blur(core, 0.9) * 1.25, 0, 1)
        a2 = np.maximum(np.maximum(al, halo * 0.75), core)
        k = np.where(al > 0.01, al / np.maximum(a2, 1e-3), 0)[..., None]
        base = rgb * k + BLUE * 0.8 * (1 - k)
        rgb = base + BLUE * halo[..., None] * 0.55 * k
        rgb = rgb * (1 - core[..., None]) + WHITE * core[..., None]
        al = a2
    if p["melt"] > 0.94:  # kałuża wsiąka: gaśnie dziurami
        i = int(src.stem[-2:]) - 8
        if i > 0:
            holes = cv2.resize(np.random.default_rng(3).random((H // 14, W // 9), np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
            al = al * np.clip((holes - [0, 0.12, 0.42, 0.68][min(3, i)]) / 0.35 + 0.5, 0, 1) * [1, 1, 0.8, 0.55][min(3, i)]
    pm = np.dstack([np.clip(rgb, 0, 1) * al[..., None], al])
    pm = cv2.resize(pm, (W, H), interpolation=cv2.INTER_AREA)
    a = pm[..., 3:]
    c = np.where(a > 0.004, pm[..., :3] / np.maximum(a, 0.004), 0)
    out = np.dstack([c[..., ::-1], a])
    return (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)


if __name__ == "__main__":
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    t = cv2.imread(sys.argv[3], 0).astype(np.float32) / 255
    t = cv2.resize(t[: 800, : 1024], (W * SS, H * SS))
    t = np.clip((t - 0.5) * 1.3 + 0.5, 0, 1)
    for s in sys.argv[4:] or ["idle", "walk", "attack", "hit", "die"]:
        for f in sorted(glob.glob(str(raw / f"{s}_??.png"))):
            f = Path(f)
            cv2.imwrite(str(out / f.name), paint(f, t, int(f.stem[-2:]) * 7 + len(s)))
