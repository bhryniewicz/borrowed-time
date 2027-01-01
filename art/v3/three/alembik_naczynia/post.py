#!/usr/bin/env python3
"""Farba i złożenie arkusza naczyń: python3 -B post.py RAW OUT.png [--k=1.5]
Render (×6) → odblask zieleni na żelazie → falowany brzeg i Kuwahara (jak tła eventów) → zmniejszenie → kontur → poświata.
Poświata: python3 -B post.py --glow OUT.png. Arkusz: kolumny = klatki, wiersze = stany (scene.js)."""
import sys
from pathlib import Path

import cv2
import numpy as np

W, H, S = 192, 184, 6
M = 3  # malowanie przy ×3
INK = np.float32([13, 12, 15]) / 255


def load(p):
    a = cv2.imread(str(p), cv2.IMREAD_UNCHANGED).astype(np.float32)[..., [2, 1, 0, 3]] / 255
    a[..., :3] *= a[..., 3:]
    return cv2.resize(a, (W * M, H * M), interpolation=cv2.INTER_AREA)


def noise(rng, cell):
    n = rng.random((H * M // cell + 4, W * M // cell + 4)).astype(np.float32)
    n = cv2.resize(n, None, fx=cell, fy=cell, interpolation=cv2.INTER_CUBIC)[:H * M, :W * M]
    return (n - n.mean()) / n.std()


def paint(a, r):
    """Każdy piksel bierze średnią najspokojniejszej z 4 ćwiartek – płaskie plamy farby, ostre brzegi."""
    k, out, tot = (r + 1, r + 1), 0, 0
    lum = a[..., :3] @ np.float32([.3, .59, .11]) + a[..., 3]
    for ax, ay in ((0, 0), (r, 0), (0, r), (r, r)):
        box = lambda m: cv2.blur(m, k, anchor=(ax, ay), borderType=cv2.BORDER_REPLICATE)
        w = (1 / (2e-5 + np.maximum(box(lum * lum) - box(lum) ** 2, 0)) ** 2)[..., None]
        out, tot = out + w * box(a), tot + w
    return (out / tot).astype(np.float32)


def frame(raw, emit, size):
    a, e = load(raw), load(emit)
    light = e[..., :3]
    iron = (light.max(2) < .02)[..., None] * a[..., 3:]
    near = cv2.GaussianBlur(light, (0, 0), 5 * M) * 1.1 + cv2.GaussianBlur(light, (0, 0), 14 * M) * .8
    lum = a[..., :3].mean(2, keepdims=True)
    a[..., :3] += near * iron * (.10 + 2.3 * lum)                       # żelazo łapie zieleń
    rng = np.random.default_rng(5)                                     # ten sam wzór w każdej klatce
    y, x = np.mgrid[0:H * M, 0:W * M].astype(np.float32)
    a = cv2.remap(a, x + noise(rng, 12) * .7, y + noise(rng, 12) * .7, cv2.INTER_LINEAR)
    a = paint(paint(a, 4), 2)
    a[..., :3] *= 1 + .035 * noise(rng, 7)[..., None]
    a = cv2.resize(a, size, interpolation=cv2.INTER_AREA)
    k = size[0] / W
    solid = np.clip((a[..., 3] - .5) * 4, 0, 1)
    d = int(round(1.6 * k)) * 2 + 1
    o = np.clip(cv2.GaussianBlur(cv2.dilate(solid, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (d, d))), (0, 0), .7), 0, 1)
    a[..., :3] += INK * (o * (1 - a[..., 3]))[..., None]
    a[..., 3] += o * (1 - a[..., 3])
    hot = np.clip(a[..., :3] - .5, 0, 1)
    b = .55 * cv2.GaussianBlur(hot, (0, 0), 3 * k) + .5 * cv2.GaussianBlur(hot, (0, 0), 9 * k)
    a[..., :3] = 1 - (1 - np.clip(a[..., :3], 0, 1)) * (1 - b * a[..., 3:])
    return a


def straight(a):
    o = a.copy()
    o[..., :3] = np.where(a[..., 3:] > .004, a[..., :3] / np.maximum(a[..., 3:], .004), INK)
    return (np.clip(o, 0, 1) * 255 + .5).astype(np.uint8)


def glow(out, n=240):
    """Poświata za naczyniem (blend ADD, w grze ×2): zieleń wzorca, chmurny brzeg."""
    y, x = (np.mgrid[0:n, 0:n].astype(np.float32) + .5) / n * 2 - 1
    r = np.sqrt((x * 1.08) ** 2 + y ** 2)
    rng = np.random.default_rng(3)
    c = sum(cv2.resize(rng.random((m, m)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC) * w for m, w in ((5, .6), (10, .4)))
    a = np.exp(-(r * 1.75) ** 2) * (.72 + .5 * c) * np.clip((1 - r) * 3, 0, 1)
    rgb = np.float32([96, 196, 92]) / 255 * (1 - a[..., None]) + np.float32([150, 240, 120]) / 255 * a[..., None]
    im = np.dstack([rgb * 255, np.clip(a, 0, 1) * 200]).astype(np.uint8)
    cv2.imwrite(out, im[..., [2, 1, 0, 3]])


if __name__ == "__main__":
    if sys.argv[1] == "--glow":
        glow(sys.argv[2])
        sys.exit()
    raw, out = Path(sys.argv[1]), sys.argv[2]
    k = float(next((v[4:] for v in sys.argv[3:] if v.startswith("--k=")), 1.5))
    size = (round(W * k), round(H * k))
    files = sorted(raw.glob("*_raw.png"))
    rows, cols = sorted({f.name.split("_")[0] for f in files}), sorted({f.name.split("_")[1] for f in files})
    sheet = np.zeros((size[1] * len(rows), size[0] * len(cols), 4), np.uint8)
    for j, r in enumerate(rows):
        for i, c in enumerate(cols):
            sheet[j * size[1]:(j + 1) * size[1], i * size[0]:(i + 1) * size[0]] = straight(
                frame(raw / f"{r}_{c}_raw.png", raw / f"{r}_{c}_emit.png", size))
    cv2.imwrite(out, sheet[..., [2, 1, 0, 3]], [cv2.IMWRITE_PNG_COMPRESSION, 9])
    print(out, sheet.shape)
