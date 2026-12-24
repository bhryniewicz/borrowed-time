#!/usr/bin/env python3
"""Skórka panelu destylacji: python3 pack_panel.py <surowe panel.js> → assets/ui/alembic_distill/{panel_*,key_*}.png

Kamień ramy v6 (obraz autora) zostaje, bez tego, co w destylacji znika: czaszka, bębny 3×3, wajcha, kieszeń walut,
łuki zakładek (zasłania je osprzęt z three.js albo łatka z lustrzanej strony ramy). Barwa: szary fiolet → zgniła
zieleń, mocniej przy oknach ze światłem; sztandary zielone. Ta sama lekka redukcja tonów co w pack.py.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from pack import LUM, OUT, ROOT, cut, dither, rgb

V6 = ROOT / "assets/ui/side_panel/v6"
W, H, TOP, FILL = 519, 1080, 956, 24
HOLE = (128, 260, 390, 550)  # otwór okna bębna (panel.js: 262×290, środek 259, 405)
HOLE_C = 20
LIGHTS = [(256, 126, 130, .9), (259, 405, 230, .55), (259, 750, 190, .35), (200, 900, 160, .6)]  # x, y, zasięg, siła
STATES = {"idle": 1.2, "hover": 1.3, "down": .85, "off": .45}  # jasność stanu


def load(name):
    return np.asarray(Image.open(V6 / f"side-panel-{name}.png").convert("RGB")).astype(np.float32) / 255


def patch(c):
    """Wajcha, czaszka i kieszeń znikają: prawa strona z lustra lewej, reszta z kamienia bębnów."""
    m = c[:, ::-1]
    m = np.roll(m, 1, axis=1)
    k = np.zeros((H, W, 1), np.float32)
    k[372:598, 470:519] = 1
    k[470:598, 416:519] = 1
    c = c * (1 - k) + m * k
    cell = c[360:452, 218:298]  # środkowy kamień bez obrzeża
    cell = cell[6:-6, 6:-6]
    t = np.vstack([np.hstack([cell, cell[:, ::-1]] * 4), np.hstack([cell[::-1], cell[::-1, ::-1]] * 4)] * 8)
    for x0, y0, x1, y1, g in ((106, 694, 414, 806, .62), (108, 238, 411, 573, .5)):
        c[y0:y1, x0:x1] = t[:y1 - y0, :x1 - x0] * g
    y, x = np.mgrid[0:H, 0:W]
    c[(x - 258) ** 2 + (y - 121) ** 2 < 62 ** 2] = .03  # pod bulajem
    return c


def grade(c, y0):
    """`c` – wycinek panelu od wiersza y0."""
    h = c.shape[0]
    lum = (c @ LUM)[..., None]
    y, x = np.mgrid[y0:y0 + h, 0:W].astype(np.float32)
    glow = np.zeros((h, W), np.float32)
    for lx, ly, r, s in LIGHTS:
        d = ((x - lx) ** 2 + (y - ly) ** 2) / r ** 2
        glow = np.maximum(glow, s * np.exp(-d * 1.6))
    glow = glow[..., None]
    red = np.clip((c[..., :1] - c[..., 1:2]) * 9 - .25, 0, 1)  # sztandary i rdza
    stone = lum * np.array([.80, 1.10, .84]) * (1 - .16 * (1 - glow))
    stone = stone * .62 + c * .38 * .9
    stone = stone + lum * glow * np.array([.10, .42, .14])
    flag = lum * np.array([.66, 1.22, .68]) * 1.0
    return np.clip(stone * (1 - red) + flag * red, 0, 1)


def hard(raw):
    c, a = rgb(raw / "panel_000.png"), rgb(raw / "panel_a_000.png")[..., :1]
    c = np.where(a > .01, c / np.maximum(a, .01), 0)
    lum = (c @ LUM)[..., None]
    sat = (c.max(-1) - c.min(-1))[..., None]
    green = np.clip((c[..., 1:2] - np.maximum(c[..., :1], c[..., 2:])) * 6, 0, 1)
    cop = np.clip((c[..., :1] - c[..., 2:]) * 4 - .15, 0, 1) * (1 - green)
    # kamień jak rama; miedź zgaszona ku `flesh`; szkło i płyn w zieleni `grace`
    st = lum * np.array([.82, 1.06, .88])
    cc = lum + (c - lum) * .62
    gc = lum * np.array([.72, 1.18, .74]) + (c - lum) * .15
    o = st * (1 - cop) + cc * cop
    o = o * (1 - green) + gc * green
    return np.clip(o * 1.12, 0, 1), a


def oct_mask(box, cut_px, size):
    s = 4
    im = Image.new("L", (size[0] * s, size[1] * s))
    x0, y0, x1, y1 = [v * s for v in box]
    k = cut_px * s
    ImageDraw.Draw(im).polygon([(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1),
                                (x0, y1 - k), (x0, y0 + k)], fill=255)
    return np.asarray(im.resize(size, Image.BOX)).astype(np.float32)[..., None] / 255


def save(c, a, name):
    im = np.dstack([dither(c), a]) if a is not None else dither(c)
    Image.fromarray((im * 255 + .5).astype(np.uint8)).save(OUT / f"{name}.png", optimize=True)
    print(name, im.shape)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    full = grade(patch(np.vstack([load("top"), load("bottom")])), 0)
    c, a = hard(raw)
    full = c * a + full * (1 - a)
    alpha = 1 - oct_mask(HOLE, HOLE_C, (W, H)) * (1 - np.clip(a * 1.02, 0, 1))
    alpha[:, :100] = alpha[:, 420:] = 1
    alpha[:238] = alpha[575:] = 1
    save(full[:TOP], alpha[:TOP], "panel_top")
    save(full[TOP:], None, "panel_bottom")
    save(grade(load("fill"), TOP), None, "panel_fill")
    for k in ("take", "go"):
        for s, gain in STATES.items():
            if (raw / f"key_{k}_{s}_000.png").exists():
                cut(raw, f"key_{k}_{s}", gain)
