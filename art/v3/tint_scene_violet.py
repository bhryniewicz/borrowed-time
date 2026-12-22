"""Dociąga półcienie malowanych teł (kredyt, raport) do fioletu z portretów postaci. Nie rusza zieleni ani czerwieni.
Użycie: python3 art/v3/tint_scene_violet.py <wejście.png> <wyjście.png>"""
import sys

import numpy as np
from PIL import Image

SHIFT = np.array([5.0, -2.0, 8.0])  # R, G, B w półcieniu (różnica średnich portret − tło)


def main(src: str, dst: str) -> None:
    a = np.asarray(Image.open(src).convert("RGB")).astype(float)
    lum = a.mean(axis=2)
    rise = np.clip((lum - 22.0) / 26.0, 0.0, 1.0)
    fall = np.clip((120.0 - lum) / 50.0, 0.0, 1.0)
    chroma = a.max(axis=2) - a.min(axis=2)
    neutral = np.clip((30.0 - chroma) / 16.0, 0.0, 1.0)  # zieleń i czerwień zostają
    w = (rise * fall * neutral)[..., None]
    Image.fromarray(np.clip(a + w * SHIFT, 0, 255).astype(np.uint8)).save(dst)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
