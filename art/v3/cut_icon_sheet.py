"""Tnie arkusz ikon z generatora (jednolite tło-klucz, np. #00ff00 lub #ff00ff, równa siatka) na pojedyncze PNG w tokenach palety.
Użycie: python3 art/v3/cut_icon_sheet.py <arkusz.png> <wiersze> <kolumny> <rozmiar> <margines> <wyjście1.png|-> ...
`-` pomija komórkę. Wynik: kwadrat <rozmiar> px, znak wpisany w (rozmiar − 2·margines), ostra alfa."""
import json
import re
import sys

import numpy as np
from PIL import Image, ImageFilter

VOID = (27, 26, 29)


def palette() -> np.ndarray:
    txt = json.dumps(json.load(open("assets/palette/palette.json")))
    hexes = sorted(set(re.findall(r"#[0-9a-fA-F]{6}", txt)))
    return np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in hexes], dtype=float)


def main() -> None:
    sheet, rows, cols, size, pad = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5])
    outs = sys.argv[6:]
    px = 1  # `--px=N` na końcu: rysunek w siatce N×N px (grubszy piksel, mniej szczegółów)
    if outs and outs[-1].startswith("--px="):
        px = int(outs.pop()[5:])
    pal = palette()
    a = np.asarray(Image.open(sheet).convert("RGB")).astype(int)
    key = a[2, 2].astype(float)  # kolor tła z rogu arkusza (zieleń albo magenta)
    fg = np.sqrt(((a - key) ** 2).sum(2)) > 150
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
        if px > 1:
            t = t.filter(ImageFilter.MedianFilter(2 * (max(t.size) * px // (size * 2)) + 1))
        k = (size - 2 * pad) / max(t.size) / px
        t = t.resize((max(1, round(t.width * k)), max(1, round(t.height * k))), Image.LANCZOS)
        b = np.asarray(t).astype(float)
        alpha = b[..., 3] > 128
        rgb = b[..., :3]
        spill = np.sqrt(((rgb - key) ** 2).sum(2)) < 190
        rgb[spill] = VOID  # zielona obwódka po kluczu -> obrys
        q = pal[((rgb[:, :, None, :] - pal[None, None]) ** 2).sum(3).argmin(2)]
        o = np.dstack([q, alpha * 255]).astype(np.uint8)
        o[~alpha] = 0
        ti = Image.fromarray(o, "RGBA")
        if px > 1:
            ti = ti.resize((ti.width * px, ti.height * px), Image.NEAREST)
        cv = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        cv.paste(ti, ((size - ti.width) // 2, (size - ti.height) // 2))
        cv.save(out)


if __name__ == "__main__":
    main()
