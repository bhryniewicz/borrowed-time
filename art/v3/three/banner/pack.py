#!/usr/bin/env python3
"""Render sztandaru (render.mjs) → assets/ui/banner/banner-cloth.png. python3 pack.py <katalog>

Malowanie pędzlami transitions/paint.py (tylko czyta: Kuwahara, smuga wzdłuż fałd, plamy jasności), potem barwy
bordowej tkaniny (RAMP), delikatny splot i cienki obrys `void`. Skala dużego sztandaru 1:1:
banner-cloth.png 1566×171 = pas pod napis (1380 px) i prawy koniec (186 px); banner-cloth-left.png 306×171 = lewy
koniec sztandaru wyśrodkowanego (186 px) z zakładką, która rozpływa się w pasie (gra: BannerCloth).
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
SRC = ROOT / "art/v3/three/transitions/paint.py"
P = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), P)  # bez uruchamiania main()

W, H = 1566, 171
VOID = np.array((0x1B, 0x1A, 0x1D), np.float32)
# jasność 0…1 → barwa; średnia jak na sztandarach ramy panelu (57, 26, 43), zakres 39,24,40 … 75,29,46
RAMP = [(0.00, (24, 15, 28)), (0.22, (37, 20, 36)), (0.45, (52, 23, 40)), (0.68, (66, 27, 44)), (0.86, (79, 31, 48)),
    (1.00, (94, 38, 53))]
LEFT, SOLID = 306, 200  # px lewego końca; dalej niż SOLID zakładka znika
FLAT = 0.45  # ile gładkiego cieniowania zamienia się w plamy pędzla


def paint(src: Path, end: str) -> np.ndarray:
    """Gotowy obraz RGBA; `end` = przyrostek plików renderu."""
    rgb = np.asarray(Image.open(src / f"color{end}.png").convert("RGB"), np.float32)
    mask = np.asarray(Image.open(src / f"mask{end}.png"), np.float32)[..., 3] / 255
    h, w = mask.shape
    art = P["kuwahara"](P["blur"](rgb, 1.0), 5, 5.0)
    u, v = P["flow"](P["blur"](art.mean(2), 2.0), 8)
    art = P["smear"](art, u, v, 7, 1.2)
    lum = art.mean(2)
    f = lambda cell, seed: P["noise"](h, w, cell, seed)
    jit = P["smear"](f(80, 41) * 0.13 + f(24, 42) * 0.10, u, v, 10, 1.8)
    lum = lum * (1 - FLAT) + P["blur"](P["masses"](lum, jit), 1.4) * FLAT
    lo, hi = np.percentile(lum[mask > 0.9], [1.5, 99.0])
    k = np.clip((lum - lo) / (hi - lo), 0, 1)
    k += P["smear"](f(5, 61), u, v, 12, 2.0) * 0.018  # suche pociągnięcia
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    k += (np.sin(x * np.pi / 2.5) + np.sin(y * np.pi / 2.5)) * 0.010 + f(2, 62) * 0.010  # splot
    edge = cv2.distanceTransform((mask > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    k *= 0.72 + 0.28 * np.clip(edge / 9, 0, 1)  # brzeg płótna przybrudzony
    col = np.stack([np.interp(k, [r[0] for r in RAMP], [r[1][c] for r in RAMP]) for c in range(3)], 2)
    line = P["blur"](cv2.dilate(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))), 0.6)
    pre = np.dstack([col * mask[..., None] + VOID * np.clip(line - mask, 0, 1)[..., None], np.maximum(line, mask)])
    im = cv2.resize(pre.astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)
    out = np.where(im[..., 3:] > 1e-3, im[..., :3] / np.maximum(im[..., 3:], 1e-3), VOID)
    print(end or "pas", "średnia barwa:", out[im[..., 3] > 0.99].mean(0).round())
    return np.dstack([out, im[..., 3] * 255])


def save(rgba: np.ndarray, name: str) -> None:
    img = Image.fromarray(np.clip(rgba + 0.5, 0, 255).astype(np.uint8), "RGBA")
    img.save(ROOT / "assets/ui/banner" / name, optimize=True)


def main() -> None:
    src = Path(sys.argv[1])
    save(paint(src, ""), "banner-cloth.png")
    left = paint(src, "_left")[:, :LEFT]
    t = np.clip((np.arange(LEFT) - SOLID) / (LEFT - SOLID), 0, 1)
    left[..., 3] *= 1 - t * t * (3 - 2 * t)
    save(left, "banner-cloth-left.png")


main()
