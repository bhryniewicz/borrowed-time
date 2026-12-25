#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → anim_trap_horn_crusher_{idle,work}.png (klatki 240×240, kratka 2 px).

Pikselizacja jak w trap_horn_crusher/pack.py. Różnica: światło, szwy i żar części nieruchomych liczone są raz (CANON)
i wspólne dla wszystkich klatek obu taśm, więc nieruchome komórki zmieniają się tylko z natężeniem żaru."""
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
COUNT, HIT = {"idle": 6, "work": 8}, 5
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


STATIC, CANON = {}, {}                                                           # (komórka, część nieruchoma) → światło, szew, żar: raz na obie taśmy
EYE = {"idle": [1, 1.12, 1.3, 1.42, 1.3, 1.12], "work": [1, 1.12, 1.27, 1.5, 1.85, 2.4, 1.9, 1.35]}
UNDER = {"idle": [1, 1.1, 1.25, 1.35, 1.25, 1.1], "work": [1.3, 1.5, 1.8, 2.3, 3.0, 5.0, 3.4, 2.1]}


def frame(raw, strip, f):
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
    val = np.where(mat == 5, val * fold - .010 * np.maximum(Y - 35, 0), val)
    val *= 1 - .30 * np.clip((Y - 72) / 48, 0, 1)                    # dół gaśnie w mroku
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
        heat = EYE[strip][f] - 1                                      # płomień rośnie z żarem
        for y, x in zip(gy, gx):
            u = abs(x - cx) / 3.4 + (bot - y) / h * .75 + .18 * ((x * 7 + y * 5 + f * 2) % 3 - 1) - heat * .5
            img[y, x] = (C["alarm"] + C["bone"]) / 2 if u < .28 else C["alarm"] if u < .85 else C["blood"] if u < 1.35 else C["scab"]
    STATIC[strip, f] = (np.where(on & ~moving & (mat != 6), k, 0), g[..., 0])
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    ring = (shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def gif(sets, path, bg):
    """Obie pętle obok siebie ×2, 10 kl./s; praca 10 kl./s, spoczynek 5 kl./s (klatka trzymana 2 takty)."""
    fr = []
    for t in range(24):
        im = bg.copy()
        for i, a in enumerate((sets["idle"][t // 2 % 6], sets["work"][t % 8])):
            im.paste(a, (i * 240, 0), a)
        fr.append(im.resize((960, 480), 0))
    pal = fr[5].quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=100, loop=0, disposal=1)


def preview(sets, path, floor):
    sheet = Image.new("RGB", (1940, 1465), "#1b1a1d")
    y = 0
    for s in ("idle", "work"):
        a = [np.asarray(i).astype(int) for i in sets[s]]
        for i, im in enumerate(sets[s]):
            sheet.paste(im, (i * 242, y), im)
            d = (a[i] != a[i - 1]).any(-1)                           # czerwone = zmiana względem poprzedniej klatki
            g = np.repeat((a[i][..., :3].mean(-1) * .8 + 12)[..., None], 3, -1)
            g[d] = C["alarm"]
            sheet.paste(Image.fromarray(g.astype(np.uint8)), (i * 242, y + 242))
        y += 486
    y += 4
    for i, (s, f) in enumerate((("idle", 0), ("work", 2), ("work", HIT))):   # 50%: Nearest | Lanczos, 1:1 i ×2
        for j, flt in enumerate((0, Image.LANCZOS)):
            t = floor.crop((60, 60, 220, 220))
            sm = sets[s][f].resize((120, 120), flt)
            t.paste(sm, (20, 20), sm)
            x = i * 645 + j * 322
            sheet.paste(t, (x, y)); sheet.paste(t.resize((320, 320), 0), (x, y + 164))
    sheet.save(path)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    ref = np.asarray(Image.open(OUT / "trap_horn_crusher.png").convert("RGBA")).astype(int)
    print("różnica idle 0 vs sprite spoczynku [komórki]:", (np.asarray(sets["idle"][0]).astype(int) != ref).any(-1).sum() // 4)
    for s, ims in sets.items():
        tape = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 240, 0))
            b = im.getbbox()
            assert b[0] > 0 and b[1] > 0 and b[2] < 240 and b[3] < 240, (s, i, b)
        tape.save(OUT / f"anim_trap_horn_crusher_{s}.png", optimize=True)
        a = np.array([np.asarray(i).astype(int) for i in ims])
        print(s, tape.size, "komórki zmienione wzgl. poprzedniej:", [int((a[i] != a[i - 1]).any(-1).sum() // 4) for i in range(len(ims))])
    fr = [(np.asarray(sets[s][f])[::2, ::2].astype(int), *STATIC[s, f]) for s in sets for f in range(COUNT[s])]
    bad = cells = 0                                                  # ta sama nieruchoma część, ten sam stopień żaru → musi być ten sam kolor
    for i, (a, ka, ga) in enumerate(fr):
        for b, kb, gb in fr[:i]:
            same = (ka > 0) & (ka == kb) & (ga == gb)
            cells += same.sum()
            bad += (same & (a != b).any(-1)).sum()
    print("części nieruchome, wszystkie pary klatek:", cells, "porównań, różnic:", bad)
    floor = Image.open(sys.argv[3]).convert("RGB").crop((560, 640, 1040, 880))
    preview(sets, work / "podglad.png", floor)
    gif(sets, work / "podglad.gif", floor)
