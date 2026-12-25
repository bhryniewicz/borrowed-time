#!/usr/bin/env python3
"""python3 pack.py <katalog rendera> [podglad.png plansza.png] -> assets/sprites/v3/roj/trap_v2_mist_compressor{,_idle,_work}.png

Kratka 120×120 (= 120 px na ekranie), zapis ×2. Wszystko nieruchome pochodzi z JEDNEJ klatki bazowej; z faz bierzemy
tylko okna: wentylator, szkło, tarczę, żar, proporzec, czerwony zawór, mgłę i parę.
"""
import json
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
RAMP = {"iron": IRON[:-1], "pipe": IRON, "plate": IRON[1:], "boiler": IRON, "funnel": IRON, "rivet": IRON[4:],
        "stone": [C["void-deep"], C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"]],
        "void": [C["void-deep"]] * 2 + [C["iron-shadow"]], "throat": [C["ink"], C["void-deep"], C["iron-shadow"], C["void"]],
        "blade": [mix("void", "gold-dark", .45), mix("void", "gold-dark", .75), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], C["gold"]],
        "brass": [C["iron-shadow"], mix("void", "gold-dark", .3), mix("void", "gold-dark", .6), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .6), C["gold"]],
        "banner": [C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"]],
        "enamel": [C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], mix("blood", "alarm", .6), C["alarm"]]}
RAMP["hub"] = RAMP["enamel"]
RAMP["rim"] = IRON[2:] + [mix("ash-light", "flesh-dark", .4)]
RAMP["dial"] = RAMP["sign"] = RAMP["ember"] = RAMP["glass"] = RAMP["iron"]


def noise(seed, *sig):
    r = np.random.default_rng(seed)
    a = sum(nd.gaussian_filter(r.standard_normal((N, N)), s) * np.max(np.atleast_1d(s)) * w for s, w in sig)
    return a / a.std()


def shift(a, dx, dy, fill=0):
    return nd.shift(a, (dy, dx), order=0, cval=fill)


def load(raw, i):
    im = np.asarray(Image.open(raw / f"id_{i}.png").convert("RGBA")).astype(int)
    lt = np.asarray(Image.open(raw / f"lit_{i}.png").convert("RGBA")).astype(float)
    cell = lambda a: a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)
    im, lt = cell(im), cell(lt)
    ids = np.where(im[..., 3] > 200, im[..., 0], 0)
    part, z, lit = np.zeros((N, N), int), np.full((N, N), 200.), np.zeros((N, N, 3))
    for y in range(N):
        for x in range(N):
            v, c = np.unique(ids[y, x], return_counts=True)
            p = v[c.argmax()]
            if p == 0 and c.max() < S * S * .55 and len(v) > 1:
                p = v[1:][c[1:].argmax()]
            part[y, x] = p
            if p:
                m = ids[y, x] == p
                z[y, x] = ((im[y, x, m, 1] + im[y, x, m, 2] / 255) * 120 / 255).mean()
                lit[y, x] = lt[y, x, m, :3].mean(0) / 255
    return part, z, lit


def box(m):
    ys, xs = np.nonzero(m)
    return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1


def add_light(rgb, m, col, k):
    return np.where(m[..., None], rgb + (C[col] - rgb) * np.clip(k, 0, 1)[..., None], rgb)


def warp(a, dx, dy):
    """Próbkowanie przesuniętej mapy (bez interpolacji; zero = oryginał)."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    return nd.map_coordinates(a, [yy + dy, xx + dx], order=0, mode="nearest")


TRACKS = ((45, 13, 30, 8, 8.5, 44), (27, 13, 20, 20, 10.5, 50), (13, 23, 10, 34, 9.5, 46), (11, 78, 8, 62, 7, 34))


def mist(mouth, lo, hi, seed=5):
    """Mgła zasysana jednym obłokiem z czterech pasm: kłęby zajmują odcinek lo..hi toru (1 = gardziel)."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    mx, my = mouth
    rnd = np.random.default_rng(seed)
    d = np.zeros((N, N))
    for ax, ay, cx, cy, w, k in TRACKS:
        size, jx, jy = rnd.uniform(.7, 1.1, k), rnd.uniform(-1, 1, k), rnd.uniform(-1, 1, k)
        for q in range(k):
            f = q / (k - 1)
            t = lo + (hi - lo) * f
            s = t ** 1.25
            px = (1 - s) ** 2 * ax + 2 * s * (1 - s) * cx + s * s * mx
            py = (1 - s) ** 2 * ay + 2 * s * (1 - s) * cy + s * s * my
            r = w * (1 - .5 * s) * size[q] * (.55 + .45 * np.sin(np.pi * min(1, .15 + f * .75)))
            px, py = px + jx[q] * (1 - s) * 5, py + jy[q] * (1 - s) * 5
            puff = np.clip(1 - np.hypot(xx - px, yy - py) / r, 0, 1) ** .7
            d = np.maximum(d, puff * (.68 + .5 * s) * (1 - .05 * np.clip((xx - px) + (yy - py), -4, 6)))
    return d + (noise(seed, (1.6, 1)) * .09 - .03) * (d > .1)


def valve(rgb, al, k):
    """Para spod podskakującego zaworu: k = klatki od uderzenia."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    d = np.zeros((N, N))
    for a in (-1, 1):
        for m in range(4):                                              # kłęby rozchodzą się na boki i puchną, potem rzedną
            px, py = 98 + a * (8 + m * (1.9 - .55 * k) + k * 1.6), 24 - m * (.5 + k * 1.3) - k * 2.4 + (m % 2) * k
            d = np.maximum(d, (1.25 - .36 * k) * np.clip(1 - np.hypot(xx - px, yy - py) / (3.4 + m * .4 + k * .7), 0, 1) ** .6)
    d += noise(9, (1.2, 1)) * .1 * k * (d > .1)
    paint(rgb, al, d, al == 0)


def paint(rgb, al, m, ok, thin=1.0):
    thin = np.broadcast_to(thin, (N, N))
    for th, col, a in ((.12, C["grace-dark"] * .8, .45), (.27, C["grace-dark"], .7), (.45, mix("grace-dark", "grace", .6), .85),
                       (.66, C["grace"], .95), (.95, mix("grace", "bone", .5), 1)):
        q = (m > th) & ok
        a = a * thin
        na_ = a + al * (1 - a)
        rgb[q] = ((col * a[..., None] + rgb * (al * (1 - a))[..., None]) / np.maximum(na_, 1e-6)[..., None])[q]
        al[q] = na_[q]


GHOST = ("..#####..", ".#######.", "##.###.##", "##.###.##", "#########", "####.####", "#########", "#########", "##.###.##", "#...#...#")


def draw(raw, shot, names, ph=0., fill=.5, needle=-60., hot=0.):
    """Jedna klatka maszyny (bez mgły)."""
    part, z, lit = load(raw, shot)
    w = 2 * np.pi * ph
    wave = lambda a, b: np.sin(w * a + b) - np.sin(b)                   # zero w fazie 0, zapętlone
    mat = np.array([""] + names[1:], dtype=object)[part]
    on = part > 0
    big, fine = noise(3, (2.2, 1), (5, 1)), noise(8, (.8, 1))
    ao = np.clip((z - nd.minimum_filter(nd.gaussian_filter(z, .8), 7) - 3) / 16, 0, 1) * on
    lum = lit[..., 0] * (1 - .55 * ao) + big * .035 + fine * .025
    rgb = np.zeros((N, N, 3))
    for k, r in RAMP.items():
        m = mat == k
        q = np.clip(lum * len(r) * .92, 0, len(r) - 1).astype(int)
        rgb[m] = np.array(r)[q][m]
    # zacieki i rdza na kotle
    b = mat == "boiler"
    streak = nd.gaussian_filter1d(np.random.default_rng(4).standard_normal((N, N)), 5, axis=0) * 3 + big * .4
    rgb = add_light(rgb, b & (streak > 1.3), "scab", np.full((N, N), .28))
    rgb = add_light(rgb, b & (streak < -1.5), "void-deep", np.full((N, N), .4))
    solid = on & ~np.isin(mat, ["glass", "dial", "ember", "sign"])
    # brzeg od światła: z góry albo z lewej jest tło lub dalsza część
    far = np.zeros_like(on)
    for dx, dy in ((0, 1), (1, 0)):
        far |= (shift(z, dx, dy, 200) - z > 5)
    edge = far & solid & (lum > .30) & ~np.isin(mat, ["throat", "void", "banner", "brass", "blade", "enamel", "hub"])
    rgb = add_light(rgb, edge, "flesh-dark", np.clip(lum * .62, .12, .42))
    # blaski: kolba (zielony) i palenisko (czerwony), schodkami
    st = lambda a, k: np.floor(np.clip(a * k, 0, 1) * 5) / 5
    rgb = add_light(rgb, solid & ~np.isin(mat, ["banner", "blade", "enamel", "hub"]), "grace-dark", st(lit[..., 1] + big * .03, .75) * .42)
    rgb = add_light(rgb, solid & (mat != "brass"), "blood", st(lit[..., 2] * .8 + (big + fine) * .035 * (lit[..., 2] > .05), .62) * .4)

    # --- szkło kolby
    g = mat == "glass"
    x0, x1, y0, y1 = box(g)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    u = (xx - (x0 + x1 - 1) / 2) / ((x1 - x0) / 2)
    v = (yy - y0) / (y1 - y0)
    level = fill + .03 * wave(1, u * 2.2)
    f = noise(31, (2.2, 1), (3.4, .8))
    f = warp(f, np.rint(2.2 * wave(1, yy / 4.2)), np.rint(2 * wave(1, xx / 3.1 + 1)))
    dens = f * .42 + .62 + .45 * hot - np.abs(u) * .75 - (v < level) * 1.0
    glass = np.where((v < level)[..., None], mix("iron-shadow", "grace-dark", .22), mix("iron-shadow", "grace-dark", .6))
    for th, col in ((.22, C["grace-dark"]), (.55, mix("grace-dark", "grace", .55)), (.85, C["grace"]), (1.22, mix("grace", "bone", .45))):
        glass = np.where((dens > th)[..., None], col, glass)
    surf = (v >= level) & (shift(v, 0, 1, -1) < level)
    glass = np.where((surf & (np.abs(u) < .85))[..., None], C["grace"], glass)
    for bu, bh, br in ((-.35, ph, 1.7), (.4, (ph + .5) % 1, 1.7)):
        if not .06 < bh < .9:
            continue
        px, py = (x0 + x1 - 1) / 2 + bu * (x1 - x0) / 2, y1 - 2 - bh * (1 - fill) * (y1 - y0)
        q = np.hypot(xx - px, yy - py)
        glass = np.where(((q < br) & (v > level))[..., None], mix("grace", "bone", .6), glass)
    glass = np.where((np.abs(u) > .84)[..., None], glass * .55 + C["void-deep"] * .45, glass)
    hl = (np.abs(u + .58) < .1) & (v > .1) & (v < .62)
    glass = np.where(hl[..., None], glass * .35 + C["bone-shade"] * .65, glass)
    rgb = np.where(g[..., None], glass, rgb)

    # --- tarcza manometru
    d = mat == "dial"
    x0, x1, y0, y1 = box(d)
    cx, cy, rr = (x0 + x1 - 1) / 2, (y0 + y1 - 1) / 2, (x1 - x0) / 2
    dx, dy = xx - cx, yy - cy
    dist, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dx, -dy))
    face = np.where((dx + dy > rr * .7)[..., None], C["flesh"], C["bone-shade"])
    face = np.where(((dist > rr * .3) & (ang > 40) & (ang < 125))[..., None], C["blood"], face)
    face = np.where((((np.abs(dx) < .6) | (np.abs(dy) < .6)) & (dist > rr * .78) & (dx < 1))[..., None], C["void-2"], face)
    na = np.radians(needle)                                              # wskazówka gruba na 2 px
    along, across = dx * np.sin(na) - dy * np.cos(na), dx * np.cos(na) + dy * np.sin(na)
    face = np.where(((along > -2) & (along < rr * .82) & (np.abs(across) < 1.15))[..., None], C["void-deep"], face)
    face = np.where((dist < 1.6)[..., None], C["scab-dark"], face)
    rgb = np.where(d[..., None], face, rgb)

    # --- żar
    e = mat == "ember"
    _, _, y0, y1 = box(e)
    mid = np.where(xx < 65, 35, 95)
    heat = 1.12 - np.abs(xx + .5 - mid) / 14 - (y1 - yy) / (y1 - y0) * .75 + .13 * wave(1, xx / 2.1 + yy * .5) + .13 * hot
    em = np.broadcast_to(C["scab-deep"], (N, N, 3))
    for th, col in ((.12, C["scab"]), (.32, C["blood"]), (.52, C["alarm"]), (.95, mix("alarm", "gold", .45))):
        em = np.where((heat > th)[..., None], col, em)
    rgb = np.where(e[..., None], em, rgb)

    # --- znak na proporcu
    p = mat == "banner"
    x0, x1, y0, y1 = box(p) if p.any() else (0, 0, 0, 0)
    bx = (x0 + x1 - 1) // 2
    cross = p & (((xx >= bx) & (xx <= bx + 1) & (yy > y0 + 3) & (yy < y0 + 15)) | ((xx > bx - 3) & (xx < bx + 4) & (yy >= y0 + 7) & (yy <= y0 + 8)))
    rgb = np.where(cross[..., None], C["bone-shade"], rgb)

    # --- czerwona emaliowana tabliczka z duchem = znak rodziny ecto
    q = mat == "sign"
    x0, x1, y0, y1 = box(q)
    rgb = np.where(q[..., None], np.where((yy == y0)[..., None], mix("blood", "alarm", .6), C["blood"]), rgb)
    gx, gy = (x0 + x1 - 9) // 2, (y0 + y1 - len(GHOST)) // 2
    for j, row in enumerate(GHOST):
        for k, ch in enumerate(row):
            if ch == "#":
                rgb[gy + j, gx + k] = C["bone"]

    # --- kontury: na dalszej z części
    ln = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ln |= on & (shift(part, dx, dy) > 0) & (shift(part, dx, dy) != part) & (z - shift(z, dx, dy, 200) > 2.4)
    ln |= (mat == "stone") & (shift(part, -1, 0) != part) & (shift(mat == "stone", -1, 0) > 0)
    ln &= ~np.isin(mat, ["dial", "ember", "sign"])
    rgb = np.where(ln[..., None], C["void-deep"], rgb)
    al = on.astype(float)
    ol = nd.binary_dilation(on) & ~on
    rgb[ol], al[ol] = C["void-deep"], 1

    return rgb, al, part, mat, z


def pennant(full, bare, ph, amp):
    """Proporzec faluje wierszami: przesunięcie rośnie ku dołowi; pod spodem render bez proporca."""
    rgb, al, part, mat, _ = full
    fg = nd.binary_dilation(mat == "banner")
    ys = np.nonzero((mat == "banner").any(1))[0]
    out, oa = np.where(fg[..., None], bare[0], rgb), np.where(fg, bare[1], al)
    for y in range(N):
        t = np.clip((y - ys[0] - 3) / (ys[-1] - ys[0] - 3), 0, 1)
        dx = int(np.rint(amp * t * (np.sin(2 * np.pi * ph - t * 2.2) - np.sin(-t * 2.2))))
        xs = np.nonzero(fg[y])[0]
        out[y, xs + dx], oa[y, xs + dx] = rgb[y, xs], al[y, xs]
    return out, oa


def strip(raw, names, frames, step):
    """step = obrót wentylatora na klatkę w stopniach (podziałka łopat 120°, więc krok < 60 nigdy się nie cofa)."""
    cnt = len(frames)
    base, bare = draw(raw, "a0", names), draw(raw, "nb", names)
    fan = lru_cache(None)(lambda a: draw(raw, f"a{a % 120}", names))
    inner = ["throat", "blade", "hub"]
    rot = np.isin(base[3], inner)
    hub = nd.center_of_mass(base[3] == "hub")
    caps = {0: base, 2: draw(raw, "cap2", names), 4: draw(raw, "cap4", names)}
    ys = np.mgrid[0:N, 0:N][0]
    top = np.zeros((N, N), bool)
    for f in caps.values():
        top |= nd.binary_dilation(f[3] == "enamel", iterations=2)
    top &= ys < np.nonzero((base[3] == "enamel").any(1))[0].max() + 3
    out = []
    for j, (fill, needle, hot, sway, lift, fog, puff) in enumerate(frames):
        ph = j / cnt
        now = draw(raw, "a0", names, ph, fill, needle, hot)
        rgb, al = pennant(base, bare, ph, sway)
        win = np.isin(base[3], ["glass", "dial", "ember"])
        rgb[win] = now[0][win]
        f = fan(step * j)
        rgb[rot] = f[0][rot]
        if step > 30 and j:                                             # ślad za łopatą: 15° i 30° wstecz
            for back, a in ((30, .3), (15, .55)):
                g = fan(step * j - back)
                m = rot & (g[3] == "blade") & ~np.isin(f[3], ["blade", "hub"])
                rgb[m] = (g[0] * a + rgb * (1 - a))[m]
        if lift:
            rgb[top], al[top] = caps[lift][0][top], caps[lift][1][top]
        if fog:                                                         # mgła za łopatami i piastą, nigdy na korpusie
            m = mist((hub[1], hub[0]), *fog)
            front = rot & np.isin(f[3], ["blade", "hub"])
            paint(rgb, al, m, ((base[1] == 0) | (base[2] == 0) | rot) & ~front & (al < 1) | rot & ~front)
        if puff is not None:
            valve(rgb, al, puff)
        px = np.dstack([np.clip(rgb, 0, 255), al * 255]).round().astype(np.uint8)
        px[al == 0] = 0
        out.append(px)
    return out


HIT = 5
#        poziom w kolbie (0 = pełna), wskazówka, żar, proporzec, zawór, mgła na torze, para
REST = (.5, -60, 0, 1.2, 0, None, None)
IDLE = [REST, (.49, -57, .3, 1.2, 0, None, None), (.47, -50, .7, 1.2, 0, None, None), (.46, -45, 1, 1.2, 0, None, None),
        (.47, -50, .7, 1.2, 0, None, None), (.49, -57, .3, 1.2, 0, None, None)]
WORK = [REST, (.5, -50, .2, 1.8, 0, (0, .5), None), (.46, -25, .4, 1.8, 0, (0, .8), None), (.36, 8, .7, 1.8, 0, (.05, 1), None),
        (.22, 42, 1, 1.8, 0, (.25, 1), None), (.05, 88, 1.7, 1.8, 4, (.62, 1), 0), (.2, 40, 1, 1.8, 2, None, 1), (.38, -15, .4, 1.8, 0, None, 2)]

def check(strips):
    for st, n in zip(strips, ("spoczynek", "praca")):
        e = [int(max(f[0, :, 3].max(), f[:, 0, 3].max(), f[:, -1, 3].max())) for f in st]
        print(n, "alfa na krawędzi kadru:", e)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    names = json.loads((raw / "data.json").read_text())["parts"]
    names[0] = ""
    big = lambda a: Image.fromarray(a).resize((240, 240), Image.NEAREST)
    strips = [strip(raw, names, IDLE, 20), strip(raw, names, WORK, 45)]
    check(strips)
    big(strips[0][0]).save(OUT / "trap_v2_mist_compressor.png")
    for st, s in zip(strips, ("idle", "work")):
        im = Image.new("RGBA", (240 * len(st), 240))
        for j, f in enumerate(st):
            im.paste(big(f), (240 * j, 0))
        im.save(OUT / f"trap_v2_mist_compressor_{s}.png")
    if len(sys.argv) > 3:
        import preview
        preview.make(strips, Path(sys.argv[2]), sys.argv[3], OUT)
