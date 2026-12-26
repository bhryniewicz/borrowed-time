#!/usr/bin/env python3
"""Ilustracja Pokutnika od autora (26.12.2026, art/v3/src/char_screen_penitent_oryginal.png, 1330×1182) → kadr ekranu
1920×1080 (`char_screen_penitent`). Tylko kadr i skala (Lanczos), obrazu nie przemalowujemy. Oryginał jest prawie
kwadratowy, więc dosunięty do prawej; brakujący pas po lewej (pod kartą) = lustro brzegu coraz mocniej rozmyte."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
W, H, K, TOP = 1920, 1080, 1.25, 160  # skala i pierwszy wiersz oryginału w kadrze

src = Image.open(ROOT / "art/v3/src/char_screen_penitent_oryginal.png").convert("RGB")
w = round(src.width * K)
art = np.asarray(src.resize((w, H), Image.LANCZOS, box=(0, TOP, src.width, TOP + H / K)), np.float32)
pad = W - w
out = np.concatenate([art[:, np.minimum(np.arange(pad)[::-1], 90)], art], 1)  # dalej niż 90 px – sam brzeg (bez płomienia)
dist = np.clip((pad - np.arange(pad)) / 70, 0, 1)[None, :, None]  # przy szwie bez rozmycia – ciągłość
for sigma, k in ((14, dist), (45, np.clip(dist * 1.6 - 0.6, 0, 1))):
    soft = nd.gaussian_filter(out, (sigma, sigma, 0), mode="nearest")
    out[:, :pad] = out[:, :pad] * (1 - k) + soft[:, :pad] * k
grain = np.random.default_rng(1).uniform(-0.5, 0.5, out.shape)  # bez pasów na gładkim rozmyciu
grain[:, pad:] = 0
Image.fromarray(np.uint8(np.clip(out + grain + 0.5, 0, 255))).save(
    ROOT / "assets/sprites/characters/screen/char_screen_penitent.png", optimize=True)
