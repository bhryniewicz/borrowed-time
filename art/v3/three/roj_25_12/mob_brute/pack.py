#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → mob_brute.png, mob_brute_{idle,walk,hit,die}.png (klatka 160×160, kratka 2 px)."""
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
MS = {"idle": 170, "walk": 120, "hit": 80, "die": 110}
RAMP = {1: ["scab-deep", "scab-dark", "scab", "flesh-dark", "flesh"],             # skóra
        2: ["flesh-dark", "flesh", "bone-shade", "bone"],                         # rogi
        3: ["void-deep", "void-2", "panel", "ash-light", "ash-light"],                             # żelazo
        4: ["void", "void-2", "wall-seam", "panel", "ash-light"],                 # fartuch
        5: ["alarm"], 6: ["scab-dark", "gold-dark", "gold", "gold"],
        7: ["void-deep", "scab-deep", "scab-dark", "scab", "flesh-dark"],         # sierść garbu i łba
        8: ["void-deep"], 9: ["flesh-dark", "bone-shade", "bone"]}
STEP = 2                                                                          # półtony między tokenami


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


def noise(seed, cell):
    """Szum 0–1 płynny co `cell` komórek."""
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2))
    y, x = np.mgrid[:N, :N] / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


def disc(img, a, cx, cy, r, cols, seed):
    """Kłąb dymu: poszarpane koło, światło z lewej-góry, trzy tony."""
    y, x = np.mgrid[:N, :N]
    d = np.hypot(x - cx, y - cy) / max(r, .1) + (noise(seed, 3) - .5) * .5
    e = np.hypot(x - cx + r * .35, y - cy + r * .4) / max(r, .1)
    for lim, c in ((9, cols[0]), (.85, cols[1]), (.42, cols[2])):
        m = (d < 1) & (e < lim)
        img[m], a[m] = C[c], 255


def wisp(img, a, cx, cy, r, hole, seed, f):
    """Strzęp ektoplazmy: kropla wyciągnięta w górę, falująca, z dziurami."""
    y, x = np.mgrid[:N, :N]
    v = (y - cy) / r
    x = x - cx + np.sin(y * .45 + seed + f * .9) * (1.2 + .5 * np.maximum(-v, 0))
    w = np.where(v > 0, np.sqrt(np.clip(1 - v * v, 0, 1)), np.clip(1 + v / 2.3, 0, 1) ** .8)
    n = .6 * noise(seed, 4) + .4 * noise(seed + 90, 2)
    m = (np.abs(x) < r * w * (.72 + .5 * n)) & (n > hole)
    img[m], a[m] = (C["grace-dark"] + C["void"]) / 2, 255
    m &= x < r * w * .45
    img[m] = C["grace-dark"]
    m &= (x < -r * w * .05) & (v < .4) & (n > .4)
    img[m] = C["grace"]


STEAM = ("ash-light", "flesh-dark", "flesh")


def frame(raw, meta, s, f):
    ids, lit = (blocks(raw / f"{k}_{s}{f}.png") for k in ("id", "lit"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            v, c = np.unique(key[y, x], return_counts=True)
            if v[0] == 0 and c[0] > S * S * .5:
                continue
            c = np.where(v == 0, 0, c)
            k[y, x] = v[c.argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z, lum = k // 256, avg(ids)[..., 2] / 255 * 120, avg(lit)[..., 0] / 255
    on = k > 0
    seam, rim, under = (np.zeros_like(on) for _ in range(3))
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= on & (q > 0) & (q != k) & (zq > z + 2.5)
        if dx == 1 or dy == 1:
            rim |= on & ((q == 0) | ((q != k) & (zq < z - 3)))       # brzeg od światła
        elif dx == -1:
            under |= on & (q == 0)                                   # brzeg od czerwonej strony sali
    val = np.clip(lum, 0, 1) ** .9
    val = np.where(rim, np.maximum(val + .22, .74), val)             # jasna obwódka: odcina sylwetkę od kafli
    val = np.where(seam, val * .3, val)
    if s == "hit" and f == 0:
        val = val * .55 + .45
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val, 0, 1) * STEP * (len(r) - 1)) / STEP
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0))
        img = np.where((mat == i)[..., None], r[lo] + (r[np.minimum(lo + 1, len(r) - 1)] - r[lo]) * (t - lo)[..., None], img)
    img[under & np.isin(mat, (1, 4, 7)) & ~rim] = C["blood"]
    a = np.where(on, 255, 0).astype(np.uint8)
    if s == "die":                                                   # rozpad w ektoplazmę od klatki 2: szum + wysokość
        lim = [0, 0, .12, .34, .58, .82, 1.02, 2][f]
        g = .62 * noise(5, 5) + .2 * noise(6, 2) + .28 * (np.arange(N)[:, None] / N)
        gone, edge = on & (g < lim), on & (g >= lim) & (g < lim + .09) & (lim > 0)
        img[edge], a[gone] = C["grace"], 0
        img[on & (g >= lim + .09) & (g < lim + .16) & (lim > 0)] = C["grace-dark"]
    body = a > 0
    ring = (shift(body, 1, 0) | shift(body, -1, 0) | shift(body, 0, 1) | shift(body, 0, -1)) & ~body
    img[ring], a[ring] = C["void-deep"], 255
    if s == "idle" and f in (4, 5):                                  # para z nozdrzy na wydechu
        nx, ny = meta["nose"]
        disc(img, a, nx + 3 + (f - 4) * 3, ny + 1 - (f - 4), 2.4 - (f - 4) * .6, STEAM, f)
    if s == "walk" and f in (0, 1, 4, 5):                            # kurz spod stawianej stopy
        for j in range(2):
            disc(img, a, 47 - (f > 2) * 14 + j * 6 + f % 4 * 2, 75.5 - f % 4, 2.3 - f % 4 * .7, STEAM, f + j)
    if s == "die" and f >= 2:
        rng = np.random.default_rng(11)
        for j in range(24):                                          # strzępy dymu: rosną, ciągną się w górę, rzedną
            born, x0, y0, r0, vx = 2 + rng.integers(0, 4), 39 + rng.normal(0, 12), rng.uniform(40, 74), rng.uniform(3.4, 6.4), rng.uniform(-1, 1)
            t = f - born
            if 0 <= t < 6:
                r = r0 * [.6, 1, 1, .85, .65, .4][t] * (1, 1, 1, 1, 1, .92, .74, .5)[f]
                wisp(img, a, np.clip(x0 + vx * t, 12, 67), max(y0 - 5 * t, 14), r, [0, .05, .16, .3, .42, .5][t], 40 + j, f)
    if s == "die" and f >= 4:                                        # żelazne obręcze spadają z rogów na posadzkę
        for x, y, r in ((31, (56, 75, 73, 75)[f - 4], 5), (52, (52, 72, 75, 75)[f - 4], 4), (61, (62, 76, 75, 76)[f - 4], 3)):
            Y, X = np.mgrid[:N, :N]
            d = np.hypot((X - x) / r, (Y - y) / (r * .5))
            halo, ring2 = d < 1.38, (d < 1.08) & (d > .55)
            img[halo], a[halo] = C["void-deep"], 255
            img[ring2] = C["ash-light"]
            img[ring2 & (Y < y) & (X < x + 1)] = C["flesh"]
            if f == 7:
                img[ring2] = C["grace-dark"]
    out = np.dstack([np.clip(img, 0, 255).round(), a]).astype(np.uint8)
    out[a == 0] = 0
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def preview(sets, work, shot):
    sheet = Image.new("RGB", (1290, 1500), "#1b1a1d")
    fl = shot.crop((560, 640, 1040, 880))
    for r, s in enumerate(sets):
        for i, im in enumerate(sets[s]):
            sheet.paste(im, (i * 161, r * 161), im)
    a = sets["idle"][0]
    for x, im, bg in ((0, a, None), (490, sets["walk"][2], fl)):     # ×3
        t = Image.new("RGB", (160, 160), "#1b1a1d") if bg is None else bg.crop((60, 40, 220, 200))
        t.paste(im, (0, 0), im)
        sheet.paste(t.resize((480, 480), 0), (x, 650))
    t = shot.crop((280, 290, 1000, 440))                             # obok dzisiejszych demonów: 1:1 i 100 px
    for x, im in ((60, a), (330, sets["walk"][5])):
        t.paste(im, (x, -14), im)
    sm = a.resize((100, 100), Image.LANCZOS)
    t.paste(sm, (505, 34), sm)
    sheet.paste(t, (0, 1140))
    t = fl.copy()
    for x, im in ((0, a), (160, sets["hit"][1]), (320, sets["die"][4])):
        t.paste(im, (x, 40), im)
    sheet.paste(t, (730, 1140))
    sheet.save(work / "podglad.png")
    fr, ms = [], []
    for s, rep in (("idle", 2), ("walk", 3), ("hit", 2), ("die", 1)):
        for im in list(sets[s]) * rep:
            t = fl.crop((100, 40, 260, 200)); t.paste(im, (0, 0), im)
            fr.append(t.resize((480, 480), 0)); ms.append(MS[s])
    ms[-1] = 600
    pal = Image.new("RGB", (480, 480 * 3))
    for i, j in enumerate((0, 6 * 2 + 3, -4)):
        pal.paste(fr[j], (0, 480 * i))
    pal = pal.quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(work / "podglad.gif", save_all=True, append_images=fr[1:], duration=ms, loop=0, disposal=1)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    meta = json.loads((raw / "meta.json").read_text())
    sets = {s: [frame(raw, meta[f"{s}{f}"], s, f) for f in range(n)] for s, n in COUNT.items()}
    OUT.mkdir(parents=True, exist_ok=True)
    sets["idle"][0].save(OUT / "mob_brute.png", optimize=True)
    for s, ims in sets.items():
        tape = Image.new("RGBA", (160 * len(ims), 160))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 160, 0))
            o = np.asarray(im)[::2, ::2].astype(int)
            e = [((b[:, 3] > 0) & (b[:, :3].sum(1) > 60)).sum() for b in (o[0], o[-1], o[:, 0], o[:, -1])]
            print(s, i, im.getbbox(), "UCIĘTE góra/dół/lewo/prawo" if any(e) else "", e if any(e) else "")
        tape.save(OUT / f"mob_brute_{s}.png", optimize=True)
    preview(sets, work, Image.open(sys.argv[3]).convert("RGB"))
