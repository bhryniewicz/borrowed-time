#!/usr/bin/env python3
"""Skórka panelu destylacji: python3 pack_panel.py <surowe panel.js> → assets/ui/alembic_distill/{panel_*,key_*}.png
`--rury` – tylko przemalowanie rur w gotowym panel_top.png (szare żelazo w kratce ramy bębna, gen_stone_drum.py).
`--bez-symbolu [--out=KATALOG]` – wariant do porównania: łuk bez wyrytej kolby.

Kamień ramy v6 (obraz autora) zostaje, bez tego, co w destylacji znika: czaszka, bębny 3×3, wajcha, kieszeń walut,
łuki zakładek (zasłania je osprzęt z three.js albo łatka z lustrzanej strony ramy). W łuku zamiast czaszki stoi płyta
z tego samego kamienia z wyrytym symbolem kolby. Barwa: szary fiolet → zgniła
zieleń, mocniej przy oknach ze światłem; sztandary zielone. Ta sama lekka redukcja tonów co w pack.py.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from pack import LUM, OUT, ROOT, cut, dither, rgb

V6 = ROOT / "assets/ui/side_panel/v6"
W, H, TOP, FILL = 519, 1080, 956, 24
HOLE = (128, 243, 390, 559)  # otwór okna bębna (panel.js: 262×316, środek 259, 401)
HOLE_C = 20
LIGHTS = [(258, 126, 120, .6), (259, 401, 240, .55), (259, 771, 200, .4), (259, 930, 190, .3)]  # x, y, zasięg, siła
SLAB = [(258, 58), (282, 72), (301, 92), (311, 118), (308, 142), (290, 166), (258, 191)]  # prawa połowa płyty w łuku
SHELF = (806, 828, 848)  # półka pod klawiszami: wiersze w ramie i nowe miejsce (klawisze niżej)
GLOW = (.10, .34, .12)  # blada zieleń rowków (światło liniowe jak reszta)
COURSES = [(870, 45, (92, 120, 96)), (915, 45, (62, 94, 88, 64)), (960, 46, (100, 106, 102))]  # mur cokołu od x = 106
STATES = {"idle": 1.2, "hover": 1.3, "down": .85, "off": .45}  # jasność stanu


def load(name):
    return np.asarray(Image.open(V6 / f"side-panel-{name}.png").convert("RGB")).astype(np.float32) / 255


def slab_mask(grow=0.0):
    pts = SLAB + [(516 - x, y) for x, y in SLAB[::-1]]
    im = Image.new("L", (W, H))
    ImageDraw.Draw(im).polygon(pts, fill=255)
    if grow:
        im = im.filter(ImageFilter.MaxFilter(int(grow) * 2 + 1) if grow > 0 else ImageFilter.MinFilter(1 - 2 * int(grow)))
    return np.asarray(im) > 0


def groove():
    """Rowki symbolu (maska) i płytkie wgłębienie płynu: kolba z dziobem i odbieralnikiem, siatka 1 px."""
    def q(*v):  # układ 71×71 → środek płyty, ×1,2
        return tuple(round((a - (259.5 if i % 2 == 0 else 130.5)) * 1.2 + (258.5 if i % 2 == 0 else 127)) for i, a in enumerate(v))
    line, fluid = Image.new("L", (W, H)), Image.new("L", (W, H))
    d, f = ImageDraw.Draw(line), ImageDraw.Draw(fluid)
    f.ellipse(q(230, 126, 264, 160), fill=255)
    f.ellipse(q(278, 135, 290, 147), fill=255)
    f.rectangle((0, 0, W, q(0, 144)[1]), fill=0)
    d.ellipse(q(224, 120, 270, 166), outline=255, width=5)  # bańka
    d.rectangle(q(241, 98, 253, 122), fill=255)  # szyjka z kołnierzem
    d.rectangle(q(245, 102, 249, 127), fill=0)
    d.rectangle(q(237, 95, 257, 98), fill=255)
    d.line([q(251, 105), q(276, 105), q(284, 113), q(284, 130)], fill=255, width=5, joint="curve")  # dziób
    d.ellipse(q(273, 130, 295, 152), outline=255, width=5)  # odbieralnik
    return np.asarray(line) > 0, (np.asarray(fluid) > 0) & ~(np.asarray(line) > 0)


def relief(h, k=.55):
    """Jasność z wypukłości `h`, światło z lewej-góry, skokami."""
    gy, gx = np.gradient(h)
    return np.round(np.clip(1 + (gx * .55 + gy * .75) * k, .45, 1.6) * 6) / 6


def bare_arch(c, t):
    """Bez symbolu: ciemny mur w miejscu czaszki i żebra łuku domknięte u szczytu."""
    y, x = np.mgrid[0:H, 0:W]
    ax = np.abs(x - 258)
    skull = slab_mask(3) & ((y < 150) | (ax < 34) & (y < 181))
    c[skull] = t[skull] * .5
    ribs = {}
    for w in (22, 17):
        im = Image.new("L", (W, H))
        for s in (1, -1):
            ImageDraw.Draw(im).line([(258 + s * (px - 258), py) for px, py in ((330, 128), (318, 117), (300, 101), (280, 85), (258, 70))],
                                    fill=255, width=w, joint="curve")
        ribs[w] = (np.asarray(im) > 0) & skull
    c[ribs[22]] *= .45
    m = ribs[17]
    c[m] = (t * .8 * relief(m.astype(np.float32) * 1.5)[..., None])[m]


def boss(c, t):
    """Miejsce po czaszce: wypukła płyta z kamienia ramy z symbolem w rowkach."""
    full, shade = slab_mask(), slab_mask(5)
    c[shade & ~full] *= .42
    h = np.zeros((H, W), np.float32)
    for i in range(3):  # ścięta krawędź płyty
        h[slab_mask(-i) if i else full] += 1.0
    line, fluid = groove()
    h[line] -= 2.6
    h[fluid] -= 1.0
    light = relief(h)
    light[line] *= .45
    light[fluid] *= .8
    t = t.mean() + (t - t.mean()) * 1.6  # plamy kamienia wyraźniejsze, jak na łuku
    c[full] = (t * .95 * light[..., None])[full]


def plinth(c, t):
    """Pełny mur w cokole (zamiast trzech łuków): trzy warstwy ciosów z kamienia ramy."""
    n = 0
    for y0, hh, widths in COURSES:
        x0 = 106
        for w in widths:
            b = np.zeros((hh, w), np.float32)
            for i in range(3):
                b[2 + i:hh - 2 - i, 2 + i:w - 2 - i] += 1
            for yy, xx in ((2, 2), (2, w - 4), (hh - 4, 2), (hh - 4, w - 4)):  # ścięty róg
                b[yy:yy + 2, xx:xx + 2] = 0
            k = relief(b, .42) * np.where(b > 0, .62 + .05 * (n * 5 % 3), .22)
            tex = t[n * 53 % 400:, n * 37 % 90:][:hh, :w]
            c[y0:y0 + hh, x0:x0 + w] = tex * k[..., None]
            x0 += w
            n += 1


def patch(c, symbol=True):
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
    x0, y0, y1 = 106, SHELF[0], SHELF[1]
    shelf = c[y0:y1, x0:414].copy()
    for x0, y0, x1, y1, g in ((106, 694, 414, SHELF[2], .62), (108, 224, 411, 577, .5)):
        c[y0:y1, x0:x1] = t[:y1 - y0, :x1 - x0] * g
    c[SHELF[2]:SHELF[2] + shelf.shape[0], 106:414] = shelf
    big = np.tile(t, (2, 2, 1))[20:, 30:]
    big = (big @ LUM)[..., None] * np.array([.99, .97, 1.13])  # bez fioletu kafli bębna
    plinth(c, big)
    (boss if symbol else bare_arch)(c, big[:H, :W])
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


def rods(path):
    """Rury od bębna do klawiszy: proste pręty w szarościach, kratka 3 px jak rama bębna."""
    im = np.asarray(Image.open(path)).copy()
    tone = {k: [int(v[i:i + 2], 16) for i in (0, 2, 4)] for k, v in
            (("void", "1b1a1d"), ("seam", "2c2b37"), ("panel", "353441"), ("ash", "4b4a5a"))}
    n = 50
    rod = np.zeros((n, 6, 3), np.uint8)
    rod[:] = [tone[k] for k in ("void", "ash", "panel", "panel", "seam", "void")]
    for y in (6, 26, 45):  # obejmy
        rod[y - 1:y + 5] = tone["void"]
        rod[y:y + 4] = [tone[k] for k in ("ash", "ash", "ash", "panel", "panel", "seam")]
    rod = np.repeat(np.repeat(rod, 3, 0), 3, 1)
    for x in (123, 376):
        im[575:575 + n * 3, x:x + 18, :3] = rod
    Image.fromarray(im).save(path, optimize=True)


def save(c, a, name, to=OUT):
    im = np.dstack([dither(c), a]) if a is not None else dither(c)
    Image.fromarray((im * 255 + .5).astype(np.uint8)).save(to / f"{name}.png", optimize=True)
    print(name, im.shape)


if __name__ == "__main__":
    if "--rury" in sys.argv:
        rods(OUT / "panel_top.png")
        sys.exit()
    raw = Path(sys.argv[1])
    bare = "--bez-symbolu" in sys.argv
    out = next((Path(v[6:]) for v in sys.argv if v.startswith("--out=")), OUT)
    full = grade(patch(np.vstack([load("top"), load("bottom")]), not bare), 0)
    if not bare:  # resztka zieleni na dnie rowków
        line, fluid = groove()
        full[line] = full[line] * .7 + np.array(GLOW) * .30
        full[fluid] = full[fluid] * .8 + np.array(GLOW) * .16
    c, a = hard(raw)
    full = c * a + full * (1 - a)
    alpha = 1 - oct_mask(HOLE, HOLE_C, (W, H)) * (1 - np.clip(a * 1.02, 0, 1))
    alpha[:, :100] = alpha[:, 420:] = 1
    alpha[:222] = alpha[580:] = 1
    save(full[:TOP], alpha[:TOP], "panel_top", out)
    rods(out / "panel_top.png")
    if bare:
        sys.exit()
    save(full[TOP:], None, "panel_bottom")
    save(grade(load("fill"), TOP), None, "panel_fill")
    for k in ("take", "go"):
        for s, gain in STATES.items():
            if (raw / f"key_{k}_{s}_000.png").exists():
                cut(raw, f"key_{k}_{s}", gain)
