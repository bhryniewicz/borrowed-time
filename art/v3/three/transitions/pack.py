#!/usr/bin/env python3
"""Klatki z render.mjs → taśmy gry (assets/sprites/v3/transitions/).

python3 pack.py gate|shatter <katalog klatek>
gate:    transition_gate.webp (RGBA premultiplied, siatka COLS × n, 960×540) + transition_gate_shut.webp (1920×1080)
shatter: transition_shatter.webp (samo światło na czerni), transition_shatter_ids.png (numer bryły, L8, bezstratnie),
         transition_shatter_uv.png (macierze ekran → UV starego ekranu; float32 LE zapisane bajtami w RGBA8:
         wiersz = klatka, bryła = 12 floatów = 3 kolumny macierzy po xyz + 0)
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

COLS, W, H = 4, 960, 540
CRACK = 6  # shatter.js: klatki samych rys (bryły jeszcze na miejscu)
OUT = Path(__file__).resolve().parents[4] / "assets/sprites/v3/transitions"


def sheet(files, mode, extra=None):
    rows = -(-len(files) // COLS)
    im = Image.new(mode, (COLS * W, rows * H))
    for i, f in enumerate(files):
        fr = Image.open(f).convert("RGB" if mode != "L" else "L")
        if extra:
            fr.putalpha(Image.open(extra[i]).convert("L"))
        im.paste(fr, (i % COLS * W, i // COLS * H))
    return im


def ids(files):
    """Numery brył; w klatkach samych rys szwy (0/255) dostają numer sąsiada, żeby nie prześwitywał nowy ekran."""
    im = sheet(files, "L")
    a = np.array(im)
    for i in range(CRACK):
        y, x = i // COLS * H, i % COLS * W
        f = a[y:y + H, x:x + W]
        for _ in range(12):
            for ax, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
                n = np.roll(f, d, ax)
                hole = ((f == 0) | (f == 255)) & (n > 0) & (n < 255)
                f[hole] = n[hole]
    return Image.fromarray(a)


def main():
    kind, src = sys.argv[1], Path(sys.argv[2])
    OUT.mkdir(parents=True, exist_ok=True)
    rgb = sorted(src.glob("rgb_*.png"))
    if kind == "gate":
        mask = sorted(src.glob("mask_*.png"))
        sheet(rgb[:-1], "RGBA", mask[:-1]).save(OUT / "transition_gate.webp", quality=88, method=6, exact=True)
        Image.open(rgb[-1]).convert("RGB").save(OUT / "transition_gate_shut.webp", quality=92, method=6)
    else:
        sheet(rgb, "RGB").save(OUT / "transition_shatter.webp", quality=88, method=6)
        ids(sorted(src.glob("ids_*.png"))).save(OUT / "transition_shatter_ids.png", optimize=True)
        d = json.loads((src / "data.json").read_text())
        rows = [b"".join(struct.pack("<12f", *h[0:3], 0, *h[3:6], 0, *h[6:9], 0) for h in fr) for fr in d["homs"]]
        a = np.frombuffer(b"".join(rows), np.uint8).reshape(len(rows), d["shards"] * 12, 4)
        Image.fromarray(a, "RGBA").save(OUT / "transition_shatter_uv.png", optimize=True)
        print("bryły:", d["shards"], "klatki:", len(rows))
    for f in sorted(OUT.glob(f"transition_{kind}*.[wp][en][bg]*")):
        if f.suffix != ".import":
            print(f.name, Image.open(f).size, f"{f.stat().st_size / 1024:.0f} KB")


main()
