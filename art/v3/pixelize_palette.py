#!/usr/bin/env python3
"""Ikona „pikselowa w barwach palety" z gładkiego rysunku (22.12.2026, przepis z ikon perków).

Użycie: pixelize_palette.py <wejście.png> <wyjście.png> [--grid=42] [--px=3] [--canvas=128] [--red=0.35]

Treść (bez przezroczystych marginesów) jest zmniejszana do siatki --grid (dłuższy bok), każdy piksel
dostaje najbliższy z tokenów `assets/palette/tokens.json` (ciepłe, nasycone barwy ciążą ku czerwieniom
palety – --red, mniejsza liczba = mocniej), dookoła dochodzi obrys 1 px `void`, całość jest powiększana
×--px (Nearest) i wyśrodkowana w płótnie --canvas. Alfa tylko 0/255.
"""
import colorsys
import json
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WEIGHTS = np.array([0.9, 1.2, 0.8])


def _palette():
    tokens = json.load(open(os.path.join(ROOT, "assets/palette/tokens.json")))["color"]["tokens"]
    tokens = [t for t in tokens if str(t["value"]).startswith("#") and len(t["value"]) == 7]
    names = [t["name"] for t in tokens]
    cols = np.array([[int(t["value"][i:i + 2], 16) for i in (1, 3, 5)] for t in tokens], float)
    hsv = [colorsys.rgb_to_hsv(*(c / 255)) for c in cols]
    red = np.array([(h < 0.06 or h > 0.93) and s > 0.35 for h, s, _v in hsv])
    return names, cols, red


def pixelize(src: str, dst: str, grid: int = 42, px: int = 3, canvas: int = 128, red_pull: float = 0.35) -> None:
    names, cols, red = _palette()
    void = cols[names.index("void")]
    im = Image.open(src).convert("RGBA")
    im = im.crop(im.getbbox())
    k = grid / max(im.size)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = np.asarray(im).astype(float)
    h, w = a.shape[:2]
    out = np.zeros((h, w, 3))
    for y in range(h):
        for x in range(w):
            c = a[y, x, :3]
            hh, ss, vv = colorsys.rgb_to_hsv(*(c / 255))
            d = (((cols - c) ** 2) * WEIGHTS).sum(1)
            if (hh < 0.11 or hh > 0.92) and ss > 0.33 and vv > 0.2:
                d = np.where(red, d * red_pull, d)
            out[y, x] = cols[d.argmin()]
    res = np.zeros((h + 2, w + 2, 4), np.uint8)
    res[1:-1, 1:-1, :3] = out
    res[1:-1, 1:-1, 3] = np.where(a[..., 3] >= 110, 255, 0)
    grown = np.asarray(Image.fromarray(res[..., 3]).filter(ImageFilter.MaxFilter(3))) > 0
    edge = grown & (res[..., 3] == 0)
    res[edge, :3] = void
    res[edge, 3] = 255
    big = Image.fromarray(res, "RGBA").resize(((w + 2) * px, (h + 2) * px), Image.NEAREST)
    cv = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    cv.paste(big, ((canvas - big.width) // 2, (canvas - big.height) // 2))
    cv.save(dst)


def main() -> None:
    args = [x for x in sys.argv[1:] if not x.startswith("--")]
    opts = dict(x[2:].split("=", 1) for x in sys.argv[1:] if x.startswith("--") and "=" in x)
    if len(args) != 2:
        sys.exit(__doc__)
    pixelize(args[0], args[1], int(opts.get("grid", 42)), int(opts.get("px", 3)), int(opts.get("canvas", 128)),
             float(opts.get("red", 0.35)))


if __name__ == "__main__":
    main()
