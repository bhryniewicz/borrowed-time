#!/usr/bin/env python3
"""Efekty umiejętności bossa 5: python3 fx.py <katalog z render.mjs> [--gra]

Maluje szkło, ssawkę, węża i oprawę tymi samymi plamami co postać (../maluj.py), z pędzla robi opar i rozprysk kolby
(taśmy po 8 klatek) i skleja mapy kolby w atlas. `map` to dane dla shadera (R, G = punkt na szkle, A = widoczne szkło),
nie obrazek. --gra: pliki do assets/ i miejsca kolby do data/boss_fx/distiller.json."""
import json
import math
import re
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import maluj as M  # noqa: E402

ROOT, ID, PX, SCALE = HERE.parents[5], "boss_fx_distiller", 82, 41.0
USED, CELL = {"idle": 8, "walk": 16, "attack": 9, "hit": 4, "die": 4}, 152
COLS, N, PUFF, BURST = 8, 8, 192, 352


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
    c = M.kuwahara(c, a, r) * 0.7 + M.kuwahara(c, a, max(2, r // 2)) * 0.3
    n = M.fbm(*a.shape, r * 1.6, 7)
    c *= (0.86 + 0.28 * n)[..., None]
    return c, M.sm(0.24, 0.86, cv2.GaussianBlur(a, (0, 0), r * 0.35) + (n - 0.5) * edge)


def outline(c, a, r):
    """Ciemny, miękki obrys – czytelny na każdej posadzce i na panelu."""
    dark = np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((r, r))), (0, 0), r * 0.45), 0, 1) * 0.92
    out = a + dark * (1 - a)
    return (c * a[..., None] + np.float32([24, 16, 26]) * (dark * (1 - a))[..., None]) / np.maximum(out, 1e-3)[..., None], out


def puff(i):
    """Opar z ust: rusza w prawo z lewego brzegu, rośnie, rzednie i unosi się."""
    n, t = PUFF * 2, i / (N - 1)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    f = M.fbm(n, n, 60, 50 + i // 2) * 0.5 + M.fbm(n, n, 34, 90) * 0.5
    m = np.zeros((n, n), np.float32)
    for dx, dy, r in ((0.0, 0.0, 0.9), (0.3, -0.2, 0.85), (0.52, 0.06, 1.0), (0.78, -0.28, 0.95), (0.98, 0.02, 0.8), (0.62, -0.46, 0.6)):
        x, y = 0.14 + dx * (0.18 + 0.52 * t ** 0.6), 0.6 + dy * (0.3 + 0.6 * t) - 0.2 * t * t
        d = np.hypot(xx - x, (yy - y) * 1.2) / (r * (0.09 + 0.17 * t ** 0.7))
        m = np.maximum(m, M.sm(1.1, 0.1, d + (f - 0.5) * 1.7))
    c = np.float32(M.GREEN) * (0.72 + 0.75 * f)[..., None]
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
        c, a = M.over(c, a, M.PALE, M.sm(1.0, 0.0, d + (M.fbm(n, n, 60, 3) - 0.5) * 0.8) * (0.8 - 0.26 * i))
    fade = 1 if i < 5 else 1 - (i - 4) * 0.25
    pts = []
    for _ in range(110):
        an, v = r.uniform(-0.5, 3.6), r.uniform(1.5, 8)
        y = math.sin(an) * v * t - 14 * t * t
        pts.append((X(math.cos(an) * v * t * 1.2), Y(max(floor, y)), r.uniform(0.03, 0.12) * u * (0.6 if y < floor else 1),
                    math.cos(an) * v, 28 * t - math.sin(an) * v))
    c, a = M.drops(c, a, pts[:70], M.GREEN, u)
    c, a = M.drops(c, a, pts[70:], M.PALE, u)
    for _ in range(30):
        an, v, q = r.uniform(0, math.tau), r.uniform(2, 7.5), r.uniform(0.14, 0.42) * u
        x, y = X(math.cos(an) * v * t * 1.3), Y(max(floor, 0.2 + math.sin(an) * v * t - 13 * t * t))
        b = r.uniform(0, 6) + i * 0.8
        p = np.array([[x + math.cos(b + e) * q * z, y + math.sin(b + e) * q * z] for e, z in ((0, 1.2), (2.3, 0.6), (3.6, 0.9))])
        for grow, col, k in ((1.0, (40, 52, 50), 0.9), (0.72, (150, 178, 160), 0.95)):
            lay = np.zeros((n, n), np.float32)
            cv2.fillPoly(lay, [((p.mean(0) + (p - p.mean(0)) * grow) * 8).astype(np.int32)], 1.0, cv2.LINE_AA, 3)
            c, a = M.over(c, a, col, lay * k)
    return shrink(c, a * fade, (BURST, BURST))


def strip(f):
    cs, as_ = zip(*[f(i) for i in range(N)])
    return np.concatenate(cs, 1), np.concatenate(as_, 1)


def maps(src):
    """Atlas map i miejsce każdej klatki: [x, y] lewego górnego rogu komórki od stóp, px taśmy; [sx, sy] = szyjka."""
    view, cells, spots = json.loads((src / "views.json").read_text()), [], {}
    for s, n in USED.items():
        vw, _, cx, cy = view[s]
        spots[s] = []
        for i in range(n):
            im = cv2.imread(str(src / f"map_{s}_{i}.png"), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
            q, a = im[:, :, 2::-1] * im[:, :, 3:], im[:, :, 3]
            q, a = (cv2.resize(v, None, fx=SCALE / PX, fy=SCALE / PX, interpolation=cv2.INTER_AREA) for v in (q, a))
            h, w = a.shape
            y, x = np.where(a > 0.01)
            x0, y0 = int((x.min() + x.max()) / 2) - CELL // 2, int((y.min() + y.max()) / 2) - CELL // 2
            big = lambda v: np.pad(v, ((CELL, CELL), (CELL, CELL)) + ((0, 0),) * (v.ndim - 2))[  # noqa: E731
                y0 + CELL:y0 + 2 * CELL, x0 + CELL:x0 + 2 * CELL]
            q, a = big(q), big(a)
            # poza szkłem: ta sama płaszczyzna dopasowana do widocznych punktów, żeby filtr liniowy nie ciągnął zera
            yy, xx = np.mgrid[0:CELL, 0:CELL].astype(np.float32)
            ok = a > 0.98
            A = np.stack([xx[ok], yy[ok], np.ones(ok.sum())], 1)
            fit = [np.linalg.lstsq(A, q[..., k][ok], rcond=None)[0] for k in (0, 1)]
            for k in (0, 1):
                plane = fit[k][0] * xx + fit[k][1] * yy + fit[k][2]
                q[..., k] = np.where(a > 0.5, q[..., k] / np.maximum(a, 1e-3), np.clip(plane, 0, 1))
            m = np.array([fit[0][:2], fit[1][:2]])
            px = lambda u, v: np.linalg.solve(m, np.array([u, v]) - np.array([fit[0][2], fit[1][2]]))  # noqa: E731, B023
            neck, mid = px(0.47, 1.0), px(0.5, 0.5)
            ax, ay = (vw / 2 - cx) * SCALE, h + cy * SCALE
            spots[s].append([round(float(v), 1) for v in (x0 - ax, y0 - ay, x0 - ax + neck[0], y0 - ay + neck[1],
                                                         x0 - ax + mid[0], y0 - ay + mid[1])])
            cells.append(np.dstack([q[..., 0], q[..., 1], np.ones_like(a), a]))
    rows = math.ceil(len(cells) / COLS)
    at = np.zeros((rows * CELL, COLS * CELL, 4), np.float32)
    for k, c in enumerate(cells):
        at[k // COLS * CELL:(k // COLS + 1) * CELL, k % COLS * CELL:(k % COLS + 1) * CELL] = c
    return at, spots


def main():
    src, game = Path(sys.argv[1]), "--gra" in sys.argv
    out = ROOT / "assets/sprites/v3/boss_fx" if game else src
    glass = [daub(*load(src / f"glass_{k}.png"), 15, 0.12) for k in ("empty", "full")]
    glass = [shrink(c * (1.12 if k else 1.0), a, (256, 256)) for k, (c, a) in enumerate(glass)]
    save(out / f"{ID}_glass.png", np.concatenate([g[0] for g in glass], 1), np.concatenate([g[1] for g in glass], 1))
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
    at, spots = maps(src)
    cv2.imwrite(str(out / f"{ID}_map.png"), np.clip(at[:, :, [2, 1, 0, 3]] * 255, 0, 255).round().astype(np.uint8))
    if game:
        f = ROOT / "data/boss_fx/distiller.json"
        d = json.loads(f.read_text())
        d["map"] = {"cell": CELL, "cols": COLS, "order": list(USED), "spots": spots}
        text = json.dumps(d, ensure_ascii=False, indent=2)
        f.write_text(re.sub(r"\[\s+([-\d.,\s]+?)\s+\]", lambda m: "[" + re.sub(r"\s+", " ", m[1]) + "]", text) + "\n")
    else:
        print(json.dumps(spots))


if __name__ == "__main__":
    main()
