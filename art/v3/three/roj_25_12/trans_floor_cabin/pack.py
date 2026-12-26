#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> -> assets/sprites/v3/roj/trans_floor_cabin*.png

Render ×6 schodzi do kratki 1:1 (gra pokazuje ją ×3, Nearest). Tony = rampy z tokenów, kontur `void-deep`.
Drgania kabiny (całkowite piksele), lampy, iskry, liny, emalia i szyna malowane tutaj.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
FPS = 15
#        0..6 zamykanie         7,8 start   9..14 pętla jazdy        15..17 hamowanie  18..23 otwieranie
DY = [0, 0, 0, 0, 0, 0, 1,      -2, 2,      0, 1, 1, 0, -1, 0,       4, -2, 1,         0, 0, 0, 0, 0, 0]
DX = [0, 0, 0, 0, 0, 0, 0,      0, 0,       0, 0, 1, 0, 0, -1,       0, 0, 0,          0, 0, 0, 0, 0, 0]
LAMP = [.12, .12, .12, .12, .12, .3, .8, 1.15, .9, 1, 1.1, 1, .85, .8, .9, 1.15, .9, .5, .2, .12, .12, .12, .12, .12]
SPARK = {8: .5, 15: 1.0, 16: .7}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .5)]
STEEL = [C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "steel-dark", .6), C["steel-dark"], mix("steel-dark", "steel", .5), C["steel"]]
RED = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .5), C["blood"], C["alarm"]]
CLOTH = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .35)]
WOOD = [C["void-deep"], C["iron-shadow"], C["scab-deep"], mix("scab-deep", "scab-dark", .6), mix("scab-dark", "flesh-dark", .18), mix("scab-dark", "flesh-dark", .36), mix("scab-dark", "flesh-dark", .56)]
PAPER = [C["void-2"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
RAMP = {"frame": IRON[1:-2], "frame2": IRON[1:-1], "post": IRON[2:], "body": IRON[1:6], "cap": IRON[3:], "cap2": STEEL[:-2], "roof": IRON[2:], "beam": IRON[1:-1],
        "sill": STEEL[1:-1], "rivet": IRON[4:] + [C["flesh-dark"]], "steel": STEEL, "steelp": STEEL[:-2], "spring": STEEL[1:], "wheel": IRON[1:-1], "hub": STEEL[1:],
        "gap": IRON[:2], "nut": STEEL[2:], "cloth": CLOTH, "lamp": IRON, "cage": IRON[2:], "glow": IRON, "link": STEEL[2:-1], "link2": STEEL[1:-2], "gate": STEEL[1:-2],
        "stile": STEEL[1:], "knob": RED, "gapw": IRON[:3], "wood": WOOD, "wood2": WOOD, "side": WOOD[:-1], "trim": WOOD, "plank": WOOD, "ceil": IRON[:4], "paper": PAPER,
        "panelbox": IRON[2:], "pipe": STEEL[:-2], "crate": WOOD, "field": IRON, "field2": IRON, "face": PAPER, "tick": IRON[:3], "tickb": RED}
THIN = ["gate", "link", "link2", "cage", "rivet", "spring", "tick", "tickb", "paper", "plank"]


def noise(seed, shape, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal(shape), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def over(rgb, m, col, k):
    k = np.broadcast_to(np.clip(k, 0, 1), m.shape)
    return np.where(m[..., None], rgb + (np.asarray(col) - rgb) * k[..., None], rgb)


def load(raw, meta, name, i):
    W, H, S = meta["w"], meta["h"], meta["s"]
    cell = lambda a: a.reshape(H, S, W, S, -1).swapaxes(1, 2).reshape(H * W, S * S, -1)
    im = cell(np.asarray(Image.open(raw / f"{name}_id_{i}.png").convert("RGBA")).astype(int))
    lt = cell(np.asarray(Image.open(raw / f"{name}_lit_{i}.png").convert("RGBA")).astype(float))
    ids = np.where(im[..., 3] > 200, im[..., 0], 0).astype(np.uint8)
    n = np.concatenate([(b[:, :, None] == b[:, None, :]).sum(1) for b in np.array_split(ids, 24)])
    part = ids[np.arange(H * W), n.argmax(1)]
    m = ids == part[:, None]
    k = m.sum(1)
    z = ((im[..., 1] + im[..., 2] / 255) * 150 / 255 * m).sum(1) / k
    lit = (lt[..., 0] * m).sum(1) / k / 255
    r = lambda a: a.reshape(H, W)
    return r(part).astype(int), r(np.where(part > 0, z, 300)), r(np.where(part > 0, lit, 0))


def rect(m):
    ys, xs = np.nonzero(m)
    return int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())


def enamel(rgb, m, lo, hi, big, fine, yy, xx):
    """Pole napisu: dwa płaskie tony, ciemny brzeg, odpryski tylko przy krawędzi."""
    x0, x1, y0, y1 = rect(m)
    e = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))
    b = np.where((yy < y0 + (y1 - y0) * .4)[..., None], hi, lo)
    b = np.where(((e < 5) & (big * .8 + fine * .6 - e * .4 > .8))[..., None], C["void-deep"], b)
    b = np.where((e < 1)[..., None], C["void-deep"], b)
    return np.where(m[..., None], b, rgb)


def draw(raw, meta, name, i):
    W, H = meta["w"], meta["h"]
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    part, z, lit = load(raw, meta, name, i)
    mat = np.array([""] + meta["parts"][i][1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (H, W), (2.2, 1), (6, 1)), noise(8, (H, W), (.8, 1))
    thin = np.isin(mat, THIN)
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 5) - 2) / 14, 0, 1) * on * ~np.isin(mat, ["gate", "link", "link2"])
    lum = lit * (1 - .5 * ao) + (big * .03 + fine * .022) * ~thin
    lum = np.where(np.isin(mat, ["gate", "link", "link2", "tick", "tickb"]), np.maximum(lum, .3), lum)
    if name == "back":                                        # ciemniej ku dołowi i bokom, światło latarni w środku
        lum = lum * (1.06 - np.clip(np.hypot((xx - 88) / 120, (yy - 60) / 150), 0, 1) * .5)
    grain = nd.gaussian_filter1d(np.random.default_rng(5).standard_normal((H, W)), 5, axis=0) * 3
    lum = lum + np.isin(mat, ["wood", "wood2", "crate"]) * grain * .035
    rgb = np.zeros((H, W, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(lum * len(r) * .95, 0, len(r) - 1).astype(int)][m]
    iron = np.isin(mat, ["frame", "frame2", "post", "roof", "body", "cap", "beam", "panelbox"])
    streak = grain + big * .5
    rgb = over(rgb, iron & (streak > 1.75), C["scab"], .22)
    rgb = over(rgb, iron & (streak < -1.8), C["void-deep"], .35)
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 300) - z > 1.4) & (shift(part, dx, dy) != part)
    solid = on & ~np.isin(mat, ["field", "field2", "lamp", "glow", "face"]) & ~thin
    rgb = over(rgb, far & solid & (lum > .3), C["flesh-dark"], np.clip(lum * .5, .1, .4) * ~np.isin(mat, ["knob", "cloth"]))

    for m, x0, x1, y0, y1 in [(mat == "cloth", 0, W // 2, 0, H), (mat == "cloth", W // 2, W, 0, H)] if name == "cabin" else [(mat == "cloth", 0, W, 0, H)] if name == "back" else []:
        m = m & (xx >= x0) & (xx < x1)                        # godło: prosty krzyż, jak proporce w grze
        a, b, c, d = rect(m)
        cx, k = (a + b) // 2, 1 if name == "cabin" else 2
        t = c + (d - c) * .24
        cr = m & (((abs(xx - cx) <= k) & (yy > t) & (yy < t + 14 * k + 2)) | ((abs(xx - cx) <= 4 * k) & (abs(yy - t - 5 * k) <= k - .5)))
        rgb = over(rgb, cr, C["flesh"], .8)
        rgb = over(rgb, m & ((xx == a) | (xx == b)), C["void-deep"], .4)
    if name == "back":                                        # wiersze pisma i pieczęć na zleceniach
        lab, n = nd.label(mat == "paper")
        for q in range(1, n + 1):
            m = lab == q
            a, b, c, d = rect(m)
            if d - c < 13 or c > 140:
                continue
            ln = m & (xx > a + 2) & (xx < b - 2 - ((yy - c) // 3 % 3) * 2) & ((yy - c) % 3 == 0) & (yy > c + 4) & (yy < d - 5)
            rgb = over(rgb, ln, C["panel"], .75)
            if b - a > 15:
                rgb = np.where((np.hypot(xx - b + 5, yy - d + 5) < 2.8)[..., None], C["blood"], rgb)
        warm = np.clip(1 - np.hypot((xx - 88) / 100, (yy - 48) / 95), 0, 1)
        rgb = over(rgb, on, C["bone-shade"], (warm * 5).astype(int) / 5 * .16)
    f, f2 = mat == "field", mat == "field2"
    if f.any():
        rgb = enamel(rgb, f, C["void"], C["void-2"], big, fine, yy, xx)
        rgb = enamel(rgb, f2, mix("scab-dark", "scab", .35), mix("scab-dark", "scab", .6), big, fine, yy, xx)
    if name == "dial":
        m = mat == "face"
        d = np.hypot(xx - 66, yy - (H - 16))
        b = np.where((d > 45)[..., None], C["flesh"], mix("flesh", "bone-shade", .7))
        b = np.where((d < 22)[..., None], C["flesh"], b)
        b = np.where((big + fine * .4 > 1.5)[..., None], mix("flesh", "flesh-dark", .35), b)
        rgb = np.where(m[..., None], b, rgb)

    if name == "cabin":
        for cx, s in ((30, 1), (226, -1)):                    # lampy sygnałowe + poświata na żelazie
            lm = (mat == "lamp") & (abs(xx - cx) < 12)
            cy = H - 298
            heat = LAMP[i] * (1.25 - np.hypot((xx - cx) / 6, (yy - cy) / 7) * .75)
            g = np.broadcast_to(C["scab-deep"], (H, W, 3))
            for th, col in ((.14, C["scab-dark"]), (.28, C["scab"]), (.42, C["blood"]), (.62, C["alarm"]), (.9, mix("alarm", "bone", .45)), (1.15, C["bone"])):
                g = np.where((heat > th)[..., None], col, g)
            rgb = np.where(lm[..., None], g, rgb)
            halo = np.clip(1 - np.hypot(xx - cx, yy - cy) / 40, 0, 1) ** 1.6 * np.clip(LAMP[i] - .25, 0, 1)
            rgb = over(rgb, on & ~lm, C["alarm"], (halo * 6).astype(int) / 6 * .5)
        gl = mat == "glow"
        a, b, c, d = rect(gl)
        q = np.hypot((xx - (a + b) / 2) / 10, (yy - (c + d) / 2) / 8)
        rgb = np.where(gl[..., None], np.where((q < .7)[..., None], C["bone"], C["bone-shade"]), rgb)
        halo = np.clip(1 - np.hypot(xx - (a + b) / 2, yy - (c + d) / 2) / 34, 0, 1)
        rgb = over(rgb, on & ~gl & (yy > H - 262), C["bone-shade"], (halo * 5).astype(int) / 5 * .4)

    if name == "back":
        rgb = np.where(on[..., None], rgb, C["void-deep"])
        alpha = np.ones((H, W), bool)
    else:
        out = nd.binary_dilation(on) & ~on                    # kontur 1 px na zewnątrz
        seam = np.zeros_like(on)                              # i cień pod przednią częścią
        for dx, dy in ((0, 1), (1, 0)):
            seam |= (z - shift(z, dx, dy, 300) > 3) & on
        rgb = over(rgb, seam & ~np.isin(mat, ["gate", "link", "link2", "field", "field2", "face"]), C["void-deep"], .55)
        rgb = np.where(out[..., None], C["void-deep"], rgb)
        alpha = on | out
    return np.dstack([np.clip(rgb, 0, 255), alpha * 255.]).astype(np.uint8)


def rope(a, x, top, bottom, phase=0):
    """Lina: 4 px, skręt co 5 wierszy."""
    for y in range(max(0, top), bottom):
        for dx in range(-3, 3):
            t = "void-deep" if dx in (-3, 2) else ("ash-light", "steel-dark", "flesh-dark", "panel")[(dx + 2 + (y + phase)) % 5 % 4]
            a[y, x + dx] = (*C[t], 255)


def finish(a, i):
    """Drgania, liny do górnej krawędzi (nie skaczą z kabiną), iskry na rolkach przy starcie i hamowaniu."""
    H, W = a.shape[:2]
    b = np.zeros_like(a)
    dy, dx = DY[i], DX[i]
    src = a[max(0, -dy):H - max(0, dy), max(0, -dx):W - max(0, dx)]
    b[max(0, dy):H - max(0, -dy), max(0, dx):W - max(0, -dx)] = src
    for x in (58, 198):
        r = np.zeros_like(b)
        rope(r, x, 0, 32 + dy, 0)
        b = np.where((b[..., 3:] == 0) & (r[..., 3:] > 0), r, b)
    if i in SPARK:
        rng = np.random.default_rng(i)
        for x, s in ((11, 1), (245, -1)):
            for y in (H - 112, H - 226):
                for _ in range(int(26 * SPARK[i])):
                    t = rng.random()
                    px = int(x - s * 6 + s * rng.normal(0, 3) + s * t * 9)
                    py = int(y + dy - 2 - t * 34)
                    if 0 <= px < W and 0 <= py < H:
                        b[py:py + 2 + (t < .5), px] = (*(C["bone"] if t < .35 else mix("alarm", "bone", .5) if t < .65 else C["alarm"]), 255)
    return b


def rail():
    """Szyna prowadząca 14×60, bez szwu góra–dół (śruby i styk co 60 px)."""
    a = np.zeros((60, 14, 4), np.uint8)
    for x, t in enumerate(["void-deep", "iron-shadow", "void-2", "panel", "void-deep", "ash-light", "steel-dark", "ash-light", "panel", "void-deep", "wall-seam", "void-2", "iron-shadow", "void-deep"]):
        a[:, x] = (*C[t], 255)
    a[28:30, :] = (*C["void-deep"], 255)
    a[30, 1:13] = (*C["ash-light"], 255)
    for y in (22, 35):
        for x in (2, 11):
            a[y:y + 2, x:x + 2] = (*C["ash-light"], 255)
            a[y, x] = (*C["flesh-dark"], 255)
            a[y + 2, x:x + 2] = (*C["void-deep"], 255)
    return a


def tape(fr):
    return Image.fromarray(np.concatenate(fr, axis=1))


def main():
    raw, prev = Path(sys.argv[1]), Path(sys.argv[2])
    meta = {n: json.loads((raw / f"{n}.json").read_text()) for n in ("cabin", "back", "plate", "dial", "needle")}
    fr = {n: [draw(raw, m, n, i) for i in range(m["n"])] for n, m in meta.items()}
    fr["cabin"] = [finish(a, i) for i, a in enumerate(fr["cabin"])]
    dim = fr["back"][0].copy()                                # druga klatka wnętrza: przygasła latarnia
    dim[..., :3] = (dim[..., :3] * .72 + C["void-deep"] * .28).astype(np.uint8)
    fr["back"].append(dim)
    for n in fr:
        tape(fr[n]).save(OUT / ("trans_floor_cabin.png" if n == "cabin" else f"trans_floor_cabin_{n}.png"), optimize=True)
    Image.fromarray(rail()).save(OUT / "trans_floor_cabin_rail.png", optimize=True)
    for n in ("field2", "field"):                             # pola napisów (px kratki)
        part, _, _ = load(raw, meta["plate"], "plate", 0)
        m = np.array([""] + meta["plate"]["parts"][0][1:], dtype=object)[part] == n
        x0, x1, y0, y1 = rect(m)
        print(n, x0, y0, x1 - x0 + 1, y1 - y0 + 1)
    import preview
    preview.main(prev)


if __name__ == "__main__":
    main()
