"""Postproces presetów `mat_b1` / `mat_b2` (mat_presets.json, pole `post`) na klatce RGBA po renderze.
from mat_post import preset, finish ; obraz = finish(rgba_float_premult_w_renderze, (szer, wys), preset("mat_b2"))"""
import json
from pathlib import Path

import cv2
import numpy as np

INK = np.float32([13, 12, 15]) / 255  # void-deep


def preset(name):
    return json.loads((Path(__file__).parent / "mat_presets.json").read_text())[name]


def paint(a, r):
    """Wygładzenie malarskie (Kuwahara): każdy piksel bierze średnią najspokojniejszej z 4 sąsiednich ćwiartek."""
    k, best, out = (r + 1, r + 1), None, None
    lum = a[..., :3] @ np.float32([0.3, 0.59, 0.11]) + a[..., 3]
    for ax, ay in ((0, 0), (r, 0), (0, r), (r, r)):
        box = lambda m: cv2.blur(m, k, anchor=(ax, ay), borderType=cv2.BORDER_REPLICATE)
        var = box(lum * lum) - box(lum) ** 2
        w = (1 / (1e-5 + np.maximum(var, 0)) ** 2)[..., None]  # miękki wybór – bez schodków i migotania
        out = w * box(a) if out is None else out + w * box(a)
        best = w if best is None else best + w
    return (out / best).astype(np.float32)


def finish(a, size, p):
    """`a` – RGBA float 0…1, barwa przemnożona przez alfę; zwraca to samo w rozmiarze gry."""
    p = p["post"]
    if p["paint"]:
        a = paint(a, p["paint"])
    a = cv2.resize(a, size, interpolation=cv2.INTER_AREA)
    if p["bloom"]:
        hot = np.clip(a[..., :3] - 0.55, 0, 1) * 0.9 * p["bloom"]
        b = 0.5 * cv2.GaussianBlur(hot, (0, 0), 5) + 0.35 * cv2.GaussianBlur(hot, (0, 0), 15)
        a[..., :3] = 1 - (1 - np.clip(a[..., :3], 0, 1)) * (1 - b * a[..., 3:])
    if p["ink"]:  # ciemny kontur pod całą sylwetką
        s = p["ink_px"]
        solid = np.clip((a[..., 3] - 0.55) * 4, 0, 1)
        o = np.clip(cv2.GaussianBlur(cv2.dilate(solid, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(2 * s) + 1,) * 2)), (0, 0), 0.8), 0, 1) * p["ink"]
        a[..., :3] += INK * (o * (1 - a[..., 3]))[..., None]
        a[..., 3] += o * (1 - a[..., 3])
    return a
