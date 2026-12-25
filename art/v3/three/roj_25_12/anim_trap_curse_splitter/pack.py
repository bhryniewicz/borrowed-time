#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [katalog podglądu] → assets/sprites/v3/roj/anim_trap_curse_splitter_{idle,work}.png.

Render ×8 schodzi do kratki 120×120: materiał i część = większość, ton = średnia; ton na rampę z tokenów palety,
kontur `void-deep`, brzeg od światła, zadrapania; płyn w słojach, tarcze, poświata i gałęzie klątwy rysowane tutaj.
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
IRON, STONE, BRASS, GLASS, KNOB, CLOTH, DIAL, DARK, PLATE, STEEL = range(1, 11)
HAND, MARK = 13, 14
LEVEL = (.42, .58, .3), (.86, .94, .78)       # poziom płynu w słojach: spoczynek, pełne


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    STONE: [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "ash-light", .35), mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4)],
    PLATE: [C["void-deep"], C["iron-shadow"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"]],
    STEEL: [C["void-2"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"]],
    KNOB: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], C["alarm"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .3), mix("scab-deep", "gold-dark", .55), mix("scab-deep", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    CLOTH: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .4)],
    DARK: [C["void-deep"]] * 8,
    DIAL: [C["ash-light"]] * 2 + [C["flesh-dark"]] * 2 + [mix("flesh-dark", "flesh", .5), C["flesh"], C["flesh"], C["bone-shade"]],
    HAND: [C["scab"]] * 8,
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GAIN = {IRON: 1.0, STONE: .86, PLATE: .95, BRASS: 1.05, CLOTH: .88, DIAL: .74, KNOB: .78, STEEL: 1.0}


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


# klątwa: pień od pieczęci do węzła na środku tablicy i trzy gałęzie do słojów (komórki x, y)
TRUNK = [(61, 13), (59, 18), (63, 24), (60, 30), (61, 36)]
FORK = [[(61, 36), (53, 41), (50, 49), (42, 54), (39, 64), (31, 70), (29, 79), (25, 87)],
        [(61, 36), (63, 45), (58, 54), (62, 64), (59, 74), (61, 87)],
        [(61, 36), (69, 42), (71, 48), (80, 55), (82, 63), (91, 71), (92, 78), (97, 87)]]
TWIG = [[(50, 49), (43, 46), (39, 48)], [(71, 48), (79, 45), (83, 47)], [(39, 64), (43, 72)], [(82, 63), (79, 72)]]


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
    b = f.get("bolt")
    if b == "trunk":                                      # jedna gruba klątwa spływa z pieczęci
        bolt(path(TRUNK), 7, 5, 2)
    elif b == "split":                                    # rozszczepienie na trzy
        for t in TWIG:
            bolt(path(t), 5, 3, 0)
        for t in FORK:
            bolt(path(t), 7, 5, 1)
        bolt(path(TRUNK)[-12:], 6, 5, 1)
    elif b == "fade":                                     # dogasające odcinki, węzeł już pusty
        for t in FORK:
            for i, (x, y) in enumerate(path(t)):
                if y > 62 and i % 12 < 9:
                    put(x, y, 5)
                    put(x + 1, y, 3)
    q = f.get("node", 0)                                  # węzeł: krąg z krzyżem
    if q:
        for y in range(36 - q, 37 + q):
            for x in range(61 - q, 62 + q):
                rr = np.hypot(x - 61, y - 36)
                if rr <= q + .3:
                    put(x, y, 7 if rr < q - 1.2 else 5 if rr < q - .2 else 3)
    t = f.get("sparks", 0)                                # iskry: ten sam rój w kolejnych klatkach (t = 1, 2, 3)
    if t:
        rng = np.random.default_rng(7)
        for i in range(24):
            sd, x0 = -1 if i % 2 else 1, (25, 61, 97)[i % 3]
            vx, vy, life = sd * rng.uniform(1.5, 5.5), rng.uniform(-10, -4), rng.uniform(1.6, 3.6)
            if t > life:
                continue
            x, y = int(x0 + sd * 7 + vx * (t - .4)), int(86 + vy * (t - .4) + 2.6 * (t - .4) ** 2)
            put(x, y, max(7 - (t - 1) - i % 3, 3))
            if t < 3:
                put(x - sd, y + 1, 4 - t)


def draw(d, f, rest):
    """d – przebiegi klatki, f – wpis z frames.json, rest – przebiegi spoczynku (punkty odniesienia)."""
    mat, part, z, key = d["mat"], d["part"], d["dep"], d["key"]
    on, full, heat, turn = mat > 0, f.get("full", 0), f.get("heat", 0), f.get("turn", 0) * 2 * np.pi
    # poświata dochodzi tylko tam, gdzie jest wyraźna (bez pojedynczych punktów)
    more = d["jar"] * f.get("jar", 0) + d["seal"] * f.get("seal", 0) + d["arc"] * f.get("arc", 0)
    red = d["red"] + np.where(more > (.1 if f.get("arc", 0) else .2), more, 0)
    yy, xx = np.mgrid[0:N, 0:N]
    grain = (noise(3, 60) - .5) * 1.0 + (noise(5, 24) - .5) * 1.1
    im = np.zeros((N, N, 3))
    # kontury wewnętrzne: na dalszej z dwóch części, przy skoku głębokości; brzeg od światła na bliższej
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .022)
        if dx < 0 or dy < 0:                              # spoiny między blokami kamienia
            line |= (mat == STONE) & (mq == STONE) & (q != part)
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .006)))
    for m, ramp in RAMP.items():
        s = mat == m
        t = np.clip(key * GAIN.get(m, 1), 0, 1) ** 1.15 * 7.6
        if m in (IRON, STONE, PLATE, CLOTH, BRASS, DIAL):
            t = t + grain * (1.5 if m in (STONE,) else .9)
        t = np.where(rim & (key > .3) & (m not in (DARK, HAND, DIAL)), t + 1.3, t)
        im[s] = pick(ramp, np.where(t < 0, 0, t))[s]
    im[line] = C["void-deep"]
    # znak pieczęci na proporcu: pierścień z krzyżem
    c = mat == CLOTH
    ys, xs = np.nonzero(rest["mat"] == CLOTH)
    cv = np.clip((yy - ys.min()) / 28, 0, 1)
    bx, by = xs.min() + 5 + np.round(1.7 * cv * (np.sin(f["wind"] - cv * 1.6) + np.sin(cv * 1.6))), ys.min() + 12
    rr = np.hypot(xx - bx, yy - by)
    im[c & ((np.abs(rr - 3) < .55) | (np.abs(xx - bx) < .6) & (np.abs(yy - by) < 5.5) | (np.abs(yy - by + 1) < .6) & (rr < 3))] = mix("scab", "flesh", .35)
    # wżery w kamieniu, zadrapania na żelazie
    rng = np.random.default_rng(4)
    for y, x in rng.integers(0, N, (420, 2)):
        if mat[y, x] == STONE and not line[y, x]:
            im[y, x] = C["void-2"]
        elif mat[y, x] == IRON and not line[y, x] and key[y, x] > .5 and x + 1 < N and mat[y, x + 1] == IRON:
            im[y, x:x + 2] = C["ash-light"] if x % 2 else C["wall-seam"]
    # blask żaru na żelazie i kamieniu: skokami
    lit = on & ~np.isin(mat, [GLASS, MARK, CLOTH, DIAL, HAND, KNOB])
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
        h = 1.3 + heat - 1.7 * u * u + (n - .5) * 3 + (.5 + .8 * full) * np.clip(v / np.maximum(top, .01), 0, 9)
        im[s & wet] = pick(HEAT, np.clip(h, 0, 7 if heat > 1.5 else 5))[s & wet]
        up = shift(s & wet, 0, 1, False)
        im[s & wet & ~up] = C["bone"] if heat > 1.5 else C["alarm"] if full > .5 else C["blood"]
        rng = np.random.default_rng(20 + j)
        for _ in range(2 + round(5 * full)):                     # bąble
            x, y = rng.integers(x0 + 4, x1 - 2), rng.integers(y0 + 2, y1 - 1)
            y = y0 + 2 + (y - y0 - 2 - round(f.get("turn", 0) * (y1 - y0 - 3))) % (y1 - y0 - 3)
            if s[y, x] and wet[y, x]:
                im[y, x] = mix("alarm", "bone", .45) if full > .3 else C["alarm"]
        im[s & (np.abs(u) > .95)] = C["scab-deep"]
        im[s & (xx == x0 + 4) & (v > .2) & (v < .9)] = mix("scab", "flesh", .55)
        im[s & (xx == x0 + 4) & (v > .62) & (v < .85)] = C["bone-shade"]
    im[mat == MARK] = HEAT[f.get("mark", 1)]
    # tarcze: kreski i czerwone pole przy prawym końcu
    for q in set(part[mat == DIAL]):
        s = part == q
        ys, xs = np.nonzero(s)
        cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
        for a in (-2.0, -1.0, 0, 1.0, 1.55, 1.85, 2.1):
            x, y = round(cx + np.sin(a) * 4.4), round(cy - np.cos(a) * 4.4)
            if s[y, x]:
                im[y, x] = C["alarm"] if a > 1.2 else C["void"]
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
    """podglad.png: klatki 1:1 + maska zmian + 50% na posadzce; podglad.gif: obie pętle ×2, 10 kl./s."""
    floor = Image.open(SCR / "poprawki/walka_v3/maszyny_zycie.png").convert("RGB").crop((300, 600, 860, 860))
    sh = Image.new("RGB", (1920, 1290), (0x1b, 0x1a, 0x1d))
    y = 0
    for ims in strips:
        st = np.stack([np.asarray(i).astype(int) for i in ims])
        chg = (st != st[:1]).any(-1)
        for i, im in enumerate(ims):
            sh.paste(im, (i * 240, y), im)
            m = np.asarray(im.convert("L").convert("RGB")) // 2
            m[chg[i]] = (0xe0, 0x30, 0x40)
            sh.paste(Image.fromarray(m), (i * 240, y + 240))
        y += 480
    small = [strips[0][0], strips[1][3], strips[1][5], strips[1][6]]
    b = floor.crop((0, 0, 540, 150)), floor.crop((0, 0, 540, 150))
    for bg, flt in zip(b, (Image.NEAREST, Image.LANCZOS)):
        for i, im in enumerate(small):
            q = im.resize((120, 120), flt)
            bg.paste(q, (10 + i * 132, 15), q)
    for i, bg in enumerate(b):
        sh.paste(bg.resize((960, 267), 0), (i * 960, 990))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(24):
        bg = floor.crop((0, 0, 520, 250))
        for i, ims in enumerate(strips):
            im = ims[t % len(ims)]
            bg.paste(im, (10 + i * 260, 5), im)
        gif.append(bg.resize((1040, 500), 0).quantize(128, dither=0))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0, optimize=True)


if __name__ == "__main__":
    raw, F = Path(sys.argv[1]), json.loads((Path(__file__).parent / "frames.json").read_text())
    D = {k: load(raw, f.get("same", k)) for k, f in F.items()}
    settle(list(D.values()))
    rest, strips = D["idle_0"], []
    for loop in ("idle", "work"):
        ks = [k for k in F if k.startswith(loop)]
        ims = [draw(D[k], F[k] | {"loop": loop}, rest) for k in ks]
        sheet = Image.new("RGBA", (240 * len(ims), 240))
        for i, im in enumerate(ims):
            sheet.paste(im, (240 * i, 0))
        sheet.save(OUT / f"anim_trap_curse_splitter_{loop}.png", optimize=True)
        strips.append(ims)
        base = np.asarray(ims[0]).astype(int)
        ref = np.asarray(Image.open(OUT / "trap_curse_splitter.png").convert("RGBA")).astype(int)
        print(loop, sheet.size, "klatka 0 vs sprite spoczynku:", int((base != ref).any(-1).sum()) // 4, "komórek różnicy")
        for k, im in zip(ks, ims):
            c = (np.asarray(im).astype(int) != base).any(-1)[::2, ::2]
            st = c & (D[k]["mv"] == 0) & (rest["mv"] == 0) & (D[k]["mat"] == rest["mat"]) & (rest["mat"] > 0) & ~np.isin(rest["mat"], [GLASS, MARK])
            print(f"  {k}: zmienione {int(c.sum())}, w tym części nieruchome {int(st.sum())}")
    if len(sys.argv) > 2:
        preview(strips, Path(sys.argv[2]))
