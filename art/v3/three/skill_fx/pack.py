"""Klatki „Krwawego deszczu” i „Nadgodzin” → taśmy gry: python3 pack.py <katalog z render.mjs> (z katalogu repo).
Krew: RGB (R światło, G połysk, B krycie). Lampa: gruby piksel 56×64, barwy z tokenów, alfa 0/255."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RAW = Path(sys.argv[1])
TOK = {t["name"]: t["value"] for t in json.loads(Path("assets/palette/tokens.json").read_text())["color"]["tokens"]}
LAMP = ["void", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark", "scab-dark", "scab", "blood", "alarm",
        "bone-shade", "bone"]


def frames(names, mode):
    return [Image.open(f).convert(mode) for s in names for f in sorted((RAW / s).glob("*.png"))]


def sheet(ims, cols, out):
    w, h = ims[0].size
    im = Image.new(ims[0].mode, (w * cols, h * -(-len(ims) // cols)))
    for i, q in enumerate(ims):
        im.paste(q, (i % cols * w, i // cols * h))
    f = Path("assets/sprites/v3") / out
    f.parent.mkdir(parents=True, exist_ok=True)
    im.save(f, optimize=True)
    print(f, im.size, len(ims), f"{f.stat().st_size / 1e6:.2f} MB")


def chunky(im):
    a = np.asarray(im.resize((56, 64), Image.BOX)).astype(float)
    pal = np.array([[int(TOK[n][i:i + 2], 16) for i in (1, 3, 5)] for n in LAMP], float)
    d = ((a[..., None, :3] - pal) ** 2 * [0.9, 1.2, 0.6]).sum(-1)
    on = a[..., 3] > 127
    out = np.zeros((64, 56, 4), np.uint8)
    out[on] = np.c_[pal[d.argmin(-1)][on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)  # obrys void 1 komórka
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ring |= np.roll(np.pad(on, 1), (dy, dx), (0, 1))[1:-1, 1:-1]
    out[ring & ~on] = np.r_[pal[0], 255]
    return Image.fromarray(out, "RGBA")


sheet(frames(["splash0", "splash1", "splash2"], "RGB"), 12, "skill_rain/splash.png")
sheet(frames(["gush"], "RGB"), 2, "skill_rain/gush.png")
sheet([chunky(i) for i in frames(["lamp"], "RGBA")], 8, "skill_shift/lamp.png")
