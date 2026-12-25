#!/usr/bin/env python3
"""python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_fear_condenser{,_idle,_work}.png

Siatka 120×120 (piksel ×2), w grze 120 px, czyli komórka = piksel ekranu. Dwie warstwy z rendera: nieruchoma rama
i kryształy, które pack.py przesuwa o całe komórki. Żar, iskry, tarcza manometru i znak rodziny są dokładane tutaj.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
ID = "trap_v2_fear_condenser"
T = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
N, S = 120, 8
yy, xx = np.mgrid[0:N, 0:N]


def mix(a, b, k):
    return T[a] * (1 - k) + T[b] * k


IRON = [T["void-deep"], T["iron-shadow"], T["void-2"], T["panel"], mix("panel", "ash-light", .7), mix("ash-light", "flesh-dark", .35), mix("ash-light", "flesh", .55)]
STONE = [T["void-deep"], T["void"], T["void-2"], T["wall-seam"], T["panel"], mix("panel", "ash-light", .55), T["ash-light"]]
CRYST = [T["void-2"], T["wall-seam"], T["panel"], T["ash-light"], mix("ash-light", "flesh-dark", .55), T["flesh-dark"], T["bone-shade"]]
COPP = [T["scab-deep"], T["scab-dark"], mix("scab-dark", "gold-dark", .5), T["gold-dark"], mix("gold-dark", "gold", .4), T["gold"], mix("gold", "bone", .35)]
ENAM = [T["scab-dark"], T["scab"], T["scab"], mix("scab", "blood", .55), T["blood"], mix("blood", "alarm", .35), mix("blood", "alarm", .7)]
DARK = [T["void-deep"]] * 4 + [T["iron-shadow"]] * 3
RAMP = {1: IRON, 2: STONE, 3: CRYST, 4: COPP, 7: DARK, 8: DARK, 9: ENAM, 10: [T["bone-shade"]] * 7}
CUT = np.array([.13, .25, .38, .52, .67, .84])


def noise(seed, cell):
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2))
    return np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize(((N // cell + 2) * cell,) * 2, Image.BICUBIC))[:N, :N] / 255. - .5


def sh(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def cells(raw, layer):
    b = {k: np.asarray(Image.open(raw / f"{layer}_{k}.png").convert("RGBA")).astype(int).reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)
         for k in ("id", "key", "hot", "arc")}
    o = {k: np.zeros((N, N), int) for k in ("part", "mat", "face")} | {k: np.zeros((N, N)) for k in ("key", "hot", "arc")}
    for y in range(N):
        for x in range(N):
            i = np.where(b["id"][y, x, :, 3] > 128, b["id"][y, x, :, 0], 0)
            if (i > 0).mean() < .45:
                continue
            v, c = np.unique(i[i > 0], return_counts=True)
            m = i == v[c.argmax()]
            o["part"][y, x], o["mat"][y, x] = v[c.argmax()], b["id"][y, x, m, 1][0]
            f, k = np.unique(b["id"][y, x, m, 2], return_counts=True)
            o["face"][y, x] = f[k.argmax()]
            for n in ("key", "hot", "arc"):
                o[n][y, x] = b[n][y, x, m, 0].mean() / 255
    o["big"], o["mid"], o["fine"] = noise(1, 9), noise(2, 4), noise(3, 2)
    o["cr"] = np.full((N, N), layer == "cryst")
    return o


def compose(base, cryst, off):
    """Kryształy zsunięte ku sobie o `off` komórek (szum i światło jadą razem z nimi)."""
    o = {k: v.copy() for k, v in base.items()}
    for side, dx in ((xx < 60, off), (xx >= 60, -off)):
        m = sh((cryst["part"] > 0) & side, dx, 0, False)
        for k in o:
            o[k][m] = sh(cryst[k], dx, 0)[m]
    return o


def path(*pts):
    m = np.zeros((N, N), bool)
    for a, b in zip(pts[:-1], pts[1:]):
        for k in np.linspace(0, 1, 40):
            x, y = np.round(np.array(a) * (1 - k) + np.array(b) * k).astype(int)
            if 0 <= x < N and 0 <= y < N:
                m[y, x] = True
    return m


def fat(m):
    return m | sh(m, 1, 0) | sh(m, 0, 1) | sh(m, 1, 1)


def grow(m, cross=True):
    o = m | sh(m, 1, 0) | sh(m, -1, 0) | sh(m, 0, 1) | sh(m, 0, -1)
    return o if cross else o | sh(o, 1, 0) & sh(o, 0, 1) | sh(sh(m, 1, 0), 0, 1) | sh(sh(m, -1, 0), 0, 1) | sh(sh(m, 1, 0), 0, -1) | sh(sh(m, -1, 0), 0, -1)


def mirror(*pts):
    return tuple((119 - x, y) for x, y in pts)


REST = dict(fear=20, off=0, needle=-62, heat=0, flash=0, flame=1, ph=0, lick=0, coil=None, ball=0, wire=0, pre=0, bolt=0, smoke=0, breath=0)


def zap(rgba, m, thick=True, halo2=False):
    """Prąd: rdzeń `bone`, obwódka `volt`, na zewnątrz `volt-dark`."""
    core = fat(m) if thick else m
    v = grow(core)
    if halo2:
        rgba[grow(v, False)] = (*T["volt-dark"], 255)
    rgba[v] = (*T["volt"], 255)
    rgba[core] = (*T["bone"], 255)


BOLT = ("...####", "..####.", ".####..", "#######", "..####.", "..###..", ".###...", ".#.....")


def draw(base, cryst, p):
    p = {**REST, **p}
    o = compose(base, cryst, p["off"])
    part, mat, face, key, big, mid, fine = (o[k] for k in ("part", "mat", "face", "key", "big", "mid", "fine"))
    on = part > 0
    st = np.isin(mat, (1, 2))
    lv = np.digitize(np.where(st, key + big * .08 + mid * .08, key), CUT)
    lv = np.where((mat == 2) & (fine > .36), lv - 1, lv)
    lit, dark = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        lit |= sh(part, dx, dy) != part
        dark |= sh(part, -dx, -dy) != part
    lv = np.where(lit & np.isin(mat, (1, 2, 4, 9)) & (key > .3), lv + 1, lv)
    lv = np.where(dark & np.isin(mat, (1, 2, 9)), lv - 1, lv)
    lv = np.clip(lv, 0, 6)
    c = np.zeros((N, N, 3))
    for m, ramp in RAMP.items():
        k = mat == m
        c[k] = np.array(ramp)[lv[k]]
    cr = mat == 3

    # odbity żar na żelazie (stały: oddech żaru pokazują płomienie, nie rama)
    h = o["hot"] * np.select([cr, mat == 1, mat == 4, (mat == 2) & (yy < 96)], [0, .55, .3, .4], 0) + mid * .04
    q = np.digitize(h, [.16, .3, .46])
    for i, (tone, k) in enumerate(((T["scab-dark"], .4), (T["scab"], .5), (mix("scab", "blood", .6), .55)), 1):
        c[(q == i) & on] = c[(q == i) & on] * (1 - k) + tone * k

    # strach w kryształach: równy poziom czerwieni z jasną krawędzią
    if cr.any():
        d = yy[cr].max() - yy + np.where(xx < 60, 0, -1)
        fill = cr & (d < p["fear"])
        shade = np.where(lv >= 5, 2, np.where(lv >= 3, 1, 0))
        red = np.array([T["scab"], T["blood"], mix("blood", "alarm", .6)]) if p["fear"] < 44 else np.array([T["blood"], T["alarm"], mix("alarm", "bone-shade", .3)])
        c[fill] = red[shade[fill]]
        c[fill & (d >= p["fear"] - 2)] = T["alarm"]
        edge = cr & (sh(mat, 1, 0) == 3) & (sh(part, 1, 0) == part) & (sh(face, 1, 0) != face)
        c[edge] = c[edge] * .5 + T["bone"] * .5
    if p["flash"]:                                              # błysk prądu na ramie: tylko kolor, kontur bez zmian
        q = np.digitize(o["arc"] * p["flash"], [.3, .6])
        for i, k in ((1, .16), (2, .32)):
            s = (q == i) & on & np.isin(mat, (1, 3, 4, 9))
            c[s] = c[s] * (1 - k) + T["volt"] * k
    en = mat == 9                                               # emalia: jasny brzeg z góry i z lewej, ciemny dół
    c[en & ~sh(en, 0, -2)] = T["scab"]
    c[en & (~sh(en, 0, 2) | ~sh(en, 2, 0))] = mix("alarm", "bone-shade", .2)
    ln = np.zeros_like(on)
    for dx, dy in ((0, -1), (-1, 0)):
        n = sh(part, dx, dy)
        ln |= on & (n > 0) & (n != part) & ~np.isin(mat, (7, 10))
    c[ln] = T["void-deep"]

    # żar: trzy strefy
    em = mat == 7
    e = 1 - np.abs(xx - 59.5) / 20 + noise(5, 3) * .5 + p["heat"]
    c[em] = np.array([T["blood"], T["alarm"], mix("alarm", "bone-shade", .5)])[np.digitize(e, [.25, .95])[em]]

    # tarcza manometru: czerwone pole i gruba wskazówka
    dial = (mat == 10)
    cx, cy = 59.5, (yy[dial].min() + yy[dial].max()) / 2
    r, a = np.hypot(xx - cx, yy - cy), np.degrees(np.arctan2(xx - cx, cy - yy))
    c[dial & (yy - cy > 5)] = T["flesh"]
    c[dial & (r > 5.2) & (a > 18) & (a < 105)] = T["blood" if not p["flash"] else "alarm"]
    for t in (-90, -45, 0):
        c[dial & (r > 6.6) & (np.abs(a - t) < 9)] = T["flesh-dark"]
    t = np.radians(p["needle"])
    u, w = (xx - cx) * np.sin(t) - (yy - cy) * np.cos(t), (xx - cx) * np.cos(t) + (yy - cy) * np.sin(t)
    c[dial & (u > -2.4) & (u < 7.4) & (np.abs(w) < np.where(u < 4.5, 1.1, .75))] = T["void"]
    c[dial & (r < 1.8)] = T["void"]

    # znak rodziny na czerwonej tabliczce
    pl = (mat == 9) & (yy > 90)
    px, py = 56, (yy[pl].min() + yy[pl].max() + 1) // 2 - len(BOLT) // 2
    for j, row in enumerate(BOLT):
        for i, ch in enumerate(row):
            if ch == "#":
                c[py + j, px + i] = T["bone"]

    ring = grow(on, False) & ~on
    c[ring] = T["void-deep"]
    rgba = np.dstack([c, np.where(on | ring, 255, 0).astype(float)])
    free = ~(on | ring)

    def glow(cx, cy, rx, ry, steps):
        d = np.hypot((xx - cx) / rx, (yy - cy) / ry)
        for lim, tone, al in steps:
            rgba[free & (d < lim)] = (*T[tone], al)

    ey = yy[em].min()
    k = 1 + p["breath"] * .08 + p["heat"] * .5
    glow(59.5, ey, 20 * k, 13 * k, ((1, "scab", 60), (.7, "scab", 120)))
    for i, (x, hgt) in enumerate(((47, 5), (55, 8), (62, 10), (69, 6))):      # języki żaru, 3 komórki u podstawy
        hgt = max(3, int(round(hgt * p["flame"] * (1 + p["lick"] * (np.sin(p["ph"] + i * 2.2) - np.sin(i * 2.2))))))
        for j in range(hgt):
            w = 3 if j < hgt * .4 else 2 if j < hgt * .75 else 1
            for u in range(w):
                rgba[ey - j, x + u + (1 if w == 1 else 0)] = (*(T["alarm"] if j < hgt * .55 else T["blood"]), 255)

    # prąd
    if p["coil"] is not None:                                   # gruba obręcz iskry pnie się po zwojach
        y = p["coil"]
        for f in (tuple, lambda q: mirror(*q)):
            zap(rgba, path(*f([(12, y + 1), (16, y - 1), (20, y + 2), (24, y - 1), (28, y)])), False)
    if p["ball"]:
        rays = ([(13, 58), (9, 54)], [(14, 63), (8, 65)]) if p["ball"] == 1 else ([(13, 57), (9, 53), (9, 49), (5, 45)], [(13, 63), (8, 62), (6, 66), (2, 67)])
        for q in rays:
            zap(rgba, path(*q), False)
            zap(rgba, path(*mirror(*q)), False)
    if p["wire"]:                                               # iskra biegnie przewodem do głowicy
        w = (mat == 4) & (yy < 56) & (np.abs(xx - 59.5) > 28)
        s = w & ((yy > 40) if p["wire"] == 1 else (yy <= 42))
        rgba[grow(s) & (free | ring)] = (*T["volt"], 255)
        rgba[s] = (*T["volt"], 255)
        rgba[s & (noise(7, 2) > -.12)] = (*T["bone"], 255)
    tip = yy[cr].max()
    if p["pre"]:                                                # styk kryształów: iskra w środku
        for q in ([(57, 47), (62, 44)], [(57, 56), (62, 59)], [(54, tip), (58, tip + 4)], [(65, tip), (61, tip + 4)]):
            zap(rgba, path(*q), False)
    if p["bolt"] == 1:
        glow(59.5, 58, 17, 32, ((1, "volt-dark", 90), (.7, "volt-dark", 170)))
        side = path((44, 40), (40, 36)) | path((75, 64), (81, 68)) | path((44, 64), (39, 70)) | path((76, 40), (80, 35))
        zap(rgba, side, False)
        main = path((44, 42), (54, 50), (50, 57), (62, 52), (58, 62), (69, 57), (76, 66))
        drop = path((58, 62), (55, 70), (62, 76), (56, 83), (59, ey))
        zap(rgba, main | drop, True, True)
        d = np.hypot(xx - 59.5, (yy - ey) * 1.8)
        for lim, tone in ((13, "volt-dark"), (10, "volt"), (6.5, "bone")):
            rgba[(d + noise(31, 2) * 5 < lim) & (yy <= ey + 2)] = (*T[tone], 255)
        for q in ([(45, ey - 5), (41, ey - 9)], [(74, ey - 5), (78, ey - 9)]):
            zap(rgba, path(*q), False)
    if p["bolt"] == 2:                                          # dopalające się strzępy
        for q in ([(50, 50), (54, 54)], [(66, 60), (70, 57)], [(57, 72), (60, 77)], [(48, ey - 3), (52, ey - 6)], [(68, ey - 6), (72, ey - 3)]):
            m = path(*q)
            rgba[fat(m)] = (*T["volt-dark"], 255)
            rgba[m] = (*T["volt"], 255)
    if p["smoke"]:                                              # dym: pełne kłęby znad słupów, w wolnym miejscu kadru
        n = noise(21, 4)
        up = (0, 0, 2)[p["smoke"]]
        for sx in (-1, 1):
            for dx, dy, rr in ((0, 0, 3.8), (3, -4, 3.0), (1, -7, 1.6)):
                rr *= (0, 1, .85)[p["smoke"]]
                d = np.hypot(xx - (59.5 + sx * (27 + dx + up * .3)), yy - (12 - up + dy)) + n * 2
                rgba[free & (d < rr + 1)] = (*T["ash-light"], 120)
                rgba[free & (d < rr - .6)] = (*T["flesh-dark"], 190)
    return Image.fromarray(np.clip(rgba, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST), o


TAU = 2 * np.pi
W6 = (0, 1, 2, 3, 2, 1)
IDLE = [dict(ph=TAU * f / 6, lick=.22, fear=20 + W6[f], off=(0, 0, 1, 1, 1, 0)[f], needle=-62 + 7 * W6[f], breath=W6[f] / 2,
             ball=(0, 0, 0, 1, 0, 0)[f]) for f in range(6)]
HIT = 5
WORK = [dict(),
        dict(fear=25, off=0, needle=-35, flame=1.1, coil=89),
        dict(fear=31, off=1, needle=-5, flame=1.2, coil=78, heat=.1),
        dict(fear=38, off=2, needle=30, flame=1.35, coil=68, ball=1, wire=1, heat=.2),
        dict(fear=60, off=3, needle=65, flame=1.5, wire=2, pre=1, heat=.3),
        dict(fear=60, off=-1, needle=92, flame=1.7, flash=1, bolt=1, ball=2, heat=.7),
        dict(fear=26, off=0, needle=40, flame=1.3, flash=.45, bolt=2, smoke=1, heat=.3),
        dict(fear=12, off=0, needle=-40, flame=1.05, smoke=2)]
for f, w in enumerate(WORK):
    w.update(ph=TAU * f / 8, lick=.18)


def sheet(st):
    im = Image.new("RGBA", (240 * len(st), 240))
    for f, i in enumerate(st):
        im.paste(i, (240 * f, 0))
    return im


def half(im):
    return im.resize((120, 120), Image.NEAREST)


def preview(idle, work, to):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA")
    floor = shot.crop((560, 925, 1260, 1075))
    v1 = Image.open(OUT / "trap_fear_condenser.png").convert("RGBA")
    v1w = Image.open(OUT / "anim_trap_fear_condenser_work_volt.png").convert("RGBA").crop((1200, 0, 1440, 240))
    out = Image.new("RGBA", (1920, 260 + 480 + 480 + 160), "#1b1a1d")
    big = floor.resize((1213, 260), Image.NEAREST)
    out.paste(big, (0, 0)); out.paste(big, (1100, 0))
    for i, im in enumerate((v1, idle[0], v1w, work[HIT])):      # v1 | v2 | v1 uderzenie | v2 uderzenie
        out.alpha_composite(im, (10 + i * 250, 12))
        out.alpha_composite(half(im), (1040 + i * 135, 100))
    out.alpha_composite(sheet(idle), (0, 270)); out.alpha_composite(sheet(work), (0, 510))
    a = [np.asarray(i).astype(int) for i in idle + work]
    for f, x in enumerate(a):
        m = np.zeros((240, 240, 4), np.uint8)
        m[a[0][..., 3] > 0] = (58, 56, 62, 255)
        m[(x != a[0]).any(-1)] = (255, 210, 60, 255)
        out.alpha_composite(half(Image.fromarray(m)), (f * 125, 755))
    strip = Image.new("RGBA", (640, 150)); strip.paste(floor, (0, 0))
    for i, im in enumerate((v1, idle[0], v1w, work[HIT])):
        strip.alpha_composite(half(im), (10 + i * 150, 15))
    out.paste(strip.resize((1920, 450), Image.NEAREST), (0, 900))
    out.convert("RGB").save(Path(to) / "podglad.png")
    fr = []
    for f in range(24):
        bg = floor.resize((1400, 300), Image.NEAREST).crop((0, 0, 820, 280)).convert("RGBA")
        bg.alpha_composite(idle[f % 6], (10, 20)); bg.alpha_composite(work[f % 8], (260, 20))
        bg.alpha_composite(half(idle[f % 6]), (520, 140)); bg.alpha_composite(half(work[f % 8]), (660, 140))
        fr.append(bg.convert("RGB").quantize(128, dither=0))
    fr[0].save(Path(to) / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    base, cryst = cells(raw, "base"), cells(raw, "cryst")
    drop = N - 1 - (np.where((base["part"] > 0).any(1))[0].max() + 1)     # stopa + kontur w ostatnim wierszu, jak v1
    for o in (base, cryst):
        for k in ("part", "mat", "face", "key", "hot", "arc"):
            o[k] = sh(o[k], 0, drop)
    rest, _ = draw(base, cryst, REST)
    idle, work = ([draw(base, cryst, p) for p in seq] for seq in (IDLE, WORK))
    ims = [[i for i, _ in s] for s in (idle, work)]
    rest.save(OUT / f"{ID}.png", optimize=True)
    for n, s in zip(("idle", "work"), ims):
        sheet(s).save(OUT / f"{ID}_{n}.png", optimize=True)
        a = [np.asarray(i)[::2, ::2].astype(int) for i in s]
        # rama = żelazo, kamień, emalia, miedź poza zasięgiem kryształów (z konturem); prąd i błysk to osobna sprawa
        reach = np.zeros((N, N), bool)
        for off in range(-1, 4):
            reach |= grow(compose(base, cryst, off)["cr"] & (compose(base, cryst, off)["part"] > 0), False)
        fixed = np.isin(base["mat"], (1, 2, 4, 8, 9)) & ~reach
        print(n, "kl.0 == spoczynek:", bool((a[0] == np.asarray(rest)[::2, ::2]).all()), "| rama zmieniona:",
              [int(((x != a[0]).any(-1) & fixed).sum()) for x in a], "z", int(fixed.sum()), "| wszystko:", [int((x != a[0]).any(-1).sum()) for x in a])
        quiet = dict(coil=None, ball=0, wire=0, pre=0, bolt=0, smoke=0, flash=0, flame=0)
        b = [np.asarray(draw(base, cryst, {**p, **quiet})[0])[::2, ::2].astype(int) for p in (IDLE if n == "idle" else WORK)]
        print("   rama bez prądu, płomieni i błysku:", [int(((x != b[0]).any(-1) & fixed).sum()) for x in b])
        print("   przy krawędzi kadru:", [int((x[:, [0, -1], 3] > 0).sum() + (x[0, :, 3] > 0).sum()) for x in a])
    print("bbox", rest.getbbox())
    if len(sys.argv) > 2:
        preview(*ims, sys.argv[2])
