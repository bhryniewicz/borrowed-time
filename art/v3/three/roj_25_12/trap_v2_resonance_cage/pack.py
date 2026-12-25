#!/usr/bin/env python3
"""python3 -B pack.py <render> <katalog podglądu> <zrzut planszy> → assets/sprites/v3/roj/trap_v2_resonance_cage{,_idle,_work}.png
Klatka 240×240, komórka 2 px. Bryła nieruchoma cieniowana raz; ruszają się: pierścień, szkło, rury, wskazówka, ognie, mgła."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
RAW = Path(sys.argv[1])
N, S, PX, HIT = 120, 6, 2, 4
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
IRON = [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"], mix("flesh-dark", "flesh")]
BRASS = [C["void-deep"], C["void"], mix("void", "gold-dark", .4), mix("void", "gold-dark", .65), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold"), C["gold"], C["gold"], mix("gold", "bone", .5)]
RED = [C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood"), C["blood"], C["blood"], mix("blood", "alarm"), C["alarm"]]
RAMP = {"iron": IRON, "stone": IRON, "bar": IRON, "miron": IRON, "brass": BRASS, "mbrass": BRASS, "enamel": RED}
MATS = [(10, "iron"), (80, "stone"), (120, "brass"), (150, "glass"), (151, "tube"), (160, "dial"), (165, "plate"), (170, "enamel"), (180, "bar"), (200, "miron"), (210, "mbrass")]
L = np.array([-.55, .66, .51]); L /= np.linalg.norm(L)
YY, XX = np.mgrid[0:N, 0:N].astype(float)
SIGN = ["..#####..", ".#######.", ".#..#..#.", ".#..#..#.", ".#######.", ".#######.", ".#######.", ".#.#.#.#."]
# stany: zieleń w szkle, duszek (skala, wysokość), poziom rur, wskazówka (stopnie), błysk, ogień (wychylenie, wysokość)
FIRE = [(0, 10), (1, 12), (1, 9), (0, 11), (-1, 12), (-1, 9), (0, 12), (1, 10)]
ST = {"idle": [dict(tube=5 + [0, 1, 2, 2, 1, 0][k], needle=-52 + [0, 4, 8, 4, 0, -4][k], fire=FIRE[k], core=[0, 1, 2, 1, 0, -1][k]) for k in range(6)],
      "work": [dict(tube=5, needle=-52, fire=FIRE[0], core=0),
               dict(tube=7, needle=-25, fire=FIRE[1], core=1, green=.35),
               dict(tube=10, needle=5, fire=FIRE[2], core=1, green=.7, ghost=.62, gy=-3),
               dict(tube=12, needle=35, fire=FIRE[3], green=1, ghost=.85, gy=-1),
               dict(tube=14, needle=62, fire=FIRE[4], green=1, ghost=1.1, gy=0, flash=2, wave=[37, 42]),
               dict(tube=11, needle=48, fire=FIRE[5], green=1, ghost=1, gy=1, flash=1, wave=[43], mist=0),
               dict(tube=8, needle=10, fire=FIRE[6], green=.75, up=1, ghost=.8, gy=3, mist=1),
               dict(tube=6, needle=-25, fire=FIRE[7], green=.35, up=1, core=-1, mist=2)]}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))
grow = lambda m: m | shift(m, 1, 0, False) | shift(m, -1, 0, False) | shift(m, 0, 1, False) | shift(m, 0, -1, False)


def cells(n):
    im, nr, ps = (np.asarray(Image.open(RAW / f"{n}_{k}.png").convert("RGBA")).astype(float) for k in ("id", "nrm", "pos"))
    pid, z, nn, pp = np.zeros((N, N), int), np.full((N, N), -99.), np.zeros((N, N, 3)), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            s = np.s_[y * S:(y + 1) * S, x * S:(x + 1) * S]
            ids = np.where(im[s][..., 3] > 0, im[s][..., 0], 0).astype(int).ravel()
            w = np.bincount(ids, minlength=200).astype(float)
            w[180:190] *= 1.6                               # pręty klatki nie mogą zniknąć
            p = pid[y, x] = w.argmax()
            if p:
                m = ids == p
                z[y, x] = (im[s][..., 1].ravel()[m].mean() / 255 - .5) * 160
                nn[y, x] = nr[s][..., :3].reshape(-1, 3)[m].mean(0) / 127.5 - 1
                pp[y, x] = ps[s][..., :3].reshape(-1, 3)[m].mean(0) / 255 * 160 - [80, 0, 80]
    mat = np.full((N, N), "", object)
    for b, name in MATS:
        mat[pid >= b] = name
    return pid, z, nn, pp, mat.astype(str)


def noise(k, seed):
    r = np.random.default_rng(seed).random((k, k))
    return np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)) / 255 - .5


def shade(c, soft=1.):
    """schodki tonów: światło, zagłębienia, krawędzie"""
    pid, z, nn, pos, mat = c
    on = pid > 0
    occ = np.zeros((N, N))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            occ += np.clip((shift(z, dx, dy, -99) - z - 1.5) / 14, 0, 1) * (1.6 if dy > 0 or dx > 0 else .7) / 81
    v = 2.7 + 5.2 * np.clip(nn @ L, 0, 1) - 6 * np.clip(occ, 0, .4) + noise(24, 3) * soft
    v -= np.where(mat == "stone", .6, 0)
    seam = (mat == "stone") & (nn[..., 2] > .8) & (np.abs(np.abs(pos[..., 0]) - 27) < .5) & (pos[..., 1] < 8.2) & (np.abs(pos[..., 0]) < 38)
    v = np.where(seam, 1.4, v)                              # tylko dwie grube spoiny
    dark, lit = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in SIDES:
        q, zq = shift(pid, dx, dy), shift(z, dx, dy, -99)
        dark |= on & (q > 0) & (q != pid) & (zq - z > 1.6)
        if dx + dy > 0:
            lit |= on & (q != pid) & (z - zq > 1)
    v = np.where(mat == "enamel", v + 1.6, v)
    v = np.where(lit & ~dark, v + 1.6, v)
    v = np.where(mat == "bar", np.clip(v, 1, 3), v)
    v = np.where(dark, np.minimum(v - 2.6, 1.6), v)
    idx = np.clip(np.floor(v), 0, 9).astype(int)
    rgb = np.zeros((N, N, 3))
    for m, ramp in RAMP.items():
        rgb[mat == m] = np.array(ramp)[idx[mat == m]]
    return rgb, dark


def glow(c, dark, src, tones, gain=1.):
    """światło punktowe jako trzy progi: zwraca funkcję nakładającą kolor"""
    pid, z, nn, pos, mat = c
    cs, sn = np.cos(.2), np.sin(.2)
    nw = np.dstack([nn[..., 0], nn[..., 1] * cs + nn[..., 2] * sn, nn[..., 2] * cs - nn[..., 1] * sn])
    e = np.zeros((N, N))
    for px, py, pz, pw in src:
        d = np.dstack([px - pos[..., 0], py - pos[..., 1], pz - pos[..., 2]]); r2 = (d ** 2).sum(-1) + 6
        e += pw * np.clip(((d / np.sqrt(r2)[..., None]) * nw).sum(-1) * .85 + .15, 0, 1) / r2
    e = np.where((pid > 0) & ~np.isin(mat, ["glass", "tube", "dial", "plate", "enamel"]), e, 0) * np.where(dark, .45, 1) * gain

    def put(rgb):
        for th, t, k in ((.3, tones[0], .5), (.7, tones[1], .5), (1.4, tones[2], .5)):
            m = e > th
            rgb[m] = rgb[m] * (1 - k) + C[t] * k
    return put


HOT, GRN = ("scab-dark", "scab", "blood"), ("grace-dark", "grace-dark", "grace")
LAMP = [(0, 52, 8, 520)]; FIRES = [(-44, 34, 12, 85), (44, 34, 12, 85)]


def box_of(m):
    y, x = np.where(m)
    return x.min(), x.max(), y.min(), y.max()


def draw(a, k):
    f = dict(green=0, ghost=0, gy=0, flash=0, wave=[], up=0, core=0, mist=None); f.update(ST[a][k])
    pid, z, nn, pos, mat = STAT
    on = pid > 0
    rgb = SRGB.copy()
    G = f["green"]
    LIGHTS["fire"](rgb)
    LIGHTS["red" if G < .5 else "grn2" if f["flash"] == 2 else "grn"](rgb)
    # tabliczka: znak rodziny (duszek) w kości na czerwonej emalii
    p = mat == "plate"; x0, x1, y0, y1 = box_of(p)
    rgb[p] = C["blood"]; rgb[p & ((YY == y0) | (XX == x0))] = C["alarm"]; rgb[p & ((YY == y1) | (XX == x1))] = C["scab"]
    sx, sy = round((x0 + x1 - 8) / 2), round((y0 + y1 - 7) / 2)
    for j, row in enumerate(SIGN):
        for i, ch in enumerate(row):
            if ch == "#":
                rgb[sy + j, sx + i] = C["bone"] if i < 6 else C["bone-shade"]
    # manometr
    p = mat == "dial"; x0, x1, y0, y1 = box_of(p); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    ang = np.degrees(np.arctan2(XX - cx, cy - YY)); R = np.hypot(XX - cx, YY - cy)
    rgb[p] = C["bone"]; rgb[p & (XX + YY - cx - cy > 5)] = C["bone-shade"]
    rgb[p & (ang > 25) & (ang < 100) & (R > 3.6)] = C["alarm"] if f["flash"] else C["blood"]
    n = np.radians(f["needle"]); al, ac = (XX - cx) * np.sin(n) - (YY - cy) * np.cos(n), (XX - cx) * np.cos(n) + (YY - cy) * np.sin(n)
    rgb[p & (al > -1.6) & (al < 6.2) & (np.abs(ac) < .95)] = C["void"]
    # rury z ektoplazmą
    p = mat == "tube"
    for s in (XX < 60, XX >= 60):
        q = p & s; x0, x1, y0, y1 = box_of(q)
        fill = y1 - YY < f["tube"]
        rgb[q] = C["void-2"]; rgb[q & fill] = C["grace-dark"]
        rgb[q & fill & (XX < x0 + 5) & (XX > x0)] = C["grace"]
        rgb[q & (np.abs(y1 - YY - f["tube"] + 1) < .5)] = mix("grace", "bone", .55)
        rgb[q & (XX == x0 + 1) & ~fill] = C["ash-light"]
    # szkło latarni
    p = mat == "glass"; x0, x1, y0, y1 = box_of(p); cx = 59.5; h = y1 - y0 + 1
    gx, gy = XX - cx, y1 - YY
    d = np.hypot(gx / 10, (gy - 7) / 13)
    rgb[p] = C["scab"]; rgb[p & (d < .8 + .04 * f["core"])] = C["blood"]
    gz = p & (((h - gy if f["up"] else gy) / h < G) | (G >= 1))
    if G < 1:
        ht = 15 + f["core"]
        w = np.interp(gy / ht, [0, .3, .55, 1], [3, 5.4, 3.6, .4])
        for sc, col in ((1, C["alarm"]), (.62, mix("alarm", "gold", .6)), (.32, mix("gold", "bone", .7))):
            rgb[p & (np.abs(gx) < w * sc) & (gy < ht * (.35 + .65 * sc)) & (gy > 0)] = col
    dg = np.hypot(gx / 10, (gy - 10) / 12)
    rgb[gz] = mix("void", "grace-dark", .45 + .2 * f["flash"])
    rgb[gz & (dg < .85)] = mix("void", "grace-dark", .8) if f["flash"] < 2 else C["grace-dark"]
    if 0 < G < 1:
        ed = gz & ~(shift(gz, 0, -1 if f["up"] else 1, False)) & p
        rgb[ed] = C["grace"]
    # duszek w klatce
    if f["ghost"]:
        s = f["ghost"]; u, w = gx / s, (gy - 10 - f["gy"]) / s
        q = p | (mat == "bar") & (YY >= y0) & (YY <= y1) & (np.abs(gx) < 8.6)
        body = q & (np.abs(u) < 6.6) & (w < 0) & (w > -7.5 - 1.6 * (np.floor((u + 6.6) / 2.64) % 2))
        body |= q & (np.hypot(u, w) < 6.6) & (w >= 0)
        rgb[grow(body) & q] = C["void-deep"]
        rgb[body] = mix("grace", "bone", .75 if f["flash"] == 2 else .35); rgb[body & (u > 2.4)] = C["grace"]
        for ex in (-2.6, 2.6):
            rgb[body & (np.abs(u - ex) < 1.25) & (np.abs(w - .5) < 1.9)] = C["void-deep"]
        rgb[body & (np.abs(u) < 1.2) & (np.abs(w + 3.8) < 1.3)] = C["void-deep"]
    rgb[p & (gx == -8.5) & (gy > 6) & (gy < 16)] = C["bone-shade"] if G >= .5 else mix("alarm", "bone", .5)
    # pierścień: osobna warstwa z kontem 1 komórki
    rc, rrgb, rdark = RING[a, k]
    front = (rc[0] > 0) & (rc[1] > z)
    rgb[grow(rc[0] > 0) & on & (z < 90) & ~front & (grow(front))] = C["void-deep"]
    lay = rrgb.copy()
    RL[a, k]["red" if G < .5 else "grn"](lay)
    if f["flash"]:
        lay[rc[4] == "mbrass"] = lay[rc[4] == "mbrass"] * .35 + C["grace"] * .65 if f["flash"] == 2 else lay[rc[4] == "mbrass"] * .65 + C["grace"] * .35
        rr = np.hypot(XX - 59.5, YY - 63.0)
        if f["flash"] == 2:
            lay[(rc[4] == "mbrass") & (rr < 20.4)] = mix("grace", "bone", .7)
    rgb[front] = lay[front]
    on = on | front
    ring = grow(on) & ~on
    out = np.zeros((N, N, 4)); out[on] = np.dstack([rgb, np.full((N, N), 255)])[on]; out[ring] = (*C["void-deep"], 255)

    def paint(m, col):
        out[m] = (*col, 255)
    # ognie zniczy
    lean, fh = f["fire"]
    for s in (-1, 1):
        bx, by = 59.5 + 44 * s, FIRE_Y
        y = by - YY; t = y / fh
        w = lambda q: np.interp(t / q, [0, .3, .6, 1], [3.6, 5, 2.6, .4]) * q
        x = XX - bx - lean * s * t * 1.6
        fl = lambda q: (y >= 0) & (y < fh * q) & (np.abs(x) < w(q))
        m = fl(1); paint(grow(m) & ~m & (YY < by) , C["void-deep"]); paint(m, C["blood"] * .4 + C["alarm"] * .6)
        paint(fl(.7), C["alarm"]); paint(fl(.45), mix("alarm", "gold", .75))
    # fala rezonansu: łuki poza obręczą, po bokach
    rr, an = np.hypot(XX - 59.5, YY - 62), np.degrees(np.arctan2(62 - YY, np.abs(XX - 59.5)))
    free = out[..., 3] == 0
    for i, r in enumerate(f["wave"]):
        m = (np.abs(rr - r) < 1.4) & (an > 6) & (an < (52, 38)[i])
        paint(m & free, mix("grace", "bone", .45) if i == 0 and f["flash"] == 2 else C["grace"])
    # mgła uchodząca spod kapy latarni i zza manometru
    if f["mist"] is not None:
        i = f["mist"]
        puffs = (((-14, 24, 4), (-11, 20, 2.6), (14, 25, 3.6), (12, 21, 2.4)),
                 ((-16, 20, 4.6), (-12, 15, 3.6), (-15, 11, 2.4), (16, 21, 4.2), (13, 16, 3.4), (16, 12, 2.2)),
                 ((-17, 14, 4), (-13, 9, 3.2), (-16, 5, 2), (17, 15, 3.6), (14, 10, 3), (17, 6, 1.8)))[i]
        blob = lambda g, o: np.any([np.hypot(XX - 59.5 - x + o, YY - y + o) < r - g for x, y, r in puffs], 0)   # kłęby zlane w jeden kształt
        free = out[..., 3] == 0
        paint(grow(blob(0, 0)) & free, C["void-deep"]) if i < 2 else None
        paint(blob(0, 0) & free, mix("void", "grace-dark", .8) if i == 2 else C["grace-dark"])
        paint(blob(1.3, .8) & free, C["grace"] if i < 2 else C["grace-dark"])
    o = out.round().astype(np.uint8)
    return Image.fromarray(o).resize((N * PX, N * PX), Image.NEAREST)


if __name__ == "__main__":
    STAT = cells("stat"); SRGB, SD = shade(STAT)
    LIGHTS = dict(fire=glow(STAT, SD, FIRES, HOT), red=glow(STAT, SD, LAMP, HOT), grn=glow(STAT, SD, LAMP, GRN), grn2=glow(STAT, SD, LAMP, GRN, 1.8))
    FIRE_Y = float(np.where((STAT[0] > 0) & (np.abs(XX - 15.5) < 1))[0].min()) + 1
    RING, RL = {}, {}
    for a, c in (("idle", 6), ("work", 8)):
        for k in range(c):
            r = cells(f"{a}{k}"); s, d = shade(r, .3)
            RING[a, k] = (r, s, d); RL[a, k] = dict(red=glow(r, d, LAMP, HOT, .6), grn=glow(r, d, LAMP, GRN, .8))
    fr = {a: [draw(a, k) for k in range(len(ST[a]))] for a in ST}
    A = {a: [np.asarray(i)[::PX, ::PX].astype(int) for i in v] for a, v in fr.items()}
    fr["idle"][0].save(OUT / "trap_v2_resonance_cage.png", optimize=True)
    for a, v in fr.items():
        o = Image.new("RGBA", (240 * len(v), 240))
        for k, im in enumerate(v):
            o.paste(im, (240 * k, 0))
        o.save(OUT / f"trap_v2_resonance_cage_{a}.png", optimize=True)
    # kontrola: klatka 0 = klatka 0; bryła nieruchoma w spoczynku bez zmian, w pracy tylko odblask lampy
    still = (STAT[0] > 0) & ~np.isin(STAT[4], ["glass", "tube", "dial"])
    for q in RING.values():
        still &= ~grow(grow(q[0][0] > 0))
    fire = (np.abs(np.abs(XX - 59.5) - 44) < 9) & (YY <= FIRE_Y + 1)
    still &= ~fire
    print("bbox", {a: [i.getbbox() for i in v] for a, v in fr.items()})
    print("work0 == idle0:", bool((A["work"][0] == A["idle"][0]).all()), "| komórki nieruchome:", int(still.sum()))
    print("spoczynek, różne na nieruchomych:", [int(((q != A["idle"][0]).any(-1) & still).sum()) for q in A["idle"]])
    lit = np.zeros((N, N), bool)
    for q in ("red", "grn", "grn2"):
        t = np.zeros((N, N, 3)); LIGHTS[q](t); lit |= t.any(-1)
    print("praca, różne na nieruchomych poza zasięgiem lampy:", [int(((q != A["idle"][0]).any(-1) & still & ~lit).sum()) for q in A["work"]],
          "| w zasięgu (odblask):", [int(((q != A["idle"][0]).any(-1) & still & lit).sum()) for q in A["work"]])
    # podgląd
    d = Path(sys.argv[2]); shot = Image.open(sys.argv[3]).convert("RGBA")
    fl = shot.crop((20, 640, 420, 900))
    v1 = Image.open(OUT / "trap_resonance_cage.png").convert("RGBA"); v1w = Image.open(OUT / "anim_trap_resonance_cage_work.png").convert("RGBA").crop((960, 0, 1200, 240))
    p = Image.new("RGBA", (1920, 1390), "#1b1a1d")
    for x in range(0, 1920, 400):
        p.paste(fl, (x, 0)); p.paste(fl.resize((800, 520), 0), (x * 2, 870))
    four = [v1, fr["idle"][0], v1w, fr["work"][HIT]]
    for k, im in enumerate(four):
        p.alpha_composite(im, (10 + 250 * k, 10)); p.alpha_composite(im.resize((120, 120), 0), (1040 + 135 * k, 100))
        p.alpha_composite(im.resize((120, 120), 0).resize((480, 480), 0), (0 + 480 * k, 890))
    for r, (a, v) in enumerate(fr.items()):
        for k, im in enumerate(v):
            p.alpha_composite(im, (240 * k, 270 + 240 * r))
    for i, (a, q) in enumerate((("idle", 6), ("work", 8))):
        ch = np.zeros((N, N), bool)
        for m in A[a]:
            ch |= (m != A[a][0]).any(-1)
        g = np.zeros((N, N, 4), np.uint8); g[STAT[0] > 0] = (*C["panel"].astype(int), 255); g[ch] = (*C["gold"].astype(int), 255)
        p.paste(Image.fromarray(g), (1500 + 130 * i, 330))
    p.convert("RGB").save(d / "podglad.png")
    gif = []
    for k in range(24):
        c = Image.new("RGBA", (780, 260), "#1b1a1d"); c.paste(fl, (0, 0)); c.paste(fl, (400, 0))
        c.alpha_composite(fr["idle"][k // 2 % 6], (10, 10)); c.alpha_composite(fr["work"][k % 8], (260, 10))
        c.alpha_composite(fr["idle"][k // 2 % 6].resize((120, 120), 0), (510, 70)); c.alpha_composite(fr["work"][k % 8].resize((120, 120), 0), (640, 70))
        gif.append(c.convert("RGB").quantize(128, dither=0))
    gif[0].save(d / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
