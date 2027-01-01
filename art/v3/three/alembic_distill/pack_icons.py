#!/usr/bin/env python3
"""Ikony tabliczek destylacji: python3 pack_icons.py <render icons.js> → assets/ui/alembic_distill/ico_{take,go}.png

Bryły z three.js (część, głębokość, normalna; ×8) schodzą do kratki 64×72 i dostają dokładnie ten rysunek co ikony
zakładek panelu (gen_side_panel_tabs.py, `tab-*-stone` / `-lit` / `-off`): kontur `void-deep` 2 px na zewnątrz i 1 px
między częściami, wypełnienie schodkami, cień z prawej-dołu, jasny brzeg od strony światła. Tylko tokeny.
Arkusz: kolumny = klatki ruchu, wiersze = spoczynek (szara z brzegiem `flesh`), wskazana (`bone`), niedostępna.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/ui/alembic_distill"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)]) for k, v in TOK.items() if v[0] == "#"}
W, H, S = 64, 72, 8
LIGHT = np.array([-.55, .62, .56]) / np.linalg.norm([-.55, .62, .56])
# materiał: [cień, półcień, światło, brzeg od światła, brzeg drugi]
STONE = {"skin": ["panel", "ash-light", "ash-light", "flesh", "flesh-dark"],
         "iron": ["wall-seam", "panel", "ash-light", "flesh", None],
         "dark": ["void-2", "void-2", "void-2", None, None],
         "fluid": ["wall-seam", "panel", "panel", None, None],
         "top": ["ash-light"] * 3 + [None, None], "spark": ["flesh"] * 3 + [None, None],
         "glint": ["flesh"] * 3 + [None, None], "crease": ["panel"] * 3 + [None, None]}
LIT = {"skin": ["flesh", "bone-shade", "bone-shade", "bone", "bone"],
       "iron": ["panel", "ash-light", "flesh-dark", "bone-shade", None],
       "dark": ["void", "void", "void", None, None],
       "fluid": ["grace-dark", "grace-dark", "grace", None, None],
       "top": ["bone"] * 3 + [None, None], "spark": ["bone-shade"] * 3 + [None, None],
       "glint": ["bone"] * 3 + [None, None], "crease": ["flesh"] * 3 + [None, None]}
OFF = {"skin": ["pause-stripe", "wall-seam", "wall-seam", None, None], "iron": ["pause-stripe", "void-2", "wall-seam", None, None],
       "dark": ["void"] * 3 + [None, None], "fluid": ["void-2"] * 3 + [None, None], "top": ["wall-seam"] * 3 + [None, None],
       "spark": ["wall-seam"] * 3 + [None, None], "glint": ["wall-seam"] * 3 + [None, None],
       "crease": ["pause-stripe"] * 3 + [None, None]}
PARTS = {"icon_go": {1: "iron", 2: "iron", 3: "skin", 4: "dark", 5: "fluid", 6: "top", 7: "iron", 8: "skin", 9: "fluid",
                     10: "spark", 11: "spark", 12: "spark", 13: "glint", 14: "iron"},
         "icon_take": {1: "iron", 2: "iron", **{i: "skin" for i in range(3, 50)}, 10: "crease"}}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def cells(raw, kind, i):
    """Część, głębokość i normalna komórki – większość pikseli rendera."""
    im = np.asarray(Image.open(raw / f"{kind}_id_{i:03d}.png").convert("RGBA")).astype(int)
    nr = np.asarray(Image.open(raw / f"{kind}_nrm_{i:03d}.png").convert("RGBA")).astype(float)
    part, z, n = np.zeros((H, W), int), np.zeros((H, W)), np.zeros((H, W, 3))
    known = np.array([0] + sorted(PARTS[kind]))
    for y in range(H):
        for x in range(W):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 200, im[s][..., 0], 0).ravel()
            ids = np.where(np.isin(ids, known), ids, 0)     # wygładzone krawędzie mieszają numery
            v, c = np.unique(ids, return_counts=True)
            p = v[c.argmax()]
            if p == 0 and c.max() < S * S * .55 and len(v) > 1:
                p = v[1:][c[1:].argmax()]
            part[y, x] = p
            if p:
                m = ids == p
                z[y, x] = im[s][..., 1].ravel()[m].mean()
                n[y, x] = nr[s][..., :3].reshape(-1, 3)[m].mean(0) / 127.5 - 1
    return part, z, n


def lines(kind, part, z):
    """Wewnętrzne kontury 1 px: na dalszej z dwóch stykających się części."""
    ln = np.zeros((H, W), bool)
    fused = [{3, 9}, {3, 10}, {9, 10}, {9, 18}, {3, 18}, {18, 28}, {28, 38}] if kind == "icon_take" else [{4, 5}, {5, 6}, {4, 6}, {5, 10}, {4, 11}, {5, 11}, {8, 9}, {6, 10}, {6, 11}, {3, 4}, {3, 5}, {3, 6}, {4, 13}, {3, 13}, {5, 13}, {1, 12}, {4, 10}]
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy)
        diff = (part > 0) & (q > 0) & (q != part) & (zq > z)
        for f in fused:
            diff &= ~(np.isin(part, list(f)) & np.isin(q, list(f)))
        if kind == "icon_take":                             # paliczki jednego palca: linia tylko na zgięciu
            same = (part % 10 == q % 10) & (part > 13) & (q > 13)
            diff &= ~same | (zq - z > 9)
        ln |= diff
    return ln


def ink(kind, part, z, n, mats, glow=False):
    im = np.zeros((H, W, 4), np.uint8)
    on = part > 0
    lum = n @ LIGHT
    if kind == "icon_go":                                   # płyn: jaśniejszy od lewej-góry, po skosie
        y, x = np.mgrid[0:H, 0:W]
        lum = np.where(part == 5, np.where((x - 12) + (y - 42) * 1.3 < np.where(x > 44, 46, 20), 1.0, 0.4), lum)
    ln = lines(kind, part, z)
    solid = on & ~ln
    for p in np.unique(part[on]):
        m = solid & (part == p)
        s, h, l, rim, rim2 = mats[PARTS[kind][p]]
        im[m & (lum < .28)] = (*C[s], 255)
        im[m & (lum >= .28) & (lum < .66)] = (*C[h], 255)
        im[m & (lum >= .66)] = (*C[l], 255)
        if rim:
            edge = ~solid                                    # kontur albo tło z góry / z lewej
            for dx, dy in ((1, 0), (0, 1)):
                near = shift(edge, dx, dy, True)
                im[m & near & (lum > .30)] = (*C[rim], 255)
        if rim2 and kind == "icon_take":
            two = shift(shift(~solid, 1, 1, True), 0, 0, True)
            k = m & two & (lum > .62) & (im[..., 0] != C[rim][0])
            im[k] = (*C[rim2], 255)
    im[ln] = (*C["void-deep"], 255)
    ring = np.zeros_like(on)
    for dx in range(-2, 3):
        for dy in range(-2, 3):
            if dx * dx + dy * dy <= 5:
                ring |= shift(on, dx, dy, False)
    im[ring & ~on] = (*C["void-deep"], 255)
    return im


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    for kind, name in (("icon_take", "ico_take"),):  # ico_go: od 01.01.2027 alembik_naczynia/gen_icons.py
        n = len(list(raw.glob(f"{kind}_id_*.png")))
        sheet = np.zeros((H * 3, W * n, 4), np.uint8)
        for i in range(n):
            c = cells(raw, kind, i)
            for r, mats in enumerate((STONE, LIT, OFF)):
                sheet[r * H:(r + 1) * H, i * W:(i + 1) * W] = ink(kind, *c, mats)
        Image.fromarray(sheet).save(OUT / f"{name}.png", optimize=True)
        print(name, sheet.shape)
