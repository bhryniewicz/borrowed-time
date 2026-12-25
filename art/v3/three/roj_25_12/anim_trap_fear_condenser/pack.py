#!/usr/bin/env python3
"""python3 pack.py <surowe> → assets/sprites/v3/roj/anim_trap_fear_condenser_{idle,work}.png (6 i 8 klatek 240×240, siatka 120, piksel ×2).

Komórka = większość części z rendera; światło schodkami po rampie materiału (tokeny + tony pomiędzy), wyszczerbienia
i zacieki z szumu, kontur `void-deep` na zewnątrz i między częściami, żar i iskra dokładane na końcu.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
T = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N, S = 120, 8


def mix(a, b, k):
    return T[a] * (1 - k) + T[b] * k


IRON = [T["void-deep"], T["iron-shadow"], T["void-2"], T["panel"], mix("panel", "ash-light", .6), mix("ash-light", "flesh-dark", .25), mix("ash-light", "flesh", .45)]
STONE = [T["void-deep"], T["void"], T["void-2"], T["wall-seam"], T["panel"], mix("panel", "ash-light", .55), T["ash-light"]]
CRYST = [T["void-2"], T["wall-seam"], T["panel"], T["ash-light"], mix("ash-light", "flesh-dark", .6), mix("ash-light", "flesh", .8), T["bone-shade"]]
COPP = [T["scab-deep"], T["scab-dark"], mix("scab-dark", "gold-dark", .35), mix("scab-dark", "gold-dark", .65), mix("scab", "gold-dark", .72), mix("flesh-dark", "gold-dark", .6), mix("flesh", "gold", .5)]
CLOTH = [T["scab-deep"], T["scab-dark"], T["scab-dark"], mix("scab-dark", "scab", .6), T["scab"], mix("scab", "blood", .3), mix("scab", "blood", .5)]
EMB = [T["blood"]] * 7
DARK = [T["void-deep"]] * 4 + [T["iron-shadow"]] * 3
CHAIN = [T["void-deep"], T["void-2"], T["panel"], T["ash-light"], T["ash-light"], mix("ash-light", "flesh-dark", .6), T["flesh"]]
BONE = [T["void-2"], T["panel"], T["ash-light"], T["flesh-dark"], T["flesh"], T["bone-shade"], T["bone-shade"]]
RAMP = {1: IRON, 2: STONE, 3: CRYST, 4: COPP, 5: CLOTH, 6: EMB, 7: DARK, 8: DARK, 9: CHAIN, 10: BONE}
CUT = np.array([.13, .25, .38, .52, .67, .84])
HOT = [T["scab-dark"], T["scab"], T["blood"], T["alarm"]]


def noise(seed, cell):
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2))
    return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize(((N // cell + 2) * cell,) * 2, Image.BICUBIC))[:N, :N] / 255. - .5


def sh(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def cells(raw):
    r = {k: np.asarray(Image.open(raw / f"{k}.png").convert("RGBA")).astype(int) for k in ("id", "key", "hot", "arc")}
    b = {k: v.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4) for k, v in r.items()}
    part, mat, face = (np.zeros((N, N), int) for _ in range(3))
    lum = {k: np.zeros((N, N)) for k in ("key", "hot", "arc")}
    for y in range(N):
        for x in range(N):
            i = np.where(b["id"][y, x, :, 3] > 128, b["id"][y, x, :, 0], 0)
            v, c = np.unique(i, return_counts=True)
            if (i > 0).mean() < .45:
                continue
            k = v > 0
            p = v[k][c[k].argmax()]
            m = i == p
            part[y, x], mat[y, x] = p, b["id"][y, x, m, 1][0]
            f, k = np.unique(b["id"][y, x, m, 2], return_counts=True)
            face[y, x] = f[k.argmax()]
            for n in lum:
                lum[n][y, x] = b[n][y, x, m, 0].mean() / 255
    # o komórkę w górę: miejsce na kontur pod podestem
    return sh(part, 0, -1), sh(mat, 0, -1), sh(face, 0, -1), {k: sh(v, 0, -1) for k, v in lum.items()}


def bolt(seed, a, b, amp, n=9):
    """Łamana iskra: punkty (x, y) co ~2 komórki."""
    g = np.random.default_rng(seed)
    t = np.linspace(0, 1, n)
    d = np.array([-(b[1] - a[1]), b[0] - a[0]], float)
    d /= np.hypot(*d)
    off = g.uniform(-amp, amp, n) * np.sin(np.pi * t) ** .5
    p = np.outer(1 - t, a) + np.outer(t, b) + off[:, None] * d
    m = np.zeros((N, N), bool)
    for q, w in zip(p[:-1], p[1:]):
        for k in np.linspace(0, 1, 24):
            x, y = np.round(q * (1 - k) + w * k).astype(int)
            m[y, x] = True
    return m


def path(*pts):
    m = np.zeros((N, N), bool)
    for a, b in zip(pts[:-1], pts[1:]):
        for k in np.linspace(0, 1, 24):
            x, y = np.round(np.array(a) * (1 - k) + np.array(b) * k).astype(int)
            m[y, x] = True
    return m


def grow(m, cross=True):
    o = m | sh(m, 1, 0) | sh(m, -1, 0) | sh(m, 0, 1) | sh(m, 0, -1)
    return o if cross else o | sh(sh(m, 1, 0), 0, 1) | sh(sh(m, -1, 0), 0, 1) | sh(sh(m, 1, 0), 0, -1) | sh(sh(m, -1, 0), 0, -1)


REST = dict(fear=12, heat=.05, flash=0, hand=(-3, -2), glow=1, flame=1, lick=0, ph=0, wave=0, cloth=0, chain=0,
            coil=None, wire=None, pre=0, bolt=0, coilburst=0, smoke=0, tick=0)


def heat(c, lum, mat, on, mid, gain):
    h = lum["hot"] * gain
    h = np.where(mat == 3, h * .8, np.where(mat == 1, h * .62, np.where((mat == 2) & (np.mgrid[0:N, 0:N][0] < 99), h * .5, np.where(mat == 2, 0, h * .4))))
    h = np.where(np.isin(mat, (7, 8, 6)), 0, h) + mid * .06
    q = np.digitize(h, [.14, .26, .42, .62])
    for i, (tone, k) in enumerate(((T["scab-dark"], .35), (T["scab"], .5), (mix("scab", "blood", .6), .5), (T["blood"], .62)), 1):
        s = (q == i) & on
        c[s] = c[s] * (1 - k) + tone * k
    return c


def sway(rgba, on, m, amp, ph, lag):
    """Przesuwa wiersze zwisającej części (z konturem) o całe komórki; góra zostaje na haku."""
    if not amp:
        return
    zone = grow(m, False) & ~(on & ~m) & (rgba[..., 3] > 0)
    ys = np.where(m.any(1))[0]
    y0, y1 = ys.min(), ys.max()
    old = rgba.copy()
    rgba[zone] = 0
    for y in range(max(0, y0 - 1), y1 + 2):
        t = max(0., (y - y0) / (y1 - y0))
        dx = int(round(amp * t * (np.sin(ph + t * lag) - np.sin(t * lag))))
        for x in np.where(zone[y])[0]:
            if 0 <= x + dx < N and not (on[y, x + dx] and not m[y, x + dx]):
                rgba[y, x + dx] = old[y, x]


def put(rgba, m, tone, a=255):
    rgba[m] = (*T[tone], a)


def sparks(rgba, part, mat, on, free, ey, glow, p):
    yy, xx = np.mgrid[0:N, 0:N]
    # iskry pełznące po zwojach cewek: łuk opasujący cewkę, co klatkę wyżej
    if p["coil"] is not None:
        for sx in (-1, 1):
            cx, y = round(59.5 + sx * 44), p["coil"] + (2 if sx > 0 else 0)
            z = bolt(90 + p["coil"] + sx, (cx - 7, y + sx), (cx + 7, y - sx), 2.6, 7)
            put(rgba, grow(z) & (free | (mat == 4) | (mat == 8)), "blood")
            put(rgba, z, "bone")
    # ... potem po przewodzie do czap kryształów
    if p["wire"] is not None:
        lo, hi = p["wire"]
        wire = (mat == 4) & (yy < 62) & (np.abs(xx - 59.5) > 18)
        d = np.abs(xx - 59.5)
        w = wire & (d >= lo) & (d <= hi)
        put(rgba, grow(w) & ~w & free, "blood")
        put(rgba, w, "alarm")
        put(rgba, w & (noise(7, 2) > -.12), "bone")
        for sx in (-1, 1):                                      # odpryski iskry od przewodu
            q = w & ((xx - 59.5) * sx > 0)
            x, y = int(xx[q].mean()), int(yy[q].mean())
            z = path((x, y), (x + sx * 3, y - 3), (x + sx * 2, y - 5), (x + sx * 5, y - 7)) & free
            put(rgba, z, "bone-shade")
    if p["tick"]:                                               # spoczynek: pojedyncza iskierka na kuli
        x = 15 if p["tick"] == 1 else 103
        put(rgba, path((x - 1, 59), (x, 58), (x + 2, 57)), "bone")
    if p["pre"]:                                                # napięcie w szczelinie tuż przed wyładowaniem
        glow(59.5, 57, 7 * p["pre"], 12 * p["pre"], ((1, "scab", 90), (.7, "blood", 130)))
        for z in (path((49, 81), (50, 84), (48, 86)), path((70, 81), (69, 84), (71, 86)), path((51, 53), (54, 55), (55, 52)), path((69, 59), (66, 57), (65, 60))):
            put(rgba, grow(z) & (free | (mat == 3)), "blood")
            put(rgba, z, "bone")
    main = path((45, 48), (51, 53), (50, 56), (56, 58), (58, 53), (61, 63), (63, 58), (69, 59), (68, 63), (75, 68))
    tips = path((49, 81), (51, 85), (48, 88), (51, ey)) | path((70, 81), (67, 85), (70, 88), (67, ey))
    if p["bolt"] == 1:
        glow(59.5, 56, 9, 14, ((1, "scab", 90), (.7, "blood", 130)))
        side = path((51, 53), (54, 50), (54, 47)) | path((69, 59), (72, 55), (76, 54)) | path((50, 56), (46, 60), (47, 63))
        halo = grow(main | sh(main, 0, 1))
        put(rgba, halo, "alarm")
        put(rgba, grow(tips) & ~halo, "alarm")
        put(rgba, side, "bone-shade")
        put(rgba, tips | sh(tips, 1, 0), "bone")
        put(rgba, main | sh(main, 0, 1), "bone")
        for x in (51, 67):                                      # uderzenie w płytę
            for r, tone in ((6.5, "alarm"), (3.6, "bone")):
                put(rgba, (np.hypot(xx - x, (yy - ey) * 1.9) + noise(31, 2) * 6 < r) & (yy <= ey + 2), tone)
            put(rgba, path((x - 8, ey - 5), (x - 6, ey - 3)) | path((x + 8, ey - 6), (x + 6, ey - 3)), "bone")
        for x, y in ((44, 40), (76, 43), (60, 38), (57, 71), (47, 74), (74, 72), (63, 44)):
            put(rgba, (xx == x) & (yy == y), "bone")
    if p["bolt"] == 2:                                          # dopalające się strzępy
        rest = (main | tips) & (noise(11, 3) > -.1)
        put(rgba, rest | sh(rest, 0, 1), "blood")
        put(rgba, rest, "alarm")
        for x, y in ((42, 74), (59, 68), (77, 76), (56, 80), (63, 77), (45, 84), (74, 86)):
            put(rgba, (xx == x) & np.isin(yy, (y, y + 1)), "bone-shade")
    if p["coilburst"]:
        for sx in (-1, 1):                                      # wyładowania na kulach cewek
            cx = round(59.5 + sx * 44)
            z = bolt(50 + sx, (cx + sx * 2, 59), (cx + sx * 9, 51), 2.5, 5) | bolt(60 + sx, (cx + sx * 3, 62), (cx + sx * 10, 67), 2, 4)
            put(rgba, grow(z) & free, "blood")
            put(rgba, z, "bone")
    if p["smoke"]:                                              # dym w szczelinie po wyładowaniu
        up, n = 8 * (p["smoke"] - 1), noise(21 + p["smoke"], 4)
        for x, y, r in ((60, 75, 4.5), (57, 67, 3.6), (61, 60, 2.8)):
            d = np.hypot(xx - x, (yy - (y - up)) * .8) + n * 5
            put(rgba, free & (d < r), "ash-light", 80)
            put(rgba, free & (d < r * .55), "ash-light", 140)


def draw(part, mat, face, lum, p):
    """p: stan klatki (REST + nadpisania). Części nieruchome zmieniają się tylko przy `flash` (błysk wyładowania)."""
    p = {**REST, **p}
    work = p["flash"] > 0
    on = part > 0
    big, mid, fine = noise(1, 9), noise(2, 4), noise(3, 2)
    v = lum["key"] + big * .10 + mid * .12
    v = np.where(np.isin(mat, (3, 5, 4)), lum["key"] + mid * .07, v)
    lv = np.digitize(v, CUT)
    # wyszczerbienia i odpryski na żelazie i kamieniu
    st = np.isin(mat, (1, 2))
    lv = np.where(st & (fine > .33), lv - 1, lv)
    # brzeg od światła: krawędź części z góry / z lewej
    lit = np.zeros_like(on)
    dark = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        lit |= sh(part, dx, dy) != part
        dark |= sh(part, -dx, -dy) != part
    lv = np.where(lit & np.isin(mat, (1, 2, 4, 9)) & (lum["key"] > .34) & (mid > -.22), lv + 1, lv)
    lv = np.where(dark & np.isin(mat, (1, 2)), lv - 1, lv)
    lv = np.clip(lv, 0, 6)
    c = np.zeros((N, N, 3))
    for m, ramp in RAMP.items():
        k = mat == m
        c[k] = np.array(ramp)[lv[k]]
    # żyły i odbłyski w krysztale
    yy, xx = np.mgrid[0:N, 0:N]
    cr = mat == 3
    vein = cr & (np.abs(((xx * .8 + yy * .55 + big * 26) % 13) - 6) < .5) & (mid > -.05)
    c[vein] = c[vein] * .55 + T["bone-shade"] * .45
    seam = np.zeros_like(on)
    for dx, dy in ((1, 0), (0, 1)):
        seam |= cr & (sh(mat, dx, dy) == 3) & (sh(part, dx, dy) == part) & (sh(face, dx, dy) != face)
    # odbity żar: mieszanie z czerwienią w 4 schodkach
    raw_c, base_c = c.copy(), None
    for gain in ((1.0, 1.0 + .55 * p["flash"]) if work else (1.0,)):
        c = raw_c.copy()
        c = heat(c, lum, mat, on, mid, gain)
        base_c = c.copy() if base_c is None else base_c
    # strach uwięziony w krysztale: czerwień wzbiera od ostrza
    if cr.any():
        base = yy[cr].max()
        for left in (True, False):
            k = cr & ((xx < 60) == left)
            depth = (base - yy) + np.abs(big) * 16 + mid * 9
            top = p["fear"]
            for lim, tone, a in ((top, "scab", .5), (top * .66, "blood", .5), (top * .3, "alarm", .55)):
                s = k & (depth < lim)
                c[s] = c[s] * (1 - a) + T[tone] * a
            if top > 24:                                        # im pełniejszy kryształ, tym gęstsza czerwień
                s, a = k & (depth < top - 6), min(.42, (top - 24) * .018)
                c[s] = c[s] * (1 - a) + mix("blood", "alarm", .45) * a
        c[seam] = c[seam] * .45 + T["bone" if p["fear"] > 30 or work else "bone-shade"] * .55
    if work:
        a = lum["arc"] * np.where(mat == 3, .85, .55) * p["flash"] + mid * .06
        q = np.digitize(a, [.22, .42, .7])
        for i, k in ((1, .12), (2, .24), (3, .4)):
            s = (q == i) & on & ~np.isin(mat, (7, 8))
            c[s] = c[s] * (1 - k) + T["bone-shade"] * k
    # kontur wewnętrzny: ciemniejsza (dalsza) strona styku różnych części
    ln = np.zeros_like(on)
    for dx, dy in ((0, -1), (-1, 0)):
        o = sh(part, dx, dy)
        ln |= on & (o > 0) & (o != part) & ~np.isin(mat, (6, 7, 9, 10)) & ~np.isin(sh(mat, dx, dy), (6,))
    src = np.where((mat == 3)[..., None], c, base_c)            # kontur nieruchomych części nie błyska
    c[ln] = src[ln] * .35 + T["void-deep"] * .65
    # płyta i szczeliny
    em = mat == 7
    e = 1 - np.abs(xx - 59.5) / 21 + mid * .7 + fine * .35 + p["heat"]
    e = e + p["wave"] * (np.sin(p["ph"] + xx * .35) - np.sin(xx * .35))
    ramp = [T["scab"], T["blood"], mix("blood", "alarm", .55), T["alarm"], mix("alarm", "bone-shade", .45), T["bone"]]
    lvl = np.digitize(e, [.22, .5, .8, 1.12, 1.32])
    c[em] = np.array(ramp)[lvl[em]]

    d = mat == 10
    top = d & (np.abs(xx - 59.5) < 7) & (yy < 45)
    cy, cx = yy[top].mean(), xx[top].mean()
    c[top] = np.where((np.hypot(xx - cx, yy - cy) > 3.6)[top][:, None], T["flesh"], T["bone-shade"])
    hand = path((round(cx), round(cy)), (round(cx) + p["hand"][0], round(cy) + p["hand"][1]))
    c[hand] = T["blood"] if p["fear"] > 26 or work else T["void"]

    alpha = np.where(on, 255, 0).astype(float)
    ring = grow(on, False) & ~on
    c[ring], alpha[ring] = T["void-deep"], 255
    rgba = np.dstack([c, alpha])
    free = ~(on | ring)

    # poświata nad płytą: dither, bez półprzezroczystego mydła
    def glow(cx, cy, rx, ry, steps):
        d = np.hypot((xx - cx) / rx, (yy - cy) / ry) + mid * .5
        for lim, tone, a in steps:
            s = free & (d < lim)
            rgba[s] = (*T[tone], a)
    ey = yy[em & (yy < 95)].min() if em.any() else 90
    k = p["glow"]
    glow(59.5, ey, 23 * k, 13 * k, ((1, "scab", 46), (.72, "scab", 92), (.42, "blood", 120)))
    # języki żaru
    for i, (x, hgt) in enumerate(((50, 4), (56, 7), (61, 9), (66, 5), (71, 3))):
        hgt = max(2, int(hgt * p["flame"] * (1 + p["lick"] * (np.sin(p["ph"] + i * 2.2) - np.sin(i * 2.2)))))
        for j in range(hgt):
            w = 1 if j > hgt * .45 else 2
            dx = round(np.sin(j * .9 + i * 2 - p["ph"]) * .8)
            for u in range(w):
                rgba[ey - j, x + dx + u] = (*T["alarm" if j < hgt * .4 else "blood"], 255 if j < hgt * .7 else 170)
    sparks(rgba, part, mat, on, free, ey, glow, p)
    sway(rgba, on, np.isin(mat, (5, 6)), p["cloth"], p["ph"], 1.6)
    ch = mat == 9
    sway(rgba, on, ch, p["chain"], p["ph"], .4)
    return Image.fromarray(np.clip(rgba, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


TAU = 2 * np.pi
IDLE = [dict(ph=TAU * f / 6, fear=12 + (0, 1, 3, 4, 3, 1)[f], wave=.2, lick=.16, glow=(1, 1.03, 1.07, 1.1, 1.07, 1.03)[f],
             cloth=1.2, chain=.7, hand=(-3, -1) if f in (2, 3) else (-3, -2), tick=(0, 0, 1, 0, 0, 2)[f]) for f in range(6)]
HIT = 5
WORK = [dict(),
        dict(fear=18, heat=.12, hand=(-2, -3), glow=1.05, flame=1.1, coil=84),
        dict(fear=27, heat=.2, hand=(0, -3), glow=1.1, flame=1.2, coil=77),
        dict(fear=38, heat=.3, hand=(2, -3), glow=1.18, flame=1.3, coil=70, wire=(36, 46)),
        dict(fear=60, heat=.42, hand=(3, -1), glow=1.25, flame=1.4, wire=(18, 33), pre=1),
        dict(fear=50, heat=.75, hand=(3, 2), glow=1.4, flame=1.6, flash=1, bolt=1, coilburst=1),
        dict(fear=28, heat=.5, hand=(2, -3), glow=1.25, flame=1.3, flash=.45, bolt=2, smoke=1),
        dict(fear=8, heat=.2, hand=(-1, -3), glow=1.08, flame=1.05, smoke=2)]
for f, w in enumerate(WORK):
    w.update(ph=TAU * f / 8, wave=.15, lick=.12, cloth=1.7, chain=1.0)


def preview(idle, work, to):
    """podglad.png: klatki 1:1, maski zmian względem klatki 0, 50% (Nearest | Lanczos) na posadzce; podglad.gif ×2."""
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    floor = shot.crop((440, 560, 960, 820))
    W, H = 240 * 8, 240
    out = Image.new("RGBA", (W, H * 4 + 260 + 350), "#1b1a1d")
    for k, st in enumerate((idle, work)):
        a = [np.asarray(i).astype(int) for i in st]
        for f, im in enumerate(st):
            out.alpha_composite(im, (f * 240, k * 480))
            m = (a[f] != a[0]).any(-1)
            px = np.zeros((240, 240, 4), np.uint8)
            px[a[0][..., 3] > 0] = (58, 56, 62, 255)
            px[m] = (255, 210, 60, 255)
            out.alpha_composite(Image.fromarray(px), (f * 240, k * 480 + 240))
    def half(im, flt):
        if flt == Image.NEAREST:
            return im.resize((120, 120), flt)
        return im.convert("RGBa").resize((120, 120), flt).convert("RGBA")
    strip = Image.new("RGBA", (W, 260))
    for i in range(4):
        strip.paste(floor, (i * 520, 0))
    picks = (idle[0], work[3], work[HIT], work[7])
    for g, flt in enumerate((Image.NEAREST, Image.LANCZOS)):
        for i, im in enumerate(picks):
            strip.alpha_composite(half(im, flt), (20 + g * 560 + i * 135, 70))
    strip.alpha_composite(idle[0], (1160, 10)); strip.alpha_composite(work[HIT], (1410, 10))
    out.paste(strip, (0, H * 4))
    out.paste(strip.crop((0, 40, 960, 215)).resize((1920, 350), Image.NEAREST).crop((0, 0, 1100, 350)), (0, H * 4 + 260))
    out.paste(strip.crop((560, 40, 1100, 215)).resize((810, 262), Image.NEAREST), (1105, H * 4 + 260))
    out.convert("RGB").save(Path(to) / "podglad.png")
    fr = []
    for f in range(24):
        bg = floor.copy()
        bg.alpha_composite(idle[f % 6], (10, 10)); bg.alpha_composite(work[f % 8], (270, 10))
        fr.append(bg.convert("RGB").resize((1040, 520), Image.NEAREST).quantize(96, dither=0))
    fr[0].save(Path(to) / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


def check(part, mat, idle, work):
    """Nieruchome = żelazo, kamień, kość, izolatory, miedź: różnica tylko od iskier i błysku."""
    rest = np.asarray(Image.open(OUT / "trap_fear_condenser.png").convert("RGBA"))
    print("idle[0] == spoczynek:", np.array_equal(np.asarray(idle[0]), rest), " work[0] == spoczynek:", np.array_equal(np.asarray(work[0]), rest))
    fixed = np.isin(mat, (1, 2, 8))
    for n, st in (("idle", idle), ("work", work)):
        a = [np.asarray(i)[::2, ::2].astype(int) for i in st]
        print(n, "zmienione komórki [żelazo/kamień | wszystkie]:", [(int(((x != a[0]).any(-1) & fixed).sum()), int((x != a[0]).any(-1).sum())) for x in a], "z", int(fixed.sum()))
        print("   klatka->klatka:", [int((a[i] != a[(i + 1) % len(a)]).any(-1).sum()) for i in range(len(a))])


if __name__ == "__main__":
    c = cells(Path(sys.argv[1]))
    idle, work = ([draw(*c, p) for p in seq] for seq in (IDLE, WORK))
    for n, st in (("idle", idle), ("work", work)):
        sheet = Image.new("RGBA", (240 * len(st), 240))
        for f, im in enumerate(st):
            sheet.paste(im, (240 * f, 0))
        sheet.save(OUT / f"anim_trap_fear_condenser_{n}.png", optimize=True)
    check(c[0], c[1], idle, work)
    if len(sys.argv) > 2:
        preview(idle, work, sys.argv[2])
