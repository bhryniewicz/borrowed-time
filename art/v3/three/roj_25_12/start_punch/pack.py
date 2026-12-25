#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> -> assets/sprites/v3/roj/start_punch_{idle,hover,press,locked}.png

Render ×8 schodzi do kratki 130×130; tony to rampy z tokenów, kontur `void-deep`. Tarcza, karta, emalia, lampka,
iskry i fale dzwonka malowane tutaj. Wynik ×2 = 260×260.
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
W, H, S = 130, 130, 8
PRESS, HIT, LOCK = range(2, 10), 4, 10
# stan klatki: wskazówka minutowa (°), lampka (0 zgaszona, 1 złota, 2 złota jasna, 3 czerwona), rozjaśnienie mosiądzu
MINUTE = [-24, -18, -12, -6, 0, 5, -2, 0, 0, 0, 0]
LAMP = [1, 2, 2, 2, 2, 0, 3, 0, 3, 3, 3]
GLOW = [0, .08, .06, .04, .1, .04, 0, 0, 0, 0, -.06]
yy, xx = np.mgrid[0:H, 0:W].astype(float)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"], mix("ash-light", "flesh-dark", .5)]
BRASS = [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .55), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .8), mix("gold", "bone", .25)]
RED = [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], mix("scab", "blood", .5), C["blood"]]
RAMP = {"frame": IRON[:-1], "body": IRON[1:5], "plate": IRON, "slot": IRON[:3], "rivet": IRON[3:], "nut": IRON[3:], "gear": BRASS[:-2],
        "brass": BRASS, "bell": BRASS, "jaw": RED, "hornL": IRON[1:] + [C["flesh-dark"]], "hornR": IRON[1:] + [C["flesh-dark"]],
        "field": IRON, "dial": IRON, "lamp": IRON, "card": IRON}


def noise(seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal((H, W)), s) * s * w for s, w in sig)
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
                part[y, x], lit[y, x] = p, lt[y, x, m, 0].mean() / 255
                z[y, x] = ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 120 / 255).mean()
    return part, z, lit


def box(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max(), ys.min(), ys.max()


def over(rgb, m, col, k):
    k = np.broadcast_to(np.clip(k, 0, 1), m.shape)
    return np.where(m[..., None], rgb + (np.asarray(col) - rgb) * k[..., None], rgb)


def put(rgb, m, col):
    return np.where(m[..., None], col, rgb)


GLYPH = ("#.....#", "##...##", ".#####.", ".#.#.#.", ".#####.", "..###..")     # rogata pieczęć firmy


def glyph(cx, cy, rows=GLYPH):
    m = np.zeros((H, W), bool)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == "#":
                m[int(cy) - len(rows) // 2 + y, int(cx) - 3 + x] = True
    return m


def hand(cx, cy, a, r, w=0):
    m = np.zeros((H, W), bool)
    a = np.radians(a)
    for t in np.linspace(-.2, 1, 60):
        m |= (np.abs(xx - np.rint(cx + np.sin(a) * r * t)) <= w) & (np.abs(yy - np.rint(cy - np.cos(a) * r * t)) <= w * (t < .7))
    return m


def draw(raw, i, D):
    part, z, lit = load(raw, i)
    mat = np.array([""] + D["parts"][1:], dtype=object)[part]
    # segmenty rogu i oba elementy dzwonka to jedna bryła – bez konturu między nimi
    grp = part.copy()
    for n in ("hornL", "hornR", "bell"):
        grp[mat == n] = 200 + len(n) + (n == "hornR")
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 5) - 2) / 14, 0, 1) * on
    gold = np.isin(mat, ["brass", "bell"])
    lum = lit * (1 - .5 * ao) + big * .035 + fine * .025 + gold * GLOW[i]
    rgb = np.zeros((H, W, 3))
    for k, r in RAMP.items():
        m = mat == k
        rgb[m] = np.array(r)[np.clip(lum * len(r) * .95, 0, len(r) - 1).astype(int)][m]
    iron = np.isin(mat, ["frame", "body"])
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((H, W)), 4, axis=0) * 2.8 + big * .5
    rgb = over(rgb, iron & (streak > 1.5), C["scab"], .22)
    rgb = over(rgb, iron & (streak < -1.6), C["void-deep"], .4)
    rgb = over(rgb, gold & (big > 1.25), mix("void", "grace-dark", .5), .3)
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 1.6) & (shift(grp, dx, dy) != grp)
    solid = on & ~np.isin(mat, ["field", "dial", "card", "lamp"])
    rgb = over(rgb, far & solid & ~gold & (lum > .3), C["flesh-dark"], np.clip(lum * .5, .1, .4))
    rgb = over(rgb, far & gold & (lum > .35), mix("gold", "bone", .3), .5)

    # --- emalia pod napis: spokojna w środku, przetarta na rogach
    f = mat == "field"
    x0, x1, y0, y1 = box(f)
    edge = np.minimum(np.minimum(xx - x0, x1 - xx), np.minimum(yy - y0, y1 - yy))
    lo, hi = (.62, .8) if i in (1, 2, 3, 4) else (.3, .42)
    base = np.where((yy < y0 + (y1 - y0) * .45)[..., None], mix("scab-dark", "scab", hi), mix("scab-dark", "scab", lo))
    base = put(base, yy < y0 + 2, C["scab-deep"])
    if i == LOCK:
        base = base * .45 + C["iron-shadow"] * .55
    base = put(base, (edge < 5) & (big * .8 + fine * .6 - edge * .35 > .75), C["scab-deep"])
    rgb = put(rgb, f, put(base, edge < 1, C["void-deep"]))

    # --- tarcza: godziny, czerwony klin początku zmiany, wskazówki
    d = mat == "dial"
    x0, x1, y0, y1 = box(d)
    cx, cy, rr = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0 + 1) / 2
    dx, dy = xx - cx, yy - cy
    dist, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dx, -dy))
    face = np.where((dx + dy > rr * .55)[..., None], mix("bone-shade", "flesh", .5), C["bone-shade"])
    face = put(face, (dx + dy < -rr * .75), C["bone"])
    face = put(face, (dist < rr * .9) & (dist > rr * .58) & (np.abs(ang + 13) < 13), C["blood"])
    for h in range(12):
        a, big_h = np.radians(h * 30), h % 3 == 0
        for t in ((.7, .78, .86) if big_h else (.84,)):
            face = put(face, (np.abs(xx - cx - np.sin(a) * rr * t) < (1.1 if big_h else .6)) & (np.abs(yy - cy + np.cos(a) * rr * t) < (1.1 if big_h else .6)), C["scab-dark"])
    face = put(face, hand(cx, cy, 240, rr * .5, .5), C["void-deep"])
    face = put(face, hand(cx, cy, MINUTE[i], rr * .8, .5), C["void-deep"])
    face = put(face, dist < 2.1, C["scab"])
    face = put(face, dist > rr - .8, C["void-deep"])
    if i == LOCK:
        face = face * .72
    rgb = put(rgb, d, face)

    # --- karta zmiany: nagłówek, liniatura, ścięty róg, po uderzeniu wybita pieczątka
    k = mat == "card"
    x0, x1, _, _ = box(k)
    v, u = yy - round(D["card"][i]), xx - x0
    paper = np.where((lit > .55)[..., None], C["bone"], mix("bone-shade", "flesh", .25))
    paper = put(paper, (u > x1 - x0 - 2) | (fine + big > 2.2), C["bone-shade"])
    paper = put(paper, (v >= 4) & (v < 9) & (u >= 3) & (u <= x1 - x0 - 3), C["blood"])
    paper = put(paper, (v == 6) & (u >= 5) & (u <= 16) & (u % 4 != 0), C["bone-shade"])
    paper = put(paper, (v >= 12) & (v % 4 == 0) & (u >= 3) & (u <= x1 - x0 - 3), C["flesh"])
    paper = put(paper, (v >= 12) & (np.abs(u - 9) < .6), C["flesh"])
    if i > HIT:                                             # ślad stempla tam, gdzie uderzyła szczęka
        mx, my = x0 + (x1 - x0) // 2, round(D["jaw"][HIT])
        q = np.hypot(xx - mx, yy - my)
        paper = put(paper, q < 8.2, C["bone"])
        paper = put(paper, (q < 7.6) & (q > 6) | glyph(mx, my), C["blood"])
    if i == LOCK:
        paper = paper * .82
    rgb = put(rgb, k, paper)
    cut = k & (u + v < 5)                                   # ścięty róg
    on &= ~cut
    part, grp, z = np.where(cut, 0, part), np.where(cut, 0, grp), np.where(cut, 200, z)

    m = mat == "jaw"                                        # znak na szczęce
    x0, x1, _, _ = box(m)
    g = glyph((x0 + x1) // 2, round(D["jaw"][i]) + 1)
    rgb = put(rgb, m & shift(g, 1, 1).astype(bool), C["scab-deep"])
    rgb = put(rgb, m & g, C["gold"])

    # --- lampka i jej poświata na blasze
    m = mat == "lamp"
    x0, x1, y0, y1 = box(m)
    lx, ly = (x0 + x1) / 2, (y0 + y1) / 2
    cols = [[C["iron-shadow"], C["scab-deep"], C["scab-dark"]], [C["gold-dark"], mix("gold-dark", "gold", .6), C["gold"]],
            [mix("gold-dark", "gold", .6), C["gold"], C["bone"]], [C["blood"], C["alarm"], mix("alarm", "bone", .45)]][LAMP[i]]
    q = np.hypot(xx - lx + 1, yy - ly + 1)
    rgb = put(rgb, m, np.where((q > 4)[..., None], cols[0], np.where((q > 1.8)[..., None], cols[1], cols[2])))
    if LAMP[i]:
        halo = np.floor(np.clip(1 - np.hypot(xx - lx, yy - ly) / 17, 0, 1) * 5) / 5
        rgb = over(rgb, on & ~m & ~k & ~d & ~f, C["alarm"] if LAMP[i] == 3 else C["gold"], halo * (.2, .2, .4, .6)[LAMP[i]])

    ln = np.zeros_like(on)
    for ax, ay in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(grp, ax, ay) > 0) & (shift(grp, ax, ay) != grp) & (z - shift(z, ax, ay, 200) > 1.5)
    ln &= ~np.isin(mat, ["dial", "field", "lamp", "rivet"])
    rgb = put(rgb, ln, C["void-deep"])
    ol = nd.binary_dilation(on) & ~on
    rgb[ol] = C["void-deep"]
    al = (on | ol).astype(float)
    if i in (HIT, HIT + 1):                                 # trzask: iskry spod szczęki
        r, jx, jy, t = np.random.default_rng(5), 101, D["jaw"][i], i - HIT
        for n in range(16):
            a, s = np.radians(n * 22.5 + r.uniform(-7, 7)), r.uniform(13, 16) + t * 6
            if t and n % 2:
                continue
            for w in range((4 if n % 2 else 7) - t * 4):
                p = (np.rint(jx + np.cos(a) * (s + w)) == xx) & (np.rint(jy + np.sin(a) * (s + w) * .8) == yy)
                rgb[p], al[p] = C["bone"] if w < 3 and not t else C["gold"], 1
    if HIT < i < 9:                                         # dźwięk dzwonka: łuki po bokach
        bx, by, t = 40, 27, i - HIT - 1
        q, a = np.hypot(xx - bx, yy - by), np.degrees(np.arctan2(yy - by, np.abs(xx - bx)))
        for n in range(2):
            p = (np.abs(q - (17 + t * 2 + n * 5)) < .6) & (a > -48 + n * 4) & (a < 8 - n * 4) & (al == 0) & (n <= 2 - t // 2)
            rgb[p], al[p] = mix("gold-dark", "gold", max(0, .9 - t * .25 - n * .2)), 1
    out = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
    out[al == 0] = 0
    if i == HIT:                                            # szarpnięcie całej skrzynki o 1 px kratki
        out = np.roll(out, 1, axis=0)
    return Image.fromarray(out).resize((W * 2, H * 2), Image.NEAREST)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    D = json.loads((raw / "data.json").read_text())
    ims = [draw(raw, i, D) for i in range(LOCK + 1)]
    for n, i in (("idle", 0), ("hover", 1), ("locked", LOCK)):
        ims[i].save(OUT / f"start_punch_{n}.png", optimize=True)
    tape = Image.new("RGBA", (W * 2 * len(PRESS), H * 2))
    for k, i in enumerate(PRESS):
        tape.paste(ims[i], (k * W * 2, 0))
    tape.save(OUT / "start_punch_press.png", optimize=True)
    a = np.asarray(ims[0])[..., 3] > 0
    print("bbox idle", box(a))
