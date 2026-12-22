#!/usr/bin/env python3
"""Stan AKTYWNEJ zakładki prawego panelu v6 – 3 warianty do wyboru (23.12.2026, autor: „aktywna zakładka nie wygląda
dobrze”). Kształt z grafiki ramy (prawdziwe światło łuku, nie wzór), siatka 2 px ekranu jak ikony zakładek, tylko
tokeny palety, alfa 0/255 (przejścia ditherem). PanelTabButton rysuje ×2 (Nearest) pod ikoną; płótno 48×90 lp,
środek ikony w (24, 56) lp.

  1 `ember`  – wnęka wciśnięta (cień pod łukiem), żar od parapetu (taśma 4 klatek);
  2 `eye`    – zapalone oko w szpicu łuku i cienka kościana linia na parapecie, wnęka bez zmian;
  3 `slab`   – jaśniejszy kamień wysunięty do przodu (faza światła, twardy cień).
  `recess`   – wnęka NIEAKTYWNEJ zakładki, gdy inna jest otwarta (cień od łuku).
Ikony nieaktywnych: tab-<id>[-ready]-dim.png – ikona zwykła o stopień ciemniejsza na rampie tokenów.
Wyjście: assets/ui/side_panel/v6/tabs/. Użycie: python3 art/v3/gen_panel_tab_active.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
V6 = ROOT / "assets/ui/side_panel/v6"
OUT = V6 / "tabs"
W, H, CX, CY = 48, 90, 24, 56
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]
       if len(t["value"]) == 7}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32
TABS = {"machines": "tab_machines", "shop": "tab_shop", "alembic": "tab_soon"}
DIM = {"bone": "flesh", "bone-shade": "flesh-dark", "flesh": "flesh-dark", "flesh-dark": "ash-light",
       "ash-light": "panel", "panel": "wall-seam", "wall-seam": "void-2", "alarm": "blood", "blood": "scab",
       "scab": "scab-dark", "scab-dark": "scab-deep"}
EYE = ["......kkkkk......",
       "....kkfffffkk....",
       "..kkfssbbbssfkk..",
       "kkfssbraaarbssfkk",
       "kfssbbraaarbbssfk",
       "kkfssbraaarbssfkk",
       "..kkfssbbbssfkk..",
       "....kkfffffkk....",
       "......kkkkk......"]


def rgba(n):
    v = TOK[n].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def bayer():
    return np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]


def opening(frame, cx, cy):
    """Światło łuku (True = wnęka) na płótnie lp: od osi na boki do pierwszego jasnego kamienia."""
    x0, y0 = cx - CX * 2, cy - CY * 2
    left, right = [], []
    for y in range(y0, y0 + H * 2):
        row = frame[y]
        xs = [next((d for d in range(60) if row[cx + s * d] >= 44), 60) for s in (-1, 1)]
        left.append(xs[0])
        right.append(xs[1])
    # nity i ziarno kamienia: wygładzenie krawędzi medianą
    left, right = ndimage.median_filter(left, 9), ndimage.median_filter(right, 9)
    # głowice i bazy kolumn: wnęka nigdzie nie szersza niż między trzonami (rzędy tuż nad i pod środkiem ikony)
    left = np.minimum(left, int(np.median(left[CY * 2 - 16:CY * 2 + 24])))
    right = np.minimum(right, int(np.median(right[CY * 2 - 16:CY * 2 + 24])))
    m = np.zeros((H * 2, W * 2), bool)
    for i in range(H * 2):
        if min(left[i], right[i]) > 1:
            m[i, max(0, CX * 2 - left[i] + 1):min(W * 2, CX * 2 + right[i])] = True
    m[:max(0, 852 - 6 - y0)] = False
    m[1003 - y0:] = False
    return m.reshape(H, 2, W, 2).mean((1, 3)) >= 0.75


def put(img, mask, name):
    img[mask] = rgba(name)


def dither(img, inside, val, ramp):
    """val 0…1 → rampa (indeks 0 = przezroczyste) z ditherem Bayera."""
    k = np.floor(np.clip(val, 0, 0.999) * (len(ramp) - 1) + bayer()).astype(int)
    for i, n in enumerate(ramp):
        if n is not None:
            put(img, inside & (k == i), n)


def shade_top(img, inside, depth, ramp=(None, "iron-shadow", "void-deep")):
    """Cień wpuszczenia: od kamienia łuku w głąb, mocniejszy u góry i z lewej."""
    pad = np.pad(inside, 1)
    d = ndimage.distance_transform_edt(pad)[1:-1, 1:-1]
    yy = np.mgrid[0:H, 0:W][0]
    top = np.clip(1 - (yy - 8) / 60, 0, 1)
    dither(img, inside, np.clip(1 - d / depth, 0, 1) * (0.45 + 0.75 * top), ramp)


def ember(inside, f):
    img = np.zeros((H, W, 4), np.uint8)
    shade_top(img, inside, 11, (None, "iron-shadow", "void-deep", "void-deep"))
    ys, xs = np.nonzero(inside)
    sill = ys.max()
    yy, xx = np.mgrid[0:H, 0:W]
    half = np.maximum(inside.sum(1)[:, None] / 2, 1)
    ax = np.abs(xx - CX + 0.5) / half
    ph = f * np.pi / 2
    tongue = 5 * np.sin(xx * 0.42 + ph) + 3 * np.sin(xx * 0.9 - ph * 1 + 1)
    reach = 40 + tongue * (1 - ax * 0.6)
    v = np.clip(1 - (sill - yy) / reach, 0, 1) ** 1.35 * (1 - 0.45 * ax ** 2)
    glow = np.zeros_like(img)
    dither(glow, inside, v * 0.98, [None, "scab-deep", "scab-dark", "scab", "blood"])
    a = glow[..., 3] > 0
    img[a] = glow[a]
    line = inside & (yy == sill)
    put(img, line, "scab")
    put(img, line & (ax < 0.7 + 0.08 * np.sin(ph)), "blood")
    put(img, line & (ax < 0.3), "alarm")
    # iskry: wolno w górę, po jednej ścieżce na iskrę
    for i, (sx, sy) in enumerate([(-13, 30), (9, 38), (15, 22), (-6, 46)]):
        y = sill - sy - ((f + i) % 4) * 2
        x = CX + sx + (f + i) % 2
        if inside[y, x]:
            img[y, x] = rgba("alarm" if (f + i) % 4 < 2 else "blood")
    return img


def eye(inside):
    img = np.zeros((H, W, 4), np.uint8)
    key = {"k": "ink", "f": "flesh-dark", "s": "bone-shade", "b": "bone", "r": "blood", "a": "alarm"}
    ys = np.nonzero(inside)[0]
    y0, x0 = 24, CX - len(EYE[0]) // 2 - 1
    # przygaszona poświata oka (dither, bez zmiany wnęki)
    yy, xx = np.mgrid[0:H, 0:W]
    r = np.hypot((xx - CX + 0.5) / 1.5, yy - y0 - 4)
    dither(img, inside, np.clip(1 - r / 11, 0, 1) * 0.9, [None, "scab-deep", "scab-dark"])
    for j, row in enumerate(EYE):
        for i, c in enumerate(row):
            if c in key:
                img[y0 + j, x0 + i] = rgba(key[c])
    sill = ys.max() - 1
    xs = np.nonzero(inside[sill])[0]
    img[sill, xs[0] + 4:xs[-1] - 3] = rgba("bone-shade")
    img[sill, CX - 6:CX + 6] = rgba("bone")
    img[sill + 1, xs[0] + 4:xs[-1] - 3] = rgba("ink")
    return img


def slab(inside):
    img = np.zeros((H, W, 4), np.uint8)
    rng = np.random.default_rng(7)
    put(img, inside, "void-deep")
    s = ndimage.binary_erosion(inside, np.ones((3, 3)))
    s = s & ~np.roll(~inside, (-2, -1), (0, 1))  # miejsce na twardy cień z prawej i u dołu
    noise = ndimage.gaussian_filter(rng.random((H, W)), 1.6)
    noise = (noise - noise.min()) / np.ptp(noise)
    yy = np.mgrid[0:H, 0:W][0]
    k = np.clip(0.75 - (yy - 10) / 110 + (noise - 0.5) * 0.55, 0, 1)
    dither(img, s, k, ["void-2", "wall-seam", "panel", "panel"])
    inner = ndimage.binary_erosion(s, np.ones((3, 3)))
    rim = s & ~inner
    lit = rim & ~np.roll(s, (1, 1), (0, 1))
    put(img, rim, "wall-seam")
    put(img, lit, "ash-light")
    put(img, lit & (rng.random((H, W)) < 0.12), "flesh-dark")
    return img


def recess(inside):
    img = np.zeros((H, W, 4), np.uint8)
    shade_top(img, inside, 13, (None, "iron-shadow", "void-deep"))
    return img


def dim_icon(src, dst):
    a = np.asarray(Image.open(src).convert("RGBA")).copy()
    o = a.copy()
    for k, v in DIM.items():
        o[(a == rgba(k)).all(-1)] = rgba(v)
    Image.fromarray(o, "RGBA").save(dst)


def main():
    parts = [np.asarray(Image.open(V6 / f"side-panel-{n}.png").convert("RGB")).astype(float).mean(2)
             for n in ("top", "bottom")]
    frame = np.concatenate(parts, 0)
    centers = json.loads((V6 / "side-panel-slots.json").read_text())["_tab_icon_c"]
    for tab, slot in TABS.items():
        m = opening(frame, *centers[slot])
        out = {"ember": np.concatenate([ember(m, f) for f in range(4)], 1), "eye": eye(m), "slab": slab(m),
               "recess": recess(m)}
        for k, img in out.items():
            Image.fromarray(img, "RGBA").save(OUT / f"tab-{tab}-{k}.png")
        dim_icon(OUT / f"tab-{tab}.png", OUT / f"tab-{tab}-dim.png")
    dim_icon(OUT / "tab-alembic-ready.png", OUT / "tab-alembic-ready-dim.png")


if __name__ == "__main__":
    main()
