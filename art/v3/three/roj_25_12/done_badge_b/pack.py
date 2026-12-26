#!/usr/bin/env python3
"""Rendery 1536×1664 -> odznaki 96×104 i 48×52 (_s), stan pusty i taśma „zdobycia” (6 klatek).
Użycie: pack.py KATALOG_RENDEROW KATALOG_WYNIKU"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
HW, HH = 384, 416                 # rozdzielczość retuszu: 4× ikony ×2, 8 px na jednostkę
K = HW / 48
hexc = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
VOID, DEEP, PANEL, ASH = map(hexc, ("#1b1a1d", "#0d0c0f", "#353441", "#4b4a5a"))
STEEL, STEELD, BONE, FLESHD = map(hexc, ("#a9adb8", "#74778a", "#f3d8d8", "#8a6a6c"))
GHOST = hexc("#71b071")
P = lambda x, y: ((x + 24) * K, (26 - y) * K)       # jednostki sceny -> piksele retuszu
T = lambda x, y: P(x * .955, y * .955 - .35)        # z przesunięciem grupy ze sceny
LOCK = (0, -2.9)
FADE = np.clip(.62 - (np.arange(HW) / K - 24) / 34, .1, 1)[None, :]   # blask gaśnie ku prawej


def kuwahara(rgb, r=2):
    """Malarskie plamy zamiast gładkiego gradientu renderu (średnia z najspokojniejszej ćwiartki)."""
    s = r + 1
    lum = rgb.mean(2)
    m = [nd.uniform_filter(rgb[..., c], s, mode="nearest") for c in range(3)]
    v = nd.uniform_filter(lum ** 2, s, mode="nearest") - nd.uniform_filter(lum, s, mode="nearest") ** 2
    best, res = np.full(lum.shape, 9.), rgb.copy()
    h = (r + 1) // 2
    for dy in (-h, h):
        for dx in (-h, h):
            vv = nd.shift(v, (dy, dx), order=0, mode="nearest")
            k = vv < best
            best = np.where(k, vv, best)
            for c in range(3):
                res[..., c] = np.where(k, nd.shift(m[c], (dy, dx), order=0, mode="nearest"), res[..., c])
    return res


def ramp(x, stops):
    xs = [s[0] for s in stops]
    return np.stack([np.interp(x, xs, [s[1][c] for s in stops]) for c in range(3)], -1)


def load(name):
    col = Image.open(SRC / f"{name}_col.png").convert("RGBA")
    ids = np.array(Image.open(SRC / f"{name}_id.png").convert("RGBA"))
    pid = np.where(ids[..., 3] > 128, np.rint(ids[..., 0] / 255 * 32), 0).astype(int)
    a = np.array(col).astype(float) / 255
    pm = np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
    f = pm.reshape(HH, 4, HW, 4, 4).mean((1, 3))
    rgb = f[..., :3] / np.maximum(f[..., 3:], 1e-4)
    e = np.zeros(pid.shape, bool)
    for ax in (0, 1):
        for d in (-3, 3):
            q = np.roll(pid, d, ax)
            e |= (q != pid) & (pid > 0) & (q > 0)
    edge = e.reshape(HH, 4, HW, 4).mean((1, 3))
    return rgb, f[..., 3], edge, pid[2::4, 2::4]


def soft(draw_fn, blur=0.):
    im = Image.new("L", (HW * 2, HH * 2), 0)
    draw_fn(ImageDraw.Draw(im))
    im = im.resize((HW, HH), Image.LANCZOS)
    return np.array(im.filter(ImageFilter.GaussianBlur(blur)) if blur else im).astype(float) / 255


def over(rgb, c, m):
    return rgb * (1 - m[..., None]) + np.asarray(c) * m[..., None]


def poly(pts):
    return [(2 * T(*p)[0], 2 * T(*p)[1]) for p in pts]


def arc(d, cx, cy, r, a0, a1, w):
    pts = [(cx + r * np.cos(t), cy + r * np.sin(t)) for t in np.radians(np.linspace(a0, a1, 40))]
    d.line(poly(pts), fill=255, width=int(w * K * 2), joint="curve")


def retouch(rgb, a, pid, lvl, k=1.):
    """Ręczne blaski i cienie: światło z lewej-góry."""
    inside = (a > .5).astype(float)
    hi = STEEL if lvl == 2 else STEELD
    # blask na pałąku i na krawędzi łuku ramy, górna faza kłódki
    rgb = over(rgb, hi, soft(lambda d: arc(d, 0, 8, 6.4, 112, 168, .5), 1.2) * .75 * inside)
    rgb = over(rgb, hi, soft(lambda d: d.line(poly([(-9.6, 4.7), (9.6, 4.7)]), fill=255, width=int(.45 * K * 2)), .8) * FADE * .95)
    rgb = over(rgb, hi, soft(lambda d: d.line(poly([(-9.8, 4.4), (-9.8, -4.4)]), fill=255, width=int(.4 * K * 2)), .8) * .5)
    rgb = over(rgb, hi, soft(lambda d: d.line(poly([(-16.2, -18.9), (16.2, -18.9)]), fill=255, width=int(.4 * K * 2)), .8) * FADE * (.75 if lvl == 1 else 0))
    rgb = over(rgb, hi, soft(lambda d: d.line(poly([(-15.4, -17), (-15.4, 3), (-14.6, 7.5), (-12, 11.6), (-8, 15)]), fill=255, width=int(.4 * K * 2)), .8) * (.75 if lvl == 1 else .2) * inside)
    if lvl == 1:   # dziurka: jaśniejszy dolny brzeg, żeby otwór był głęboki
        rgb = over(rgb, STEELD, soft(lambda d: arc(d, 0, -1.6, 3.1, -48, 40, .45), .7) * .8)
        rgb = over(rgb, STEEL, soft(lambda d: arc(d, 0, -2.9, 5.9, 100, 170, .7), .8) * .9)
    else:          # szkło: łuk blasku, okienko i odbicie z dołu
        rgb = over(rgb, BONE, soft(lambda d: arc(d, 0, -2.9, 5.2, 110, 158, .7), .8) * .85 * k)
        rgb = over(rgb, BONE, soft(lambda d: d.ellipse([*poly([(-1.3, 2.6)])[0], *poly([(-.4, 1.8)])[0]], fill=255), .6) * .6 * k)
        rgb = over(rgb, GHOST, soft(lambda d: arc(d, 0, -2.9, 5.5, -70, -15, .45), .8) * .8 * k)
    return rgb


def shade(name, lvl, glow=1.):
    rgb, a, edge, pid = load(name)
    metal = (pid > 0) & ~np.isin(pid, (9, 10, 11, 20, 22, 23))
    iron = np.isin(pid, (1, 2, 3, 4, 5, 6, 7)) | (np.isin(pid, (8, 24)) & (lvl == 1))
    lum = (rgb * (.3, .55, .15)).sum(2)
    lum = np.clip(lum + .9 * (lum - nd.gaussian_filter(lum, 5)), 0, 1)          # wydobycie faz
    tone = ramp(lum, [(0, DEEP), (.1, VOID * .95), (.24, PANEL * .82), (.42, ASH * .95), (.72, STEELD), (1, STEEL)])
    if lvl == 2:                                                                 # stal wieńca: zimna, jaśniejsza
        st = ramp(lum, [(0, VOID), (.13, PANEL), (.32, STEELD * .9), (.6, STEEL), (1, np.array([.93, .92, .95]))])
        green = np.clip(rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2]), 0, 1)[..., None]
        tone = tone + green * GHOST * .9
        st = st * (1 - green * .5) + green * GHOST * .8
        rgb = np.where(iron[..., None], tone, np.where(metal[..., None], st, rgb))
    else:
        rgb = np.where(metal[..., None], tone, rgb)
    rgb = kuwahara(np.clip(rgb, 0, 1))
    rgb = rgb * (1 - .72 * np.clip(nd.gaussian_filter(edge, .6) * 1.5, 0, 1))[..., None]   # kreska między częściami
    rgb = retouch(rgb, a, pid, lvl, glow)
    if lvl == 2:                                                                 # łuna ektoplazmy na kłódce
        g = nd.gaussian_filter((pid == 10).astype(float), 14) * .35 * glow
        rgb = 1 - (1 - np.clip(rgb, 0, 1)) * (1 - g[..., None] * GHOST)
    if lvl == 1:                                                                 # dziurka na wylot: prześwituje tło
        a = a * (1 - np.clip(nd.gaussian_filter((pid == 9).astype(float), .7) * 1.6 - .3, 0, 1))
        rgb = np.where((pid == 9)[..., None], DEEP, rgb)
    return np.clip(rgb, 0, 1), a


def finish(rgb, a, halo=.27):
    """Kontur void 0,5 px ikony i blada poświata, która na papierze znika, a na ciemnym tle odcina sylwetkę."""
    d = nd.distance_transform_edt(a < .5)
    line = np.clip(4.6 - d, 0, 1)
    h = np.clip(1 - (d - 4.6) / 5, 0, 1) * (d > 4) * halo
    out = np.dstack([BONE * np.ones_like(rgb), h])
    for c, m in ((DEEP * np.ones_like(rgb), line), (rgb, a)):
        na = m + out[..., 3] * (1 - m)
        out = np.dstack([(c * m[..., None] + out[..., :3] * (out[..., 3] * (1 - m))[..., None]) / np.maximum(na, 1e-5)[..., None], na])
    return out


def scale(f, n):
    """n = 2 (96×104) lub 1 (48×52): średnia powierzchniowa na alfie wstępnie mnożonej + lekkie wyostrzenie."""
    q = 8 // n
    pm = np.dstack([f[..., :3] * f[..., 3:], f[..., 3]]).reshape(HH // q, q, HW // q, q, 4).mean((1, 3))
    a = pm[..., 3]
    c = pm[..., :3] / np.maximum(a, 1e-4)[..., None]
    w = nd.gaussian_filter(a, .8)
    b = np.dstack([nd.gaussian_filter(pm[..., i], .8) / np.maximum(w, 1e-4) for i in range(3)])
    c = np.clip(c + (.55 if n == 1 else .35) * (c - b), 0, 1)
    a = np.where(a < .02, 0, a)
    return Image.fromarray((np.dstack([c * (a > 0)[..., None], a]) * 255 + .5).astype(np.uint8), "RGBA")


def add_light(f, c, m):
    """Światło nad ikoną: rozjaśnia barwę i dokłada alfę tam, gdzie pusto."""
    m = np.clip(m, 0, 1)
    a = np.maximum(f[..., 3], m)
    rgb = f[..., :3] * (f[..., 3] / np.maximum(a, 1e-4))[..., None]
    return np.dstack([1 - (1 - rgb) * (1 - np.asarray(c) * m[..., None]), a])


yy, xx = np.mgrid[0:HH, 0:HW]
cx, cy = T(*LOCK)
RR, TH = np.hypot(xx - cx, yy - cy) / K, np.arctan2(yy - cy, xx - cx)
MINT = np.array([.80, 1., .74])


def rays(r, n, rot, thin):
    return np.clip(np.cos((TH + rot) * n) ** thin, 0, 1) * np.clip(1 - RR / r, 0, 1) ** 1.2


def sparks(pts):
    m = np.zeros((HH, HW))
    for x, y, s in pts:                       # czteroramienne iskry
        px, py = P(x, y)
        dx, dy = np.abs(xx - px) / K, np.abs(yy - py) / K
        m += np.clip(1 - (dx / s + dy / (s * .22)), 0, 1) + np.clip(1 - (dy / s + dx / (s * .22)), 0, 1)
    return np.clip(m * 1.8, 0, 1)


def tape():
    fr = []
    f = finish(*shade("l1", 1))                                                          # 0: czarna, żar w dziurce
    hole = soft(lambda d: (d.ellipse([*poly([(-2.7, 1.1)])[0], *poly([(2.7, -4.3)])[0]], fill=255), d.polygon(poly([(-1.5, -2.8), (1.5, -2.8), (2.5, -6.8), (-2.5, -6.8)]), fill=255)), 1)
    fr.append(add_light(add_light(f, GHOST, nd.gaussian_filter(hole, 9) * .9), MINT, hole * .85))
    f = finish(*shade("g1", 2, .5))                                                      # 1: zapłon
    fr.append(add_light(f, MINT, np.clip(2 - RR / 6, 0, 1) + rays(18, 2, 0, 40) * 1.6 + rays(12, 2, .785, 40)))
    f = finish(*shade("g2", 2, .7))                                                      # 2: błysk
    fr.append(add_light(f, MINT, np.clip(1.6 - RR / 9, 0, 1) + rays(25, 2, 0, 50) * 1.9 + rays(20, 2, .785, 60) * 1.7 + rays(14, 4, .39, 30)))
    f = finish(*shade("g3", 2))                                                          # 3: pierścień światła, wieniec rośnie
    fr.append(add_light(f, MINT, np.exp(-((RR - 17) / 1.3) ** 2) * .55 + np.clip(1 - RR / 10, 0, 1) * .45))
    f = finish(*shade("g4", 2))                                                          # 4: iskry na stali
    fr.append(add_light(f, np.array([1, .97, .95]), sparks([(-18, -3, 4.2), (18.5, 6, 3.4), (-5.4, -12.4, 2.8), (15, -17, 2.8)])))
    fr.append(finish(*shade("l2", 2)))                                                   # 5: stan końcowy
    return fr


def empty():
    """Puste miejsce: blady odcisk – sam obrys bramy i kłódki."""
    _, a, edge, pid = load("l1")
    s = nd.gaussian_filter(a, 1.2)
    rim = np.clip(1 - np.abs(nd.distance_transform_edt(a < .5) - nd.distance_transform_edt(a >= .5)) / 3.2, 0, 1)
    big = np.isin(pid, (5, 6, 7, 8, 9, 24))
    lk = np.clip(1 - np.abs(nd.distance_transform_edt(~big) - nd.distance_transform_edt(big)) / 2.6, 0, 1)
    m = np.clip(rim * .62 + lk * .55 + s * .15 + (pid == 9) * .5, 0, .72) * .75
    return np.dstack([FLESHD * np.ones((HH, HW, 3)), m])


OUT.mkdir(parents=True, exist_ok=True)
for name, f in (("1", finish(*shade("l1", 1))), ("2", finish(*shade("l2", 2))), ("empty", empty())):
    scale(f, 2).save(OUT / f"done_badge_b_{name}.png")
    scale(f, 1).save(OUT / f"done_badge_b_{name}_s.png")
if (SRC / "g4_col.png").exists():
    fr = tape()
    for n, suf in ((2, ""), (1, "_s")):
        im = Image.new("RGBA", (48 * n * 6, 52 * n))
        for i, f in enumerate(fr):
            im.paste(scale(f, n), (48 * n * i, 0))
        im.save(OUT / f"done_badge_b_2_gain{suf}.png")
