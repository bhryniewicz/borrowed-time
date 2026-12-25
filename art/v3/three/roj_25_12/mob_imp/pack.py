#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → mob_imp{,_idle,_walk,_hit,_die}.png (klatki 160×160, kratka 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 80, 8
COUNT = {"idle": 6, "walk": 8, "hit": 4, "die": 8}
MS = {"idle": 160, "walk": 70, "hit": 80, "die": 90}
# materiał → rampa od ciemnego; każda komórka dostaje czysty token (bez tonów pośrednich)
RAMP = {1: ["scab-dark", "scab", "scab", "scab", "blood", "blood", "blood", "alarm"], 2: ["scab-deep", "scab-dark", "flesh-dark", "flesh"],
        3: ["flesh-dark", "flesh", "bone-shade", "bone"], 4: ["bone"], 5: ["void-deep"], 6: ["void-deep"],
        7: ["bone-shade", "bone"], 8: ["gold-dark", "gold", "gold"], 9: ["void-2", "panel", "ash-light"],
        10: ["scab", "flesh-dark", "flesh-dark", "flesh"]}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


NB = ((1, 0), (-1, 0), (0, 1), (0, -1))


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


def body(raw, strip, f):
    """Komórki stwora: (kolor, maska). Jedna część na komórkę, światło schodkowane do tokenów."""
    ids, lit = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    small = {5: 2.2, 7: 1.8, 4: 1.3, 3: 1.4}                          # drobiazgi twarzy i pazury wygrywają komórkę łatwiej
    for y, x in zip(*np.nonzero(key.any(-1))):
        v, c = np.unique(key[y, x], return_counts=True)
        if (key[y, x] == 0).mean() > .55:
            continue
        w = [0 if a == 0 else n * small.get(a // 256, 1) for a, n in zip(v, c)]
        k[y, x] = v[int(np.argmax(w))]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z, lum = k // 256, avg(ids)[..., 2] / 2.55, avg(lit)[..., 0] / 255
    on = k > 0
    seam, rim = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in NB:
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= on & (q > 0) & (q != k) & (zq > z + 1.6) & np.isin(mat, (1, 2, 10))
        if dx == 1 or dy == 1:
            rim |= on & (q == 0)                                      # brzeg od światła (lewo, góra)
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.clip((np.clip(lum, 0, 1) ** .9 * len(r)).astype(int), 0, len(r) - 1)
        img = np.where((mat == i)[..., None], r[t], img)
    img[seam] = C["scab-deep"]
    img[rim & (mat == 1) & ~seam] = C["flesh"]                         # jasna obwódka: sylwetka odcina się od kafli
    img[rim & (mat == 1) & ~seam & (lum > .8)] = C["bone-shade"]
    return img, on


def noise(seed, n=N, sc=5):
    g = np.random.default_rng(seed).random((n // sc + 3, n // sc + 3))
    y, x = np.mgrid[0:n, 0:n] / sc
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


FIELD = noise(3, sc=5) * .6 + noise(8, sc=3) * .4
PUFF = np.random.default_rng(12).random((26, 5))


def die(img, on, f):
    """Rozpad od dołu w zieloną ektoplazmę; kłęby 2D unoszą się i rzedną."""
    if f < 2:
        return img, on
    t = (f - 1) / 5                                                   # f=6 → ciało zniknęło
    Y, X = np.mgrid[0:N, 0:N]
    d = FIELD * .55 + (77 - Y) / 50 * .5
    keep = on & (d > t * 1.12)
    edge = keep & (d < t * 1.12 + .13)
    img = img.copy()
    img[keep & (d < t * 1.12 + .3)] = img[keep & (d < t * 1.12 + .3)] * .45 + C["grace-dark"] * .55
    img[edge] = C["grace"]
    dens = np.zeros((N, N))
    for a, b, c, e, g in PUFF:
        age = f - 1.5 - a * 2.2
        if age <= 0:
            continue
        cx = 39 + (b - .5) * 26 + np.sin(age * 1.1 + e * 6) * 2.5
        cy = 72 - c * 34 - age * (3 + 3 * g)
        r = (2.4 + 4 * e) * min(1, .5 + age * .35) * max(0, 1 - max(0, age - 1.6) / 3.6)
        if r > .8:
            dens = np.maximum(dens, 1 - ((X - cx) ** 2 + ((Y - cy) * 1.1) ** 2) / r ** 2 + (FIELD - .5) * 1.5)
    sm = dens > .05
    lit = sm & ((shift(sm, 1, 1) == 0) | (shift(sm, 2, 2) == 0) & (FIELD > .5))
    img[sm] = C["grace-dark"]
    img[sm & (dens < .3) & ~lit] = C["grace-dark"] * .55 + C["void"] * .45
    img[lit] = C["grace"]
    return img, keep | sm


def frame(raw, strip, f):
    img, on = body(raw, strip, f)
    if strip in ("hit", "die") and f == 0:                             # błysk trafienia: jedna klatka
        img = np.where(on[..., None], img * .35 + C["bone"] * .65, img)
    if strip == "die":
        img, on = die(img, on, f)
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in NB:
        ring |= shift(on, dx, dy)
    out[ring & ~on] = (*C["void"], 255)
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def preview(sets, work, shot):
    floor = shot.crop((560, 600, 720, 760))
    dark = Image.new("RGB", (160, 160), "#1b1a1d")
    sheet = Image.new("RGB", (8 * 162, 8 * 162 + 490), "#000")
    y = 0
    for bg in (dark, floor):
        for s, ims in sets.items():
            for i, im in enumerate(ims):
                t = bg.copy(); t.paste(im, (0, 0), im); sheet.paste(t, (i * 162, y))
            y += 162
    for j, (s, f, bg) in enumerate((("idle", 0, dark), ("walk", 2, floor))):
        t = bg.copy(); t.paste(sets[s][f], (0, 0), sets[s][f]); sheet.paste(t.resize((480, 480), 0), (j * 484, y + 4))
    sheet.save(work / "podglad.png")
    # próba na polu: 1:1 obok dzisiejszych demonów (stopy na ich linii)
    q = shot.crop((280, 280, 1080, 620))
    for i, x in enumerate((60, 310, 430, 690)):
        im = sets["walk"][i * 2]; q.paste(im, (x - 20, 145 - 154), im)
        q.paste(im, (x, 330 - 154), im)
    q.save(work / "pole.png")
    fr = []
    for k in range(48):                                               # 60 ms na klatkę GIF
        im = Image.new("RGB", (640, 160))
        for i, (s, ims) in enumerate(sets.items()):
            n = k * 60 // MS[s]
            n = n % len(ims) if s in ("idle", "walk") else n % (len(ims) + 6)
            im.paste(floor, (i * 160, 0))
            if n < len(ims):
                im.paste(ims[n], (i * 160, 0), ims[n])
            elif s == "hit":
                im.paste(sets["idle"][0], (i * 160, 0), sets["idle"][0])
        fr.append(im.resize((1280, 320), 0))
    pal = Image.new("RGB", (1280, 640)); pal.paste(fr[0], (0, 0)); pal.paste(fr[6], (0, 320)); pal = pal.quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(work / "podglad.gif", save_all=True, append_images=fr[1:], duration=60, loop=0, disposal=1)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    for s, ims in sets.items():
        tape = Image.new("RGBA", (160 * len(ims), 160))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 160, 0))
            b = im.getbbox()
            assert b is None or (b[0] > 0 and b[1] > 0 and b[2] < 160 and b[3] < 160), (s, i, b)
            print(s, i, b, "wys.", b and b[3] - b[1])
        tape.save(OUT / f"mob_imp_{s}.png", optimize=True)
    sets["idle"][0].save(OUT / "mob_imp.png", optimize=True)
    preview(sets, work, Image.open(sys.argv[3]).convert("RGB"))
