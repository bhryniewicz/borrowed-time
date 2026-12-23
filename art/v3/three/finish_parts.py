#!/usr/bin/env python3
"""Wykończenie ikon części (parts.mjs) – ta sama kreska i krzywa co kryształy.

Użycie: python3 finish_parts.py <surowe> <wyjscie> [--parts=anvil,pile,cross]
Daje: <id>_512.png, <id>_128.png i <id>_48.png (grubszy kontur, na miejsca poniżej 40 px).
"""
import sys
from pathlib import Path

import cv2
import numpy as np

import finish_crystals as fc

# ekspozycja, kontrast, nasycenie, siła kresek
LOOK = {"anvil": (.45, 1.3, 1.25, .75), "pile": (.45, 1.3, 1.25, .75), "cross": (.45, 1.3, 1.25, .75)}


def edges(ink):
    """Rzeźbione bryły mają miękkie przejścia normalnych, więc różnica liczona jest na kilku pikselach."""
    n = ink.shape[0]
    a = cv2.GaussianBlur(ink[..., :2], (0, 0), n / 1100).astype(np.float32)
    ident = ink[..., 2].astype(np.int16)
    on = ink[..., 3] > 0
    r = max(1, round(n / 340))
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))
    e = np.zeros(on.shape, np.float32)
    for i in range(2):
        e = np.maximum(e, cv2.morphologyEx(a[..., i], cv2.MORPH_GRADIENT, k))
    e = np.clip((e - 48) / 40, 0, 1)
    e = cv2.erode(e, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r, r)))
    f = np.zeros_like(e)
    f[:, 1:] = np.abs(np.diff(ident, axis=1)) > 2
    f[1:] = np.maximum(f[1:], np.abs(np.diff(ident, axis=0)) > 2)
    e = np.maximum(e * .8, f)
    return e * (cv2.erode(on.astype(np.uint8), k) > 0)


def main():
    raw, out = Path(sys.argv[1]), Path(sys.argv[2])
    o = dict(a[2:].split("=") for a in sys.argv[3:])
    out.mkdir(parents=True, exist_ok=True)
    fc.edges = edges
    for s in o.get("parts", ",".join(LOOK)).split(","):
        if not (raw / f"{s}.f32").exists():
            continue
        f, ink = fc.load(raw, s)
        b = fc.bbox(ink)
        side = max(b[2] - b[0], b[3] - b[1])
        for size, fill, outline, line in ((512, 484, .010, .0045), (128, 120, .024, .008), (48, 46, .034, .006)):
            fc.frame(fc.compose(f, ink, LOOK[s], outline, line, side), b, size, fill).save(out / f"{s}_{size}.png")
        print(s, "gotowe")


if __name__ == "__main__":
    main()
