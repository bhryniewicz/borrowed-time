#!/usr/bin/env python3
"""Składa rendery w portrety: python3 pack.py <raw> <katalog_png> [--podglad=plik.png].

Warstwa postaci (alfa) + rozmyty gabinet, filtr malarski Kuwahary, winieta, zmniejszenie do 640x480.
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

W, H = 640, 480
FACES = ["neutral", "smile", "impatient", "scared"]
TALK = ["neutral", "talk1", "talk2", "talk3"]
THUMB = (135, 14, 408, 306)  # x, y, szer., wys. w kadrze 640x480


def kuwahara(img: np.ndarray, r: int) -> np.ndarray:
    """Klasyczny filtr Kuwahary na 8 sektorach (miękkie wagi) - plamy farby zamiast gładkiego renderu."""
    f = img.astype(np.float32)
    num, den = np.zeros_like(f), np.zeros(f.shape[:2], np.float32)
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    ang, rad = np.arctan2(yy, xx), np.hypot(yy, xx)
    for i in range(8):
        d = np.angle(np.exp(1j * (ang - i * np.pi / 4)))
        k = np.exp(-(d / 0.5) ** 2) * np.exp(-(rad / (r * 0.75)) ** 2) * (rad <= r)
        k = (k / k.sum()).astype(np.float32)
        m = cv2.filter2D(f, -1, k)
        v = np.maximum(cv2.filter2D(f * f, -1, k) - m * m, 0).sum(axis=2)
        w = 1.0 / (1e-5 + v) ** 2
        num += m * w[..., None]
        den += w
    return num / den[..., None]


def load(path: str) -> np.ndarray:
    im = np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255.0
    return cv2.resize(im, (W * 2, H * 2), interpolation=cv2.INTER_CUBIC) if im.shape[1] != W * 2 else im


def background(raw: str) -> np.ndarray:
    b = load(f"{raw}/bg.png")[..., :3]
    b = kuwahara(cv2.GaussianBlur(b, (0, 0), 5), 9)
    yy, xx = np.mgrid[0:H * 2, 0:W * 2].astype(np.float32)
    # poświata lampy i mgła przy postaci
    g = np.exp(-(((xx - 200) / 330) ** 2 + ((yy - 560) / 300) ** 2))[..., None]
    b = b * 0.74 + g * np.array([0.26, 0.125, 0.05], np.float32)
    v = np.clip(1.12 - 0.55 * (((xx / (W * 2) - 0.5) * 1.5) ** 2 + ((yy / (H * 2) - 0.45) * 1.5) ** 2) ** 0.9, 0.3, 1)
    return np.clip(b * v[..., None], 0, 1)


def compose(raw: str, name: str, bg: np.ndarray) -> np.ndarray:
    im = np.clip(load(f"{raw}/{name}.png"), 0, 1)
    a = cv2.GaussianBlur(im[..., 3], (0, 0), 1.0)
    a = np.clip((a - 0.35) / 0.6, 0, 1)
    rgb = im[..., :3].copy()
    solid = (im[..., 3] > 0.5).astype(np.float32)
    # dociągnij kolor poza kontur, żeby rozmycie nie wciągało czerni
    s = cv2.GaussianBlur(solid, (0, 0), 6)[..., None]
    fill = cv2.GaussianBlur(rgb * solid[..., None], (0, 0), 6) / np.maximum(s, 1e-3)
    rgb = np.where(solid[..., None] > 0, rgb, fill)
    paint = kuwahara(rgb, 5)
    rgb = paint * 0.72 + rgb * 0.28
    # cienka ciemna kreska na krawędziach barwy (tusz pod farbą)
    lum = cv2.GaussianBlur(rgb.mean(axis=2), (0, 0), 1.4)
    e = np.hypot(cv2.Sobel(lum, cv2.CV_32F, 1, 0), cv2.Sobel(lum, cv2.CV_32F, 0, 1))
    rgb *= (1 - 0.34 * np.clip((e - 0.13) / 0.5, 0, 1))[..., None]
    edge = np.clip(cv2.GaussianBlur(solid, (0, 0), 3.0) * 1.0, 0, 1)
    rgb *= (0.55 + 0.45 * np.clip((edge - 0.5) / 0.4, 0, 1))[..., None]
    shadow = cv2.GaussianBlur(np.roll(solid, (10, 14), (0, 1)), (0, 0), 26)[..., None]
    out = bg * (1 - 0.45 * shadow)
    out = out * (1 - a[..., None]) + rgb * a[..., None]
    rng = np.random.default_rng(3)
    grain = cv2.GaussianBlur(rng.normal(0, 1, out.shape[:2]).astype(np.float32), (0, 0), 1.6)
    out = np.clip(out + grain[..., None] * 0.018 * np.sqrt(np.clip(out, 0, 1)), 0, 1)
    out = cv2.resize(out, (W, H), interpolation=cv2.INTER_AREA)
    return (np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    raw, dst = args
    os.makedirs(dst, exist_ok=True)
    have = [n for n in FACES + TALK[1:] if os.path.exists(f"{raw}/{n}.png")]
    bg = background(raw)
    ims = {n: compose(raw, n, bg) for n in have}
    for n in FACES:
        if n in ims:
            Image.fromarray(ims[n]).save(f"{dst}/tut_hr_{n}.png", optimize=True)
    if all(n in ims for n in TALK):
        Image.fromarray(np.concatenate([ims[n] for n in TALK], axis=1)).save(f"{dst}/tut_hr_talk.png", optimize=True)
    x, y, w, h = THUMB
    Image.fromarray(ims["neutral"][y:y + h, x:x + w]).resize((160, 120), Image.LANCZOS).save(f"{dst}/tut_hr_thumb.png")
    prev = next((a.split("=")[1] for a in sys.argv if a.startswith("--podglad=")), "")
    if prev:
        sheet = Image.new("RGB", (W * 2 + 30, H * 2 + 30 + 260), (27, 26, 29))
        for i, n in enumerate([n for n in FACES if n in ims]):
            sheet.paste(Image.fromarray(ims[n]), (10 + (i % 2) * (W + 10), 10 + (i // 2) * (H + 10)))
        for i, n in enumerate([n for n in TALK if n in ims]):
            sheet.paste(Image.fromarray(ims[n]).resize((267, 200), Image.LANCZOS), (10 + i * 277, H * 2 + 40))
        sheet.paste(Image.open(f"{dst}/tut_hr_thumb.png"), (1125, H * 2 + 40))
        sheet.save(prev)


if __name__ == "__main__":
    main()
