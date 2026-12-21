#!/usr/bin/env python3
"""Atlas białych liter Grenze Gotisch Black do „ZDOBYTO SCHEMAT!” (układ C1, Grafik 21.12.2026).

Autor wybrał wariant C1 (art/v3/makiety/uklad_grenze.py `schemat_C1`): zwój prosto, napis w dwóch wierszach po
przekątnej −8° z perspektywą (litery rosną w prawo). Ten skrypt piecze glify do składania w grze
(scripts/ui/big_event_diag_title.gd) – OSOBNO od atlasu Inter (art/v3/gen_big_event.py nietknięty, tylko import
funkcji `set_title_font`, `title_font`, `glyph_layers`).

Dwa lica (uwaga z makiet: gotyk w czystej bieli czyta się ciężko – C, H, M):
  bone – lico kość → cień kości → ciało u dołu, cień wewnętrzny ciała, cieńsza czarna obwódka (domyślne w grze),
  pure – czysta biel jak makieta C1 (lico kość/kość/cień kości) – alternatywa.
Każde lico w dwóch rozmiarach wypieczenia: `big` (wielkie słowo, do 187 px kroju – bez powiększania w grze) i
`small` (małe słowo, do 73 px). Grubości obwódek/wytłoczki jak w makiecie (wartości przy rozmiarze 100, skalowane).
Kerning = kerning kroju + ręczny kerning gotyku z makiety (KERN), w px przy rozmiarze wypieczenia.

Wynik: assets/ui/big_event/grenze/glyphs_<lico>_<rozmiar>.png + glyphs.json, licencja OFL obok.
Uruchom: python3 art/v3/gen_big_event_grenze_white.py [--sheet <png>]
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_big_event as G  # noqa: E402

REPO = G.REPO
OUT = os.path.join(REPO, "assets", "ui", "big_event", "grenze")
OFL = os.path.join(HERE, "src", "fonty_proba", "grenzegotisch_OFL.txt")
G.set_title_font("grenze")

CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZĄĆĘŁŃÓŚŹŻ0123456789!?.,-'·:&/()+"
# rozmiar wypieczenia = największy rozmiar liter w grze (bez powiększania): wielkie słowo cap 118 → 187, małe 46 → 73
SIZES = {"big": 190, "small": 76}
# style przy rozmiarze 100 (jak uklad_grenze.WHITE); skalowane do rozmiaru wypieczenia
FACES = {
    "pure": dict(face=("bone", "bone", "bone-shade"), inner=("void", 4, "void"), outer=("bone", 4), edge=("ink", 3),
                 extrude=("void-2", 8)),
    "bone": dict(face=("bone", "bone-shade", "flesh"), inner=("void", 3, "void"), outer=("bone-shade", 4),
                 edge=("ink", 3), extrude=("void-2", 8)),
}
# ręczny kerning gotyku (px przy rozmiarze 100) – z makiety uklad_grenze.py
KERN = {"PR": -1.5, "RÓ": -3.0, "ÓB": -1.0, "BA": -5.0, "TA": -4.0, "AT": -4.0, "ST": -1.0, "TE": -1.0,
        "CZ": -1.0, "ZN": -0.5, "NA": -1.5, "OS": -1.0, "TO": -2.0, "YT": -3.0, "BY": -1.0, "AM": -0.5,
        "SC": -5.0, "CH": -2.0, "HE": -1.0, "T!": -1.0, "DO": -0.5, "OB": -0.5}
ATLAS_W = 2048
GAP = 2


def scaled(st, size):
    f = size / 100.0
    out = dict(st, size=size)
    for k in ("inner", "outer", "edge", "extrude"):
        v = st[k]
        out[k] = (v[0], max(1, round(v[1] * f))) + tuple(v[2:])
    return out


def build(name, st, size):
    font = G.title_font(size)
    asc, desc = font.getmetrics()
    cap = float(-font.getbbox("H", anchor="ls")[1])
    items = []
    for ch in CHARS:
        ls, off = G.glyph_layers(ch, st, font, cap, asc)
        if ls is not None:
            items.append((ch, ls, off))
    x = y = row_h = 0
    places = []
    for ch, ls, off in items:
        h, w = ls[0].shape[:2]
        cw = 3 * (w + GAP)
        if x + cw > ATLAS_W:
            x, y, row_h = 0, y + row_h + GAP, 0
        places.append((ch, ls, off, x, y))
        x += cw
        row_h = max(row_h, h)
    H = y + row_h
    H += (-H) % 4
    atlas = np.zeros((H, ATLAS_W, 4), np.uint8)
    glyphs = {}
    for ch, ls, off, x, y in places:
        h, w = ls[0].shape[:2]
        for k, l in enumerate(ls):
            atlas[y:y + h, x + k * (w + GAP):x + k * (w + GAP) + w] = l
        glyphs[ch] = {"rect": [x, y, w, h], "step": w + GAP, "off": list(off),
                      "adv": round(float(font.getlength(ch)), 2)}
    glyphs[" "] = {"rect": [0, 0, 0, 0], "step": 0, "off": [0, 0], "adv": round(float(font.getlength(" ")), 2)}
    kern_t = {}
    for a in CHARS + " ":
        for b in CHARS + " ":
            k = font.getlength(a + b) - font.getlength(a) - font.getlength(b) + KERN.get(a + b, 0.0) * size / 100
            if abs(k) >= 0.5:
                kern_t[a + b] = round(float(k), 1)
    fn = "glyphs_%s.png" % name
    Image.fromarray(atlas, "RGBA").save(os.path.join(OUT, fn), optimize=True)
    print("%s: %d glifów, atlas %dx%d" % (name, len(glyphs), ATLAS_W, H))
    return {"file": fn, "size": [ATLAS_W, H], "font_size": size, "cap": round(cap, 1), "ascent": asc,
            "descent": desc, "layers": ["back", "inner", "face"], "glyphs": glyphs, "kern": kern_t}


def main():
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    for face, st in FACES.items():
        for sz_name, size in SIZES.items():
            meta["%s_%s" % (face, sz_name)] = build("%s_%s" % (face, sz_name), scaled(st, size), size)
    json.dump(meta, open(os.path.join(OUT, "glyphs.json"), "w"), ensure_ascii=False, indent=1)
    shutil.copyfile(OFL, os.path.join(OUT, "OFL_GrenzeGotisch.txt"))
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        bg = Image.new("RGBA", (1700, 900), (150, 140, 140, 255))
        y = 0
        for key, txt in (("bone_big", "SCHEMAT!"), ("pure_big", "SCHEMAT!"), ("bone_small", "ZDOBYTO CHM"),
                         ("pure_small", "ZDOBYTO CHM")):
            at = Image.open(os.path.join(OUT, meta[key]["file"]))
            im = G.compose(meta[key], at, txt, 4 * meta[key]["font_size"] / 100)
            bg.alpha_composite(im, (10, y))
            y += im.size[1] - 60
        bg.save(out)
        print("arkusz:", out)


if __name__ == "__main__":
    main()
