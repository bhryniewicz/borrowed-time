#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → worker_salter{,_idle,_attack}.png (160×160) i _shot.png (192×96), kratka 2 px."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
S = 8
COUNT = {"idle": 6, "attack": 8, "shot": 6}
HIT = 3                                                               # klatka strzału: start taśmy _shot
MS = {"idle": 160, "attack": 80, "shot": 80}
MUZZLE = json.loads((Path(__file__).parent / "muzzle.json").read_text())   # wylot lejka w klatce HIT (px)
# materiał → rampa od ciemnego; każda komórka dostaje czysty token
RAMP = {1: ["void-2", "panel", "panel", "ash-light", "ash-light", "ash-light"], 2: ["scab-dark", "scab", "scab", "scab", "blood"],
        3: ["void-deep"], 4: ["void-2", "panel", "ash-light", "ash-light", "flesh-dark"], 5: ["gold-dark", "gold-dark", "gold", "gold", "gold"],
        6: ["flesh-dark", "flesh-dark", "flesh", "flesh", "bone-shade"], 7: ["bone-shade", "bone"], 8: ["scab-deep", "scab-dark", "flesh-dark", "flesh-dark"],
        9: ["scab", "blood"], 10: ["scab", "blood", "blood"], 11: ["bone"], 12: ["flesh", "bone-shade", "bone", "bone"], 13: ["ash-light", "flesh-dark", "flesh"],
        14: ["flesh-dark", "flesh", "bone-shade", "bone"], 15: ["scab-dark", "flesh-dark", "flesh", "flesh"]}
SEAM = {6: "scab-dark", 5: "scab-deep", 2: "scab-deep"}
RIM = {1: "flesh", 2: "flesh", 4: "flesh", 8: "flesh", 6: "bone-shade"}
NB = ((1, 0), (-1, 0), (0, 1), (0, -1))


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).transpose(0, 2, 1, 3, 4).reshape(h, w, S * S, 4)


def frame(raw, strip, f):
    ids, lit = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit"))
    fx = strip == "shot"
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    h, w = key.shape[:2]
    k = np.zeros((h, w), int)
    small = {5: 1.4, 9: 1.7, 10: 1.4, 11: 1.6, 12: 1.8, 7: 1.3}         # drobiazgi wygrywają komórkę łatwiej
    for y, x in zip(*np.nonzero(key.any(-1))):
        v, c = np.unique(key[y, x], return_counts=True)
        if (key[y, x] == 0).mean() > (.68 if fx else .55):
            continue
        k[y, x] = v[int(np.argmax([0 if a == 0 else n * small.get(a // 256, 1) for a, n in zip(v, c)]))]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z, lum = k // 256, avg(ids)[..., 2] / 2.55, avg(lit)[..., 0] / 255
    on = k > 0
    seam, rim = np.zeros_like(on), np.zeros_like(on)
    if not fx:
        for dx, dy in NB:
            q, zq = shift(k, dx, dy), shift(z, dx, dy)
            seam |= on & (q > 0) & (q != k) & (zq > z + 1.5) & ~np.isin(mat, (3, 7, 9, 11, 12))
            if dx == 1 or dy == 1:
                rim |= on & (q == 0)                                  # brzeg od światła (lewo, góra)
    img = np.zeros((h, w, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.clip((np.clip(lum, 0, 1) ** .9 * len(r)).astype(int), 0, len(r) - 1)
        img = np.where((mat == i)[..., None], r[t], img)
    for i in RAMP:
        img[seam & (mat == i)] = C[SEAM.get(i, "iron-shadow")]
        if i in RIM:
            img[rim & (mat == i) & ~seam] = C[RIM[i]]
            img[rim & (mat == i) & ~seam & (lum > .8)] = C["bone-shade"]
    out = np.zeros((h, w, 4), np.uint8)
    out[on] = np.c_[img[on].round(), np.full(on.sum(), 255)]
    if not fx:
        ring = np.zeros_like(on)
        for dx, dy in NB:
            ring |= shift(on, dx, dy)
        out[ring & ~on] = (*C["void"], 255)
    return Image.fromarray(out).resize((w * 2, h * 2), 0)


def tape(ims):
    w, h = ims[0].size
    t = Image.new("RGBA", (w * len(ims), h))
    for i, im in enumerate(ims):
        t.paste(im, (i * w, 0))
    return t


def preview(sets, work, shot):
    floor, dark = shot.crop((560, 600, 1360, 760)), "#1b1a1d"
    sheet = Image.new("RGB", (1300, 1640), "#000")
    y = 0
    for bg in (None, floor):
        for s in ("idle", "attack"):
            for i, im in enumerate(sets[s]):
                t = bg.crop((0, 0, 160, 160)) if bg else Image.new("RGB", (160, 160), dark)
                t.paste(im, (0, 0), im); sheet.paste(t, (i * 162, y))
            y += 162
    for bg in (None, floor):
        for i, im in enumerate(sets["shot"]):
            t = bg.crop((0, 30, 192, 126)) if bg else Image.new("RGB", (192, 96), dark)
            t.paste(im, (0, 0), im); sheet.paste(t, (i * 196, y))
        y += 98
    for j, (s, f, bg) in enumerate((("idle", 0, None), ("attack", HIT, floor))):
        t = bg.crop((0, 0, 160, 160)) if bg else Image.new("RGB", (160, 160), dark)
        t.paste(sets[s][f], (0, 0), sets[s][f]); sheet.paste(t.resize((480, 480), 0), (j * 484, y + 4))
    masks = []                                                        # maska zmian w taśmach
    for s in ("idle", "attack"):
        a = np.stack([np.asarray(i) for i in sets[s]]).astype(int)
        masks.append(Image.fromarray((np.abs(a - a[:1]).max((0, 3)) > 0).astype(np.uint8) * 200).convert("RGB"))
    for j, q in enumerate(masks):
        sheet.paste(q, (972, y + 4 + j * 164))
    sheet.crop((0, 0, 1300, y + 488)).save(work / "podglad.png")
    imp = Image.open(OUT / "mob_imp_walk.png").convert("RGBA")

    def scene(n, f):
        """Solarz strzela do chochlika na posadzce; k – numer klatki po 80 ms."""
        im = floor.crop((0, 0, 460, 160))
        a = sets["attack"][n] if n is not None else sets["idle"][f % 6]
        im.paste(imp.crop((160 * (f % 8), 0, 160 * (f % 8) + 160, 160)), (0, 0), imp.crop((160 * (f % 8), 0, 160 * (f % 8) + 160, 160)))
        im.paste(a, (290, 0), a)
        if n is not None and 0 <= n - HIT < 6:
            q = sets["shot"][n - HIT]; im.paste(q, (290 + MUZZLE[0] - 186, MUZZLE[1] - 48), q)
        return im
    seq = [(None, i // 2) for i in range(12)] + [(i, 6 + i) for i in range(8)]
    fr = [scene(*q).resize((1380, 480), 0) for q in seq]
    pal = Image.new("RGB", (1380, 960)); pal.paste(fr[0], (0, 0)); pal.paste(fr[12 + HIT + 1], (0, 480)); pal = pal.quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(work / "podglad.gif", save_all=True, append_images=fr[1:], duration=80, loop=0, disposal=1)
    q = Image.new("RGB", (924, 324))                                  # cztery klatki strzału ×1 na posadzce
    for j in range(4):
        q.paste(scene(HIT + j, j), (j % 2 * 464, j // 2 * 164))
    q.resize((1848, 648), 0).save(work / "strzal.png")


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    for s, ims in sets.items():
        for i, im in enumerate(ims):
            print(s, i, im.getbbox())
            if s != "shot":
                b = im.getbbox(); assert b[0] > 0 and b[1] > 0 and b[2] < 160 and b[3] < 160, (s, i, b)
        tape(ims).save(OUT / f"worker_salter_{s}.png", optimize=True)
    assert np.array_equal(np.asarray(sets["idle"][0]), np.asarray(sets["attack"][0]))
    sets["idle"][0].save(OUT / "worker_salter.png", optimize=True)
    preview(sets, work, Image.open(sys.argv[3]).convert("RGB"))
