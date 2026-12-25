#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → trap_v2_horn_crusher{,_idle,_work}.png (klatki 240×240, kratka 2 px).

Światło, szwy i żar części nieruchomych liczone raz (CANON); dym z kominka dorysowany w 2D z półprzezroczystością."""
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
COUNT, HIT = {"idle": 6, "work": 8}, 4
IRON = ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"]
RAMP = {1: IRON, 2: ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"],
        3: ["scab-deep", "flesh-dark", "flesh", "bone-shade", "bone"],
        4: ["void", "gold-dark", "gold", "gold"], 5: ["scab-dark", "scab", "blood", "blood"],
        6: ["alarm"], 7: ["void-deep", "iron-shadow", "void"],
        10: ["void-deep", "void", "void-2", "panel", "ash-light", "flesh-dark"],
        11: ["void-2", "panel", "ash-light", "flesh-dark", "flesh"],
        8: ["void", "void-2", "panel", "ash-light", "ash-light", "flesh-dark"], 9: ["flesh-dark", "bone-shade", "bone"],
        12: ["scab-dark", "scab", "blood", "blood", "alarm"], 13: ["flesh-dark", "bone-shade", "bone", "bone"], 14: ["scab", "blood", "alarm"],
        15: ["void-deep", "void"], 16: ["void", "wall-seam", "panel", "ash-light", "ash-light", "flesh-dark"]}
GAIN = {1: 1.0, 2: .92, 3: .8, 4: 1.0, 5: 1.0, 6: 1, 7: .5, 8: 1.02, 9: .9, 10: .95, 11: 1.15, 12: 1.0, 13: 1.1, 14: 1.1, 15: .5, 16: 1.05}
STEPS = 11


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


STATIC, CANON = {}, {}                                                           # (komórka, część nieruchoma) → światło, szew, żar: raz na obie taśmy
# klatka 0 obu taśm = ta sama poza i ten sam żar
EYE = {"idle": [1, 1.1, 1.25, 1.35, 1.25, 1.1], "work": [1, 1.1, 1.3, 1.6, 2.3, 1.9, 1.5, 1.2]}
UNDER = {"idle": [1, 1.1, 1.25, 1.35, 1.25, 1.1], "work": [1, 1.3, 1.8, 2.6, 4.6, 3.2, 2.0, 1.4]}
SMOKE = {"idle": [1] * 6, "work": [1, 1.05, 1.15, 1.3, 1.6, 1.75, 1.5, 1.2]}         # wielkość kłębów


def smoke(strip, f, chim):
    """Kłęby z kominka: pętla = przesunięcie o jeden kłąb. Zwraca kolor (0/1/2 = brak/ciemny/jasny) i krycie."""
    yy, xx = np.mgrid[0:N, 0:N] + .5
    tone, al = np.zeros((N, N), int), np.zeros((N, N))
    t = f / COUNT[strip]
    for i in range(4, -1, -1):
        s = i + t                                                    # wiek kłębu
        if s >= 4.6:
            continue
        r = (2 + .6 * s) * SMOKE[strip][f] * (1 if s < 3 else (4.6 - s) / 1.6)
        cx, cy = chim[0] + .7 * s + 1.4 * np.sin(s * 1.9), chim[1] - 1 - 4.4 * s
        d = np.hypot(xx - cx, yy - cy)
        lit = np.hypot(xx - cx + r * .35, yy - cy + r * .35)
        q = d < r
        tone[q] = np.where(lit[q] < r * .62, 2, 1)
        al[q] = np.round(np.interp(s, [0, 2, 4.6], [.85, .65, .2]) * 5) / 5
    return tone, al


def frame(raw, strip, f, chim):
    ids, lit, ge, gu = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit", "eye", "under"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] % 32 * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            v, c = np.unique(key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()] if v[c.argmax()] or c.max() > S * S * .55 else v[1:][c[1:].argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, z = k // 256, avg(ids)[..., 2]
    moving = avg(ids)[..., 0] >= 32
    lum, ey, un = (avg(a)[..., 0] / 255 for a in (lit, ge, gu))
    on = k > 0
    seam, rim = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= on & (q > 0) & (q != k) & (zq > z + np.where(np.isin(mat, (3, 10)), .7, 2.2))            # dalsza część przy uskoku
        if dx == 1 or dy == 1:
            rim |= on & (q != k) & ((q == 0) | (zq < z - 1.2))       # brzeg od światła
    for y, x in zip(*np.nonzero(on & ~moving)):
        lum[y, x], ey[y, x], un[y, x], seam[y, x], rim[y, x] = CANON.setdefault(
            (y, x, k[y, x]), (lum[y, x], ey[y, x], un[y, x], seam[y, x], rim[y, x]))
    gl = ey * EYE[strip][f] + un * UNDER[strip][f]
    ph = 2 * np.pi * f / COUNT[strip]
    val = np.clip(lum, 0, 1) ** .85
    val = np.where(rim & (lum > .16), val + .17, val)
    val = np.where(seam, val * np.where(mat == 3, .5, .35), val)
    Y = np.arange(N)[:, None]
    fold = .82 + .22 * np.sin(np.arange(N) * 1.25 + np.clip((Y - 30) / 25, 0, 1.4) * (np.sin(ph + Y * .09) - np.sin(Y * .09)))   # fałdy proporca
    val = np.where(mat == 5, val * fold - .004 * np.maximum(Y - 35, 0), val)
    val *= 1 - .30 * np.clip((Y - 72) / 48, 0, 1)                    # dół gaśnie w mroku
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val * GAIN[i], 0, 1) * STEPS) / STEPS * (len(r) - 1)
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0))
        img = np.where((mat == i)[..., None], r[lo] + (r[np.minimum(lo + 1, len(r) - 1)] - r[lo]) * (t - lo)[..., None], img)
    # żar na żelazie: schodkowo w stronę scab → blood
    g = np.round(np.clip(gl * 1.1, 0, .75) * 6) / 6 * ~seam
    g = np.where(np.isin(mat, (6, 9, 12, 13, 14, 15)), 0, g)[..., None]
    img = img * (1 - g * .8) + (C["scab"] + (C["alarm"] - C["scab"]) * np.clip(g - .3, 0, 1)) * g * .8
    # szybka: jądro płomienia
    gy, gx = np.nonzero(mat == 6)
    if len(gy):
        cx, bot, h = gx.mean(), gy.max(), max(gy.max() - gy.min(), 1)
        heat = EYE[strip][f] - 1                                      # płomień rośnie z żarem
        for y, x in zip(gy, gx):
            u = abs(x - cx) / 14 + (bot - y) / h * 1.15 + .18 * ((x * 7 + y * 5 + f * 2) % 3 - 1) - heat * .5
            img[y, x] = (C["alarm"] + C["bone"]) / 2 if u < .28 else C["alarm"] if u < .85 else C["blood"] if u < 1.35 else C["scab"]
    STATIC[strip, f] = (np.where(on & ~moving & (mat != 6), k, 0), g[..., 0])
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    ring = (shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    tone, al = smoke(strip, f, chim)
    for v, c in ((1, C["ash-light"]), (2, C["flesh-dark"])):
        q = (tone == v) & (out[..., 3] == 0)
        out[q] = np.c_[np.tile(c, (q.sum(), 1)), al[q] * 255].round()
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def preview(sets, old, path, floor):
    """Góra: v1 | v2 w 240 i 120 px (spoczynek, uderzenie) na posadzce; niżej klatki v2 i maski zmian."""
    sheet = Image.new("RGB", (1940, 1480), "#1b1a1d")
    pairs = [(old["idle"][0], sets["idle"][0]), (old["work"][5], sets["work"][HIT])]
    for i, (a, b) in enumerate(pairs):
        t = floor.resize((480, 260)); t.paste(a, (0, 10), a); t.paste(b, (240, 10), b); sheet.paste(t, (i * 490, 0))
        t = floor.resize((480, 260)).crop((0, 0, 240, 140))
        for j, im in enumerate((a, b)):
            sm = im.resize((120, 120), 0); t.paste(sm, (j * 120, 10), sm)
        sheet.paste(t, (980 + i * 245, 0)); sheet.paste(t.resize((480, 280), 0), (980 + i * 480, 145))
    y = 440
    for s in ("idle", "work"):
        a = [np.asarray(i).astype(int) for i in sets[s]]
        for i, im in enumerate(sets[s]):
            sheet.paste(im, (i * 242, y), im)
            d = (a[i] != a[i - 1]).any(-1)
            g = np.repeat((a[i][..., :3].mean(-1) * .8 + 12)[..., None], 3, -1); g[d] = C["alarm"]
            sheet.paste(Image.fromarray(g.astype(np.uint8)), (i * 242, y + 242))
        y += 490
    sheet.save(path)


def gif(sets, old, path, floor):
    """Góra ×2: v2 spoczynek i praca; po prawej v1 i v2 (praca) w 120 px. 10 kl./s."""
    fr = []
    for t in range(24):
        im = floor.resize((480, 260)).resize((960, 520), 0)
        for i, a in enumerate((sets["idle"][t // 2 % 6], sets["work"][t % 8])):
            a = a.resize((480, 480), 0); im.paste(a, (i * 480, 20), a)
        side = floor.resize((480, 260)).crop((0, 0, 140, 260)).resize((280, 520), 0)
        for j, a in enumerate((old["work"][t % 8], sets["work"][t % 8])):
            a = a.resize((120, 120), 0).resize((240, 240), 0); side.paste(a, (20, 10 + j * 255), a)
        q = Image.new("RGB", (1240, 520)); q.paste(im, (0, 0)); q.paste(side, (960, 0)); fr.append(q)
    pal = fr[4].quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=100, loop=0, disposal=1)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    chim = json.loads((raw / "chim.json").read_text())
    sets = {s: [frame(raw, s, f, chim) for f in range(n)] for s, n in COUNT.items()}
    arr = {s: np.array([np.asarray(i).astype(int) for i in ims]) for s, ims in sets.items()}
    assert (arr["idle"][0] == arr["work"][0]).all(), "klatka 0 pracy != klatka 0 spoczynku"
    for s, ims in sets.items():
        tape = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 240, 0)); b = im.getbbox()
            assert b[0] > 0 and b[1] > 0 and b[2] < 240 and b[3] < 240, (s, i, b)
        tape.save(OUT / f"trap_v2_horn_crusher_{s}.png", optimize=True)
        a = arr[s]
        print(s, tape.size, "kadr", tape.getbbox(), [im.getbbox() for im in ims][:1], "zmienione komórki:", [int((a[i] != a[i - 1]).any(-1).sum() // 4) for i in range(len(ims))])
    sets["idle"][0].save(OUT / "trap_v2_horn_crusher.png", optimize=True)
    fr = [(arr[s][f][::2, ::2], *STATIC[s, f]) for s in sets for f in range(COUNT[s])]
    bad = cells = 0                                                  # ta sama nieruchoma część i stopień żaru → ten sam kolor
    for i, (a, ka, ga) in enumerate(fr):
        for b, kb, gb in fr[:i]:
            same = (ka > 0) & (ka == kb) & (ga == gb)
            cells += same.sum(); bad += (same & (a != b).any(-1)).sum()
    print("części nieruchome, wszystkie pary klatek:", cells, "porównań, różnic:", bad)
    floor = Image.open(sys.argv[3]).convert("RGB").crop((40, 600, 420, 806))
    old = {s: [t.crop((i * 240, 0, i * 240 + 240, 240)) for i in range(n)] for s, n in COUNT.items() for t in [Image.open(OUT / f"anim_trap_horn_crusher_{s}.png").convert("RGBA")]}
    preview(sets, old, work / "podglad.png", floor)
    gif(sets, old, work / "podglad.gif", floor)
