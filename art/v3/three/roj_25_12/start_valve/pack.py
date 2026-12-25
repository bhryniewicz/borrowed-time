#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [podglad.png zrzut_gry.png] -> assets/sprites/v3/roj/start_valve_{idle,hover,press,locked}.png

Render ×8 schodzi do kratki 170×80; tony to rampy z tokenów, kontur `void-deep`. Emalia, tarcza, żar, zadrapania
i para malowane tutaj. Wynik ×2 = 340×160. Podgląd: napis z gry wrysowany tylko w podglądzie, nie w PNG.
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
W, H, S = 170, 80, 8
PRESS = range(2, 10)
LOCK = 10
FIELD = (28, 66, 164, 52)                                  # pole na napis w px PNG (x, y, szer., wys.)
# stan klatki: wskazówka (° od pionu), żar 0..1, rozjaśnienie mosiądzu
NEEDLE = [-62, -48, -48, -40, 0, 62, 104, 84, 100, 92, 70]
HEAT = [.30, .72, .72, .8, .95, 1.1, 1.15, 1.05, .95, .85, .12]
GLOW = [0, .07, .07, .05, .02, 0, 0, 0, 0, 0, 0]
yy, xx = np.mgrid[0:H, 0:W].astype(float)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .5)]
BRASS = [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .55), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .8), mix("gold", "bone", .25)]
RED = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .5), C["blood"]]
RAMP = {"frame": IRON[:-1], "body": IRON[1:5], "bar": IRON, "pipe": IRON, "plate": IRON, "nozzle": IRON, "arc": IRON[1:7], "rivet": IRON[3:],
        "steel": IRON[2:] + [C["flesh-dark"], C["flesh"]], "nut": IRON[3:], "brass": BRASS, "knob": BRASS, "lock": IRON[3:] + [C["flesh-dark"]],
        "grip": RED, "field": IRON, "ember": IRON, "dial": IRON}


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


def steam(i, sx, sy):
    """Obłoki z gwizdka: najpierw słup, potem rozlewa się na boki po górnej krawędzi i rzednie."""
    d = np.zeros((H, W))
    puffs = []
    if i == 1:
        puffs = [(sx, sy - 2, 1.8, .5), (sx + 1, sy - 5, 1.7, .42)]
    if i in PRESS:
        f, r = i - 2, np.random.default_rng(11)
        if f in (2, 3, 4, 5):                               # zwarty słup nad gwizdkiem
            for q in np.linspace(0, 1, 9):
                puffs.append((sx + r.normal(0, .5), sy + 1 - q * (sy - 5), 2 + 2.6 * q, (.95, 1.3, 1.2, .8)[f - 2]))
        for k in range(46):
            born, side, up = 2 + (k % 9) * .28, r.uniform(-1, 1), r.uniform(.1, 1)
            t = f - born
            if t < 0:
                continue
            e = 1 - np.exp(-t * .75)
            puffs.append((sx + side * 34 * e, sy - 1 - up * (sy - 6) * min(1, e * 1.6) + abs(side) * 7 * e,
                          3 + 5.5 * e * (1 - .35 * abs(side)), 1.3 - .23 * t - .25 * abs(side)))
    for px, py, r_, a in puffs:
        p = np.clip(1 - np.hypot(xx - px, (yy - py) * 1.1) / r_, 0, 1) ** .7
        d = np.maximum(d, p * a * (1 - .05 * np.clip((xx - px) + (yy - py), -4, 6)))
    d += noise(50 + i, (1.1, .7), (2.4, 1)) * .08 * (d > 0)
    return d * np.clip(yy / 5, 0, 1)


def draw(raw, i, names):
    part, z, lit = load(raw, i)
    mat = np.array([""] + names[1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 5) - 2) / 14, 0, 1) * on
    lum = lit * (1 - .5 * ao) + big * .035 + fine * .025
    lum = lum + np.isin(mat, ["brass", "knob", "grip"]) * GLOW[i]
    rgb = np.zeros((H, W, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(lum * len(r) * .95, 0, len(r) - 1).astype(int)][m]
    iron = np.isin(mat, ["frame", "body", "pipe"])
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((H, W)), 4, axis=0) * 2.8 + big * .5
    rgb = over(rgb, iron & (streak > 1.5), C["scab"], .22)
    rgb = over(rgb, iron & (streak < -1.6), C["void-deep"], .4)
    rgb = over(rgb, (mat == "brass") & (big > 1.25), mix("void", "grace-dark", .5), .3)     # śniedź

    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 1.6) & (shift(part, dx, dy) != part)
    solid = on & ~np.isin(mat, ["field", "dial", "ember"])
    rgb = over(rgb, far & solid & (lum > .3), C["flesh-dark"], np.clip(lum * .5, .1, .4) * ~np.isin(mat, ["brass", "knob"]))
    rgb = over(rgb, far & np.isin(mat, ["brass", "knob"]) & (lum > .35), mix("gold", "bone", .3), .5)

    # --- emalia: bordowa, przetarta na rogach, spokojna w środku (miejsce na napis)
    f = mat == "field"
    x0, x1, y0, y1 = box(f)
    edge = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))
    base = np.where((yy < y0 + 2)[..., None], C["scab-deep"], mix("scab-dark", "scab", .30 if i != 1 else .62))
    base = np.where(((yy >= y0 + 2) & (yy < y0 + (y1 - y0) * .45) & (fine < 1.2))[..., None], mix("scab-dark", "scab", .42 if i != 1 else .8), base)
    if i == LOCK:
        base = base * .45 + C["iron-shadow"] * .55
    base = np.where(((edge < 5) & (big * .8 + fine * .6 - edge * .35 > .75))[..., None], C["scab-deep"], base)
    base = np.where((edge < 1)[..., None], C["void-deep"], base)
    rgb = np.where(f[..., None], base, rgb)

    # --- manometr
    d = mat == "dial"
    x0, x1, y0, y1 = box(d)
    cx, cy, rr = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0 + 1) / 2
    dx, dy = xx - cx, yy - cy
    dist, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dx, -dy))
    face = np.where((dx + dy > rr * .6)[..., None], C["flesh"], C["bone-shade"])
    face = np.where(((dist > rr * .62) & (dist < rr * .93) & (ang > 48) & (ang < 128))[..., None], C["blood"], face)
    for a in (-120, -80, -40, 0, 40):
        tx, ty = np.rint(cx + np.sin(np.radians(a)) * rr * .76), np.rint(cy - np.cos(np.radians(a)) * rr * .76)
        face = np.where(((np.abs(xx - tx) < .5) & (np.abs(yy - ty) < .5))[..., None], C["scab-dark"], face)
    na = np.radians(NEEDLE[i])
    for t in np.linspace(-.2, .8, 30):
        px, py = np.rint(cx + np.sin(na) * rr * t), np.rint(cy - np.cos(na) * rr * t)
        face = np.where(((xx == px) & (yy == py))[..., None], C["void-deep"], face)
    face = np.where((dist < 1.4)[..., None], C["scab-dark"], face)
    face = np.where((dist > rr - .7)[..., None], C["void-deep"], face)
    if i == LOCK:
        face = face * .7
    rgb = np.where(d[..., None], face, rgb)

    # --- żar za rusztem i jego poświata
    e = mat == "ember"
    x0, x1, y0, y1 = box(e)
    n = noise(41 + i * (i in PRESS), (1.3, 1), (3, 1.2))
    heat = HEAT[i] + n * .14 - (y1 - yy) / (y1 - y0) * .35 - np.abs((xx - (x0 + x1) / 2) / (x1 - x0)) * .35
    em = np.broadcast_to(C["scab-deep"], (H, W, 3))
    for th, col in ((.02, C["scab"]), (.24, C["blood"]), (.5, C["alarm"]), (.86, mix("alarm", "gold", .6))):
        em = np.where((heat > th)[..., None], col, em)
    rgb = np.where(e[..., None], em, rgb)
    halo = nd.gaussian_filter(e.astype(float), 3) * HEAT[i]
    rgb = over(rgb, solid & ~e, C["blood"], np.floor(halo * 6) / 6 * .55)

    if i == LOCK:                                           # dziurka i nit kłódki
        k = mat == "lock"
        x0, x1, y0, y1 = box(k)
        kx, ky = (x0 + x1) // 2, y0 + 5
        hole = (np.hypot(xx - kx - .5, yy - ky) < 1.7) | ((np.abs(xx - kx - .5) < 1) & (yy > ky) & (yy < ky + 5))
        rgb = np.where((hole & k)[..., None], C["void-deep"], rgb)

    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 1.8)
    ln &= ~np.isin(mat, ["dial", "field", "ember", "rivet"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1

    x0, x1, y0, y1 = box(mat == "nozzle")
    m = steam(i, (x0 + x1) / 2, y0 - 3)
    for th, col, a in ((.1, C["ash-light"], .4), (.26, C["flesh-dark"], .65), (.48, C["flesh"], .85), (.7, C["bone-shade"], .95), (.95, C["bone"], 1)):
        q = m > th
        t = a + al * (1 - a)
        rgb[q] = ((col * a + rgb * (al * (1 - a))[..., None]) / np.maximum(t, 1e-6)[..., None])[q]
        al[q] = t[q]
    out = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
    out[al == 0] = 0
    return Image.fromarray(out).resize((W * 2, H * 2), Image.NEAREST)


def label(im, txt="ZACZNIJ FALĘ", col="#f3d8d8", dy=0):
    im = im.copy()
    font = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 16)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    x, y, w, h = FIELD
    for o, c in ((2, "#0d0c0f"), (0, col)):
        d.text((x + w // 2 + o, y + h // 2 + o + dy), txt, font=font, fill=c, anchor="mm")
    return im


def preview(st, press, shot, path):
    bg = "#1b1a1d"
    game = Image.open(shot).convert("RGBA")
    named = [(n, label(im, "FALA TRWA" if n == "locked" else "ZACZNIJ FALĘ", "#8a6a6c" if n == "locked" else "#f3d8d8")) for n, im in st.items()]
    sheet = Image.new("RGBA", (2760, 2720), bg)
    d = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(str(ROOT / "assets/fonts/BTSilkscreenPL.ttf"), 24)
    for k, (n, im) in enumerate(named):
        d.text((20 + k * 360, 10), f"{n} x1", font=font, fill="#b18b8b")
        sheet.alpha_composite(im, (20 + k * 360, 40))
        d.text((20 + k * 700, 220), f"{n} x2", font=font, fill="#b18b8b")
        sheet.alpha_composite(im.resize((680, 320), Image.NEAREST), (20 + k * 700, 250))
    d.text((1120, 10), "bez napisu", font=font, fill="#b18b8b")
    sheet.alpha_composite(st["idle"], (1120, 40))
    d.text((20, 590), "press – 8 klatek", font=font, fill="#b18b8b")
    for k, im in enumerate(press):
        sheet.alpha_composite(label(im), (20 + (k % 8) * 342, 620))
    # makiety na prawdziwym zrzucie walki: panel w całości + zbliżenia
    spots = [("na dole panelu", (1490, 918)), ("w połowie wysokości", (1490, 446))]
    for k, (n, pos) in enumerate(spots):
        m = game.copy()
        m.alpha_composite(named[0][1], pos)
        d.text((20 + k * 1370, 810), n, font=font, fill="#b18b8b")
        sheet.paste(m.resize((1344, 756), Image.LANCZOS), (20 + k * 1370, 840))
        sheet.paste(m.crop((1240, 0, 1920, 1080)), (20 + k * 1370, 1620))
        z = (1400, 700 if k == 0 else 330)
        sheet.paste(m.crop((1470, z[1] + 60, 1850, z[1] + 380)).resize((608, 512), Image.NEAREST), (20 + k * 1370 + 700, 1620))
    sheet.convert("RGB").save(path)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    names = json.loads((raw / "data.json").read_text())["parts"]
    ims = [draw(raw, i, names) for i in range(LOCK + 1)]
    st = {"idle": ims[0], "hover": ims[1], "locked": ims[LOCK]}
    press = [ims[i] for i in PRESS]
    OUT.mkdir(parents=True, exist_ok=True)
    for n, im in st.items():
        im.save(OUT / f"start_valve_{n}.png")
    tape = Image.new("RGBA", (W * 2 * len(press), H * 2))
    for k, im in enumerate(press):
        tape.paste(im, (k * W * 2, 0))
    tape.save(OUT / "start_valve_press.png")
    if len(sys.argv) > 3:
        preview(st, press, sys.argv[3], sys.argv[2])
