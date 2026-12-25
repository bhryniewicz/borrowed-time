#!/usr/bin/env python3
"""Surowe rendery → arkusze w pikselach gry. python3 pack.py <surowe> [<katalog podglądu> <kadr gry>]"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
K, PX, N = 8, 2, 8
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
mix = lambda a, b, t: TOK[a] * (1 - t) + TOK[b] * t
IRON = [TOK["void"], TOK["void-2"], TOK["wall-seam"], TOK["panel"], mix("panel", "ash-light", .55), TOK["ash-light"], mix("ash-light", "flesh-dark", .45)]
SPIKE = IRON[2:] + [TOK["flesh-dark"], mix("flesh-dark", "flesh", .5)]
NIT = [mix("gold-dark", "void", .75), mix("gold-dark", "void", .5), TOK["gold-dark"], mix("gold-dark", "gold", .5)]
RUNE = [TOK["grace-dark"], TOK["grace"], mix("grace", "bone", .45)]
SOUL = [mix("grace-dark", "void", .45), TOK["grace-dark"], mix("grace-dark", "grace", .5), TOK["grace"], mix("grace", "bone", .3), mix("grace", "bone", .65)]
RAMP = {1: IRON[1:6], 2: IRON[1:], 3: IRON[1:], 5: NIT, 6: SPIKE, 7: SOUL}
PULSE = [2, 2, 1, 1, 0, 0, 1, 1]          # jasność run: najjaśniej przy zacisku (klatka 0)


def cells(path):
    a = np.asarray(Image.open(path).convert("RGBA")).astype(float)
    h, w = a.shape[0] // K, a.shape[1] // K
    a = a.reshape(h, K, w, K, 4).swapaxes(1, 2).reshape(h, w, K * K, 4)
    part = np.where(a[..., 3] > 0, np.rint(a[..., 1] / 20), 0).astype(int)
    P, S = np.zeros((h, w), int), np.zeros((h, w))
    for y, x in zip(*np.where((part > 0).mean(2) >= .45)):
        p = part[y, x]
        c = np.bincount(p[p > 0], minlength=9).astype(float)
        c[[4, 5, 8]] *= 1.3                # drobne: runa, nit, oczy – nie giną w siatce
        P[y, x] = c.argmax()
        S[y, x] = a[y, x, p == P[y, x], 0].mean() / 255
    return P, S


def shift(m, dy, dx):
    p = np.pad(m, 1)
    return p[1 - dy:p.shape[0] - 1 - dy, 1 - dx:p.shape[1] - 1 - dx]


def near(m, diag=False):
    r = m.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if diag or dy == 0 or dx == 0:
                r |= shift(m, dy, dx)
    return r


def glow(src, r):
    """Odległość do zielonych komórek → 3 stopnie poświaty."""
    ys, xs = np.where(src)
    g = np.full(src.shape, 99.)
    if len(ys):
        Y, X = np.mgrid[:src.shape[0], :src.shape[1]]
        g = np.sqrt(((Y[..., None] - ys) ** 2 + (X[..., None] - xs) ** 2).min(-1))
    return np.select([g <= r * .4, g <= r * .7, g <= r], [3, 2, 1], 0)


def put(P, S, f, back):
    h, w = P.shape
    c, al = np.zeros((h, w, 3)), np.zeros((h, w))
    on = P > 0
    for p, ramp in RAMP.items():
        m = P == p
        lv = np.clip((S[m] * len(ramp)).astype(int), 0, len(ramp) - 1)
        c[m] = np.array(ramp)[lv]
    rune = P == 4
    c[rune] = RUNE[PULSE[f]] if not back else mix("grace-dark", "grace", PULSE[f] / 3)
    c[P == 8] = TOK["void"]
    # zielony odblask na żelazie przy runie
    lit = near(rune) & on & ~rune
    c[lit] = c[lit] * .68 + TOK["grace-dark"] * .32
    # kontur wewnętrzny między klamrą a obręczą
    edge = (P == 3) & (shift((P == 1) | (P == 2), 0, 1) | shift((P == 1) | (P == 2), 0, -1))
    c[edge] = IRON[0]
    al[on] = 255
    out = near(on) & ~on
    c[out], al[out] = TOK["void-deep"], 255
    g = glow(rune, 5)
    air = (al == 0) & (g > 0)
    c[air] = TOK["grace-dark"]
    al[air] = np.array([0, 34, 64, 100])[g[air]] * (1 + .25 * (PULSE[f] - 1))
    return np.dstack([c, al])


def soul(P, S, f):
    h, w = P.shape
    rng = np.random.default_rng(7)
    noise = rng.random((h, w))
    Y, X = np.mgrid[:h, :w]
    on = P > 0
    ys = np.where(on)[0]
    top, bot = ys.min(), ys.max()
    u = (Y - top) / max(1, bot - top)      # 0 głowa, 1 koniec ogona
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[Y % 4, X % 4] / 16
    gone = on & (P != 8) & (bayer < (u - .62) * 1.7 + max(0, f - 5) * .22)
    on &= ~gone
    a = put(np.where(on & (P != 8), 7, np.where(on, 8, 0)), S, f, False)
    c, al = a[..., :3], a[..., 3]
    line = (al > 0) & ~on                  # kontur ciemnozielony, tylko przy zwartej części
    c[line] = mix("grace-dark", "void-deep", .75)
    al[line & (u > .6)] = 0
    al[on] = np.where(P[on] == 8, 255, 255 - 70 * np.clip(u[on], 0, 1))
    g = glow(on, 6)
    air = (al == 0) & (g > 0)
    c[air] = TOK["grace-dark"]
    al[air] = np.array([0, 20, 42, 70])[g[air]] * (1 - .09 * f)
    # smugi ciągu i iskry nad głową i za ogonem
    for i in range(9):
        x = int(w / 2 + (i - 4) * 3.7 + rng.integers(-1, 2))
        y = int((rng.integers(0, h) - f * h / 8 * (1 + i % 2)) % h)
        ln = 2 + (i * 5) % 5
        for k in range(ln):
            if y + k < h and al[y + k, x] < 120 and abs(x - w / 2) < 17:
                c[y + k, x] = RUNE[1 if k < 2 else 0]
                al[y + k, x] = 200 - 30 * k
    if f < 3:                              # rozbłysk u podstawy: dusza odrywa się od ciała
        e = ((X - w / 2 + .5) / (15 - 3 * f)) ** 2 + ((Y - (h - 4)) / 3.2) ** 2
        m = (e < 1) & (al < 120) & ((e < .5) | (bayer > .4))
        c[m], al[m] = RUNE[2 - f if f < 2 else 0], 170 - 45 * f
    return a


def big(a):
    return np.clip(np.rint(a), 0, 255).astype(np.uint8).repeat(PX, 0).repeat(PX, 1)


def main():
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    sh = {n: [big(put(*cells(raw / f"{n}_{f}.png"), f, n == "back")) for f in range(N)] for n in ("front", "back")}
    sh["soul"] = [big(soul(*cells(raw / f"soul_{f}.png"), f)) for f in range(N)]
    for n, name in (("front", "fx_cage_hold_front"), ("back", "fx_cage_hold_back"), ("soul", "fx_soul_pull")):
        Image.fromarray(np.hstack(sh[n])).save(OUT / f"{name}.png")
    if len(sys.argv) > 3:
        preview(sh, Path(sys.argv[2]), Image.open(sys.argv[3]).convert("RGBA"))


def preview(sh, d, shot):
    im = {n: [Image.fromarray(x) for x in v] for n, v in sh.items()}
    fi = []
    for n in ("fiend_demon_1", "fiend_imp_2"):
        s = Image.open(ROOT / f"assets/sprites/v3/cellar/fiends/{n}.png").convert("RGBA")
        s = s.crop(s.getbbox())
        fi.append(s.resize((round(s.width * 108 / s.height), 108), Image.LANCZOS))
    floor = shot.crop((560, 610, 560 + 640, 610 + 170))
    def comp(bg, x, y, f, who):
        s = fi[who]
        bg.alpha_composite(im["back"][f], (x, y))
        bg.alpha_composite(s, (x + 64 - s.width // 2, y + 138 - s.height))
        bg.alpha_composite(im["front"][f], (x, y))
    void = lambda w, h: Image.new("RGBA", (w, h), (27, 26, 29, 255))
    pv = void(1920, 1600)
    for r, n in enumerate(("front", "back")):
        for f in range(8):
            pv.alpha_composite(im[n][f], (f * 128, r * 165))
    for f in range(8):
        pv.alpha_composite(im["soul"][f], (1050 + f * 100, 10))
    pv.paste(floor, (1050, 150))
    for i, (f, w) in enumerate(((0, 0), (2, 1), (4, 0), (6, 1))):
        comp(pv, 1070 + i * 150, 155, f, w)
    t = floor.copy()
    for i, (f, w) in enumerate(((0, 0), (4, 1))):
        comp(t, i * 128, 5, f, w)
    for i, f in enumerate((1, 3, 5)):
        t.alpha_composite(im["soul"][f], (270 + i * 100, 30))
    pv.paste(t.resize((1920, 510), Image.NEAREST), (0, 340))
    v = void(640, 160)
    for i in range(5):
        v.alpha_composite(im["front"][i], (i * 128, 0))
    pv.paste(v.resize((1920, 480), Image.NEAREST), (0, 860))
    pv.convert("RGB").crop((0, 0, 1920, 1345)).save(d / "podglad.png")
    gif = []
    for k in range(16):
        g = floor.copy().crop((0, 0, 440, 170))
        comp(g, 20, 5, k % 8, 0); comp(g, 160, 5, k % 8, 1)
        g.alpha_composite(im["soul"][k % 8], (320, 30))
        gif.append(g.convert("RGB").resize((1320, 510), Image.NEAREST))
    gif[0].save(d / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)


main()
