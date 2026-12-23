#!/usr/bin/env python3
"""Klatki z render.mjs → grafiki gry (assets/sprites/v3/credit_hour/). python3 pack.py <katalog klatek>

credit-dater.png       540×620 RGBA – korpus datownika z pustym okienkiem, obrys 3 px `void`
credit-dater-drum.webp siatka 6 × 6 po 372×236 – bęben: 18 faz pola jasnego, potem 18 faz bordowego
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/sprites/v3/credit_hour"
BODY, WIN, COLS, PHASES = (540, 620), (372, 236), 6, 18
VOID = (0x1B, 0x1A, 0x1D)
LINE = 5  # obrys w pikselach renderu ×2


def main() -> None:
    src = Path(sys.argv[1])
    a = np.asarray(Image.open(src / "body.png").convert("RGBA"), np.float32) / 255
    al = a[..., 3]
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (LINE * 2 + 1, LINE * 2 + 1))
    wide = cv2.dilate(al, k)
    rgb = (a[..., :3] * al[..., None] + np.array(VOID, np.float32) / 255 * (wide - al)[..., None]) / \
        np.maximum(wide, 1e-4)[..., None]
    out = np.dstack([rgb, wide])
    Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").resize(BODY, Image.LANCZOS) \
        .save(OUT / "credit-dater.png", optimize=True)
    sheet = Image.new("RGB", (WIN[0] * COLS, WIN[1] * (2 * PHASES // COLS)))
    for i in range(2 * PHASES):
        im = Image.open(src / f"drum_{i // PHASES}_{i % PHASES:02d}.png").convert("RGB").resize(WIN, Image.LANCZOS)
        sheet.paste(im, (i % COLS * WIN[0], i // COLS * WIN[1]))
    sheet.save(OUT / "credit-dater-drum.webp", quality=90, method=6)
    print("gotowe:", OUT)


main()
