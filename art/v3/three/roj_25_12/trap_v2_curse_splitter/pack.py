#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_curse_splitter{,_idle,_work}.png.

Render ×8 schodzi do kratki 120×120: materiał i część = większość, ton = średnia; ton na rampę z tokenów palety,
kontur `void-deep`, brzeg od światła; żar w słojach, tarcza, poświata, klątwa i para rysowane tutaj.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
N, S = 120, 8
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, STONE, BRASS, GLASS, KNOB, CLOTH, DIAL, DARK, _, STEEL, ENAMEL, BONE, HAND, WAX = range(1, 15)
LEVEL = (.5, .62, .42), (.9, .95, .86)       # poziom płynu w słojach: spoczynek, pełne


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    STONE: [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "ash-light", .35), mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4)],
    ENAMEL: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .45), C["blood"], mix("blood", "alarm", .5)],
    WAX: [C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75), C["bone"], C["bone"]],
    BONE: [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"], C["bone"], C["bone"], C["bone"]],
    STEEL: [C["void-2"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"]],
    KNOB: [C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .4), mix("gold-dark", "gold", .7), C["gold"], C["gold"], mix("gold", "bone", .5), C["bone"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .3), mix("scab-deep", "gold-dark", .55), mix("scab-deep", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    CLOTH: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"]],
    DARK: [C["void-deep"]] * 8,
    DIAL: [C["flesh"]] * 3 + [C["bone-shade"]] * 2 + [C["bone"]] * 3,
    HAND: [C["void"]] * 8,
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GAIN = {IRON: 1.08, STONE: .9, ENAMEL: 1.3, BRASS: 1.08, CLOTH: .95, DIAL: .9, KNOB: .95, STEEL: 1.05, WAX: .72, BONE: 1.1}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def noise(seed, n):
    """Gładki szum 0..1 o oczku N/n komórek."""
    g = np.random.default_rng(seed).random((n + 1, n + 1)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((N, N), Image.BICUBIC))


def blk(a):
    return a.reshape(N, S, N, S).swapaxes(1, 2).reshape(N, N, S * S)


def load(raw, k):
    ii = np.asarray(Image.open(raw / f"{k}_id.png").convert("RGBA")).astype(int)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 65536 + ii[..., 1] * 256 + ii[..., 2], 0))
    ch = lambda n: blk(np.asarray(Image.open(raw / f"{k}_{n}.png").convert("RGBA"))[..., 0].astype(float) / 255)
    best = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            v, c = np.unique(code[y, x], return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .55:
                    continue
                v, c = v[1:], c[1:]
            best[y, x] = v[c.argmax()]
    m = code == best[..., None]
    d = {n: (ch(n) * m).sum(-1) / np.maximum(m.sum(-1), 1) for n in ("dep", "key", "red", "jar", "seal", "arc")}
    return d | {"code": best, "mat": best >> 16, "part": best >> 8 & 255, "mv": best & 255}


def settle(fr):
    """Części nieruchome biorą głębokość i światło z pierwszej klatki, w której je widać – zero migotania."""
    ch = [k for k in fr[0] if k not in ("code", "mat", "part", "mv")]
    zc, zv = np.zeros((N, N), int), {k: np.zeros((N, N)) for k in ch}
    for d in fr:
        s = d["mv"] == 0
        new = s & (zc == 0)
        zc[new] = d["code"][new]
        same = s & (zc == d["code"])
        for k in ch:
            zv[k][new] = d[k][new]
            d[k] = np.where(same, zv[k], d[k])


def pick(ramp, t):
    return np.array(ramp)[np.clip(t.astype(int), 0, len(ramp) - 1)]


# klątwa: pień od pieczęci do węzła na gzymsie i trzy gałęzie do słojów (komórki x, y)
TRUNK = [(61, 24), (58, 31), (63, 37), (61, 42)]
FORK = [[(61, 42), (53, 50), (55, 58), (45, 68), (42, 77), (31, 88)],
        [(61, 42), (64, 52), (58, 62), (63, 74), (61, 88)],
        [(61, 42), (69, 50), (67, 58), (77, 68), (80, 77), (91, 88)]]


def path(pts):
    o = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        k = max(abs(x1 - x0), abs(y1 - y0))
        o += [(round(x0 + (x1 - x0) * i / k), round(y0 + (y1 - y0) * i / k)) for i in range(k + 1)]
    return o


def curse(out, f):
    """Gałęzie klątwy, węzeł i iskry nad słojami; twarde piksele, bez rozmyć."""
    def put(x, y, i):
        if 0 <= x < N and 0 <= y < N:
            out[y, x] = [*HEAT[i], 255]

    def bolt(ps, core, edge, wide):
        for x, y in ps:
            for dx in range(-wide, wide + 1):
                for dy in range(-wide, wide + 1):
                    if abs(dx) + abs(dy) <= wide:
                        put(x + dx, y + dy, edge)
        for x, y in ps:
            put(x, y, core)
            if wide > 1:
                put(x + 1, y, core)
    b, nx, ny = f.get("bolt"), *TRUNK[-1]
    if b == "trunk":                                      # jedna gruba klątwa spływa z pieczęci
        bolt(path(TRUNK), 7, 5, 3)
    elif b == "split":                                    # rozszczepienie na trzy
        for t in FORK:
            bolt(path(t), 7, 5, 2)
        bolt(path(TRUNK)[-10:], 7, 5, 2)
    elif b == "fade":                                     # dogasające odcinki nad słojami
        for t in FORK:
            for i, (x, y) in enumerate(path(t)):
                if y > 66 and i % 12 < 8:
                    put(x, y, 6); put(x + 1, y, 5); put(x + 2, y, 3)
    q = f.get("node", 0)                                  # węzeł
    for y in range(ny - q, ny + 1 + q) if q else ():
        for x in range(nx - q, nx + 1 + q):
            rr = np.hypot(x - nx, y - ny)
            if rr <= q + .3:
                put(x, y, 7 if rr < q - 1.6 else 5 if rr < q - .5 else 3)
    s = f.get("steam", 0)                                 # para z zaworów: rośnie, unosi się i rzednie
    if s:
        yy, xx = np.mgrid[0:N, 0:N]
        for cx, sd in ((34, -1), (88, 1)):
            for ox, oy, r in {1: ((0, 29, 3.4), (0, 24, 4.2)), 2: ((1, 24, 4.4), (3, 18, 5), (-1, 14, 3.4)), 3: ((3, 15, 3), (5, 11, 3.6))}[s]:
                d = np.hypot(xx - cx - sd * ox, yy - oy)
                lit = (xx - cx - sd * ox) + (yy - oy) < 0
                for lim, c in ((r, "ash-light"), (r - 1.2, "flesh-dark" if s < 3 else "ash-light")):
                    out[(d <= lim) & (out[..., 3] == 0)] = [*C[c], 255]
                    out[(d <= lim) & (out[..., :3] == C["ash-light"]).all(-1) & (yy < 31)] = [*C[c], 255]
                out[(d <= r - 1.4) & lit & (yy < 31)] = [*C["flesh" if s < 3 else "flesh-dark"], 255]
    t = f.get("sparks", 0)                                # iskry: ten sam rój w kolejnych klatkach (t = 1, 2, 3)
    if t:
        rng = np.random.default_rng(7)
        for i in range(18):
            sd, x0 = -1 if i % 2 else 1, (31, 61, 91)[i % 3]
            vx, vy, life = sd * rng.uniform(1.5, 5.5), rng.uniform(-10, -4), rng.uniform(1.6, 3.6)
            if t > life:
                continue
            x, y = int(x0 + sd * 7 + vx * (t - .4)), int(86 + vy * (t - .4) + 2.6 * (t - .4) ** 2)
            for k in range(4):                            # iskra 2×2, żeby przeżyła 120 px
                put(x + k % 2, y + k // 2, max(7 - (t - 1) - i % 3, 3))


def draw(d, f, rest):
    """d – przebiegi klatki, f – wpis z frames.json, rest – przebiegi spoczynku (punkty odniesienia)."""
    mat, part, z, key = d["mat"], d["part"], d["dep"], d["key"]
    on, full, heat, turn = mat > 0, f.get("full", 0), f.get("heat", 0), f.get("turn", 0) * 2 * np.pi
    # poświata dochodzi tylko tam, gdzie jest wyraźna (bez pojedynczych punktów)
    more = d["jar"] * f.get("jar", 0) + d["seal"] * f.get("seal", 0) + d["arc"] * f.get("arc", 0)
    red = d["red"] + np.where(more > (.1 if f.get("arc", 0) else .2), more, 0)
    yy, xx = np.mgrid[0:N, 0:N]
    grain = (noise(3, 60) - .5) * .5 + (noise(5, 24) - .5) * .9
    im = np.zeros((N, N, 3))
    # kontury wewnętrzne: na dalszej z dwóch części, przy skoku głębokości; brzeg od światła na bliższej
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .022)
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .006)))
    for m, ramp in RAMP.items():
        s = mat == m
        t = np.clip(key * GAIN.get(m, 1), 0, 1) ** 1.15 * 7.6
        if m in (IRON, STONE):
            t = t + grain
        if m == WAX:
            t = t + f.get("wax", 0)
        t = np.where(rim & (key > .3) & (m not in (DARK, HAND, DIAL, BONE)), t + 1.3, t)
        im[s] = pick(ramp, np.where(t < 0, 0, t))[s]
    im[line] = C["void-deep"]
    # biały krzyż na proporcu: kreski 2–3 komórki
    c = mat == CLOTH
    ys, xs = np.nonzero(rest["mat"] == CLOTH)
    cv = np.clip((yy - ys.min()) / 30, 0, 1)
    bx, by = xs.min() + 6 + np.round(1.6 * cv * (np.sin(f["wind"] - cv * 1.6) + np.sin(cv * 1.6))), ys.min() + 11
    ex, ey = xx - bx, yy - by
    im[c & (((ex >= 0) & (ex <= 1) & (np.abs(ey) <= 6)) | ((ex >= -2) & (ex <= 3) & (ey >= -3) & (ey <= -2)))] = C["bone-shade"]
    # wżery w kamieniu, zadrapania na żelazie
    rng = np.random.default_rng(4)
    for y, x in rng.integers(0, N, (110, 2)):
        if mat[y, x] == STONE and not line[y, x]:
            im[y, x] = C["void-2"]
        elif mat[y, x] == IRON and not line[y, x] and key[y, x] > .5 and x + 1 < N and mat[y, x + 1] == IRON:
            im[y, x:x + 2] = C["ash-light"] if x % 2 else C["wall-seam"]
    # blask żaru na żelazie i kamieniu: skokami
    lit = on & ~np.isin(mat, [GLASS, WAX, BONE, CLOTH, DIAL, HAND, KNOB, DARK])
    e = np.floor(np.clip(red + grain * .06, 0, 1) * 7) / 7
    hot = pick(HEAT, e * 5.2)
    a = (np.clip(e * 1.15 - .08, 0, .8) * np.where(line, .35, 1))[..., None]
    im = np.where(lit[..., None], im * (1 - a) + hot * a, im)
    # słoje: ciemny płyn z menisków i bąblami, nad nim puste szkło; refleks z lewej
    g = mat == GLASS
    n0 = noise(11, 40) * .6 + noise(12, 20) * .4
    n = .5 + (n0 - .5) * np.cos(turn) + (noise(21, 40) * .6 + noise(22, 20) * .4 - .5) * np.sin(turn)
    for j, q in enumerate(sorted(set(part[g]))):
        s = g & (part == q)
        ys, xs = np.nonzero(s)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        u, v = (xx - (x0 + x1) / 2) / ((x1 - x0) / 2), (y1 - yy) / (y1 - y0)
        top = LEVEL[0][j] * (1 - full) + LEVEL[1][j] * full + f.get("slosh", 0) * (1, -1, 1)[j] * u
        wet = v <= top + .05 * np.sqrt(np.clip(1 - u * u, 0, 1)) * -1 + .03
        air = pick([C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"]], 2.4 - 2 * np.abs(u + .25) + (n0 - .5))
        im[s] = air[s]
        h = 3.2 + heat * .7 - 1.6 * v - 1.7 * u * u + (n - .5) * 3 + (.5 + .8 * full) * np.clip(v / np.maximum(top, .01), 0, 9)
        im[s & wet] = pick(HEAT, np.clip(h, 0, 7 if heat > 1.5 else 6))[s & wet]
        up = shift(s & wet, 0, 1, False)
        im[s & wet & ~up] = C["bone"] if heat > 1.5 else mix("alarm", "bone", .35)
        rng = np.random.default_rng(20 + j)
        for _ in range(3 + round(4 * full)):                     # bąble
            x, y = rng.integers(x0 + 4, x1 - 2), rng.integers(y0 + 2, y1 - 1)
            y = y0 + 2 + (y - y0 - 2 - round(f.get("turn", 0) * (y1 - y0 - 3))) % (y1 - y0 - 3)
            if s[y, x] and wet[y, x]:
                im[y, x:x + 2] = mix("alarm", "bone", .5)
        im[s & (np.abs(u) > .95)] = C["scab-deep"]
        im[s & ((xx == x0 + 4) | (xx == x0 + 5)) & (v > .2) & (v < .9)] = mix("scab", "flesh", .55)
        im[s & ((xx == x0 + 4) | (xx == x0 + 5)) & (v > .66) & (v < .85)] = C["bone-shade"]
    # tarcza: szerokie czerwone pole po prawej i trzy grube kreski
    s = np.isin(mat, [DIAL])
    ys, xs = np.nonzero(np.isin(rest["mat"], [DIAL, HAND]))
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    ang, rr = np.arctan2(xx - cx, cy - yy), np.hypot(xx - cx, yy - cy)
    im[s & (rr > 3.5) & (ang > .75) & (ang < 2.2)] = C["alarm"]
    for a in (-.75, 0):
        x, y = round(cx + np.sin(a) * 6.3), round(cy - np.cos(a) * 6.3)
        q = np.zeros_like(s); q[y - 1:y + 1, x - 1:x + 1] = True
        im[s & q] = C["void"]
    out = np.zeros((N, N, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    # kontur zewnętrzny
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    curse(out, f)
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8)).resize((N * 2, N * 2), 0)


SCR = Path("/tmp/claude-0/s/944135267093/scratchpad")


def preview(strips, dst):
    """podglad.png: v1 i v2 w 240 i 120 px na posadzce, klatki obu taśm z maską zmian; podglad.gif: v1 i v2, 10 kl./s."""
    src = Image.open(SCR / "poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    floor = src.crop((560, 930, 1100, 1070)).resize((1080, 280), 0)
    dark = src.crop((560, 930, 1100, 1060))
    v1 = {k: Image.open(OUT / f"anim_trap_curse_splitter_{k}.png").convert("RGBA") for k in ("idle", "work")}
    old = {k: [v.crop((i * 240, 0, i * 240 + 240, 240)) for i in range(v.width // 240)] for k, v in v1.items()}
    new = dict(zip(("idle", "work"), strips))
    sh = Image.new("RGB", (1920, 1530), tuple(int(v) for v in C["void"]))
    rows = [old["idle"][0], old["work"][5], new["idle"][0], new["work"][5]]
    a = floor.crop((0, 0, 980, 260))
    for i, im in enumerate(rows):
        a.paste(im, (10 + i * 240, 10), im)
    sh.paste(a, (0, 0))
    b = dark
    for i, im in enumerate(rows):                         # kratka 120 ×1, tak jak w grze
        q = im.resize((120, 120), 0)                      # komórka = 1 px
        b.paste(q, (5 + i * 114, 5), q)
    sh.paste(b, (990, 0))
    sh.paste(b.crop((5, 0, 465, 130)).resize((920, 260), 0), (990, 135))
    for r, ims in enumerate(strips):
        st = np.stack([np.asarray(i).astype(int) for i in ims])
        chg = (st != st[:1]).any(-1)
        for i, im in enumerate(ims):
            sh.paste(im, (i * 240, 410 + r * 560), im)
            m = np.asarray(im.convert("L").convert("RGB")) // 2
            m[chg[i]] = C["alarm"]
            sh.paste(Image.fromarray(m), (i * 240, 660 + r * 560))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(24):
        bg = floor.crop((0, 0, 1000, 260))
        for i, im in enumerate((old["idle"], old["work"], new["idle"], new["work"])):
            im = im[t % len(im)]
            q = im.resize((120, 120), 0)
            bg.paste(q, (5 + i * 122, 130), q)
        for i, im in enumerate((new["idle"], new["work"])):
            im = im[t % len(im)]
            bg.paste(im, (510 + i * 245, 10), im)
        gif.append(bg.quantize(128, dither=0))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0, optimize=True)


if __name__ == "__main__":
    raw, F = Path(sys.argv[1]), json.loads((Path(__file__).parent / "frames.json").read_text())
    D = {k: load(raw, f.get("same", k)) for k, f in F.items()}
    settle(list(D.values()))
    rest, strips = D["idle_0"], []
    glow = ("seal", "arc", "jar", "bolt", "node", "sparks", "steam")
    grow = lambda a: a | shift(a, 1, 0) | shift(a, -1, 0) | shift(a, 0, 1) | shift(a, 0, -1)
    live = lambda d: (d["mv"] > 0) | np.isin(d["mat"], [GLASS, WAX])
    for loop in ("idle", "work"):
        ks = [k for k in F if k.startswith(loop)]
        ims = [draw(D[k], F[k], rest) for k in ks]
        sheet = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            sheet.paste(im, (240 * i, 0))
        sheet.save(OUT / f"trap_v2_curse_splitter_{loop}.png", optimize=True)
        strips.append(ims)
        base = np.asarray(ims[0]).astype(int)
        # kontrola: bez poświaty i efektów nic poza ruchomymi częściami (i ich konturem 1 komórki) nie może się zmienić
        for k in ks:
            c = (np.asarray(draw(D[k], {a: b for a, b in F[k].items() if a not in glow}, rest)).astype(int) != base).any(-1)[::2, ::2]
            print(f"  {k}: zmienione {int(c.sum())}, części nieruchome {int((c & ~grow(live(D[k]) | live(rest))).sum())}")
    assert (np.asarray(strips[0][0]) == np.asarray(strips[1][0])).all()
    strips[0][0].save(OUT / "trap_v2_curse_splitter.png", optimize=True)
    for n in ("trap_curse_splitter", "trap_v2_curse_splitter"):
        print(n, "obrys (l, g, p, d):", Image.open(OUT / f"{n}.png").convert("RGBA").getchannel("A").getbbox())
    if len(sys.argv) > 2:
        preview(strips, Path(sys.argv[2]))
