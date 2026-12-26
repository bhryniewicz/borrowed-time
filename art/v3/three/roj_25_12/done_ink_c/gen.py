#!/usr/bin/env python3
"""done_ink_c – duszek w słoiku: 1 = odcisk tuszem, 2 = ten sam odcisk pomalowany, empty = blady odcisk.
Płaski rysunek w siatce 48x52, liczony z nadpróbkowaniem. Użycie: python3 gen.py <katalog wyjściowy> [podglad.png]"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
rgb = lambda n: tuple(int(TOK[n][i:i + 2], 16) for i in (1, 3, 5))
INK, LID, GHOST, PALE = rgb("void"), rgb("blood"), rgb("grace"), rgb("flesh")
PALE_A = 0.34
PAPER = (240, 231, 225)
S, W, H = 16, 48, 52
rng = np.random.default_rng(7)


def noise(sigma):
    n = nd.gaussian_filter(rng.standard_normal((H * S, W * S)), sigma * S, mode="wrap")
    return n / n.std()


def mask(draw):
    im = Image.new("L", (W * S, H * S))
    draw(ImageDraw.Draw(im))
    return np.asarray(im) > 127


def poly(pts):
    return mask(lambda d: d.polygon([(x * S, y * S) for x, y in pts], fill=255))


def rrect(x0, y0, x1, y1, r):
    return mask(lambda d: d.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], r * S, fill=255))


def ell(cx, cy, rx, ry):
    return mask(lambda d: d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=255))


def line(m, w):  # kreska do środka kształtu
    return m & (nd.distance_transform_edt(m) < w * S)


def shift(m, dx, dy, grow, wob):  # plama farby: przesunięta, z falującym brzegiem
    d = nd.distance_transform_edt(~m) - nd.distance_transform_edt(m)
    return nd.shift((d < (grow + wob * noise(2.2)) * S).astype(float), (dy * S, dx * S), order=1) > 0.5


# --- rysunek ---
lid = rrect(10, 3, 38, 13.5, 2.5)
jar = rrect(4.5, 15.5, 43.5, 49.5, 8) | rrect(11, 11, 37, 20, 0.5)
t = np.linspace(np.pi, 2 * np.pi, 40)
hem = [(35, 45), (30.6, 40.6), (24, 45.4), (17.4, 40.6), (13, 45)]
ghost = poly([(24 + 10.4 * np.cos(a), 31.5 + 10.8 * np.sin(a)) for a in t] + hem)
ghost = nd.gaussian_filter(ghost.astype(float), 0.6 * S) > 0.5
eyes = ell(20.3, 30.5, 2.0, 3.0) | ell(27.7, 30.5, 2.0, 3.0)
ink = line(lid, 3.2) | (line(jar, 3.2) & ~lid) | line(ghost, 2.4) | eyes

# nierówny brzeg i ubytki stempla
yy, xx = np.mgrid[0:H * S, 0:W * S].astype(float)
co = [yy + 0.32 * S * noise(2.4), xx + 0.32 * S * noise(2.4)]
ink = nd.map_coordinates(ink.astype(float), co, order=1)
ink = nd.gaussian_filter(ink, 0.3 * S) > 0.5 + 0.07 * noise(0.5)
ink &= ~(noise(0.5) > 2.45)
paint = [(shift(lid, 0.9, 0.7, 0.0, 0.45), LID), (shift(ghost, 1.2, 0.6, 0.0, 0.5), GHOST)]


def cover(m, k):  # pokrycie piksela, krawędź lekko zaostrzona
    c = m.reshape(H * k, S // k, W * k, S // k).mean((1, 3))
    return np.clip((c - 0.5) * 1.5 + 0.5, 0, 1)


def over(layers, k):
    c, a = np.zeros((H * k, W * k, 3)), np.zeros((H * k, W * k))
    for m, col, op in layers:
        la = cover(m, k) * op
        na = la + a * (1 - la)
        c = np.where(na[..., None] > 0, (np.array(col) * la[..., None] + c * (a * (1 - la))[..., None]) / np.maximum(na, 1e-6)[..., None], 0)
        a = na
    return Image.fromarray(np.dstack([c, a * 255]).round().astype(np.uint8), "RGBA")


out = Path(sys.argv[1])
im = {}
for k, suf in ((2, ""), (1, "_s")):
    im["empty" + suf] = over([(ink, PALE, PALE_A)], k)
    im["1" + suf] = over([(ink, INK, 1)], k)
    im["2" + suf] = over([(m, c, 1) for m, c in paint] + [(ink, INK, 1)], k)
for n, i in im.items():
    i.save(out / f"done_ink_c_{n}.png")

if len(sys.argv) > 2:
    sh = Image.new("RGB", (1020, 500), PAPER)
    for j, n in enumerate(("empty", "1", "2")):
        s = im[n + "_s"]
        b = s.resize((288, 312), 0)
        sh.paste(b, (20 + j * 330, 20), b)
        sh.paste(s, (20 + j * 330, 370), s)
        sh.paste(im[n], (110 + j * 330, 360), im[n])
    sh.save(sys.argv[2])
