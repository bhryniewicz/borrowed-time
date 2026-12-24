#!/usr/bin/env python3
"""Klatki z render.mjs → taśmy gry (assets/anim/char_enter_3d/): python3 pack.py <katalog z podkatalogami postaci>

char_enter_3d_<id>.webp       przedmioty 3D (RGB, stratny), siatka 7 × 7 klatek 960×540
char_enter_3d_<id>_mask.webp  dane (bezstratny): R – stara ilustracja × światło, G – numer jej kawałka, B – nowa × cień
char_enter_3d_<id>_path.png   ruch kawałków: wiersz = początek / koniec migawki klatki, na kawałek 12 liczb float32 LE
                              zapisanych bajtami w RGBA8 (9 – macierz piksel → ilustracja kolumnami, 3 puste)
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

W, H, COLS = 960, 540, 7
OUT = Path(__file__).resolve().parents[4] / "assets/anim/char_enter_3d"
IDS = ("condemned", "butcher", "penitent", "gambler", "clockmaker")


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).copy()


def mask(m, ids):
    """Numer kawałka rozlany na rozmyty brzeg (najbliższy znany), żeby smuga ruchu miała skąd brać ilustrację."""
    if (ids > 0).any():
        ids = ids[tuple(nd.distance_transform_edt(ids == 0, return_distances=False, return_indices=True))]
    old, new = m[..., 0], m[..., 2]
    ids = np.where(old > 0, ids, 0)
    # najsłabsze 2 poziomy to szum losowych cieni – bez nich plik jest mniejszy, a brzegi zostają
    old, new = (np.where(v > 252, 255, v & 0xFE) for v in (old, new))
    return np.dstack([old, ids, new]).astype(np.uint8)


def main():
    src = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for cid in sys.argv[2:] or IDS:
        d, name = src / cid, f"char_enter_3d_{cid}"
        rgb = sorted(d.glob("rgb_*.png"))
        rows = -(-len(rgb) // COLS)
        a, b = (np.zeros((rows * H, COLS * W, 3), np.uint8) for _ in range(2))
        for i, f in enumerate(rgb):
            s = np.s_[i // COLS * H:(i // COLS + 1) * H, i % COLS * W:(i % COLS + 1) * W]
            a[s] = load(f)
            b[s] = mask(load(d / f.name.replace("rgb_", "mask_")), load(d / f.name.replace("rgb_", "ids_"))[..., 0])
        Image.fromarray(a).save(OUT / f"{name}.webp", quality=88, method=6)
        Image.fromarray(b).save(OUT / f"{name}_mask.webp", lossless=True, quality=60, method=4, exact=True)
        data = json.loads((d / "data.json").read_text())
        h = np.zeros((len(rgb) * 2, data["pieces"], 12), "<f4")
        h[..., :9] = data["homs"]
        Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(len(h), -1, 4), "RGBA").save(OUT / f"{name}_path.png")
        print(cid, len(rgb), "klatek,", data["pieces"], "kawałków,",
              " + ".join(f"{(OUT / (name + s)).stat().st_size / 1e6:.2f} MB" for s in (".webp", "_mask.webp", "_path.png")))


main()
