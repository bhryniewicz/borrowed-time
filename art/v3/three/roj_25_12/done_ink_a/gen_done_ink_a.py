#!/usr/bin/env python3
"""done_ink_a – odznaka ukończenia klasy: rogata czaszka w pierścieniu stempla (25.12.2026).
_1 = płaski odcisk tuszem (jeden kolor), _2 = ten sam tusz + płaskie plamy farby, _empty = blady zarys.
_empty_s i czarne wersje _1_ink_s, _2_ink_s robi potem art/v3/three/char_marks/ink.py.
Uruchom: python3 gen_done_ink_a.py [podglad.png]"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
S = 8  # nadpróbkowanie
W, H = 96, 104
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"]
       if t["value"].startswith("#")}
INK, RED, GREEN, BONE, FAINT = (TOK[k] for k in ("void", "blood", "grace", "bone", "bone-shade"))
RNG = np.random.default_rng(25)


def noise(sigma):
    n = nd.gaussian_filter(RNG.standard_normal((H * S, W * S)), sigma * S)
    return n / n.std()


def draw(fn):
    im = Image.new("1", (W * S, H * S))
    fn(ImageDraw.Draw(im))
    return np.array(im)


def poly(*pts):
    return draw(lambda d: d.polygon([(x * S, y * S) for x, y in pts], fill=1))


def disc(x, y, rx, ry=None):
    ry = ry or rx
    return draw(lambda d: d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=1))


def bez(a, b, c, n=24):
    return [tuple((1 - t) ** 2 * a[i] + 2 * t * (1 - t) * b[i] + t * t * c[i] for i in (0, 1)) for t in np.linspace(0, 1, n)]


def grow(m, r):
    """r > 0 pogrubia, r < 0 ścienia (px obrazu 96x104)."""
    return nd.distance_transform_edt(~m) <= r * S if r > 0 else nd.distance_transform_edt(m) > -r * S


def wobble(m, amp, n):
    """Nierówna krawędź: próg odległości ze znakiem przesunięty szumem."""
    d = nd.distance_transform_edt(m) - nd.distance_transform_edt(~m)
    return d + n * amp * S > 0


def mirror(m):
    return m | m[:, ::-1]


def shapes(line):
    horn = mirror(poly(*bez((26, 50), (-3, 42), (9, 5)), *bez((9, 5), (15, 31), (32, 34))))
    skull = disc(48, 46, 27, 27) | poly((33, 60), (63, 60), (61, 87), (35, 87))
    body = horn | skull
    eyes = mirror(disc(36.5, 53, 9, 8.5))
    ring = disc(48, 60, 40) & ~disc(48, 60, 40 - line * 1.15)
    ring[:40 * S] = False  # nad czaszką bez pierścienia – mniej kresek
    ink = (ring & ~body) | (body & ~grow(body, -line))
    ink |= eyes & ~grow(eyes, -line * .6)
    ink |= poly((48, 62), (52.5, 70), (43.5, 70))
    for x in (43.5, 52.5):
        ink |= poly((x - line * .3, 77), (x + line * .3, 77), (x + line * .3, 87), (x - line * .3, 87))
    return ink, body, eyes


def down(m, size):
    im = Image.fromarray((m * 255).astype("uint8")).resize(size, Image.BOX)
    return np.array(im) / 255.0


def flat(alpha, col):
    a = np.zeros(alpha.shape + (4,))
    a[..., :3], a[..., 3] = col, alpha
    return a


def over(top, bot):
    a = top[..., 3:] + bot[..., 3:] * (1 - top[..., 3:])
    rgb = (top[..., :3] * top[..., 3:] + bot[..., :3] * bot[..., 3:] * (1 - top[..., 3:])) / np.maximum(a, 1e-6)
    return np.concatenate([rgb, a], 2)


def save(a, name):
    a = a.copy()
    a[..., 3] *= 255
    Image.fromarray(a.round().clip(0, 255).astype("uint8"), "RGBA").save(OUT / name)


edge, soft, dry = noise(1.6), noise(5), noise(1.0)
for suffix, size, line, holes in (("", (W, H), 5.0, 2.2), ("_s", (W // 2, H // 2), 5.4, 2.3)):
    raw, body, eyes = shapes(line)
    ink = wobble(raw, .45, edge) & ~((dry > holes) & raw)
    # farba: płaskie plamy, przesunięte względem tuszu i miejscami wychodzące poza kontur
    shift = lambda m, dx, dy: nd.shift(m.astype("uint8"), (dy * S, dx * S), order=0) > 0
    red = shift(wobble(disc(48, 60, 39.5), 1.6, soft), 2, 1.5)
    red[:44 * S] = False
    bone = shift(wobble(grow(body, -1.5), .7, soft), 1, .5)
    green = shift(grow(eyes, -.5), .7, .7)
    paint = np.zeros((size[1], size[0], 4))
    for m, col in ((red, RED), (bone, BONE), (green, GREEN)):
        paint = over(flat(down(m, size), col), paint)
    top = flat(down(ink, size), INK)
    save(top, f"done_ink_a_1{suffix}.png")
    save(over(top, paint), f"done_ink_a_2{suffix}.png")
    save(flat(down(raw, size) * .55, FAINT), f"done_ink_a_empty{suffix}.png")

if len(sys.argv) > 1:  # podgląd na papierze karty: 48x52 w x1, x2, x6 + 96x104 w x1
    out = Image.new("RGB", (1000, 560), (233, 223, 218))
    for k, src, x0, y0 in ((1, "_s", 30, 40), (2, "_s", 230, 14), (1, "", 600, 14), (6, "_s", 30, 230)):
        for i, st in enumerate(("empty", "1", "2")):
            im = Image.open(OUT / f"done_ink_a_{st}{src}.png")
            im = im.resize((im.width * k, im.height * k), 0)
            out.paste(im, (x0 + i * (im.width + 8 * min(k, 3)), y0), im)
    out.save(sys.argv[1])
