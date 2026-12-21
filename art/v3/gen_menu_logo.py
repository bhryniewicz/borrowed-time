#!/usr/bin/env python3
"""LOGO „UNDEVIL INC.” na menu główne (Grafik, 21.12.2026) – ROBOCZE (status placeholder), bez cudzych marek.

Znak firmowy w czerwonym tuszu bez tła i bez ramki: rysunek i odcisk z gen_undevil_stamp.py (ten sam co na pieczątkach).
  logo-s2.png       1240×400 RGBA – znak z wąskim ciemnym cieniem przy literach,
  logo-s2-glow.png  RGB na czerni (blend ADD) – błysk uderzenia.
Uruchom: python3 art/v3/gen_menu_logo.py   Wynik: assets/ui/logo/
"""
import cv2
import numpy as np
from PIL import Image

import gen_undevil_stamp as sign

OUT = sign.ROOT / "assets/ui/logo"
W, H = 1240, 400


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rgb, a = sign.imprint(W, H, (24, 24, W - 24, H - 24), False, 71, sign.INK_DARK, 0.8)
    # wąski ciemny cień tuż przy tuszu: znak bez tła zostaje czytelny na jasnym dymie w tle menu
    sh = np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((5, 5), np.uint8)), (0, 0), 5) * 0.85, 0, 0.8)
    al = a + sh * (1 - a)
    rgb = (np.clip(rgb, 0, 1) * a[..., None] + np.array((0.05, 0.035, 0.05)) * (sh * (1 - a))[..., None]) / \
        np.maximum(al, 1e-4)[..., None]
    Image.fromarray((np.clip(np.dstack([rgb, al]), 0, 1) * 255).astype(np.uint8), "RGBA").save(
        OUT / "logo-s2.png", optimize=True)
    g = (cv2.GaussianBlur(a, (0, 0), 9) * 0.55 + cv2.GaussianBlur(a, (0, 0), 1.5) * 0.5)[..., None] * \
        np.array((255, 84, 50), np.float32)
    Image.fromarray(np.clip(g, 0, 255).astype(np.uint8), "RGB").save(OUT / "logo-s2-glow.png", optimize=True)
    print("logo:", OUT)


if __name__ == "__main__":
    main()
