#!/usr/bin/env python3
"""Klatki z render.mjs → assets/sprites/v3/bonus_entry/.  python3 pack.py <katalog z podkatalogami blast, slam>

blast: arkusz 6×6 klatek 512×384 (kanały = żar, światło dymu, krycie – barwy nadaje shaders/bonus_blast).
slam: klatki przycięte i ułożone półkami jak ../controller/pack.py (+ .json z położeniami); po zniknięciu stempla lecą
same drobiazgi, więc klatki są o ćwierć mniejsze. Import obu: VRAM Compressed + High Quality (BC7) – karta trzyma
ćwierć tego, co bez kompresji."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "controller")]
import pack as cp  # noqa: E402  (../controller/pack.py)

OUT = HERE.parents[3] / "assets/sprites/v3/bonus_entry"
CELL = (512, 384)
STAMP_GONE = 14 + 1 + 9                  # slam.js: uderzenie, klatka po nim, odlot stempla


def blast(src, name):
    files = sorted((src / name).glob("f_*.png"))
    w, h = CELL
    sheet = Image.new("RGB", (6 * w, 6 * h))
    for i, f in enumerate(files):
        sheet.paste(Image.open(f).convert("RGB").resize(CELL, Image.LANCZOS), (i % 6 * w, i // 6 * h))
    sheet.save(OUT / f"bonus_{name}.webp", quality=90, method=5)
    print(name, sheet.size, (OUT / f"bonus_{name}.webp").stat().st_size // 1024, "KB")


def brush(im, size):
    """Plamy pędzla (Kuwahara 3×3 w czterech ćwiartkach) w mniejszej skali – mniejszy arkusz, miękko jak ilustracje."""
    a = np.asarray(cp.premul(im.resize(size, Image.LANCZOS))).astype(np.float32)
    m = cv2.blur(a, (3, 3))
    v = (cv2.blur(a * a, (3, 3)) - m * m).sum(-1)
    best, var = m.copy(), np.full(v.shape, 1e9, np.float32)
    for dx in (-1, 1):
        for dy in (-1, 1):
            q, w = np.roll(m, (dy, dx), (0, 1)), np.roll(v, (dy, dx), (0, 1))
            k = w < var
            best[k], var[k] = q[k], w[k]
    # rozżarzone krawędzie wracają do palety: bez pomarańczu i żółci (zieleń nie wyższa od błękitu)
    best[..., 1] = np.minimum(best[..., 1], best[..., 2] * 1.02)
    al = np.maximum(best[..., 3:], 1)
    best[..., :3] = np.minimum(best[..., :3] / al * 255, 255)
    if best[..., 3].max() <= cp.MIN_A:  # pusta klatka: pack przycina do rysunku – zostaje jeden prawie niewidoczny piksel
        best[size[1] // 2, size[0] // 2] = (0, 0, 0, cp.MIN_A + 1)
    return Image.fromarray(best.round().clip(0, 255).astype(np.uint8), "RGBA")


def slam(src, name):
    tmp = src / f"{name}_brush"
    tmp.mkdir(exist_ok=True)
    for f in (src / name).glob("f_*.png"):
        i = int(f.stem[2:])
        brush(Image.open(f), (720, 405) if STAMP_GONE <= i < 48 else (960, 540)).save(tmp / f.name)
    cp.OUT, cp.HIT, cp.REST, cp.TAPE, cp.TOTAL = OUT, *[10 ** 6] * 4
    files = sorted(tmp.glob("f_*.png"))
    rows = cp.pack(files, f"bonus_{name}", 4096)
    (OUT / f"bonus_{name}.json").write_text("[\n" + ",\n".join("  " + json.dumps(r) for r in rows) + "\n]\n")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    src = Path(sys.argv[1])
    for n in sys.argv[2:] or ["blast", "slam"]:
        (slam if n == "slam" else blast)(src, n)
