#!/usr/bin/env python3
"""python3 pack.py <render> → assets/sprites/v3/roj/trap_horn_crusher{,_work}.png (240×240, kratka 2 px).

Większość podpróbek wybiera część komórki; światło z three.js idzie przez rampę tokenów materiału (schodki),
do tego jasny brzeg od lewej-góry, ciemny szew między częściami i kontur `void-deep` na zewnątrz."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8
IRON = ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"]
RAMP = {1: IRON, 2: ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"],
        3: ["scab-deep", "flesh-dark", "flesh", "bone-shade", "bone"],
        4: ["void", "scab-deep", "gold-dark", "gold-dark"], 5: ["void", "scab-deep", "scab-dark", "scab"],
        6: ["alarm"], 7: ["void-deep", "iron-shadow", "void"],
        10: ["void-deep", "void", "void-2", "panel", "ash-light", "flesh-dark"],
        11: ["void-2", "panel", "ash-light", "flesh-dark", "flesh"],
        8: ["void", "void-2", "panel", "ash-light", "ash-light", "flesh-dark"], 9: ["scab-dark", "scab", "flesh-dark"]}
GAIN = {1: 1.0, 2: .92, 3: .8, 4: 1.0, 5: 1.0, 6: 1, 7: .5, 8: 1.02, 9: .9, 10: .95, 11: 1.0}
STEPS = 11


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


def frame(raw, f):
    ids, nrm, lit, glow = (blocks(raw / f"{k}_{f}.png") for k in ("id", "nrm", "lit", "glow"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            v, c = np.unique(key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()] if v[c.argmax()] or c.max() > S * S * .55 else v[1:][c[1:].argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z = k // 256, avg(ids)[..., 2]
    lum, gl = avg(lit)[..., 0] / 255, avg(glow)[..., 0] / 255
    n = avg(nrm)[..., :3] / 127.5 - 1
    on = k > 0
    seam, rim = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= on & (q > 0) & (q != k) & (zq > z + np.where(np.isin(mat, (3, 10)), .7, 2.2))            # dalsza część przy uskoku
        if dx == 1 or dy == 1:
            rim |= on & (q != k) & ((q == 0) | (zq < z - 1.2))       # brzeg od światła
    val = np.clip(lum, 0, 1) ** .85
    val = np.where(rim & (lum > .16), val + .17, val)
    val = np.where(seam, val * np.where(mat == 3, .5, .35), val)
    fold = .82 + .22 * np.sin(np.arange(N) * 1.25)                      # fałdy proporca
    val = np.where(mat == 5, val * fold - .010 * np.maximum(np.arange(N)[:, None] - 35, 0), val)
    val *= 1 - .30 * np.clip((np.arange(N)[:, None] - 72) / 48, 0, 1)   # dół gaśnie w mroku
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val * GAIN[i], 0, 1) * STEPS) / STEPS * (len(r) - 1)
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0))
        img = np.where((mat == i)[..., None], r[lo] + (r[np.minimum(lo + 1, len(r) - 1)] - r[lo]) * (t - lo)[..., None], img)
    # żar na żelazie: schodkowo w stronę scab → blood
    g = np.round(np.clip(gl * 1.1, 0, .75) * 6) / 6 * ~seam
    g = np.where((mat == 6) | (mat == 9), 0, g)[..., None]
    img = img * (1 - g * .8) + (C["scab"] + (C["alarm"] - C["scab"]) * np.clip(g - .3, 0, 1)) * g * .8
    # szybka: jądro płomienia
    gy, gx = np.nonzero(mat == 6)
    if len(gy):
        cx, bot, h = gx.mean(), gy.max(), max(gy.max() - gy.min(), 1)
        for y, x in zip(gy, gx):
            u = abs(x - cx) / 3.4 + (bot - y) / h * .75 + .18 * ((x * 7 + y * 5 + f * 3) % 3 - 1)
            img[y, x] = (C["alarm"] + C["bone"]) / 2 if u < (.45 if f else .28) else C["alarm"] if u < .85 else C["blood"] if u < 1.35 else C["scab"]
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    ring = (shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


if __name__ == "__main__":
    ims = [frame(Path(sys.argv[1]), f) for f in (0, 1)]
    for im, s in zip(ims, ("", "_work")):
        im.save(OUT / f"trap_horn_crusher{s}.png", optimize=True)
        print(s or "idle", im.size, im.getbbox())
    if len(sys.argv) > 2:                                            # podgląd
        game = Image.open(sys.argv[3]).convert("RGB").crop((560, 640, 1040, 880))
        sheet = Image.new("RGB", (1460, 1960), "#1b1a1d")
        def pair(bg):
            for i, im in enumerate(ims):
                bg.paste(im, (i * 240, 0), im)
            return bg
        a, b = pair(Image.new("RGB", (480, 240), "#1b1a1d")), pair(game)
        sheet.paste(a, (0, 10)); sheet.paste(b, (500, 10))
        sheet.paste(a.resize((1440, 720), 0), (0, 270)); sheet.paste(b.resize((1440, 720), 0), (0, 1010))
        sheet.crop((0, 0, 1460, 1740)).save(sys.argv[2])
