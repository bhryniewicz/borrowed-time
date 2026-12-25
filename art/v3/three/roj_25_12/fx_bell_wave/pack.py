#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png kadr.png] → assets/sprites/v3/roj/fx_bell_wave*.png, fx_slow_mark.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)]) for k, v in TOK.items() if v[0] == "#"}
RAMP = ["ash-light", "flesh-dark", "flesh", "bone-shade", "bone"]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def wave(path, S=4):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // S, a.shape[1] // S
    b = a.reshape(h, S, w, S, 4).transpose(0, 2, 1, 3, 4).reshape(h, w, S * S, 4)
    part = np.rint(b[..., 2] * 8) * (b[..., 3] > .5)
    im = np.zeros((h, w, 4), np.uint8)
    hard = np.isin(part, (1, 3))
    crest, haze = hard.mean(2) >= .34, (part == 2).mean(2) >= .5
    avg = lambda ch, m: (b[..., ch] * m).sum(2) / np.maximum(m.sum(2), 1)
    lum, en, hz = avg(0, hard), avg(1, hard), avg(1, part == 2)
    th = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    for lo, al in ((.08, 45), (.25, 80), (.45, 120)):          # smuga: rzadki dither w trzech stopniach
        m = haze & ~crest & (hz > lo) & (th < .5)
        im[m] = (*C["flesh"], al)
    tone = np.clip(np.floor(lum * 3.6 + en * 2.4 - .9), 0, 4).astype(int)
    alpha = np.select([en > .6, en > .36, en > .2], [255, 205, 140], 85)
    for i, n in enumerate(RAMP):
        im[crest & (tone == i), :3] = C[n]
    im[..., 3] = np.where(crest, alpha, im[..., 3])
    edge = (shift(crest, 0, 1) | shift(crest, 1, 1)) & ~crest  # cień grzbietu na posadzce – z prawej-dołu
    im[edge] = np.dstack([np.full((h, w, 3), C["void-deep"]), np.maximum(shift(alpha * crest, 0, 1), shift(alpha * crest, 1, 1)) * .6])[edge]
    return im


# część: [cień, półcień, światło]
MARKS = {"shield": ("fx_bell_wave_mark", {1: ["flesh-dark", "bone-shade", "bone"], 2: ["flesh-dark", "flesh", "bone-shade"]}),
         "clock": ("fx_slow_mark", {1: ["gold-dark", "gold-dark", "gold"], 2: ["bone-shade", "bone", "bone"],
                                    3: ["gold-dark", "gold", "gold"], 4: ["void-deep"] * 3, 5: ["blood"] * 3})}


def mark(raw, kind, mats, S=16, N=24):
    ident = np.asarray(Image.open(raw / f"{kind}_id.png").convert("RGBA")).astype(int)
    nrm = np.asarray(Image.open(raw / f"{kind}_nrm.png").convert("RGBA")).astype(float)
    ident = np.where(ident[..., 3] > 128, np.rint(ident[..., 0] / 20), 0).astype(int)
    part, lum = np.zeros((N, N), int), np.zeros((N, N))
    L = np.array([-.55, .62, .56]) / np.linalg.norm([-.55, .62, .56])
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            p = np.bincount(ident[s].ravel(), minlength=9).argmax()
            part[y, x] = p
            if p:
                lum[y, x] = (nrm[s][..., :3][ident[s] == p].mean(0) / 127.5 - 1) @ L
    im = np.zeros((N, N, 4), np.uint8)
    for p, t in mats.items():
        for i, m in enumerate((lum < .4, (lum >= .4) & (lum < .75), lum >= .75)):
            im[(part == p) & m] = (*C[t[i]], 255)
    on = part > 0
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1)):
        ring |= shift(on, dx, dy)
    im[ring & ~on] = (*C["void-deep"], 255)
    return im


def main():
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    fr = [wave(raw / f"wave_{i}.png") for i in range(8)]
    for i, f in enumerate(fr):
        e = f[..., 3]
        print(i, "piksele", int((e > 0).sum()), "przy brzegu", int(e[0].max() + e[-1].max() + e[:, 0].max() + e[:, -1].max()))
    Image.fromarray(np.hstack(fr)).save(OUT / "fx_bell_wave.png")
    mk = {}
    for k, (name, mats) in MARKS.items():
        mk[k] = Image.fromarray(mark(raw, k, mats))
        mk[k].save(OUT / f"{name}.png")
    if len(sys.argv) > 3:
        preview([Image.fromarray(f) for f in fr], mk, Path(sys.argv[2]), Path(sys.argv[3]))


def preview(fr, mk, dst, shot):
    up = lambda im, k: im.resize((im.width * k, im.height * k), Image.NEAREST)
    src = Image.open(shot).convert("RGBA")
    floor = src.crop((280, 300, 1400, 760))
    traps = [(x, src.crop((x, 450, x + 108, 582))) for x in (454, 656, 862, 1060, 1264)]  # pułapki stoją na fali
    cv = Image.new("RGBA", (2260, 1910), (*C["void"], 255))
    for i, f in enumerate(fr):                                # 1:1
        cv.alpha_composite(f, (10 + i * 262, 10))
    x = 10 + 8 * 262
    for k in mk.values():
        cv.alpha_composite(k, (x, 20)); cv.alpha_composite(up(k, 3), (x, 60)); x += 78
    for j, i in enumerate((1, 3, 5, 7)):                      # w grze ×3 wokół pułapki, znaczniki ×2 nad stworami
        k = floor.copy()
        cx, cy = 713 - 280, 548 - 300
        k.alpha_composite(up(fr[i], 3), (cx - 384, cy - 192))
        for tx, t in traps:
            k.alpha_composite(t, (tx - 280, 150))
        for n, (dx, dy) in enumerate(((345, 318), (475, 312), (650, 322), (755, 326), (900, 316), (995, 318))):
            if n in (2, 3, 4, 5):
                m = up(mk["shield" if n != 3 else "clock"], 2 if j % 2 else 1)
                k.alpha_composite(m, (dx - 280 - m.width // 2, max(0, dy - 300 - m.height // 2)))
        cv.alpha_composite(k, (10 + (j % 2) * 1125, 160 + (j // 2) * 465))
    cv.alpha_composite(up(fr[2], 3), (10, 1100))              # ×3 na tle void
    cv.alpha_composite(up(fr[4], 3), (790, 1100))
    base = src.crop((560, 640, 816, 768)); base.alpha_composite(fr[3]); cv.alpha_composite(base, (1600, 1100))
    base = src.crop((620, 300, 800, 440))
    base.alpha_composite(mk["shield"], (18, 2)); base.alpha_composite(mk["clock"], (120, 2))
    cv.alpha_composite(up(base, 3), (1600, 1250))
    cv.alpha_composite(up(mk["shield"], 12), (10, 1520)); cv.alpha_composite(up(mk["clock"], 12), (320, 1520))
    cv.alpha_composite(up(fr[6], 3), (790, 1520))
    cv.convert("RGB").save(dst)


main()
