#!/usr/bin/env python3
"""Czyszczenie ogólne (zaklęcie `cleanup`, 26.12.2026, ROBOCZE), wszystko rysowane tu, z tokenów palety:
  assets/ui/reels/sym_cleanup.png – symbol bębna: żelazna puszka z rozpylaczem i kłąb zielonego dymu (komórka 3 px,
    płótno 28×28, jak gen_spell_symbols.py; mapa: art/v3/three/pixel_maps/cleanup.txt),
  assets/sprites/v3/roj/spellfx_cleanup_cast.png – kłąb dymu z wnęki ołtarza (12 klatek 144×144, komórka 2 px),
  assets/sprites/v3/roj/spellfx__screen_travel_cleanup.png – lot symbolu do komory: symbol w barwach `ghost`, potem
    warkocz z klatek 4–7 taśmy travel_overtime.
Użycie (z katalogu repo): python3 art/v3/gen_cleanup_fx.py ; potem godot --headless --import"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

import gen_symbols_pixel as gs
from gen_resource_icons import TOK, rgb

ROJ = Path("assets/sprites/v3/roj")
# kłęby od dyszy w lewo i w górę: x, y, promień; najbliższe dyszy na wierzchu
PUFFS = ((3.5, 6, 3.4), (8, 3.6, 3.6), (2.6, 12.5, 2.6), (7, 10, 3.8), (11.5, 7.6, 2.8))
CAN = """
...........
.....rRRRD.
....rR...rr
fFbBbbF....
fFbBbbFf...
...bbFff...
..BbbFFff..
.BbbbbFFff.
.BbbbbFFff.
.RRRRRrrrD.
.BbAAAAFff.
.BbAGgAFff.
.BbAggAFff.
.BbAAAAFff.
.BbbbbFFff.
.BbbbbFFff.
.fFFFFfffA.
"""


def symbol() -> str:
    w, h = 25, 24
    g = [["."] * w for _ in range(h)]
    for cx, cy, r in PUFFS:
        for y in range(h):
            for x in range(w):
                dx, dy = x - cx, y - cy
                d = math.hypot(dx, dy)
                if d <= r and x >= 0:
                    k = (dx + dy * 1.3) / r
                    g[y][x] = "B" if k < -1.0 and d < r * .75 else ("G" if k < .55 else "g")
    for x, y in ((0, 17), (5, 16), (12, 2), (14, 4)):
        g[y][x] = "G"
    g[17][3] = g[0][14] = "g"
    for j, row in enumerate(CAN.strip("\n").split("\n")):
        for i, ch in enumerate(row):
            if ch != ".":
                g[7 + j][13 + i] = ch
    return "\n".join("".join(r) for r in g)


def col(name, a=255):
    return (*rgb(TOK[name]), a)


def noise(rng, s, cells):
    """Gładki szum 0…1 na kwadracie s×s."""
    a = rng.random((cells, cells)).astype(np.float32)
    return np.asarray(Image.fromarray(a).resize((s, s), Image.BICUBIC))


def cast() -> Image.Image:
    n, s = 12, 72
    rng = np.random.default_rng(27)
    puffs = [(rng.uniform(-1, 1), rng.uniform(0, 1), rng.uniform(6, 10)) for _ in range(22)]
    big = noise(rng, s * 2, 18) * .6 + noise(rng, s * 2, 40) * .4  # pole szumu jedzie w górę razem z dymem
    yy, xx = np.mgrid[:s, :s]
    out = np.zeros((s, s * n, 4), np.uint8)
    for f in range(n):
        u = f / (n - 1)
        z = np.zeros((s, s))
        for dx, late, r in puffs:
            q = (u - late * .3) / .7
            if 0 < q < 1:
                e = 1 - (1 - q) ** 2
                cx, cy = 36 + dx * (3 + 21 * e), 55 - 36 * e + 8 * abs(dx) * e
                rr = r * (.5 + .7 * e)
                z = np.maximum(z, np.clip(1 - np.hypot(xx - cx, yy - cy) / rr, 0, 1) * min(1, (1 - q) * 2.2))
        d = z + (big[f * 4:f * 4 + s, 20:20 + s] - .5) * .9 * (.35 + u)
        d[z <= .03] = 0
        light = d - np.roll(d, (3, 2), (0, 1))  # dodatnie = strona od światła
        im = np.zeros((s, s, 4), np.uint8)
        im[d > .10] = col("grace-dark", 120)
        im[d > .2] = col("grace-dark", 200)
        im[(d > .27) & (light > -.03)] = col("grace", 190)
        im[(d > .42) & (light > .3)] = col("bone", 130)
        out[:, f * s:(f + 1) * s] = im
    return Image.fromarray(out).resize((s * n * 2, s * 2), 0)


def travel(sym: Image.Image) -> Image.Image:
    src = Image.open(ROJ / "spellfx__screen_travel_overtime.png").convert("RGBA")
    a = np.asarray(sym.resize((28, 28), 0).resize((32, 32), 0)).copy()
    lum = a[..., :3].mean(2)
    on = a[..., 3] > 0
    for lo, name in ((0, "grace-dark"), (75, "grace"), (150, "bone")):
        a[on & (lum >= lo)] = col(name)
    small = Image.fromarray(a).resize((64, 64), 0)
    out = Image.new("RGBA", src.size)
    for f in range(8):
        if f < 4:
            cell = Image.new("RGBA", (144, 176))
            m = small.resize((64 - 12 * max(0, f - 2), 64), 0)
            cell.alpha_composite(m, (72 - m.width // 2, 56))
        else:
            cell = src.crop((f * 144, 0, f * 144 + 144, 176))
        out.paste(cell, (f * 144, 0))
    return out


if __name__ == "__main__":
    text = symbol()
    Path("art/v3/three/pixel_maps/cleanup.txt").write_text(text + "\n")
    gs.FULL["_"] = text
    sym = gs.place(gs.art("_"), 28, 28, 3)
    sym.save("assets/ui/reels/sym_cleanup.png")
    cast().save(ROJ / "spellfx_cleanup_cast.png", optimize=True)
    travel(sym).save(ROJ / "spellfx__screen_travel_cleanup.png", optimize=True)
