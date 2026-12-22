#!/usr/bin/env python3
"""Ikona odświeżenia sklepu (siódmy kamień półki, 23.12.2026 – autor: „klasyczna ikonka, dostosowana pod nas”).

Dwie zawinięte strzałki (kute z kości, krew na jednym ostrzu) na siatce 40×40, w grze ×2 (Nearest). ŚCIŚLE tokeny
palety, alfa 0/255, obrys 1 px `void`, światło z lewej-góry liczone po obrocie. Taśma FRAMES klatek = pół obrotu
(kształt ma symetrię 180°, więc dwa przebiegi = pełny obrót).
Wyjście: assets/ui/shop/shop_reset[_lit|_off].png (taśmy poziome). Użycie: python3 art/v3/gen_shop_reset_icon.py
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/shop"
N, SS, FRAMES = 40, 16, 6
R, HALF = 12.6, 2.7  # promień pierścienia i pół grubości trzonu
SPAN = 116.0  # długość trzonu jednej strzałki (stopnie)
HEAD_HALF, HEAD_DEG = 6.4, 46.0  # pół szerokości i długość grotu
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
RAMPS = {
    "": ["ash-light", "flesh-dark", "flesh", "bone-shade", "bone"],
    "_lit": ["flesh-dark", "flesh", "bone-shade", "bone", "bone"],
    "_off": ["void-2", "wall-seam", "panel", "ash-light", "ash-light"],
}
GORE = {"": ["scab-deep", "scab-dark", "scab", "blood", "blood"],
        "_lit": ["scab-dark", "scab", "blood", "blood", "alarm"], "_off": RAMPS["_off"]}


def rgba(name):
    v = TOK[name].lstrip("#")
    return tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def pt(r, deg):
    a = math.radians(deg)
    c = N * SS / 2
    return (c + r * SS * math.cos(a), c + r * SS * math.sin(a))


def arrow(start):
    """Maska (nadpróbkowana) strzałki zgodnej z ruchem wskazówek od kąta `start`."""
    im = Image.new("L", (N * SS, N * SS))
    d = ImageDraw.Draw(im)
    steps = [start + SPAN * i / 60 for i in range(61)]
    # trzon zwęża się ku ogonowi
    def half(i):
        return HALF * (0.45 + 0.55 * min(1.0, i / 26))
    d.polygon([pt(R + half(i), a) for i, a in enumerate(steps)]
              + [pt(R - half(i), a) for i, a in reversed(list(enumerate(steps)))], fill=255)
    e = steps[-1] - 3
    d.polygon([pt(R + HEAD_HALF, e), pt(R + 0.4, e + HEAD_DEG), pt(R - HEAD_HALF, e)], fill=255)
    return np.asarray(im) > 0


def down(m):
    return m.reshape(N, SS, N, SS).mean((1, 3)) > 0.5


def frame(rot, state):
    out = np.zeros((N, N, 4), np.uint8)
    yy, xx = np.mgrid[0:N, 0:N] + 0.5
    for k in range(2):
        start = rot + 180 * k - 150
        m = down(arrow(start))
        dist = ndimage.gaussian_filter(ndimage.distance_transform_edt(np.pad(m, 2)), 0.8)[2:-2, 2:-2]
        gy, gx = np.gradient(dist)
        lum = 2.0 + 2.6 * (gx * 0.6 + gy * 0.8)  # stok ku górze-lewej jaśniejszy
        lum = np.clip(np.round(lum), 0, 4).astype(int)
        ang = (np.degrees(np.arctan2(yy - N / 2, xx - N / 2)) - start) % 360
        gore = ang > SPAN + HEAD_DEG * 0.38 + 6 * np.sin(np.hypot(xx - N / 2, yy - N / 2) * 1.9)
        gore &= ang < 300
        for y, x in zip(*np.nonzero(m)):
            ramp = GORE if gore[y, x] else RAMPS
            out[y, x] = rgba(ramp[state][lum[y, x]])
    solid = out[..., 3] > 0
    ring = ndimage.binary_dilation(solid, np.ones((3, 3))) & ~solid
    out[ring] = rgba("void" if state != "_off" else "iron-shadow")
    return out


def main():
    for state in RAMPS:
        strip = np.concatenate([frame(180 / FRAMES * i, state) for i in range(FRAMES)], 1)
        Image.fromarray(strip, "RGBA").save(OUT / f"shop_reset{state}.png")


if __name__ == "__main__":
    main()
