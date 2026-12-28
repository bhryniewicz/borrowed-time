#!/usr/bin/env python3
"""Znaki klasy i odznaka ukończenia w wersji podstawowej (28.12.2026, ROBOCZE): czarny tusz (`void`) z detalami białym
tuszem (`bone`). Kształty bez zmian – maski części z tych samych brył co wersja kolorowa (pack.py), rysunek czaszki z
gen_done_ink_a.py. Kolorowe `mark_<id>.png` i `done_ink_a_{1,2}_s.png` zostają jako ton 1 (`ui.char_marks.tone`).

    python3 ink.py            # maski części: zrodla/<id>_id_000.png (render.mjs), czaszka: zrodla/done_ink_a_*
Wyjście: mark_<id>_ink.png, mark_<id>_off.png (niezdobyty: sam blady obrys), done_ink_a_{1,2}_ink_s.png,
done_ink_a_empty_s.png. W zrodla/ leżą też wszystkie grafiki sprzed zmiany.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[4]
SRC = Path(__file__).resolve().parent / "zrodla"
MARKS = ROOT / "assets/ui/char_select"
BADGE = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if t["value"].startswith("#")}
INK, WHITE, PALE = TOK["void"], TOK["bone"], TOK["flesh-dark"]
PALE_A = 0.5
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
    rim = sil & (nd.distance_transform_edt(sil) <= LINE * k)
    save([(down(rim, (PX, PX)) * PALE_A, PALE)], (PX, PX), MARKS / f"mark_{kind}_off.png")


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
    save(under + [(ink, INK)], size, BADGE / "done_ink_a_1_ink_s.png")
    save([(plate.astype(float), INK)] + under + [(ink, INK)], size, BADGE / "done_ink_a_2_ink_s.png")
    save([(ink * PALE_A, PALE)], size, BADGE / "done_ink_a_empty_s.png")


for kind_ in WHITE_PARTS:
    mark(kind_)
badge()
