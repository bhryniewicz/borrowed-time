#!/usr/bin/env python3
"""pack.py <katalog renderów> <katalog podglądu> – siatka 96x64, tony z tokenów, obrys, x2, taśma 8 klatek + podgląd."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj/fx_salt_splash.png"
FRAME = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png")
N, SS = 8, 10
TOK = {}


def walk(o):
    if isinstance(o, dict):
        if "name" in o and str(o.get("value", "")).startswith("#"):
            TOK[o["name"]] = tuple(int(o["value"][i:i + 2], 16) for i in (1, 3, 5))
    for v in (o.values() if isinstance(o, dict) else o if isinstance(o, list) else ()):
        walk(v)


walk(json.loads((REPO / "assets/palette/tokens.json").read_text()))
GRAIN = [(.22, "ash-light"), (.38, "flesh-dark"), (.56, "flesh"), (.76, "bone-shade"), (9, "bone")]
DUST = [(.34, "ash-light"), (.60, "flesh-dark"), (.86, "flesh"), (9, "bone-shade")]
BAYER = np.array([[0, .5], [.75, .25]]) - .375


def cell_frame(i):
    a = np.asarray(Image.open(RAW / f"f{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    on = c[..., 3] > .5
    grain = on & (c[..., 1] > .5)
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            if grain[y, x].mean() >= .40:
                lum, ramp = c[y, x, grain[y, x], 0].mean(), GRAIN
            elif on[y, x].mean() >= .5:
                m = on[y, x] & ~grain[y, x]
                lum, ramp = c[y, x, m, 0].mean() + BAYER[y % 2, x % 2] * .16, DUST
            else:
                continue
            out[y, x] = (*TOK[next(n for t, n in ramp if lum < t)], 255)
    solid = out[..., 3] > 0
    # obrys tylko na większych kryształkach i zwartym słupie; pojedyncze ziarna i pył bez czarnych obwódek
    q = np.pad(solid, 1).astype(int)
    near = sum(np.roll(q, (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1))[1:-1, 1:-1]
    p = np.pad(solid & (near >= 5), 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~solid
    out[ring] = (*TOK["void"], 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


fr = [cell_frame(i) for i in range(N)]
strip = Image.new("RGBA", (192 * N, 128))
for i, f in enumerate(fr):
    strip.paste(f, (192 * i, 0))
OUT.parent.mkdir(parents=True, exist_ok=True)
strip.save(OUT)

# podgląd: taśma na ciemnym, 8 kadrów posadzki 1:1, dwa kadry x3; dysza (96,100) nad środkiem pułapki
game = Image.open(FRAME).convert("RGBA")
trap = (709, 462)  # wierzch drugiej pułapki w kadrze
crops = []
for f in fr:
    g = game.copy()
    g.alpha_composite(f, (trap[0] - 96, trap[1] - 100))
    crops.append(g.crop((trap[0] - 192, 300, trap[0] + 192, 610)))
sheet = Image.new("RGBA", (1536, 128 + 620 + 930 + 30), (0x1b, 0x1a, 0x1d, 255))
sheet.alpha_composite(strip, (0, 0))
for i, c in enumerate(crops):
    sheet.paste(c, (384 * (i % 4), 138 + 310 * (i // 4)))
for k, i in enumerate((2, 5)):
    c = crops[i].crop((64, 0, 320, 310)).resize((768, 930), Image.NEAREST)
    sheet.paste(c, (768 * k, 768))
sheet.convert("RGB").save(PRE / "podglad.png")
crops[0].save(PRE / "podglad.gif", save_all=True, append_images=crops[1:], duration=80, loop=0)
