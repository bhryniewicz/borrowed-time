#!/usr/bin/env python3
"""Narzędzia pixel artu ×2 (Px, noise, poly, dome, relief) + poświata kamienia postaci (ROBOCZE).

Pixel art ×2 (Nearest), tylko tokeny palety, światło z lewej-góry, dither Bayera zamiast gradientów.
Plik zapisuje stone_glow_rim.png (ciasna obwódka światła) i stone_glow_soft.png (szeroka, miękka).
Używane też przez gen_staff_file.py i gen_arrow_button.py.
Użycie: python3 art/v3/gen_char_begin.py
"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(REPO, "assets/ui/char_select")
T = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))["color"]["tokens"]}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
S = 2


def rgb(name):
    v = T[name]
    return tuple(int(v[i:i + 2], 16) for i in (1, 3, 5))


def noise(w, h, sig, seed):
    n = ndimage.gaussian_filter(np.random.default_rng(seed).random((h, w)), sig, mode="wrap")
    return (n - n.min()) / (n.max() - n.min())


class Px:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def rect(self, x, y, w, h, c):
        self.a[max(0, y):y + h, max(0, x):x + w] = (*rgb(c), 255)

    def frame(self, x, y, w, h, c):
        for r in ((x, y, w, 1), (x, y + h - 1, w, 1), (x, y, 1, h), (x + w - 1, y, 1, h)):
            self.rect(*r, c)

    def mask(self, m, c):
        self.a[m] = (*rgb(c), 255)

    def shade(self, m, val, ramp):
        """val 0..1 → odcień z rampy, między odcieniami dither Bayera."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        k = np.clip(val, 0, 0.9999) * (len(ramp) - 1)
        i = np.floor(k).astype(int) + ((k % 1.0) > BAYER[yy % 4, xx % 4] * 0.7 + 0.15)
        for n, c in enumerate(ramp):
            self.mask(m & (i == n), c)

    def box(self, x, y, w, h):
        m = np.zeros((self.h, self.w), bool)
        m[y:y + h, x:x + w] = True
        return m

    def clear(self, m):
        self.a[m] = 0

    def save(self, name):
        im = Image.fromarray(self.a, "RGBA").resize((self.w * S, self.h * S), Image.NEAREST)
        im.save(os.path.join(OUT, name))
        print(name, im.size)


# --- relief = mapa wysokości, światło z lewej-góry, rampa z ditherem ---

K = 8  # nadpróbkowanie kształtów


def poly(p, *shapes):
    """Maska z wielokątów / elips ("e", x0, y0, x1, y1) w px grafiki, próbkowana z K×."""
    im = Image.new("L", (p.w * K, p.h * K), 0)
    d = ImageDraw.Draw(im)
    for s in shapes:
        if s[0] == "e":
            d.ellipse([v * K for v in s[1:]], fill=255)
        else:
            d.polygon([(x * K, y * K) for x, y in s], fill=255)
    return np.asarray(im.resize((p.w, p.h), Image.BOX)) > 127


def dome(m, r, h):
    """Wypukłość: od brzegu maski łuk o promieniu `r` do wysokości `h`."""
    d = np.clip(ndimage.distance_transform_edt(m) / r, 0, 1)
    return h * np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)) * m


def relief(p, m, hgt, ramp, base=0.42, k=0.3, rough=0.25, seed=1, outline="void-deep"):
    """Cieniowanie wysokości na masce `m` + obrys 1 px do środka."""
    hgt = hgt + rough * noise(p.w, p.h, 1.2, seed) + rough * 2 * noise(p.w, p.h, 4, seed + 1)
    gy, gx = np.gradient(ndimage.gaussian_filter(hgt, 0.5))
    p.shade(m, base + k * (gx + gy), ramp)
    if outline:
        p.mask(m & ~ndimage.binary_erosion(m, border_value=0), outline)


def glow():
    """Kamień 108×136 (ścięte rogi 14) + PAD; dwie białe maski krycia – kolor postaci nakłada gra (CharStoneRow)."""
    pad, w, h, cut = 56, 108, 136, 14
    im = Image.new("L", (w + 2 * pad, h + 2 * pad), 0)
    a, b = pad, pad
    e, f = pad + w - 1, pad + h - 1
    ImageDraw.Draw(im).polygon([(a + cut, b), (e - cut, b), (e, b + cut), (e, f - cut), (e - cut, f), (a + cut, f),
                                (a, f - cut), (a, b + cut)], fill=255)
    m = np.asarray(im) > 127
    d = ndimage.distance_transform_edt(~m)
    fade = np.clip((pad - d) / 18.0, 0, 1)  # do zera przed krawędzią pliku
    rim = np.clip(1.0 - (d - 1.5) / 3.5, 0, 1) ** 1.4
    soft = np.clip(.6 * np.exp(-d / 9.0) + .7 * np.exp(-d / 26.0), 0, 1) * fade
    for name, g in (("rim", ndimage.gaussian_filter(rim, .7)), ("soft", ndimage.gaussian_filter(soft, 2.0))):
        out = np.full(m.shape + (4,), 255, np.uint8)
        out[:, :, 3] = np.clip(np.where(m, 1.0, g) * 255, 0, 255).astype(np.uint8)
        Image.fromarray(out, "RGBA").save(os.path.join(OUT, f"stone_glow_{name}.png"))
        print(f"stone_glow_{name}.png", out.shape[1], out.shape[0])


if __name__ == "__main__":
    glow()
