#!/usr/bin/env python3
"""Gładkie maski blasku złapanego demona (biel, barwę daje ReelWinFxSym): python3 -B blask.py (z katalogu repo).
survivor_halo – łuna w kształcie kapsuły, zaczep w środku; survivor_rays – snop światła z otwartej kapsuły, zaczep u dołu."""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[6] / "assets/anim/reels_winfx/sym"


def save(name, a):
    a = np.clip(a, 0, 1)
    Image.fromarray(np.dstack([np.full((*a.shape, 3), 255, np.uint8), (a * 255).round().astype(np.uint8)])).save(OUT / name, optimize=True)


y, x = np.mgrid[0:70, 0:70] + .5
d = np.hypot(x - 35, np.maximum(np.abs(y - 35) - 9, 0))  # odległość od osi kapsuły
save("survivor_halo.png", np.exp(-(d / 13) ** 2) * np.clip((25.5 - d) / 9, 0, 1))
y, x = np.mgrid[0:140, 0:180] + .5
h = (136 - y) / 136  # 0 u brzegu kapsuły, 1 u góry
u = (x - 90) / (17 + 34 * np.clip(h, 0, 1))
streak = .62 + .38 * np.sin(u * 7.5 + 1) * np.sin(u * 17 + .4)
save("survivor_rays.png", np.exp(-(u / .72) ** 4) * streak * np.clip(1 - h, 0, 1) ** 1.3 * np.clip(h / .04, 0, 1))
