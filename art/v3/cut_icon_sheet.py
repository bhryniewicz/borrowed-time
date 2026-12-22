"""Tnie arkusz ikon z generatora (zielone tło #00ff00, równa siatka) na pojedyncze PNG w tokenach palety.
Użycie: python3 art/v3/cut_icon_sheet.py <arkusz.png> <wiersze> <kolumny> <rozmiar> <margines> <wyjście1.png|-> ...
`-` pomija komórkę. Wynik: kwadrat <rozmiar> px, znak wpisany w (rozmiar − 2·margines), ostra alfa."""
import json
import re
import sys

import numpy as np
from PIL import Image

VOID = (27, 26, 29)


def palette() -> np.ndarray:
    txt = json.dumps(json.load(open("assets/palette/palette.json")))
    hexes = sorted(set(re.findall(r"#[0-9a-fA-F]{6}", txt)))
    return np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in hexes], dtype=float)


def main() -> None:
    sheet, rows, cols, size, pad = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
    outs = sys.argv[6:]
    pal = palette()
    a = np.asarray(Image.open(sheet).convert("RGB")).astype(int)
    fg = ~((a[..., 1] > 170) & (a[..., 0] < 130) & (a[..., 2] < 130))
    h, w = fg.shape
    for i, out in enumerate(outs):
        if out == "-":
            continue
        r, c = divmod(i, cols)
        y0, y1, x0, x1 = r * h // rows, (r + 1) * h // rows, c * w // cols, (c + 1) * w // cols
        ys, xs = np.where(fg[y0:y1, x0:x1])
        ya, yb, xa, xb = y0 + ys.min(), y0 + ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1
        rgba = np.dstack([a[ya:yb, xa:xb], fg[ya:yb, xa:xb] * 255]).astype(np.uint8)
        t = Image.fromarray(rgba, "RGBA")
        k = (size - 2 * pad) / max(t.size)
        t = t.resize((max(1, round(t.width * k)), max(1, round(t.height * k))), Image.LANCZOS)
        b = np.asarray(t).astype(float)
        alpha = b[..., 3] > 128
        rgb = b[..., :3]
        spill = (rgb[..., 1] > rgb[..., 0] + 30) & (rgb[..., 1] > rgb[..., 2] + 30)
        rgb[spill] = VOID  # zielona obwódka po kluczu -> obrys
        q = pal[((rgb[:, :, None, :] - pal[None, None]) ** 2).sum(3).argmin(2)]
        o = np.dstack([q, alpha * 255]).astype(np.uint8)
        o[~alpha] = 0
        ti = Image.fromarray(o, "RGBA")
        cv = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        cv.paste(ti, ((size - ti.width) // 2, (size - ti.height) // 2))
        cv.save(out)


if __name__ == "__main__":
    main()
