#!/usr/bin/env python3
"""Atlas liter tytułu „OSTATECZNA PRÓBA” krojem Grenze Gotisch Black (Grafik, 21.12.2026) – do przełącznika układu
planszy Próby (ReelBonusBanner, `--trial-layout=a|a_shear|a2|c1|t|inter`).

Style 1:1 z makiet art/v3/makiety/uklad_grenze.py (BIG / SMALL przy rozmiarze 100, obwódki skalowane z rozmiarem):
  big      – „PRÓBA” (lico kość → cień kości → krew, obwódka krwi, obrys czerni, wytłoczka scab-deep),
  small    – „OSTATECZNA” (lico bone-shade → flesh → flesh-dark),
  big_sh / small_sh – to samo z pochyleniem liter 8° (wariant „a_shear”).
Warstwy glifu (back, inner, face) i składanie jak atlas big_event (gen_big_event.glyph_layers) – kod składa napis
w 3 przejściach. Kerning = kerning kroju + ręczne pary gotyku z makiety (KERN), w px przy rozmiarze atlasu.
Atlas wypiekany w dużym rozmiarze (big 300 px = wersalik ok. 189 px), by największa „PRÓBA” (A2, wersalik 196) nie
była rozmyta; w grze litery tylko zmniejszane/powiększane o kilka procent (filter linear).
Nie rusza atlasu Inter (assets/ui/big_event/) ani stylu `white`.

Wynik: assets/ui/trial_grenze/{glyphs_big,glyphs_small,glyphs_big_sh,glyphs_small_sh}.png + glyphs.json.
Uruchom: python3 art/v3/gen_trial_grenze.py [--sheet <png>]
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import gen_big_event as G  # noqa: E402

OUT = os.path.join(REPO, "assets", "ui", "trial_grenze")
G.set_title_font("grenze")
# litery tytułu PL/EN i reszta alfabetu (inne tytuły w przyszłości); bez cyfr i znaków – atlas i tak duży
CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZĄĆĘŁŃÓŚŹŻ!"
ATLAS_W = 4096
SHEAR = math.tan(math.radians(8))
# style przy rozmiarze 100 (uklad_grenze.py BIG / SMALL)
BASE = {
    "big": dict(size=100, face=("bone", "bone-shade", "blood"), inner=("blood", 4), outer=("ink", 4),
                extrude=("scab-deep", 10)),
    "small": dict(size=100, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 4), outer=("ink", 5),
                  extrude=("scab-deep", 8)),
}
SIZES = {"big": 300, "small": 96}
KERN = {"PR": -1.5, "RÓ": -3.0, "ÓB": -1.0, "BA": -5.0, "TA": -4.0, "AT": -4.0, "ST": -1.0, "TE": -1.0,
        "CZ": -1.0, "ZN": -0.5, "NA": -1.5, "OS": -1.0, "TO": -2.0, "YT": -3.0, "BY": -1.0, "AM": -0.5,
        "SC": -5.0, "CH": -2.0, "HE": -1.0, "T!": -1.0, "DO": -0.5, "OB": -0.5}


def scaled(st0, size):
    f = size / st0["size"]
    st = dict(st0)
    st["size"] = size
    st["inner"] = (st0["inner"][0], max(1, round(st0["inner"][1] * f))) + tuple(st0["inner"][2:])
    st["outer"] = (st0["outer"][0], max(1, round(st0["outer"][1] * f)))
    st["extrude"] = (st0["extrude"][0], max(1, round(st0["extrude"][1] * f)))
    return st


def build(name, st):
    font = G.title_font(st["size"])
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
        cw = 3 * (w + G.GAP)
        if x + cw > ATLAS_W:
            x, y, row_h = 0, y + row_h + G.GAP, 0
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
            xx = x + k * (w + G.GAP)
            atlas[y:y + h, xx:xx + w] = l
        glyphs[ch] = {"rect": [x, y, w, h], "step": w + G.GAP, "off": list(off),
                      "adv": round(float(font.getlength(ch)), 2)}
    glyphs[" "] = {"rect": [0, 0, 0, 0], "step": 0, "off": [0, 0], "adv": round(float(font.getlength(" ")), 2)}
    kern_t = {}
    for a in CHARS + " ":
        for b in CHARS + " ":
            k = font.getlength(a + b) - font.getlength(a) - font.getlength(b)
            k += KERN.get(a + b, 0.0) * st["size"] / 100.0
            if abs(k) >= 0.5:
                kern_t[a + b] = round(float(k), 1)
    fn = "glyphs_%s.png" % name
    Image.fromarray(atlas, "RGBA").save(os.path.join(OUT, fn), optimize=True)
    print("%s: %d glifów, atlas %dx%d" % (name, len(glyphs), ATLAS_W, H))
    return {"file": fn, "size": [ATLAS_W, H], "font_size": st["size"], "cap": round(cap, 1), "ascent": asc,
            "descent": desc, "layers": ["back", "inner", "face"], "glyphs": glyphs, "kern": kern_t}


def main():
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    for name, st0 in BASE.items():
        st = scaled(st0, SIZES[name])
        meta[name] = build(name, st)
        meta[name + "_sh"] = build(name + "_sh", dict(st, shear=SHEAR))
    json.dump(meta, open(os.path.join(OUT, "glyphs.json"), "w"), ensure_ascii=False, indent=1)
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        bg = Image.new("RGBA", (1800, 1100), tuple(int(v * 255) for v in G.P["void"]) + (255,))
        y = 10
        for st, txt in (("big", "PRÓBA"), ("big_sh", "TRIAL"), ("small", "OSTATECZNA"), ("small_sh", "FINAL")):
            at = Image.open(os.path.join(OUT, meta[st]["file"]))
            im = G.compose(meta[st], at, txt)
            bg.alpha_composite(im, (10, y))
            y += im.size[1] - 40
        bg.save(out)
        print("arkusz:", out)


if __name__ == "__main__":
    main()
