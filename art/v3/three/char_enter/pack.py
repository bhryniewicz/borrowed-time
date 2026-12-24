#!/usr/bin/env python3
"""Klatki z render.mjs → taśmy gry (assets/anim/char_enter_3d/): python3 pack.py <katalog z podkatalogami postaci>

char_enter_3d_<id>.webp       przedmioty 3D w palecie (kolory.py), pierwiastek jasności (shader podnosi do kwadratu)
char_enter_3d_<id>_mask.webp  dane: R – stara ilustracja × światło, G – nowa × cień
char_enter_3d_<id>_id.png     numer kawałka starej ilustracji, pół rozdzielczości; tylko gdy ilustracja się rozpada
char_enter_3d_<id>_path.png   ruch kawałków: wiersz = początek / koniec migawki klatki, na kawałek 12 liczb float32 LE
                              zapisanych bajtami w RGBA8 (9 – macierz piksel → ilustracja kolumnami, 3 puste)
Siatka 7 × 7 klatek 960×540. Import: taśma i maska VRAM Compressed (BC1), _id i _path bezstratne.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

from kolory import grade

W, H, COLS = 960, 540, 7
OUT = Path(__file__).resolve().parents[4] / "assets/anim/char_enter_3d"
GAIN = 1.15
IDS = ("condemned", "butcher", "penitent", "gambler", "clockmaker")


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).copy()


def pieces(ids):
    """Numer kawałka rozlany na rozmyty brzeg (najbliższy znany), żeby smuga ruchu miała skąd brać ilustrację."""
    if (ids > 0).any():
        ids = ids[tuple(nd.distance_transform_edt(ids == 0, return_distances=False, return_indices=True))]
    return ids[::2, ::2]


def main():
    src = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for cid in sys.argv[2:] or IDS:
        d, name = src / cid, f"char_enter_3d_{cid}"
        rgb = sorted(d.glob("rgb_*.png"))
        rows = -(-len(rgb) // COLS)
        a, b = (np.zeros((rows * H, COLS * W, 3), np.uint8) for _ in range(2))
        g = np.zeros((rows * H // 2, COLS * W // 2), np.uint8)
        for i, f in enumerate(rgb):
            s = np.s_[i // COLS * H:(i // COLS + 1) * H, i % COLS * W:(i % COLS + 1) * W]
            a[s] = np.sqrt(grade(load(f), GAIN) / 255) * 255 + 0.5
            b[s] = load(d / f.name.replace("rgb_", "mask_"))[..., (0, 2, 1)]
            half = np.s_[i // COLS * H // 2:(i // COLS + 1) * H // 2, i % COLS * W // 2:(i % COLS + 1) * W // 2]
            g[half] = pieces(load(d / f.name.replace("rgb_", "ids_"))[..., 0])
        Image.fromarray(a).save(OUT / f"{name}.webp", quality=92, method=6)
        Image.fromarray(b).save(OUT / f"{name}_mask.webp", lossless=True, quality=60, method=4, exact=True)
        parts = [".webp", "_mask.webp", "_path.png"]
        if ((g > 0) & (g < 255)).any():
            Image.fromarray(g).save(OUT / f"{name}_id.png", optimize=True)
            parts.append("_id.png")
        data = json.loads((d / "data.json").read_text())
        h = np.zeros((len(rgb) * 2, data["pieces"], 12), "<f4")
        h[..., :9] = data["homs"]
        Image.fromarray(np.frombuffer(h.tobytes(), np.uint8).reshape(len(h), -1, 4), "RGBA").save(OUT / f"{name}_path.png")
        print(cid, len(rgb), "klatek,", data["pieces"], "kawałków,",
              " + ".join(f"{(OUT / (name + s)).stat().st_size / 1e6:.2f} MB" for s in parts))


main()
