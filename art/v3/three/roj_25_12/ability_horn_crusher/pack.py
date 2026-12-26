#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → ability_horn_crusher_{cast,press,cracks}.png (kratka 2 px).
Tony z tokenów palety (stal: tony ash-light → bone, odbarwione jak w trap_v3_horn_crusher), kontur void-deep, twarde krawędzie."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
for _n, _t in (("steel-1", .22), ("steel-2", .42), ("steel-3", .68), ("steel-4", .95)):
    _c = C["ash-light"] + (C["bone"] - C["ash-light"]) * _t
    C[_n] = _c.mean() + (_c - _c.mean()) * .35 + np.array([-2, -1, 3])
S = 6
COUNT = {"cast": 8, "press": 11, "cracks": 8}
SIZE = {"cast": (120, 72), "press": (144, 88), "cracks": (24, 34)}
FPS = {"cast": 14, "press": 14, "cracks": 8}
RAMP = {1: ["void-deep", "void", "void-2", "wall-seam", "panel", "ash-light"],
        2: ["void", "void-2", "panel", "ash-light", "ash-light", "steel-1"],
        3: ["void-2", "panel", "ash-light", "steel-1", "steel-2"],
        4: ["void-2", "panel", "ash-light", "steel-2", "steel-3"],
        5: ["void-deep", "void-deep", "void"],
        8: ["panel", "ash-light", "steel-1", "steel-2", "steel-3"],
        10: ["void", "void-2", "panel", "ash-light", "steel-1"],
        11: ["panel", "ash-light", "steel-2", "steel-3", "steel-4"]}
RED = [0, 0, 0, .15, 1, .8, .7, .45, .2, 0, 0]                       # czerwony odblask na czołach szczęk
GONE = [.3, 0, 0, 0, 0, 0, 0, 0, .25, .62, 0]                        # rozsypywanie w szary pył: wejście i wyjście
hash2 = lambda y, x: np.modf(np.abs(np.sin(x * 12.9898 + y * 78.233) * 43758.5453))[0]


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(raw, strip, f):
    W, H = SIZE[strip]
    load = lambda k: np.asarray(Image.open(raw / f"{k}_{strip}{f}.png").convert("RGBA")).astype(float) \
        .reshape(H, S, W, S, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, S * S, 4)
    ids, lit = load("id"), load("lit")
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((H, W), int)
    thin = np.isin(key // 256, (7, 9))                               # cienkie kreski: wystarcza 1/3 komórki
    for y in range(H):
        for x in range(W):
            t = key[y, x][thin[y, x]]
            v, c = np.unique(t if len(t) > S * S * .34 else key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()] if len(t) > S * S * .34 or c.max() > S * S * .5 or len(v) == 1 else v[c.argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, par, lum = k // 256, avg(ids)[..., 2], avg(lit)[..., 0] / 255
    Y, X = np.mgrid[0:H, 0:W]
    if strip == "press" and GONE[f]:
        gone = (hash2(Y // 2, X // 2) * .65 + hash2(Y // 6 + 9, X // 6) * .35) < GONE[f] * 1.05
        k[gone & (mat < 6) | gone & (mat == 11)] = 0
        mat = k // 256
    on = k > 0
    solid = on & ~np.isin(mat, (6, 7, 9))
    val = np.clip(lum, 0, 1) ** .9
    for dx, dy in ((1, 0), (0, 1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & ((q == 0) | (shift(par, dx, dy) < par - 4)), val + .16, val)
    for dx, dy in ((-1, 0), (0, -1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & (mat != 8), val * .55, val)
    img = np.zeros((H, W, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val, 0, 1) * 10) / 10 * (len(r) - 1)
        if i == 8:
            t = np.round(np.clip(val * 1.12 * (1 - f * .08), 0, 1) * 4) / 4 * (len(r) - 1)
        lo = np.minimum(t.astype(int), len(r) - 2)
        img = np.where((mat == i)[..., None], r[lo] + (r[lo + 1] - r[lo]) * (t - lo)[..., None], img)
    if strip == "press" and RED[f]:
        d = np.hypot((X - W / 2 + .5) / 13, (Y - H / 2 + .5) / 20)
        g = np.round(np.clip(1.15 - d, 0, 1) * 5) / 5 * RED[f] * np.isin(mat, (1, 2, 3, 4, 11))
        img = img * (1 - g * .6)[..., None] + C["alarm"] * (g * .6 * np.clip(val + .25, 0, 1))[..., None]
    img = np.where((mat == 6)[..., None], np.where((par > 150)[..., None], C["steel-4"], C["alarm"]), img)
    sp = np.where((par > 140)[..., None], C["steel-4"], np.where((par > 80)[..., None], C["steel-2"], C["ash-light"]))
    img = np.where((mat == 7)[..., None], sp, img)
    if strip == "cracks":                                            # żar biegnie od środka na zewnątrz, pełna pętla
        w = .5 + .5 * np.cos(2 * np.pi * (par / 8 / 22 - f / COUNT[strip]))
        hot = np.round(w * 3).astype(int)
        cols = np.array([C["blood"], C["blood"] * .5 + C["alarm"] * .5, C["alarm"], C["alarm"] * .62 + C["bone"] * .38])
        img = np.where((mat == 9)[..., None], cols[hot], img)
    out = np.zeros((H, W, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    body = on & ~np.isin(mat, (7, 8))
    ring = (shift(body, 1, 0) | shift(body, -1, 0) | shift(body, 0, 1) | shift(body, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((W * 2, H * 2), 0)


def preview(sets, work, shot):
    """Scena jak w grze: stwór nad pułapką; wszystko 1 px pliku = 1 px świata."""
    base = Image.open(shot).convert("RGB").crop((330, 590, 730, 890))
    mob = Image.open(OUT / "mob_brute.png").convert("RGBA")
    trap = Image.open(OUT / "trap_v3_horn_crusher.png").convert("RGBA").resize((120, 120), 0)
    work_t = Image.open(OUT / "trap_v3_horn_crusher_work.png").convert("RGBA")
    MX, MY, TX, TY = 200, 82, 200, 284                               # pierś stwora, stopy pułapki
    seq = []
    for f in range(30):
        im = base.copy()
        im.paste(mob, (MX - 80, MY - 98), mob)
        t = work_t.crop((f % 8 * 240, 0, f % 8 * 240 + 240, 240)).resize((120, 120), 0) if f < 8 else trap
        im.paste(t, (TX - 60, TY - 118), t)
        if f >= 5:
            c = sets["cracks"][(f - 5) // 2 % 8]; im.paste(c, (MX - 24, MY - 34), c)
        if f < 8:
            c = sets["cast"][f]; im.paste(c, (TX - 120, TY - 134), c)
        if f < 11:
            c = sets["press"][f]; im.paste(c, (MX - 144, MY - 88), c)
        seq.append(im)
    seq[0].resize((800, 600), 0).save(work / "podglad.gif", save_all=True, append_images=[s.resize((800, 600), 0) for s in seq[1:]], duration=71, loop=0)
    sheet = Image.new("RGB", (2010, 2160), "#1b1a1d")
    for n, f in enumerate((0, 1, 3, 4, 5, 6, 7, 8, 9, 20)):
        sheet.paste(seq[f], (n % 5 * 402, n // 5 * 302))
    for n, f in enumerate((4, 20)):
        sheet.paste(seq[f].crop((40, 0, 360, 300)).resize((960, 900), 0), (n * 1000, 620))
    y = 1530
    for s in ("press", "cast", "cracks"):
        x = 0
        for im in sets[s]:
            if x + im.width > 2010:
                x, y = 0, y + im.height + 2
            sheet.paste(im, (x, y), im); x += im.width + 2
        y += im.height + 2
    sheet.save(work / "podglad.png")


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    for s, ims in sets.items():
        w, h = ims[0].size
        tape = Image.new("RGBA", (w * len(ims), h))
        for i, im in enumerate(ims):
            tape.paste(im, (i * w, 0))
        tape.save(OUT / f"ability_horn_crusher_{s}.png", optimize=True)
        a = np.asarray(tape).astype(int); v = a[..., 3] > 0
        q = np.stack([np.asarray(i).astype(int) for i in ims])
        edge = v[0].any() or v[-1].any() or any((np.asarray(i)[:, [0, -1], 3] > 0).any() for i in ims)
        print(s, tape.size, "złote/ciepłe", int((v & (a[..., 1] - a[..., 2] > 8)).sum()), "niebieskie", int((v & (a[..., 2] - a[..., 0] > 30)).sum()),
              "dotyka brzegu", bool(edge), "zmienna alfa", int((q[..., 3].max(0) != q[..., 3].min(0)).sum()))
    preview(sets, work, sys.argv[3])
