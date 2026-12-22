#!/usr/bin/env python3
"""Grafiki ekranu AKTA PRACOWNIKA (dawne Drzewo Blizn; decyzja autora 21.12.2026, scripts/ui/scar_tree_screen.gd).

ROBOCZE (`placeholder`) – proceduralnie, do podmiany w ComfyUI. Bez tekstów: napisy, tabelę i zakładki rysuje gra.
  desk-bg.png     960×540   biurko w ciemności, dwie poświaty świec
  file-sheet.png  1262×920  skórzana teczka z arkuszem akt (papier, plamy, ślady kubka)
  file-photo.png  480×592   zdjęcie służbowe (kadr z char_screen_condemned)

Uruchom: python3 art/v3/gen_staff_file.py
Wynik: assets/sprites/v3/scar_tree/
"""
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "sprites", "v3", "scar_tree")


def noise(h, w, cell, seed, octaves=4):
    """Szum wartości fbm 0..1."""
    out = np.zeros((h, w), np.float32)
    a, tot = 1.0, 0.0
    for k in range(octaves):
        c = max(1.0, cell / 2 ** k)
        r = np.random.default_rng(seed + k * 17)
        g = r.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32)
        big = cv2.resize(g, None, fx=c, fy=c, interpolation=cv2.INTER_CUBIC)
        out += big[:h, :w] * a
        tot += a
        a *= 0.55
    return np.clip(out / tot, 0, 1)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def kuwahara(img, r):
    """Malarskie plamy: w każdym pikselu średnia z najspokojniejszej z 4 ćwiartek okna."""
    img = np.ascontiguousarray(img, np.float32)
    k = r + 1
    lum = img.mean(-1)
    mean = cv2.blur(img, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    m1 = cv2.blur(lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT)
    var = cv2.blur(lum * lum, (k, k), anchor=(0, 0), borderType=cv2.BORDER_REFLECT) - m1 * m1
    best, out = None, None
    for dy in (0, -r):
        for dx in (0, -r):
            m = np.float32([[1, 0, -dx], [0, 1, -dy]])
            sz = (img.shape[1], img.shape[0])
            v = cv2.warpAffine(var, m, sz, borderMode=cv2.BORDER_REFLECT)
            c = cv2.warpAffine(mean, m, sz, borderMode=cv2.BORDER_REFLECT)
            if best is None:
                best, out = v, c.copy()
            else:
                sel = v < best
                out[sel] = c[sel]
                best = np.minimum(best, v)
    return out


def save(name, arr):
    os.makedirs(OUT, exist_ok=True)
    im = Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8))
    im.save(os.path.join(OUT, name), optimize=True)
    print(name, im.size, im.mode)


def mix(a, b, t):
    if np.ndim(t) == 2:
        t = t[..., None]
    return np.asarray(a, np.float32) * (1 - t) + np.asarray(b, np.float32) * t


def mist(h, w, seed, stretch=2.0):
    n = noise(h, int(w / stretch) + 2, 90, seed, 5)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)


def desk():
    W, H = 960, 540
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    grain = cv2.resize(noise(H, 30, 12, 4), (W, H), interpolation=cv2.INTER_CUBIC)
    plank = (yy % 108) / 108
    base = mix((0.055, 0.045, 0.07), (0.15, 0.115, 0.175), grain * 0.8 + 0.2 * noise(H, W, 60, 8))
    base *= (1 - 0.7 * smooth(0.035, 0.0, np.minimum(plank, 1 - plank)))[..., None]
    for fx, fy, s in ((36, 470, 1.0), (936, 60, 0.9)):
        d = np.hypot(xx - fx, yy - fy)
        base += (np.exp(-(d / (190 * s)) ** 2) * 0.55)[..., None] * np.float32((0.42, 0.06, 0.09))
    m = mist(H, W, 12)
    base = mix(base, (0.16, 0.125, 0.21), smooth(0.45, 0.9, m) * 0.5)
    vig = 1 - 0.5 * smooth(0.6, 1.2, np.hypot((xx - 480) / 560, (yy - 270) / 330))
    save("desk-bg.png", kuwahara(base.astype(np.float32), 3) * vig[..., None])


def sheet():
    W, H = 1262, 920
    P = 24  # margines na cień
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    rgba = np.zeros((H, W, 4), np.float32)

    def rect_mask(x0, y0, x1, y1, seed, rough):
        n = (noise(H, W, 26, seed, 4) - 0.5) * rough
        d = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy)) + n
        return smooth(-0.8, 0.8, d), d

    def over(rgb, a):
        a = a[..., None]
        rgba[..., :3] = rgba[..., :3] * (1 - a) + rgb * a
        rgba[..., 3:] = rgba[..., 3:] * (1 - a) + a

    f, fd = rect_mask(P, P, W - P, H - P, 3, 5)
    sh = cv2.GaussianBlur(np.roll(f, (12, 8), (0, 1)), (0, 0), 9)
    over(np.zeros((H, W, 3), np.float32), sh * 0.7)
    leather = mix((0.15, 0.055, 0.075), (0.30, 0.10, 0.13), noise(H, W, 70, 5, 6))
    leather = leather * (0.75 + 0.35 * smooth(0, 14, fd))[..., None]
    over(leather, f)
    p, pd = rect_mask(P + 20, P + 18, W - P - 22, H - P - 18, 21, 9)
    shp = cv2.GaussianBlur(np.roll(p, (5, 4), (0, 1)), (0, 0), 5)
    over(np.zeros((H, W, 3), np.float32), shp * 0.6 * f)
    bone, shade, fl = np.float32((0.93, 0.835, 0.82)), np.float32((0.83, 0.70, 0.69)), np.float32((0.62, 0.47, 0.47))
    n1, n2 = noise(H, W, 220, 40, 6), noise(H, W, 5, 42, 2)
    pap = mix(bone, shade, np.clip(n1 * 1.5 - 0.35, 0, 1))
    pap = mix(pap, fl, smooth(42, 0, pd + (noise(H, W, 40, 46) - 0.5) * 50) * 0.6)
    pap *= (0.965 + 0.06 * n2)[..., None]
    for (sx, sy, r) in ((1106, 800, 58), (250, 846, 36)):  # ślady kubka
        d = np.abs(np.hypot(xx - sx, yy - sy) - r)
        pap = mix(pap, fl, smooth(5, 1, d) * 0.35 * smooth(0.3, 0.6, noise(H, W, 30, int(sx))))
    over(pap, p)
    save("file-sheet.png", rgba)


def photo():
    src = Image.open(os.path.join(REPO, "assets/sprites/characters/screen/char_screen_condemned.png")).convert("RGB")
    im = src.crop((900, 190, 1420, 790)).resize((416, 480), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    a = np.clip(a * 1.9 + 0.02, 0, 1)
    a = mix(a, a.mean(-1, keepdims=True) * np.float32((1.0, 0.86, 0.9)), 0.55)
    W, H = 480, 592
    out = np.zeros((H, W, 4), np.float32)
    out[..., :3] = (0.94, 0.87, 0.86)
    out[..., :3] *= (0.94 + 0.08 * noise(H, W, 80, 2))[..., None]
    out[..., 3] = 1
    out[32:512, 32:448, :3] = a
    save("file-photo.png", out)


if __name__ == "__main__":
    desk()
    sheet()
    photo()
