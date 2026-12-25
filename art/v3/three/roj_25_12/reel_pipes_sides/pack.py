#!/usr/bin/env python3
"""python3 pack.py <raw> – rendery -> komórki 2 px w tokenach -> assets/sprites/v3/roj/reel_pipes_sides_{battle,calm,in,loop}.png"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[5]
OUT, S, W, H = ROOT / "assets/sprites/v3/roj", 4, 519, 1080
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#" and len(v) == 7}


def mix(n, a, b, t):
    C[n] = (C[a] * (1 - t) + C[b] * t).round()


mix("ash-mid", "panel", "ash-light", .5), mix("st1", "ash-light", "bone", .2), mix("st2", "ash-light", "bone", .42), mix("red-mid", "scab", "blood", .5)
mix("gl0", "void", "grace-dark", .25), mix("gl1", "grace-dark", "grace", .35), mix("fume", "ash-light", "bone", .55)
RAMP = {1: ["void", "void-2", "wall-seam", "panel", "ash-mid", "ash-light", "st1", "st2"],
        2: ["void", "void-2", "panel", "ash-mid", "ash-light", "ash-light", "st1", "st2"],
        3: ["void", "void-2", "wall-seam", "panel", "panel", "ash-mid", "ash-light", "st1"],
        4: ["scab-deep", "scab-dark", "scab", "red-mid", "blood", "blood", "blood", "alarm"],
        5: ["void"], 6: ["flesh"], 7: ["void-2", "wall-seam", "panel", "ash-light", "st1", "st2"]}
yy, xx = np.mgrid[0:540, 0:260]
rng = np.random.default_rng(5)
NOISE = np.kron(rng.random((180, 87)), np.ones((3, 3)))[:540, :260] - .5
# (ciśnienie, poziom w szkle, siła pary) dla klatek wejścia
IN = [(0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (.1, .15, 0), (.45, .4, .5), (.95, .6, 1), (.8, .62, .8)]
LOOP_P = [.8, .84, .79, .86, .81, .77]


def sh(a, dx, dy):
    return np.roll(a, (dy, dx), (0, 1))


def half(m):
    """Maska px -> komórki (choć jeden px chroniony = komórka chroniona)."""
    m = np.pad(m, ((0, 0), (0, 1)))
    return m.reshape(540, 2, 260, 2).any((1, 3))


def stone():
    """Co stoi PRZED rurami: krąg, łuk, świece z płomieniami, półki, licznik, gniazdo wajchy, menu, pieczęcie, tabliczka."""
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    circ = lambda x, y, r: d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    circ(259, 405, 252), circ(259, 168, 158), circ(486, 33, 22)
    d.polygon([(259, 1), (290, 32), (259, 64), (228, 32)], fill=255)
    for r in ((10, 199, 105, 219), (411, 199, 510, 219), (2, 664, 83, 684), (434, 664, 517, 684), (100, 672, 420, 806), (106, 986, 410, 1033), (36, 836, 484, 962)):
        d.rectangle(r, fill=255)
    d.polygon([(168, 598), (351, 598), (366, 612), (366, 662), (351, 676), (168, 676), (153, 662), (153, 612)], fill=255)
    d.polygon([(421, 492), (446, 492), (478, 500), (482, 522), (500, 526), (500, 556), (484, 560), (480, 580), (447, 598), (421, 598)], fill=255)
    m = np.asarray(im) > 0
    # świece i pieczęcie: po barwie z ramy, z obrysem 2 px
    f = np.asarray(Image.open(ROOT / "assets/ui/side_panel/battle/frame.png").convert("RGB")).astype(int)
    warm = np.zeros((H, W), bool)
    warm[:812] = (f[..., 0] - f[..., 1] > 22) & (f[..., 0] > 95)
    zone = np.zeros_like(warm)
    for x0, y0, x1, y1 in ((17, 122, 94, 202), (424, 122, 500, 202), (4, 606, 76, 668), (442, 610, 514, 668), (23, 690, 70, 808), (450, 690, 498, 808)):
        zone[y0:y1, x0:x1] = True
    c = np.asarray(Image.fromarray(((warm & zone) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(5))) > 0
    # płomienie: suma klatek nad dolnymi świecami, za którymi idą piony (górne stoją obok rur)
    fl = np.asarray(Image.open(ROOT / "assets/ui/side_panel/battle/flame.png").convert("RGBA"))[..., 3].reshape(18, 7, 16)[:, :4].max(1) > 0
    for x, y in ((9, 594), (495, 597)):
        c[y:y + 18, x:x + 16] |= fl
    return half(m), half(c)


STONE, CANDLE = stone()
MASK = STONE | CANDLE


def cells(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(540, S, 260, S, 4).swapaxes(1, 2).reshape(540, 260, S * S, 4)


def gauge(out, p):
    """Wskazówka i podziałka na tarczy (środek 500,262 px), łuk -120..120 stopni od góry."""
    cx, cy = 250, 131
    im = Image.fromarray(out.astype(np.uint8))
    d = ImageDraw.Draw(im)
    for k in range(7):
        a = np.radians(-120 + 40 * k)
        d.point((round(cx + np.sin(a) * 5.4), round(cy - np.cos(a) * 5.4)), fill=tuple(int(v) for v in C["blood" if k > 4 else "void-2"]))
    a = np.radians(-120 + 240 * p)
    d.line((round(cx - np.sin(a) * 2), round(cy + np.cos(a) * 2), round(cx + np.sin(a) * 5), round(cy - np.cos(a) * 5)), fill=tuple(int(v) for v in C["void-deep"]))
    d.point((cx, cy), fill=tuple(int(v) for v in C["blood"]))
    return np.asarray(im).astype(float)


def steam(i, force):
    """Para z dwóch złączy (lewe górne kolano, prawe dolne kolano); i/6 obiegu = pętla. Krycie i ton."""
    dens, li = np.zeros((540, 260)), np.zeros((540, 260))
    if force:
        r = np.random.default_rng(3)
        for x, y, dx in ((44, 20, -1.3), (247, 511, -.75)):
            for k in range(3):
                u, big = ((2 * k + i) % 6 + .5) / 6, (1, .72, .86)[k]
                for s in range(3):  # kłąb = trzy zlepione kule
                    rad = (1.6 + 5.2 * u) * big * (.6 + .5 * force) * (1, .8, .65)[s]
                    px = x + dx * 13 * u ** .8 + (0, -.75, .8)[s] * rad + 1.5 * np.sin(u * 5)
                    py = y - 34 * u ** 1.2 * force + (0, -.35, .4)[s] * rad
                    e = 1 - np.hypot(xx - px, yy - py) / rad
                    a = np.clip(e * 2.2, 0, 1) * (1 - u) ** .6
                    li = np.where(a > dens, np.clip(.55 - ((xx - px) + (yy - py)) / rad * .4, 0, .99), li)
                    dens = np.maximum(dens, a)
    return np.select([dens > .5, dens > .28, dens > .12], [.5, .3, .14], 0), li


def frame(raw, i, p, lvl, force, tick):
    a, l = cells(raw / f"{i}_id.png"), cells(raw / f"{i}_lit.png")
    q = (a[..., 0] * 256 + a[..., 1]).astype(int)
    best, cnt = np.zeros((540, 260), int), np.zeros((540, 260))
    for k in range(S * S):
        c = (q == q[..., k:k + 1]).sum(2)
        m = c > cnt
        best[m], cnt[m] = q[..., k][m], c[m]
    w = q == best[..., None]
    n = w.sum(2)
    z, lit = (a[..., 2] * w).sum(2) / n / 255 * 80, (l[..., 0] * w).sum(2) / n / 255
    mat = (best // 256) % 32
    on = mat > 0
    out = np.zeros((540, 260, 3))
    for m, ramp in RAMP.items():
        t = np.clip(lit * 1.02 + NOISE * (.09 if m < 4 else 0), 0, .999)
        out[mat == m] = np.array([C[n] for n in ramp])[(t * len(ramp)).astype(int)][mat == m]
    # szkło: ciecz od dołu do poziomu, wyżej ciemne wnętrze; wąski blik
    g = mat == 5
    if g.any():
        gy = yy - yy[g].min()
        n = gy[g].max() + 1
        top = n * (1 - lvl)
        liq = g & (gy >= top)
        out[g] = C["gl0"]
        out[liq] = C["grace-dark"]
        out[liq & (gy < top + 1)] = C["gl1"]
        out[liq & (gy >= n - 2)] = C["gl0"] * .5 + C["grace-dark"] * .5
        out[g & (gy == 1) & (xx % 16 > 3) & (xx % 16 < 13)] = C["st1"]
        if lvl > .5:
            for bx, by in ((112, 5), (118, 6), (127, 5), (131, 6), (141, 6), (149, 5)):
                out[(xx == bx) & (gy == by) & g] = C["grace"]
    # rdza pod kołnierzami
    rust = np.isin(mat, (1, 3)) & np.isin(sh(mat, 0, 1), (2, 3)) & (sh(best, 0, 1) != best) & (NOISE > .2)
    out[rust] = C["flesh-dark"] * .75
    line = np.zeros((540, 260), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        line |= on & sh(on, dx, dy) & (sh(best, dx, dy) != best) & ~((mat == 4) & (sh(mat, dx, dy) == 7)) & (sh(z, dx, dy) - z > 1.1)
    out[line & (mat != 6)] = C["void"]
    if (mat == 6).any():
        out = gauge(out, p)
    # cień kamienia (krąg, łuk, półki) na rurach
    near = sh(STONE, 1, 2) | sh(STONE, 1, 1) | sh(STONE, 2, 3)
    out[on & near & ~STONE] *= .5
    edge = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        edge |= sh(on, dx, dy)
    edge &= ~on
    edge[0] = edge[-1] = False
    out[edge] = C["void-deep"]
    al = (on | edge).astype(float)
    # cień rzucony na mur: w prawo w dół, brzeg w szachownicę
    core, far = sh(on, 1, 2) | sh(on, 2, 3), sh(on, 3, 4) | sh(on, 3, 5)
    core[:4], far[:6] = False, False
    core[:, :3], far[:, :4] = False, False
    free = al == 0
    out[free & (core | far)] = C["void-deep"]
    al[free & far & ((xx + yy) % 2 == 0)] = .5
    al[free & core] = .62
    k, li = steam(tick, force)
    tone = np.array([C["ash-light"], C["st2"], C["fume"]])[(li * 3).astype(int)]
    na = k + al * (1 - k)
    out = (tone * k[..., None] + out * (al * (1 - k))[..., None]) / np.maximum(na, 1e-6)[..., None]
    na[MASK] = 0
    rgba = np.dstack([out.round().clip(0, 255), (na * 255).round()]).astype(np.uint8)
    rgba[na == 0] = 0
    return Image.fromarray(rgba).resize((520, 1080), Image.NEAREST).crop((0, 0, W, H))


def main():
    raw = Path(sys.argv[1])
    fin = [frame(raw, i, *IN[i], max(0, i - 7)) for i in range(8)]
    loop = [fin[7]] + [frame(raw, 7 + i, LOOP_P[i], .62, .8, i) for i in range(1, 6)]
    for n, fr in (("in", fin), ("loop", loop)):
        st = Image.new("RGBA", (W * len(fr), H))
        for i, f in enumerate(fr):
            st.paste(f, (W * i, 0))
        st.save(OUT / f"reel_pipes_sides_{n}.png", optimize=True)
    fin[7].save(OUT / "reel_pipes_sides_battle.png", optimize=True)
    Image.new("RGBA", (W, H)).save(OUT / "reel_pipes_sides_calm.png", optimize=True)


if __name__ == "__main__":
    main()
