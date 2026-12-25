#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [podglad.png zrzut_gry.png] -> assets/sprites/v3/roj/start_gate_{idle,hover,press,locked}.png

Render ×8 schodzi do kratki 140×140; tony to rampy z tokenów, kontur `void-deep`. Fugi muru, ciemność z oczami, mgła,
emalia i lampa malowane tutaj. Wynik ×2 = 280×280. Napis z gry jest wrysowany tylko w podglądzie, nie w PNG.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
W, H, S = 140, 140, 8
PRESS = range(2, 10)
LOCK = 10
# stan klatki: lampa 0..1, rozjaśnienie mosiądzu/gałki, oczy 0..1, mgła 0..1
LAMP = [.12, .34, .3, .75, 1.1, .8, 1.15, .85, 1.1, 1., .8]
GLOW = [0, .08, .05, .03, 0, 0, 0, 0, 0, 0, 0]
EYES = [0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0]
MIST = [.55, .8, .8, .9, 1.1, 1.25, 1.35, 1.35, 1.25, 1.1, .8]
yy, xx = np.mgrid[0:H, 0:W].astype(float)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .5)]
STONE = [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .35)]
BRASS = [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .55), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .8), mix("gold", "bone", .25)]
RED = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .5), C["blood"], C["alarm"]]
STEEL = [C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"]]
RAMP = {"frame": IRON[:-1], "body": IRON[1:5], "drum": IRON[1:5], "gear": IRON[2:], "gap": IRON[:3], "arm": STEEL[1:], "pawl": STEEL, "beam": IRON[1:], "beamv": IRON[1:-1],
        "pul": IRON[:4], "nozzle": IRON, "rivet": IRON[4:] + [C["flesh-dark"]], "nut": IRON[3:], "stone": STONE, "stone2": STONE[2:],
        "gate": STEEL[1:-1], "gate2": STEEL[1:-1], "spike": STEEL[2:], "chain": STEEL[2:], "chain2": STEEL[1:-1], "steel": STEEL, "lock": IRON[3:] + [C["flesh-dark"]],
        "cage": IRON[2:], "brass": BRASS, "knob": RED, "field": IRON, "dark": IRON, "lamp": IRON}


def noise(seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal((H, W)), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def load(raw, i):
    im = np.asarray(Image.open(raw / f"id_{i}.png").convert("RGBA")).astype(int)
    lt = np.asarray(Image.open(raw / f"lit_{i}.png").convert("RGBA")).astype(float)
    cell = lambda a: a.reshape(H, S, W, S, -1).swapaxes(1, 2).reshape(H, W, S * S, -1)
    im, lt = cell(im), cell(lt)
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    part, z, lit = np.zeros((H, W), int), np.full((H, W), 200.), np.zeros((H, W))
    for y in range(H):
        for x in range(W):
            v, c = np.unique(ids[y, x], return_counts=True)
            p = v[c.argmax()]
            if p:
                m = ids[y, x] == p
                part[y, x] = p
                z[y, x] = ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 120 / 255).mean()
                lit[y, x] = lt[y, x, m, 0].mean() / 255
    return part, z, lit


def box(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max(), ys.min(), ys.max()


def over(rgb, m, col, k):
    k = np.broadcast_to(np.clip(k, 0, 1), m.shape)
    return np.where(m[..., None], rgb + (np.asarray(col) - rgb) * k[..., None], rgb)


def bricks():
    """Fugi 1 px: rzędy co 8, spoiny pionowe przesunięte; (fuga, blik pod fugą, odcień kamienia)."""
    row = ((yy - 44) // 8).astype(int)
    off = (row % 2) * 6
    seam = ((yy - 44) % 8 == 0) | ((xx + off) % 13 == 0)
    tone = (np.sin(row * 12.9 + ((xx + off) // 13) * 78.2) * 43758.5) % 1
    return seam, shift(seam, 0, 1) & ~seam, tone


def eyes():
    m = np.zeros((H, W))
    for x, y, k in ((30, 88, 1), (45, 80, 2), (58, 90, 1)):       # para = 2 piksele z przerwą; środkowa większa
        for s in (0, 5 if k == 2 else 3):
            m[y, x + s:x + s + k] = 1
        if k == 2:
            m[y - 1, x] = m[y - 1, x + 6] = 1
    return m > 0


def draw(raw, i, names):
    part, z, lit = load(raw, i)
    mat = np.array([""] + names[1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 5) - 2) / 14, 0, 1) * on
    ao = ao * ~np.isin(mat, ["chain", "chain2", "arm"])
    lum = lit * (1 - .5 * ao) + (big * .035 + fine * .025) * ~np.isin(mat, ["gate", "gate2", "chain", "chain2"])
    lum = lum + np.isin(mat, ["brass", "knob"]) * GLOW[i]
    seam, lip, tone = bricks()
    wall = mat == "stone"
    lum = lum + wall * ((tone - .5) * .16 + lip * .1 - seam * .34)
    lum = np.where(np.isin(mat, ["chain", "chain2", "gate", "gate2", "spike"]), np.maximum(lum, .3), lum)
    rgb = np.zeros((H, W, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(lum * len(r) * .95, 0, len(r) - 1).astype(int)][m]
    iron = np.isin(mat, ["frame", "body", "stone", "stone2", "beam"])
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((H, W)), 4, axis=0) * 2.8 + big * .5
    rgb = over(rgb, iron & (streak > 1.6), C["scab"], .2)
    rgb = over(rgb, iron & (streak < -1.7), C["void-deep"], .35)
    rgb = over(rgb, (mat == "brass") & (big > 1.25), mix("void", "grace-dark", .5), .3)

    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 1.6) & (shift(part, dx, dy) != part)
    thin = np.isin(mat, ["gate", "gate2", "spike", "chain", "chain2", "cage", "rivet"])
    solid = on & ~np.isin(mat, ["field", "dark", "lamp"]) & ~thin
    rgb = over(rgb, far & solid & (lum > .3), C["flesh-dark"], np.clip(lum * .5, .1, .4) * ~np.isin(mat, ["brass", "knob"]))
    rgb = over(rgb, far & (mat == "brass") & (lum > .35), mix("gold", "bone", .3), .5)

    # --- ciemność za kratą: zielona mgła od dołu (jak schody w grze), schodki, oczy
    dk = mat == "dark"
    x0, x1, y0, y1 = 17, 71, 50, 104
    fog = MIST[i] * np.clip((yy - y0 - 12) / (y1 - y0), 0, 1) - np.abs(xx - 44) / 70 + noise(60 + i * (i in PRESS), (2, 1), (4, 1)) * .06
    d = np.broadcast_to(C["void-deep"], (H, W, 3))
    for th, k in ((.12, .16), (.3, .32), (.48, .5), (.68, .72)):
        d = np.where((fog > th)[..., None], mix("void-deep", "grace-dark", k), d)
    st = (yy > 82) & ((yy - 83) % 5 == 0) & (np.abs(xx - 44) < 8 + (yy - 82) * .8)
    d = np.where(st[..., None], d * .7 + C["grace-dark"] * .3, d)
    if EYES[i]:
        d = np.where(eyes()[..., None], C["alarm"], d)
    rgb = np.where(dk[..., None], d, rgb)
    behind = np.isin(mat, ["gate", "gate2", "spike"]) | dk
    rgb = over(rgb, np.isin(mat, ["gate", "gate2", "spike"]) & (yy > 50), C["grace-dark"], np.clip(fog * .3, 0, .3))

    # --- emalia na napis
    f = mat == "field"
    x0, x1, y0, y1 = box(f)
    edge = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))
    lo, hi = (.62, .8) if i == 1 else (.30, .42)
    base = np.where((yy < y0 + 2)[..., None], C["scab-deep"], mix("scab-dark", "scab", lo))
    base = np.where(((yy >= y0 + 2) & (yy < y0 + (y1 - y0) * .45) & (fine < 1.2))[..., None], mix("scab-dark", "scab", hi), base)
    if i == LOCK:
        base = base * .45 + C["iron-shadow"] * .55
    base = np.where(((edge < 5) & (big * .8 + fine * .6 - edge * .35 > .75))[..., None], C["scab-deep"], base)
    base = np.where((edge < 1)[..., None], C["void-deep"], base)
    rgb = np.where(f[..., None], base, rgb)

    # --- lampa: szkło, żarnik, poświata na metalu
    lm = mat == "lamp"
    cx, cy = 121, 41
    q = np.hypot((xx - cx) / 6, (yy - cy) / 7)
    heat = LAMP[i] * (1.25 - q * .75)
    g = np.broadcast_to(C["scab-deep"], (H, W, 3))
    for th, col in ((.14, C["scab-dark"]), (.28, C["scab"]), (.42, C["blood"]), (.62, C["alarm"]), (.9, mix("alarm", "bone", .45)), (1.15, C["bone"])):
        g = np.where((heat > th)[..., None], col, g)
    g = np.where(((xx - cx + 3) ** 2 + (yy - cy + 3) ** 2 < 2)[..., None], mix("flesh", "bone", .5) if LAMP[i] > .5 else C["flesh-dark"], g)
    rgb = np.where(lm[..., None], g, rgb)
    dist = np.hypot(xx - cx, yy - cy)
    halo = np.clip(1 - dist / 34, 0, 1) ** 1.6 * np.clip(LAMP[i] - .25, 0, 1.2)
    rgb = over(rgb, on & ~lm & ~behind, C["blood"], np.floor(halo * 7) / 7 * .6)

    if i == LOCK:
        k = mat == "lock"
        x0, x1, y0, y1 = box(k)
        kx, ky = (x0 + x1) // 2, y0 + 5
        hole = (np.hypot(xx - kx - .5, yy - ky) < 1.7) | ((np.abs(xx - kx - .5) < 1) & (yy > ky) & (yy < ky + 5))
        rgb = np.where((hole & k)[..., None], C["void-deep"], rgb)

    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 1.8)
    ln &= ~np.isin(mat, ["dark", "field", "rivet", "gate", "gate2", "spike", "chain", "chain2", "lamp", "cage"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    # poświata lampy poza sylwetką: trzy płaskie progi
    for th, a in ((.22, .12), (.38, .2), (.56, .3)):
        q = ~on & (halo > th)
        rgb[q], al[q] = C["blood"], a
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1
    out = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
    out[al == 0] = 0
    return Image.fromarray(out).resize((W * 2, H * 2), Image.NEAREST), box(f)


FONT = str(ROOT / "assets/fonts/BTSilkscreenPL.ttf")


def label(im, fld, txt="ZACZNIJ FALĘ", col="#f3d8d8"):
    im = im.copy()
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    x0, x1, y0, y1 = fld
    for o, c in ((2, "#0d0c0f"), (0, col)):
        d.text((x0 + x1 + 1 + o, y0 + y1 + 1 + o), txt, font=ImageFont.truetype(FONT, 24), fill=c, anchor="mm")
    return im


def preview(st, press, fld, shot, path):
    game = Image.open(shot).convert("RGBA")
    floor = game.crop((250, 620, 250 + 300, 620 + 300))
    named = {n: label(im, fld, *(("FALA TRWA", "#8a6a6c") if n == "locked" else ())) for n, im in st.items()}
    sheet = Image.new("RGBA", (2360, 3080), "#1b1a1d")
    d = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(FONT, 24)
    t = lambda x, y, s: d.text((x, y), s, font=font, fill="#b18b8b")
    for k, (n, im) in enumerate(named.items()):
        t(20 + k * 300, 10, f"{n} x1"); sheet.alpha_composite(im, (20 + k * 300, 40))
        t(20 + k * 580, 340, f"{n} x2"); sheet.alpha_composite(im.resize((560, 560), Image.NEAREST), (20 + k * 580, 370))
    t(920, 10, "bez napisu"); sheet.alpha_composite(st["idle"], (920, 40))
    t(1220, 10, "na posadzce"); sheet.paste(floor, (1220, 40)); sheet.alpha_composite(named["idle"], (1230, 50))
    t(20, 940, "press – 8 klatek")
    for k, im in enumerate(press):
        sheet.alpha_composite(label(im, fld), (20 + k * 290, 970))
    a, b = game.copy(), game.copy()
    a.alpha_composite(named["idle"], (6, 52))
    b.alpha_composite(named["locked"], (6, 52))
    t(20, 1270, "makieta na prawdziwym zrzucie walki 1920x1080 – przed startem")
    sheet.paste(a, (20, 1300))
    t(20, 2400, "zbliżenie: spoczynek / fala trwa / wariant pod wejściem")
    c = game.copy(); c.alpha_composite(named["idle"], (16, 470))
    for k, (m, y) in enumerate(((a, 20), (b, 20), (c, 330))):
        sheet.paste(m.crop((0, y, 760, y + 620)), (20 + k * 775, 2430))
    sheet.convert("RGB").save(path)
    g = [label(im, fld) for im in [st["idle"]] * 4 + press + [st["locked"]] * 6]
    bg = Image.new("RGBA", g[0].size, "#1b1a1d")
    fr = [Image.alpha_composite(bg, x).convert("RGB") for x in g]
    fr[0].save(Path(path).with_suffix(".gif"), save_all=True, append_images=fr[1:], duration=80, loop=0)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    names = json.loads((raw / "data.json").read_text())["parts"]
    res = [draw(raw, i, names[i]) for i in range(LOCK + 1)]
    ims, fld = [r[0] for r in res], res[0][1]
    st = {"idle": ims[0], "hover": ims[1], "locked": ims[LOCK]}
    press = [ims[i] for i in PRESS]
    print("pole napisu px (x, y, w, h):", 2 * fld[0], 2 * fld[2], 2 * (fld[1] - fld[0] + 1), 2 * (fld[3] - fld[2] + 1))
    for n, im in st.items():
        im.save(OUT / f"start_gate_{n}.png")
    tape = Image.new("RGBA", (W * 2 * len(press), H * 2))
    for k, im in enumerate(press):
        tape.paste(im, (k * W * 2, 0))
    tape.save(OUT / "start_gate_press.png")
    if len(sys.argv) > 3:
        preview(st, press, fld, sys.argv[3], sys.argv[2])
