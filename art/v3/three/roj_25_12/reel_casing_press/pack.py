#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut 1920×1080> → reel_casing_press_{calm,battle}.png (519×1080), _start.png (8 klatek)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
GW, GH, S, N = 260, 540, 4, 8
IRON = ["void-deep", "iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"]
RAMP = {"stone": ["void-deep", "iron-shadow", "void", "pause-stripe", "void-2", "wall-seam"], "gap": ["void-deep", "void-deep", "iron-shadow"],
        "iron": IRON, "dark": ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"], "belt": ["void-deep", "iron-shadow", "void", "void-2"],
        "steel": ["iron-shadow", "void-2", "panel", "ash-light", "ash-light", "flesh-dark", "flesh"], "wheel": ["void-deep", "void", "wall-seam", "panel", "ash-light", "flesh-dark"],
        "armor": ["void-deep", "void", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh"], "pipe": ["void-deep", "void", "wall-seam", "panel", "ash-light", "flesh-dark"],
        "rivet": ["void", "panel", "ash-light", "flesh-dark"], "hotrim": ["void", "panel", "ash-light", "flesh-dark"],
        "gold": ["scab-deep", "gold-dark", "gold-dark", "gold"], "enamel": ["scab-deep", "scab-dark", "scab", "blood", "blood"],
        "cloth": ["scab-deep", "scab-dark", "scab", "scab", "blood"], "cross": ["flesh-dark", "flesh", "bone-shade"], "dial": ["flesh-dark", "bone-shade", "bone"],
        "mark": ["void-deep"], "red": ["blood"], "ember": ["scab"], "glass": ["scab"], "horn": ["scab-deep", "flesh-dark", "flesh", "bone-shade", "bone"]}
GAIN = {"iron": 1.2, "dark": 1.1, "wheel": 1.35, "steel": 1.1, "enamel": 1.15, "cloth": 1.05, "gold": .95, "stone": 1.1, "horn": .8, "armor": 1.3}
HEAT = [.12, .2, .32, .46, .6, .75, .95, .88]                       # żar: palenisko, szkło, szew okna
# otwory [x0, y0, x1, y1, ścięcie] w px panelu: bębny, zegar, waluty, zakładki
HOLES = {"okno": (110, 242, 408, 570, 8), "zegar": (166, 616, 354, 668, 6), "waluty": (112, 700, 408, 798, 8), "zakladki": (130, 830, 390, 962, 8)}
yy, xx = np.mgrid[0:GH, 0:GW]


def noise(cx, cy, seed):
    r = np.random.default_rng(seed).random((GH // cy + 3, GW // cx + 3))
    u, v = xx / cx, yy / cy
    i, j = v.astype(int), u.astype(int); f, g = v - i, u - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    return (r[i, j] * (1 - g) + r[i, j + 1] * g) * (1 - f) + (r[i + 1, j] * (1 - g) + r[i + 1, j + 1] * g) * f


WEAR = noise(14, 10, 1) * .5 + noise(6, 5, 2) * .3 + noise(2, 2, 3) * .2
FINE = noise(3, 2, 4) * .6 + np.random.default_rng(5).random((GH, GW)) * .4


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill); h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blur(m, r):
    return np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))) / 255.


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(GH, S, GW, S, 4).transpose(0, 2, 1, 3, 4).reshape(GH, GW, S * S, 4)


def hole():
    m = np.zeros((GH, GW), bool)
    for x0, y0, x1, y1, c in HOLES.values():
        x, y = xx * 2 + 1, yy * 2 + 1
        q = (x > x0) & (x < x1) & (y > y0) & (y < y1)
        dx, dy = np.minimum(x - x0, x1 - x), np.minimum(y - y0, y1 - y)
        m |= q & (dx + dy > c)
    return m


HOLE = hole()
# para: (klatki od–do, x, y, kierunek, zasięg, siła) – wyloty: zawory tłoków, gwizdek kotła, spód koła, palenisko
JETS = [(1, 7, 150, 172, 1, -.15, 26, .7), (1, 7, 369, 172, -1, -.15, 26, .7), (2, 6, 472, 600, .35, -1, 44, .8), (3, 6, 98, 776, .3, -1, 34, .7),
        (1, 6, 40, 1032, .2, -1, 60, 1.0), (1, 6, 480, 1032, -.2, -1, 60, 1.0), (3, 7, 112, 28, -.5, -.6, 30, .8), (4, 7, 407, 28, .3, -.8, 26, .7)]
PUFF = [0, .7, 1, 1.1, 1.2, 1.1, .85, .6]


def steam(f):
    al = np.zeros((GH, GW)); tone = np.zeros((GH, GW))
    x, y = xx * 2 + 1., yy * 2 + 1.
    for a, b, jx, jy, dx, dy, ln, k in JETS:
        if not a <= f <= b:
            continue
        for i in range(7):
            s = (i + (f * .37 + jx * .13) % 1) / 7
            wob = np.sin(s * 7 + f * 1.3 + jy) * 7 * s
            cx, cy = jx + dx * ln * s * 1.5 + wob, jy + dy * ln * s * 1.5 - 14 * s * s
            r = (4 + 15 * s) * k * PUFF[f] + 1
            d = np.hypot(x - cx, y - cy) + (FINE - .5) * r * .5
            q = d < r
            al[q] = np.maximum(al[q], np.round((1 - s) * PUFF[f] * .75 * 5) / 5)
            tone[q & (np.hypot(x - cx + r * .35, y - cy + r * .35) < r * .6)] = 1
    return np.clip(al, 0, .8), tone


def frame(raw, parts, f):
    ids, lit = blocks(raw / f"id_{f}.png"), blocks(raw / f"lit_{f}.png")
    key = (ids[..., 0] * 256 + ids[..., 1]).astype(int)
    srt = np.sort(key, -1); best = np.zeros((GH, GW), int); cnt = np.zeros((GH, GW), int)
    for j in range(S * S):
        c = (srt == srt[..., j:j + 1]).sum(-1); q = c > cnt; cnt[q] = c[q]; best[q] = srt[..., j][q]
    m = (key == best[..., None])
    avg = lambda a: (a * m).sum(-1) / np.maximum(m.sum(-1), 1)
    z, lum = avg(ids[..., 2]) / 2.55, avg(lit[..., 0]) / 255
    names = np.array(["none"] + [p[0] for p in parts[1:]]); mv = np.array([0] + [p[1] for p in parts[1:]])
    mat, moving = names[best], mv[best] > 0
    heat = HEAT[f]
    seam, rim, low = (np.zeros((GH, GW), bool) for _ in range(3))
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(best, dx, dy), shift(z, dx, dy)
        seam |= (q > 0) & (q != best) & (zq > z + 1.8)
        if dx == 1 or dy == 1:
            rim |= (q > 0) & (q != best) & (zq < z - 1.5)
        else:
            low |= (q > 0) & (q != best) & (zq < z - 1.5)
    val = np.clip(lum, 0, 1) ** 1.05 * .74
    wear = np.where(moving, .5, WEAR); fine = np.where(moving, .5, FINE)
    rough = np.isin(mat, ["iron", "stone", "dark", "belt", "wheel", "hotrim"])
    val += np.where(rough, (wear - .5) * .34 + (fine - .5) * .13, (fine - .5) * .06)
    val = np.where(rim & ~np.isin(mat, ["stone", "gap", "cloth"]), val + .15 + (wear > .58) * .13, val)
    val = np.where(low & rough, val - .1, val)
    val = np.where(seam, val * .35, val)
    X, Y = xx * 2, yy * 2
    fold = .86 + .2 * np.sin(X * .24 + np.sin(Y * .022) * 1.3) + (WEAR - .5) * .5
    val = np.where(mat == "cloth", val * fold * (1.12 - .3 * ((Y % 600) - 220) / 220), val)
    val = np.where(np.isin(mat, ["enamel"]), val + (wear > .66) * -.18, val)
    val *= 1 - .16 * np.clip((Y - 820) / 260, 0, 1)
    img = np.zeros((GH, GW, 3))
    for name, toks in RAMP.items():
        r = np.array([C[t] for t in toks]); q = mat == name
        t = np.round(np.clip(val * GAIN.get(name, 1), 0, 1) * 14) / 14 * (len(r) - 1)
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0)); hi = np.minimum(lo + 1, len(r) - 1)
        img[q] = (r[lo] + (r[hi] - r[lo]) * (t - lo)[..., None])[q]
    # żar: palenisko i szkło (płomień od dołu), szew wokół okna
    src = np.isin(mat, ["ember", "glass"])
    fl = np.where(mat == "glass", (150 - Y) / 80, np.where(Y > 900, (1040 - Y) / 30, (692 - Y) / 28))
    u = heat * 1.35 - fl * .75 + (noise(4, 6, 20 + f) - .5) * .7 + np.where(src, .12, 0)
    pal = np.array([C["scab-deep"], C["scab-dark"], C["scab"], C["blood"], C["alarm"], (C["alarm"] + C["bone"]) / 2, C["bone-shade"]])
    img[src] = pal[np.clip(np.digitize(u, [-.05, .12, .32, .6, 1.12, 1.6]), 0, 6)][src]
    hot = (mat == "hotrim") & ~seam
    k = np.clip((heat - .4) * 1.9 + (WEAR - .5) * .7, 0, 1)
    hk = np.digitize(k, [.2, .4, .62, .9])
    hc = np.array([C["scab-dark"], C["scab"], C["blood"], C["alarm"], (C["alarm"] * 2 + C["bone"]) / 3])
    q = hot & (heat > .45) & (hk > 0); img[q] = hc[hk][q]
    e = np.where(src, np.clip(u, 0, 1), 0) + np.where(q, k * .8, 0)
    g = blur(e, 3) * .7 + blur(e, 9) * 1.0
    if heat > .5:                                                   # rozgrzane kolnierze tłoków i spód belki
        cyl = np.clip(1 - np.abs(Y - 126) / 26, 0, 1) * ((np.abs(X - 112) < 30) | (np.abs(X - 407) < 30))
        g += cyl * (heat - .45) * .8
    g = np.round(np.clip(g * 1.25, 0, .72) * 7) / 7 * np.where(seam, .3, 1)
    g = np.where(src | q | np.isin(mat, ["dial", "mark", "cross", "gap"]), 0, g)[..., None]
    img = img * (1 - g * .8) + (C["scab"] + (C["alarm"] - C["scab"]) * np.clip(g - .25, 0, 1)) * g * .8
    al, tone = steam(f)
    al = al[..., None]
    img = img * (1 - al) + np.where(tone[..., None] > 0, C["flesh"], C["flesh-dark"]) * al
    out = np.zeros((GH, GW, 4), np.uint8); out[..., :3] = np.clip(img, 0, 255).round(); out[..., 3] = 255
    # brzeg otworu: czarny kontur 1 kratka
    ring = ~HOLE & (shift(HOLE, 1, 0) | shift(HOLE, -1, 0) | shift(HOLE, 0, 1) | shift(HOLE, 0, -1))
    out[ring, :3] = C["void-deep"]
    out[HOLE] = 0
    return Image.fromarray(out).resize((GW * 2, GH * 2), 0).crop((0, 0, 519, 1080))


def over(case, shot, ring=False):
    """Obudowa na prawdziwym panelu: w otworach zostają stare pola, na wierzch kaptur, wajcha i przycisk menu z gry."""
    base = shot.crop((1401, 0, 1920, 1080)).convert("RGBA"); keep = base.copy()
    base.alpha_composite(case)
    ui = ROOT / "assets/ui/side_panel"
    h = Image.open(ui / "hood/hood_a.png").convert("RGBA").resize((200, 160), Image.LANCZOS); base.alpha_composite(h, (160, 40))
    lamp = keep.crop((222, 175, 298, 195)); base.paste(lamp, (222, 175))
    base.alpha_composite(Image.open(ui / "v6/side-panel-lever.png").convert("RGBA"), (453, 421))
    base.alpha_composite(Image.open(ui / "v6/side-panel-lever-knob.png").convert("RGBA"), (470, 387))
    y, x = np.mgrid[0:1080, 0:519]; m = np.hypot(x - 486, y - 33.5) < 20.5
    base.paste(keep, (0, 0), Image.fromarray((m * 255).astype(np.uint8)))
    if ring:                                                       # próba miejsca: 6 komór 34 px na wolnym pasie
        import math
        from PIL import ImageDraw
        d = ImageDraw.Draw(base)
        for cx, cy in ((93, 300), (93, 405), (93, 510), (425, 300), (425, 405), (425, 510)):
            d.ellipse((cx - 14, cy - 14, cx + 14, cy + 14), fill="#0d0c0f", outline="#b18b8b", width=2)
    return base


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    parts = json.loads((raw / "data.json").read_text())["parts"]
    fr = [frame(raw, parts, f) for f in range(N)]
    fr[0].save(OUT / "reel_casing_press_calm.png", optimize=True); fr[7].save(OUT / "reel_casing_press_battle.png", optimize=True)
    tape = Image.new("RGBA", (519 * N, 1080))
    for i, im in enumerate(fr):
        tape.paste(im, (519 * i, 0))
    tape.save(OUT / "reel_casing_press_start.png", optimize=True)
    shot = Image.open(sys.argv[3]).convert("RGB")
    sheet = Image.new("RGB", (519 * 3 + 40, 1080), "#0d0c0f")
    sheet.paste(shot.crop((1401, 0, 1920, 1080)), (0, 0))
    for i, k in enumerate((0, 7)):
        sheet.paste(over(fr[k], shot).convert("RGB"), (539 * (i + 1), 0))
    sheet.save(work / "podglad.png")
    over(fr[7], shot, True).convert("RGB").crop((0, 180, 519, 700)).save(work / "podglad_komory.png")
    st = Image.new("RGB", (8 * 260, 540), "#0d0c0f")
    for i, im in enumerate(fr):
        st.paste(over(im, shot).convert("RGB").resize((259, 540), Image.LANCZOS), (i * 260, 0))
    st.save(work / "podglad_start.png")
    gif = [over(im, shot).convert("RGB") for im in fr]; p = gif[7].quantize(255, dither=0); gif = [g.quantize(palette=p, dither=0) for g in gif]
    gif[0].save(work / "podglad_start.gif", save_all=True, append_images=gif[1:], duration=[700] + [100] * 6 + [1200], loop=0)
