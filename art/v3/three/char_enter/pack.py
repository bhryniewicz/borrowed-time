#!/usr/bin/env python3
"""Klatki z render.mjs → taśmy gry (assets/anim/char_enter_3d/): python3 pack.py <katalog z podkatalogami postaci>
                                                              [postać …] [--style=b]

char_enter_3d_<id>.webp       przedmioty 3D w palecie (kolory.py), pierwiastek jasności (shader podnosi do kwadratu)
char_enter_3d_<id>_mask.webp  dane: R – stara ilustracja × światło, G – nowa × cień
char_enter_3d_<id>_id.png     numer kawałka starej ilustracji, pół rozdzielczości; tylko gdy ilustracja się rozpada
char_enter_3d_<id>_path.png   ruch kawałków: wiersz = początek / koniec migawki klatki, na kawałek 12 liczb float32 LE
                              zapisanych bajtami w RGBA8 (9 – macierz piksel → ilustracja kolumnami, 3 puste)
--style=b: malowane (malowanie.py) → char_enter_3d_<id>_b.webp i _b_mask.webp; _id i _path wspólne z wersją A.
Siatka 7 × 7 klatek 960×540. Import: taśma i maska VRAM Compressed (BC1), _id i _path bezstratne.
"""
import json
import shutil
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

from kolory import grade
from malowanie import paint

W, H, COLS = 960, 540, 7
OUT = Path(__file__).resolve().parents[4] / "assets/anim/char_enter_3d"
GAIN = {"butcher": 1.25, "clockmaker": 1.4}  # wyrównanie jasności; reszta 1,15
IDS = ("condemned", "butcher", "penitent", "gambler", "clockmaker")


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).copy()


def pieces(ids):
    """Numer kawałka rozlany na rozmyty brzeg (najbliższy znany), żeby smuga ruchu miała skąd brać ilustrację."""
    if (ids > 0).any():
        ids = ids[tuple(nd.distance_transform_edt(ids == 0, return_distances=False, return_indices=True))]
    return ids[::2, ::2]


def save(img, name, **opt):
    """Zapis w jednym kroku – import Godota uruchomiony w trakcie nie trafi na połowę pliku."""
    tmp = Path(tempfile.gettempdir()) / name
    img.save(tmp, **opt)
    part = OUT / f".{name}.part"
    shutil.copyfile(tmp, part)
    part.replace(OUT / name)
    tmp.unlink()


def frame(job):
    path, gain, soft = job
    rgb, mask = load(path), load(path.with_name(path.name.replace("rgb_", "mask_")))[..., (0, 2, 1)]
    if soft:
        rgb, mask = paint(rgb, mask)
    ids = load(path.with_name(path.name.replace("rgb_", "ids_")))[..., 0]
    return np.uint8(np.sqrt(grade(rgb, gain) / 255) * 255 + 0.5), mask, None if soft else pieces(ids)


def main():
    soft = "--style=b" in sys.argv
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    src = Path(names[0])
    OUT.mkdir(parents=True, exist_ok=True)
    for cid in names[1:] or IDS:
        d, name = src / cid, f"char_enter_3d_{cid}"
        rgb = sorted(d.glob("rgb_*.png"))
        rows = -(-len(rgb) // COLS)
        a, b = (np.zeros((rows * H, COLS * W, 3), np.uint8) for _ in range(2))
        g = np.zeros((rows * H // 2, COLS * W // 2), np.uint8)
        with ProcessPoolExecutor(3) as ex:
            for i, (art, mask, ids) in enumerate(ex.map(frame, [(f, GAIN.get(cid, 1.15), soft) for f in rgb])):
                y, x = i // COLS * H, i % COLS * W
                a[y:y + H, x:x + W], b[y:y + H, x:x + W] = art, mask
                if ids is not None:
                    g[y // 2:(y + H) // 2, x // 2:(x + W) // 2] = ids
        out = name + ("_b" if soft else "")
        save(Image.fromarray(a), f"{out}.webp", quality=92, method=6)
        save(Image.fromarray(b), f"{out}_mask.webp", lossless=True, quality=60, method=4, exact=True)
        parts = [out + ".webp", out + "_mask.webp"]
        if not soft:
            if ((g > 0) & (g < 255)).any():
                save(Image.fromarray(g), f"{name}_id.png", optimize=True)
                parts.append(name + "_id.png")
            data = json.loads((d / "data.json").read_text())
            h = np.zeros((len(rgb) * 2, data["pieces"], 12), "<f4")
            h[..., :9] = data["homs"]
            raw = np.frombuffer(h.tobytes(), np.uint8).reshape(len(h), -1, 4)
            save(Image.fromarray(raw, "RGBA"), f"{name}_path.png")
            parts.append(name + "_path.png")
        print(cid, len(rgb), "klatek,", " + ".join(f"{(OUT / s).stat().st_size / 1e6:.2f} MB" for s in parts), flush=True)


if __name__ == "__main__":
    main()
