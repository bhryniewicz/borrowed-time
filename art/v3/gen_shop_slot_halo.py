#!/usr/bin/env python3
"""Aureola za ramką slotu sklepu przy najechaniu (Grafik, 20.12.2026, ROBOCZE; autor: „po najechaniu na kamień z tyłu
biała poświata i tyle” – zamiast snopu światła).

Z sylwetki ramki `shop_slot_frame` (alfa) liczona miękka poświata NA ZEWNĄTRZ: ciasny rdzeń przy krawędzi kamienia
(kilka px) + miękki rozbłysk; kolor tokeny `flesh-dark` → `ash-light` (przygaszony, 21.12.2026), alfa wg odległości od kamienia.
Ilustracja świata (filtr liniowy, display_scale jak ramka) – kod kładzie ją ZA ramką i płynnie wygasza/zapala.

Wynik: assets/sprites/v3/shop/shop-slot-halo.png (ramka + PAD z każdej strony; id shop_slot_halo).
Użycie: python3 art/v3/gen_shop_slot_halo.py
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(REPO, "assets/sprites/v3/shop/shop-slot-frame.png")
OUT = os.path.join(REPO, "assets/sprites/v3/shop/shop-slot-halo.png")
PAD = 40          # px pliku ramki
# 21.12.2026, autor: „biała poświata strasznie chamska” – przygaszona: bez ostrego rdzenia przy krawędzi kamienia,
# szeroki miękki rozbłysk, kolor przy kamieniu `flesh-dark` (ciepła szarość) przechodzący w `ash-light` (mrok tła).
CORE_D = 4.0      # zanik rdzenia (px pliku)
BLOOM_D = 15.0    # zanik rozbłysku
CORE_A, BLOOM_A = 0.18, 0.5
NEAR, FAR = "flesh-dark", "ash-light"


def token(name):
    t = json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))
    v = next(x["value"] for x in t["color"]["tokens"] if x["name"] == name)
    return np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float)


def main():
    a = np.asarray(Image.open(SRC).convert("RGBA"))[:, :, 3].astype(float) / 255.0
    h, w = a.shape
    m = np.zeros((h + 2 * PAD, w + 2 * PAD))
    m[PAD:PAD + h, PAD:PAD + w] = a
    d = ndimage.distance_transform_edt(m < 0.5)
    g = CORE_A * np.exp(-d / CORE_D) + BLOOM_A * np.exp(-d / BLOOM_D)
    g = ndimage.gaussian_filter(np.clip(g, 0, 1), 2.5)
    g[m >= 0.5] = 1.0  # pod kamieniem (i tak zasłonięte)
    out = np.zeros(m.shape + (4,), np.uint8)
    k = np.clip(d / 18.0, 0, 1)[:, :, None]
    out[:, :, :3] = np.clip(token(NEAR) * (1 - k) + token(FAR) * k, 0, 255).astype(np.uint8)
    out[:, :, 3] = np.clip(g * 255, 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(OUT)
    print(OUT, out.shape[1], out.shape[0], "pad", PAD)


if __name__ == "__main__":
    main()
