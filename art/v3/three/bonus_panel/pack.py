#!/usr/bin/env python3
"""Surowe klatki → grafiki gry: python3 pack.py <surowe> (wynik: assets/ui/side_panel/bonus/lower_*).

Metal jak rama wielkiego bębna (../bonus_drum/pack.py: zimna szarość, lekka redukcja tonów z ditheringiem); kamień
za ramami – czerwień kamienia `side-panel-top.png`. Przekładnia: 24 klatki w siatce 6×4 (WebP).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bonus_drum"))
from pack import ROOT, dither, grade, rgb  # noqa: E402

OUT = ROOT / "assets/ui/side_panel/bonus"
LUM = np.array([.3, .59, .11])
# otwory okien w układzie lower_frame (panel.js PLATE, GEARS): środek, rozmiar, ścięcie rogu
HOLES = [(259, 189, 282, 84, 13), (259, 352, 282, 166, 13)]


def holes(size):
    k = 4
    im = Image.new("L", (size[0] * k, size[1] * k))
    for x, y, w, h, c in HOLES:
        w, h = w / 2, h / 2
        pts = [(-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c)]
        ImageDraw.Draw(im).polygon([((x + a) * k, (y + b) * k) for a, b in pts], fill=255)
    return np.asarray(im.resize(size, Image.BOX)).astype(np.float32)[..., None] / 255


def cut(raw, name, gain, out, stone=False):
    c, a = rgb(raw / f"{name}_000.png"), rgb(raw / f"{name}_a_000.png")[..., :1]
    c = np.where(a > .01, c / np.maximum(a, .01), 0)
    o = grade(c, gain)
    if stone:
        m = rgb(raw / f"{name}_m_000.png")[..., :1]
        lum = np.clip((c @ LUM)[..., None] * 1.15, 0, 1)
        o = o * (1 - m) + np.clip(lum * np.array([1.0, .30, .31]) + np.clip(lum - .24, 0, 1) * np.array([.9, .1, .1]), 0, 1) * m
        a = a * (1 - holes((a.shape[1], a.shape[0])))
    im = Image.fromarray((np.dstack([dither(o), a]) * 255 + .5).astype(np.uint8))
    im.save(OUT / f"{out}.png", optimize=True)
    print(out, im.size, im.getbbox())


def tape(raw, gain, cols=6):
    fr = [dither(np.clip(rgb(raw / f"gears_{i:03d}.png") * gain, 0, 1)) for i in range(24)]
    sheet = np.vstack([np.hstack(fr[r * cols:(r + 1) * cols]) for r in range(24 // cols)])
    im = Image.fromarray((sheet * 255 + .5).astype(np.uint8))
    im.save(OUT / "lower_gears.webp", quality=92, method=6)
    print("lower_gears", im.size)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    cut(raw, "lower", 1.0, "lower_frame", True)
    cut(raw, "plate", 1.1, "lower_plate")
    cut(raw, "hatch", 1.1, "lower_hatch")
    if (raw / "gears_023.png").exists():
        tape(raw, 1.7)
