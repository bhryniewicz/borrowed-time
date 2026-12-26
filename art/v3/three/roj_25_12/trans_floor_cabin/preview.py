#!/usr/bin/env python3
"""python3 preview.py <katalog> – podgląd z gotowych PNG: składa przejście tak, jak ma to zrobić gra (pole 467×360 kratek, ×3)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
A = ROOT / "assets/sprites/v3/roj"
FONT = next((ROOT / "assets").rglob("*ilkscreen*PL*.ttf"), None)
W, H = 467, 360
CX = 105                                                      # kabina: lewy-górny róg w polu
BACK, DIAL, PLATE = (CX + 40, 92), (CX + 62, 14), (CX + 26, 288)
SEQ = [0, 0] + list(range(0, 9)) + [9, 10, 11, 12, 13, 14] * 3 + list(range(15, 24)) + [23, 23]
FPS = 15


def strip(n, w):
    im = Image.open(A / n).convert("RGBA")
    return [im.crop((x, 0, x + w, im.height)) for x in range(0, im.width, w)]


def shaft():
    """Ściana szybu z roju (trans_floor_shaft_wall, 1:1), środek pola gry; bez niej – gładkie tło."""
    p = A / "trans_floor_shaft_wall.png"
    return Image.open(p).convert("RGBA").crop((260, 0, 1661, 1080)) if p.exists() else Image.new("RGBA", (W * 3, H * 3), "#1b1a1d")


def main(out):
    out = Path(out)
    cab, back, needle, rail = strip("trans_floor_cabin.png", 256), strip("trans_floor_cabin_back.png", 176), strip("trans_floor_cabin_needle.png", 132), strip("trans_floor_cabin_rail.png", 14)[0]
    plate, dial = strip("trans_floor_cabin_plate.png", 204)[0], strip("trans_floor_cabin_dial.png", 132)[0]
    wall = shaft()
    import pack
    font = lambda s: ImageFont.truetype(str(FONT), s)
    frames, y, v = [], 0, 0
    run = [k for k, f in enumerate(SEQ) if 7 <= f <= 17]
    for k, f in enumerate(SEQ):
        v = {7: 3, 8: 12, 15: 14, 16: 5, 17: 0}.get(f, 26 if 9 <= f <= 14 else 0)
        y = (y + v) % 360
        im = Image.new("RGBA", (W, H))
        for x in (CX + 4, CX + 238):
            for q in range(-1, 7):
                im.paste(rail, (x, q * 60 - y % 60), rail)
        d = (pack.DX[f], pack.DY[f])
        o = lambda p: (p[0] + d[0], p[1] + d[1])
        im.alpha_composite(back[1 if f in (7, 11, 15) else 0], o(BACK))
        im.alpha_composite(cab[f], (CX, 0))
        im.alpha_composite(dial, o(DIAL))
        t = 0 if k < run[0] else 1 if k > run[-1] else (k - run[0] + 1) / (len(run) + 1)
        im.alpha_composite(needle[round(t * 6)], o(DIAL))
        im.alpha_composite(plate, o(PLATE))
        fg, im = im.resize((W * 3, H * 3), Image.NEAREST), Image.new("RGBA", (W * 3, H * 3))
        im.paste(wall, (0, -3 * y)); im.paste(wall, (0, 3 * (H - y))); im.alpha_composite(fg)
        dr = ImageDraw.Draw(im); px, py = [3 * c for c in o(PLATE)]
        dr.fontmode = "1"
        dr.text((px + 306, py + 51), "F-002" if t > .5 else "F-001", font=font(48), fill="#f3d8d8", anchor="mm")
        dr.text((px + 306, py + 132), "KRĄG VIII · OSZUSTWO" if t > .5 else "KRĄG I · OTCHŁAŃ", font=font(32), fill="#f3d8d8", anchor="mm")
        frames.append(im.convert("RGB"))
    small = [f.resize((W * 3 // 2, H * 3 // 2), Image.LANCZOS) for f in frames]
    small[0].save(out / "podglad.gif", save_all=True, append_images=small[1:], duration=round(1000 / FPS), loop=0)
    pick = [0, 5, 10, 15, 29, 33]
    sh = Image.new("RGB", (W * 3 * 2 + 20, H * 3 * 3 + 40), "#1b1a1d")
    for n, k in enumerate(pick):
        sh.paste(frames[k], ((n % 2) * (W * 3 + 20), (n // 2) * (H * 3 + 20)))
    sh.save(out / "podglad.png")
    frames[15].save(out / "kadr_jazda.png"); frames[1].save(out / "kadr_otwarta.png")


if __name__ == "__main__":
    main(sys.argv[1])
