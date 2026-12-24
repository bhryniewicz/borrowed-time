#!/usr/bin/env python3
"""Warstwy z render.mjs → assets/ui/clock/. python3 pack.py <katalog klatek>

Wszystkie warstwy w kadrze 160×160 px gry, zapis ×2 (320×320, `display_scale` 0.5): clock-<warstwa>.png,
clock-glow.png (jasność poświaty alarmu), clock-glass.png (odblask szkła), clock-move.webp (48 klatek 8 × 6,
wycinek okna mechanizmu 140×140 ×2 = kadr od (90, 98)).
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/clock"
SIZE, CY = 320, 168  # kadr i środek tarczy w pikselach pliku
VOID = np.array((0x1B, 0x1A, 0x1D), np.float32) / 255
LINED = {"case", "hand_a", "hand_b", "back"}
WIN, COLS, FRAMES = (90, 98, 140), 8, 48


def paint(rgb: np.ndarray, r: int) -> np.ndarray:
    """Filtr Kuwahary – płaskie pociągnięcia zamiast gładkiego renderu."""
    k, h, w = r + 1, *rgb.shape[:2]
    m = cv2.boxFilter(rgb, -1, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REPLICATE)
    v = (cv2.boxFilter(rgb * rgb, -1, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REPLICATE) - m * m).sum(-1)
    best, out = np.full((h, w), 1e9, np.float32), rgb.copy()
    for dy, dx in ((0, 0), (-r, 0), (0, -r), (-r, -r)):
        t = np.float32([[1, 0, -dx], [0, 1, -dy]])
        mm = cv2.warpAffine(m, t, (w, h), borderMode=cv2.BORDER_REPLICATE)
        vv = cv2.warpAffine(v, t, (w, h), borderMode=cv2.BORDER_REPLICATE)
        pick = vv < best
        best[pick], out[pick] = vv[pick], mm[pick]
    return out


def layer(src: Path, line: int, brush: int = 4) -> Image.Image:
    a = np.asarray(Image.open(src).convert("RGBA"), np.float32) / 255
    al = a[..., 3:]
    pre = paint(a[..., :3] * al, brush)
    if line:
        k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (line * 2 + 1, line * 2 + 1))
        wide = cv2.dilate(al[..., 0], k)[..., None]
        pre, al = pre + VOID * (wide - al), wide
    im = cv2.resize(np.dstack([pre, al]), (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    rgb = np.where(im[..., 3:] > 1e-3, im[..., :3] / np.maximum(im[..., 3:], 1e-3), VOID)
    return Image.fromarray((np.clip(np.dstack([rgb, im[..., 3]]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def main() -> None:
    src = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for f in sorted(src.glob("*.png")):
        if not f.stem.startswith("move_"):
            layer(f, 5 if f.stem in LINED else 0).save(OUT / f"clock-{f.stem.replace('_', '-')}.png", optimize=True)
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    d = np.hypot(x - 159.5, y - CY + 0.5) / 2
    glow = np.clip(np.where(d < 47, 0.08 + 0.57 * (d / 47) ** 7, 0.65 * np.exp(-(((d - 47) / 13) ** 2))), 0, 1)
    glow *= np.clip((79 - np.hypot(x - 159.5, y - 159.5) / 2) / 8, 0, 1)
    white = np.full((SIZE, SIZE, 3), 255, np.uint8)
    Image.fromarray(np.dstack([white, (glow * 255).astype(np.uint8)]), "RGBA").save(OUT / "clock-glow.png")
    moon = np.clip((46 - d) * 1.2, 0, 1) * np.clip((np.hypot(x - 178, y - CY - 20) / 2 - 44) * 0.6, 0, 1)
    Image.fromarray(np.dstack([white, (moon * 40).astype(np.uint8)]), "RGBA").save(OUT / "clock-glass.png")
    x0, y0, w = WIN
    if (src / "move_47.png").exists():
        sheet = Image.new("RGB", (w * COLS, w * FRAMES // COLS))
        for i in range(FRAMES):
            im = layer(src / f"move_{i:02d}.png", 0, 3).convert("RGB").crop((x0, y0, x0 + w, y0 + w))
            sheet.paste(im, (i % COLS * w, i // COLS * w))
        sheet.save(OUT / "clock-move.webp", quality=92, method=6)
    print("gotowe:", OUT)


main()
