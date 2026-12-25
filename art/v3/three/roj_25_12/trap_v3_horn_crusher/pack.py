#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → trap_v3_horn_crusher{,_idle,_work}.png (klatki 240×240, kratka 2 px).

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
# jasne szarości metalu: tony między ash-light a bone (paleta nie ma jaśniejszej szarości), lekko schłodzone do równej szarości
mix = lambda t: C["ash-light"] + (C["bone"] - C["ash-light"]) * t
for _n, _t in (("steel-1", .22), ("steel-2", .42), ("steel-3", .68)):
    _c = mix(_t)
    C[_n] = _c.mean() + (_c - _c.mean()) * .35 + np.array([-2, -1, 3])
N, S = 120, 8
COUNT, HIT = {"idle": 6, "work": 8}, 5
IRON = ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"]
RAMP = {1: IRON, 2: ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"],
        3: ["scab-deep", "flesh-dark", "flesh", "bone-shade", "bone"],
        4: ["void", "panel", "ash-light", "ash-light", "steel-1", "steel-2"], 5: ["void", "scab-deep", "scab-dark", "scab"],
        6: ["alarm"], 7: ["void-deep", "iron-shadow", "void"],
        10: ["void-deep", "void", "void-2", "panel", "ash-light", "flesh-dark"],
        11: ["void-2", "panel", "ash-light", "steel-2", "steel-3"],
        8: ["void", "void-2", "panel", "ash-light", "ash-light", "steel-1"], 9: ["scab-dark", "scab", "flesh-dark"]}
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


FX, FY = 180, 620                                                    # czysty wycinek posadzki w planszy


def check(sets):
    """(a) złoto, (b) alfa z pierwszą wersją, (c) niebieski/zielony."""
    old = {s: np.asarray(Image.open(OUT / f"anim_trap_horn_crusher_{s}.png").convert("RGBA")).astype(int) for s in COUNT}
    old["spoczynek"] = np.asarray(Image.open(OUT / "trap_horn_crusher.png").convert("RGBA")).astype(int)
    for s, o in old.items():
        n = np.asarray(Image.open(OUT / ("trap_v3_horn_crusher.png" if s == "spoczynek" else f"trap_v3_horn_crusher_{s}.png")).convert("RGBA")).astype(int)
        gold = lambda a: int(sum(((a[..., :3] == C[k]).all(-1) & (a[..., 3] > 0)).sum() for k in ("gold", "gold-dark")))
        warm = lambda a: int(((a[..., 1] - a[..., 2] > 8) & (a[..., 3] > 0)).sum())
        blue = int(((n[..., 2] - n[..., 0] > 30) & (n[..., 3] > 0)).sum())
        green = int(((n[..., 1] - n[..., 0] > 15) & (n[..., 1] - n[..., 2] > 15) & (n[..., 3] > 0)).sum())
        print(f"{s}: złoto {gold(o)}->{gold(n)}, odcienie złota {warm(o)}->{warm(n)}, alfa różnic {(o[..., 3] != n[..., 3]).sum()}, "
              f"piksele zmienione {(o != n).any(-1).sum()}, niebieskie {blue}, zielone {green}")
    return old


def preview(old, path, floor):
    new = {s: np.asarray(Image.open(OUT / f"trap_v3_horn_crusher_{s}.png").convert("RGBA")) for s in COUNT}
    sheet = Image.new("RGB", (1940, 1010), "#1b1a1d")
    def put(im, x, y, w):
        t = floor.resize((w, w))
        q = im.resize((w * 5 // 6 if w != 240 else 240,) * 2, 0) if w != 240 else im
        t.paste(q, ((w - q.width) // 2,) * 2, q); sheet.paste(t, (x, y))
    a, b = Image.fromarray(old["spoczynek"].astype(np.uint8)), Image.fromarray(new["idle"][:, :240])
    for i, im in enumerate((a, b)):                                  # stara | nowa: 240, 120, ×2
        put(im, i * 242, 0, 240)
        t = floor.crop((0, 0, 140, 140)); q = im.resize((120, 120), 0); t.paste(q, (10, 10), q); sheet.paste(t, (i * 242 + 50, 250))
        t = floor.resize((480, 480), 0); q = im.resize((480, 480), 0); t.paste(q, (0, 0), q); sheet.paste(t, (500 + i * 484, 0))
    for r, src in enumerate((old["work"].astype(np.uint8), new["work"])):
        for f in range(8):
            put(Image.fromarray(src[:, f * 240:f * 240 + 240]), f * 242, 500 + r * 250, 240)
    sheet.save(path)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    sets["idle"][0].save(OUT / "trap_v3_horn_crusher.png", optimize=True)
    for s, ims in sets.items():
        tape = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 240, 0))
        tape.save(OUT / f"trap_v3_horn_crusher_{s}.png", optimize=True)
    old = check(sets)
    floor = Image.open(sys.argv[3]).convert("RGB").crop((FX, FY, FX + 240, FY + 240))
    preview(old, work / "podglad.png", floor)
