#!/usr/bin/env python3
"""Znaki klasy i odznaka ukończenia w wersji podstawowej (28.12.2026, ROBOCZE): czarny tusz (`void`) z detalami białym
tuszem (`bone`). Kształty bez zmian – maski części z tych samych brył co wersja kolorowa (pack.py), rysunek czaszki z
gen_done_ink_a.py. Kolorowe `mark_<id>.png` i `done_ink_a_2_s.png` zostają jako ton 1 (`ui.char_marks.tone`).

    python3 ink.py            # maski części: zrodla/<id>_id_000.png (render.mjs), czaszka: zrodla/done_ink_a_*
Wyjście: mark_<id>_ink.png, done_ink_a_2_ink_s.png, mark_done{,_ink}.png (duszek w słoiku). W zrodla/ leżą też wszystkie grafiki sprzed zmiany.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
SRC = Path(__file__).resolve().parent / "zrodla"
MARKS = ROOT / "assets/ui/char_select"
BADGE = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"].startswith("#")}
INK, WHITE = TOK["void"], TOK["bone"]
PX = 84
WHITE_PARTS = {"clean": (3, 4), "nimbus": (3, 5), "sulphur": (3, 5)}  # części białym tuszem (numery z marks.js)
OUTLINE, LINE, WHITE_GROW = 1.0, 1.9, 0.45  # px znaku: obrys jak w pack.py, kreska, pogrubienie białych detali
SEAM_DEPTH, SEAM_MARGIN, SEAM_MIN = 1, 2.0, 5.0  # uskok głębi, odstęp od brzegu i najkrótsza kreska


def grow(m, r):
    return nd.distance_transform_edt(~m) <= r


def down(m, size):
    return np.asarray(Image.fromarray((m * 255).astype("uint8")).resize(size, Image.BOX), float) / 255


def save(layers, size, path):
    """Warstwy (maska albo krycie, kolor) od spodu."""
    rgb, a = np.zeros((size[1], size[0], 3)), np.zeros((size[1], size[0], 1))
    for cov, col in layers:
        c = (down(cov, size) if cov.dtype == bool else cov)[..., None]
        rgb, a = np.array(col) * c + rgb * (1 - c), c + a * (1 - c)
    out = np.dstack([rgb / np.maximum(a, 1e-6), a * 255])
    Image.fromarray(out.round().clip(0, 255).astype("uint8"), "RGBA").save(path)
    print(path.relative_to(ROOT))


def mark(kind):
    ident = np.asarray(Image.open(SRC / f"{kind}_id_000.png").convert("RGBA"))
    k = ident.shape[0] / PX
    on = ident[..., 3] > 127
    part, depth = np.where(on, ident[..., 0], 0).astype(int), ident[..., 1].astype(int)
    sil = grow(on, OUTLINE * k)
    white = grow(np.isin(part, WHITE_PARTS[kind]), WHITE_GROW * k)
    if kind == "clean":  # pieczęć: biały krążek, czarny środek
        white &= ~(part == 5)
    # krawędź bliższej części na dalszej (lotki, krążek na skrzydłach) – białą kreską po stronie dalszej
    seam = np.zeros_like(on)
    for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        p2, g2 = np.roll(part, (dy, dx), (0, 1)), np.roll(depth, (dy, dx), (0, 1))
        seam |= (part == 4) & (p2 == 4) & (g2 - depth > SEAM_DEPTH)
    if kind != "clean":
        medal = nd.binary_fill_holes(nd.binary_opening(np.isin(part, (1, 2, 3, 5)), iterations=int(2 * k)))
        near = grow(medal, k)  # na styku renderu numery części się mieszają
        white &= ~near | nd.binary_erosion(medal, iterations=int(2 * k))
        seam &= nd.distance_transform_edt(sil) > SEAM_MARGIN * k
        lab, _ = nd.label(seam, np.ones((3, 3)))
        long = np.bincount(lab.ravel()) > SEAM_MIN * k
        long[0] = False
        white |= grow(long[lab], LINE * 0.5 * k) & ~medal
        white |= grow(medal, LINE * k) & ~medal
    white &= nd.distance_transform_edt(sil) > OUTLINE * 1.6 * k  # czarny brzeg zostaje cały
    save([(sil, INK), (white, WHITE)], (PX, PX), MARKS / f"mark_{kind}_ink.png")


def badge():
    """Czaszka z gotowych odcisków: farba kolorowej wersji → biel (kość) i czerń (oczy; na poziomie 2 też tarcza)."""
    load = lambda s: np.asarray(Image.open(SRC / f"done_ink_a_{s}_s.png").convert("RGBA"), float)
    one, two = load("1"), load("2")
    size = (one.shape[1], one.shape[0])
    ink = one[..., 3] / 255
    r, g, b, a = (two[..., i] / 255 for i in range(4))
    bone = np.where((r > g) & (b > 0.55), a, 0) * np.clip((b - 0.1) / 0.75, 0, 1)
    red = np.where((r > 0.35) & (g < 0.35), a, 0)
    inside = nd.binary_fill_holes(ink > 0.35)  # farba nie wychodzi poza kontur
    eyes = (g > r + 0.05) & inside
    eyes = nd.binary_dilation(eyes) & inside
    bone = np.where(inside & ~eyes, np.maximum(bone, 0), 0)
    lab, _ = nd.label(bone > 0.3)
    bone = np.where(nd.binary_dilation(lab == np.bincount(lab.ravel())[1:].argmax() + 1), bone, 0)  # bez okruchów
    plate = nd.binary_erosion(inside) & (bone < 0.5) & (nd.binary_dilation(red > 0.4, iterations=2))
    under = [(bone, WHITE), (eyes.astype(float), INK)]
    save([(plate.astype(float), INK)] + under + [(ink, INK)], size, BADGE / "done_ink_a_2_ink_s.png")


def ghost():
    """Ukończone zlecenie: duszek w słoiku (rysunek odznaki done_ink_c z 26.12.2026, przywrócony 29.12.2026).
    Ton 0 – czarny słoik, biały duszek i pasek zakrętki; ton 1 – farba na papierze jak dawny poziom 2."""
    k = 8
    s, dx, dy = 1.5 * k, 6 * k, 3 * k  # siatka 48×52 → znak 84×84

    def at(x, y):
        return x * s + dx, y * s + dy

    def shape(draw):
        im = Image.new("L", (PX * k, PX * k))
        draw(ImageDraw.Draw(im))
        return np.asarray(im) > 127

    def rect(x0, y0, x1, y1, r):
        return shape(lambda d: d.rounded_rectangle([*at(x0, y0), *at(x1, y1)], r * s, fill=255))

    def edge(m, w):
        return m & (nd.distance_transform_edt(m) < w * s)

    lid = rect(10, 2.5, 38, 12.6, 2.5)
    jar = rect(4.5, 15.5, 43.5, 49.5, 8) | rect(11, 14.2, 37, 20, 0.5)  # między zakrętką a słoikiem widać papier
    arc = np.linspace(np.pi, 2 * np.pi, 40)
    hem = [(36, 46), (30.8, 41), (24, 46.4), (17.2, 41), (12, 46)]
    body = shape(lambda d: d.polygon([at(24 + 12 * np.cos(a), 32 + 11.6 * np.sin(a)) for a in arc]
                                     + [at(*p) for p in hem], fill=255))
    body = nd.gaussian_filter(body.astype(float), 0.6 * s) > 0.5
    eyes = shape(lambda d: [d.ellipse([*at(x - 2.3, 27.4), *at(x + 2.3, 34.2)], fill=255) for x in (19.8, 28.2)])
    band = rect(13.4, 6.4, 34.6, 8.8, 0.8)
    save([(lid | jar, INK), ((body & ~eyes) | band, WHITE)], (PX, PX), MARKS / "mark_done_ink.png")
    ink = edge(lid, 2.6) | edge(jar | rect(11, 11, 37, 20, 0.5), 2.6) | edge(body, 2.0) | eyes
    save([(lid, TOK["blood"]), (body, TOK["grace"]), (ink, INK)], (PX, PX), MARKS / "mark_done.png")


if __name__ == "__main__":
    for kind_ in WHITE_PARTS:
        mark(kind_)
    badge()
    ghost()
