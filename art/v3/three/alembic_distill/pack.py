#!/usr/bin/env python3
"""Surowe klatki → grafiki gry: python3 pack.py <surowe> (wynik: assets/ui/alembic_distill/).

Barwy cofnięte ku palecie panelu (kamień i żelazo – fioletowa szarość, szkło – zieleń `grace`), lekka redukcja tonów
z ditheringiem Bayera 4×4 (jak rama panelu), rozklejenie alfy. Taśma bębna: 16 klatek 338×374 w siatce 4×4 (WebP).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/alembic_distill"
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5
STEPS = 26
LUM = np.array([.3, .59, .11])


def grade(c, gain=1.0):
    lum = (c @ LUM)[..., None]
    c = lum + (c - lum) * .84
    green = np.clip((c[..., 1] - np.maximum(c[..., 0], c[..., 2])) * 5, 0, 1)[..., None]
    lum = (c @ LUM)[..., None]
    c = c * (1 - green * .62) + lum * np.array([.80, 1.10, .84]) * green * .62  # szkło w zieleni `grace-dark`
    cool = np.clip(1 - (c.max(-1) - c.min(-1)) * 4.5, 0, 1)[..., None] * (1 - green)
    c = c * (1 - cool * .55) + lum * cool * .55 * np.array([1.0, 1.0, 1.2])
    return np.clip(c * gain, 0, 1)


def dither(c):
    h, w = c.shape[:2]
    t = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w, None]
    return np.clip(np.round(np.sqrt(np.clip(c, 0, 1)) * STEPS + t * .85) / STEPS, 0, 1) ** 2


def rgb(p):
    return np.asarray(Image.open(p).convert("RGB")).astype(np.float32) / 255


def cut(raw, name, gain):
    c, a = rgb(raw / f"{name}_000.png"), rgb(raw / f"{name}_a_000.png")[..., :1]
    c = dither(grade(np.where(a > .01, c / np.maximum(a, .01), 0), gain))
    im = Image.fromarray((np.dstack([c, a]) * 255 + .5).astype(np.uint8))
    im.save(OUT / f"{name}.png", optimize=True)
    print(name, im.size, im.getbbox())


def tape(raw, name, gain):
    fr = [dither(grade(rgb(raw / f"{name}_{i:03d}.png"), gain)) for i in range(16)]
    s = np.vstack([np.hstack(fr[r * 4:r * 4 + 4]) for r in range(4)])
    Image.fromarray((s * 255 + .5).astype(np.uint8)).save(OUT / f"{name}.webp", quality=90, method=6)
    print(name, s.shape)


def photo(raw):
    """Zdjęcie na druk: komórka 3 px jak na pozostałych odbitkach."""
    im = Image.fromarray((grade(rgb(raw / "photo_000.png"), 1.25) * 255).astype(np.uint8)).resize((126, 105), Image.BOX)
    c = dither(np.asarray(im).astype(np.float32) / 255)
    Image.fromarray((c * 255 + .5).astype(np.uint8)).resize((378, 315), Image.NEAREST).save(OUT / "photo_wheel.png", optimize=True)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for n, g in (("frame", 1.15), ("pawl", 1.3), ("console", 1.1), ("key_go", 1.2), ("key_take", 1.25)):
        if (raw / f"{n}_000.png").exists():
            cut(raw, n, g)
    for n, g in (("drum_win", 1.2), ("drum_lose", 1.35)):
        if (raw / f"{n}_015.png").exists():
            tape(raw, n, g)
    if (raw / "photo_000.png").exists():
        photo(raw)
