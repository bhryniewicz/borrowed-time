#!/usr/bin/env python3
"""Surowe klatki → grafiki gry: python3 pack.py <surowe> (wynik: assets/anim/bonus_drum/).

Ocieplenie renderu cofnięte do fioletowej szarości panelu, lekka redukcja tonów z ditheringiem Bayera 4×4 (jak kamień
ramy panelu), rozklejenie alfy. Taśma bębna: 16 klatek w siatce 4×4 (WebP, klatka 520×576).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/anim/bonus_drum"
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5
STEPS = 26  # tony na kanał


def grade(c, gain=1.0):
    lum = c @ np.array([.3, .59, .11])
    c = lum[..., None] + (c - lum[..., None]) * .86          # złoto i emalia mniej jaskrawe
    cool = np.clip(1 - np.abs(c.max(-1) - c.min(-1)) * 4.5, 0, 1)[..., None]  # tylko szarości: kamień, żelazo
    lum = c @ np.array([.3, .59, .11])
    c = c * (1 - cool * .55) + lum[..., None] * cool * .55 * np.array([1.0, 1.0, 1.2])
    red = np.clip((c[..., 0] - c[..., 1] * 2.2 - c[..., 2]) * 6, 0, 1)[..., None]  # chorągwie: głębsza czerwień panelu
    c = c * (1 - red * np.array([.35, .3, -.2])) * gain
    return np.clip(c, 0, 1)


def dither(c):
    h, w = c.shape[:2]
    t = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
    g = np.sqrt(np.clip(c, 0, 1))                            # gęściej w cieniach
    return np.clip(np.round(g * STEPS + t * .85) / STEPS, 0, 1) ** 2


def rgb(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float32) / 255


def cut(raw, name, gain):
    c, a = rgb(raw / f"{name}_000.png"), rgb(raw / f"{name}_a_000.png")[..., :1]
    c = dither(grade(np.where(a > .01, c / np.maximum(a, .01), 0), gain))
    im = Image.fromarray((np.dstack([c, a]) * 255 + .5).astype(np.uint8))
    im.save(OUT / f"{name}.webp", quality=93, alpha_quality=100, method=6, exact=True)
    print(name, im.size, im.getbbox())


def tape(raw, name, gain):
    fr = [grade(rgb(raw / f"{name}_{i:03d}.png"), gain) for i in range(16)]
    h, w = fr[0].shape[:2]
    S = np.vstack([np.hstack([dither(f) for f in fr[r * 4:r * 4 + 4]]) for r in range(4)])
    Image.fromarray((S * 255 + .5).astype(np.uint8)).save(OUT / f"{name}.webp", quality=90, method=6)
    # światło płyty pola w zależności od kąta (dla symboli kładzionych shaderem): −67,5° … +67,5° co 45°/16
    L = {}
    for i in range(16):
        for f in range(-2, 3):
            a = np.radians(f * 45 - i * 45 / 16)              # kąt normalnej (góra dodatnia)
            y, z = np.sin(a), np.cos(a)
            if z < .3:
                continue
            v = h / 2 - 320 * y * 5 / (6 - z)
            if 6 < v < h - 6:
                L[round(np.degrees(a) / (45 / 16))] = float(fr[i][int(v) - 3:int(v) + 3, w // 2 - 120:w // 2 + 120].mean())
    print(name, w, h, json.dumps({k: round(L[k] / L[0], 2) for k in sorted(L)}))


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for n, g in (("housing_a", .95), ("housing_b", 1.2), ("pawl", 1.25)):
        cut(raw, n, g)
    for n, g in (("drum_iron", 1.25), ("drum_gold", 1.1)):
        if (raw / f"{n}_015.png").exists():
            tape(raw, n, g)
