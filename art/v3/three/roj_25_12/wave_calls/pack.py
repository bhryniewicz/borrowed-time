#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> → assets/sprites/v3/roj/wave_calls_*.png (piksel 2 px).

Render ×4 schodzi do kratki: materiał i część = większość, ton = średnia; ton na rampę z tokenów palety, kontur
`void-deep`, brzeg od światła. Iskry i kurz uderzenia, zużycie tuszu i płytki blask żaru rysowane tutaj.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
S = 4
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, STONE, BRASS, FIELD, WAX, CLOTH, PAPER, INK, EMBER, WOOD, HORN, SAND, GLASS, DARK, STEEL = range(1, 16)
# w, h, margines x, y, liczba klatek (jak w scene.js)
KINDS = {"start": (260, 70, 30, 15, 6), "cleared": (190, 76, 20, 18, 6), "miniboss": (300, 90, 26, 13, 8),
         "boss": (360, 112, 30, 14, 8), "prep": (210, 48, 0, 0, 1)}
HIT = 2


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"]],
    STEEL: [C["iron-shadow"], C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4), mix("ash-light", "flesh-dark", .8), C["flesh-dark"]],
    STONE: [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6), C["ash-light"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .35), mix("scab-deep", "gold-dark", .65), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    FIELD: [C["void-deep"]] * 3 + [C["iron-shadow"]] * 5,
    DARK: [C["void-deep"]] * 5 + [C["iron-shadow"]] * 3,
    WAX: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], C["alarm"]],
    CLOTH: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .4)],
    PAPER: [C["flesh-dark"], C["flesh-dark"], C["flesh"], C["flesh"], mix("flesh", "bone-shade", .5), C["bone-shade"], C["bone-shade"], mix("bone-shade", "bone", .5)],
    WOOD: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "flesh-dark", .5)],
    HORN: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "flesh-dark", .4), mix("scab-dark", "flesh-dark", .75), C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"]],
    SAND: [C["bone-shade"]] * 4 + [C["bone"]] * 4,
    GLASS: [C["ash-light"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh-dark"], C["flesh-dark"], C["flesh"], C["bone"]],
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GRAIN = {IRON: .9, STEEL: .7, STONE: 1.7, BRASS: .7, PAPER: .7, WOOD: .8, CLOTH: .9, WAX: .4, HORN: .6}
GAIN = {PAPER: .95, FIELD: 1, STEEL: .95}


def shift(a, dx, dy, fill=0):
    H, W = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def noise(seed, shape, cell):
    H, W = shape
    g = np.random.default_rng(seed).random((H // cell + 2, W // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC))


def draw(raw, k, i):
    w, h, px, py, n = KINDS[k]
    W, H = w + 2 * px, h + 2 * py
    blk = lambda a: a.reshape(H, S, W, S).swapaxes(1, 2).reshape(H, W, S * S)
    ii = np.asarray(Image.open(raw / f"{k}_{i}_id.png").convert("RGBA")).astype(int)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 65536 + ii[..., 2] * 256 + ii[..., 1], 0))
    ch = lambda p: blk(np.asarray(Image.open(raw / f"{k}_{i}_{p}.png").convert("RGBA"))[..., 0].astype(float) / 255)
    cnt = (code[..., None] == code[..., None, :]).sum(-1)
    cnt = np.where((code == 0) & (cnt <= S * S * .5), 0, cnt)
    best = np.take_along_axis(code, cnt.argmax(-1)[..., None], -1)[..., 0]
    m = code == best[..., None]
    avg = lambda a: (a * m).sum(-1) / np.maximum(m.sum(-1), 1)
    mat, part, z, key = best >> 16, best & 65535, avg(ch("dep")), avg(ch("key"))
    on = mat > 0
    yy, xx = np.mgrid[0:H, 0:W]
    grain = (noise(3, (H, W), 2) - .5) + (noise(5, (H, W), 6) - .5) * 1.2
    im = np.zeros((H, W, 3))
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .02) & ~np.isin(mat, [INK, FIELD])
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .006)))
    for mm, ramp in RAMP.items():
        s = mat == mm
        t = np.clip(key * GAIN.get(mm, 1), 0, 1) ** 1.1 * 7.7 + grain * GRAIN.get(mm, 0)
        t = np.where(rim & (key > .3) & (mm not in (DARK, FIELD, PAPER, SAND)), t + 1.2, t)
        im[s] = np.array(ramp)[np.clip(t, 0, 7).astype(int)][s]
    im[line] = C["void-deep"]
    # rysy na żelazie
    rng = np.random.default_rng(4)
    for y, x in zip(rng.integers(0, H, W), rng.integers(0, W - 3, W)):
        if (mat[y, x:x + 3] == IRON).all() and not line[y, x:x + 3].any() and key[y, x] > .4:
            im[y, x:x + 3] = C["ash-light"] if x % 2 else C["void-2"]
    # tusz: nierówny odcisk, świeży jaśniejszy
    ink = mat == INK
    if ink.any():
        wear = noise(9, (H, W), 5) * .6 + noise(10, (H, W), 2) * .4
        im[ink] = (C["alarm"] if i == HIT + 1 else C["blood"])
        im[ink & (wear < .36)] = mix("blood", "flesh", .45)
        im[ink & (wear < .25)] = C["flesh"]
    # żar i jego blask na sąsiednim metalu
    e = mat == EMBER
    if e.any():
        flare = k in ("boss", "miniboss") and i == n - 2
        glow = np.zeros((H, W))
        for y, x in zip(*np.nonzero(e)):
            glow += np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (60 if flare else 26))
        if k == "boss":
            glow *= np.where(np.abs(xx - W / 2) > 90, .3, 1)
        glow = np.floor(np.clip(glow / 26, 0, 1) * 6) / 6
        lit = on & ~e & ~np.isin(mat, [FIELD, INK])
        a = (glow * .6 * np.where(line, .3, 1))[..., None]
        im = np.where(lit[..., None], im * (1 - a) + C["alarm"] * a, im)
        inner = e.copy()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            inner &= shift(e, dx, dy, False)
        im[e] = HEAT[4]
        im[inner] = HEAT[7 if flare else 5]
        big = inner & (noise(7, (H, W), 4) > .52)
        im[big] = HEAT[7 if flare else 6]
        if k == "boss":                                    # latarnie: żar od dołu, u góry gaśnie; oczy bez zmian
            lampy = e & (np.abs(xx - W / 2) > 90)
            if lampy.any():
                ys = np.nonzero(lampy)[0]
                v = (yy - ys.min()) / max(np.ptp(ys), 1)
                lv = v * 4.2 + (noise(7, (H, W), 4) - .5) * 2.2 + (1.8 if flare else 0)
                im[lampy] = np.array(HEAT)[np.clip(lv, 0, 6).astype(int)][lampy]
    out = np.zeros((H, W, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (0, 2), (1, 2), (1, 1)):   # dół o komórkę grubszy = twardy cień
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    if k == "prep":                                        # klepsydra położona na boku: piasek leży, nie spada
        for u in range(-9, 10):
            hh = 6 if abs(u) > 7 else min(1 + int(abs(u) * .8), 5)
            for v in range(-hh, hh + 1):
                c = (C["gold"] if v < -2 or u in (-9, 8) and v < 3 else C["gold-dark"]) if abs(u) > 7 else \
                    C["flesh"] if v == -hh else C["flesh-dark"] if v == hh or u == 0 else \
                    C["bone-shade"] if v >= 1 else C["bone"] if v == 2 - hh and u in (-5, 5) else C["void-2"]
                out[h - 18 + v, 30 + u] = [*c, 255]
    if n > 1 and HIT <= i <= HIT + 2:
        sparks(out, k, i - HIT, w, h, px, py)
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8))


def sparks(out, k, t, w, h, px, py):
    """Kurz i iskry spod krawędzi: lecą na zewnątrz przez trzy klatki; tylko tam, gdzie tło jest puste."""
    H, W = out.shape[:2]
    rng = np.random.default_rng(21)
    free = out[..., 3] == 0
    cols = ["bone", "bone-shade", "flesh"] if k in ("start", "cleared") else ["bone", "alarm", "blood"]
    reach = {"start": 11, "cleared": 11, "miniboss": 11, "boss": 13}[k]
    for j in range(int((w + h) / 4)):
        u = rng.random() * 2 * (w + h)
        x, y, dx, dy = ((u, 0, 0, -1) if u < w else (w, u - w, 1, 0) if u < w + h else (u - w - h, h, 0, 1) if u < 2 * w + h else (0, u - 2 * w - h, -1, 0))
        dx, dy = dx + (x / w - .5) * .9, dy + (y / h - .5) * .5
        v, big = .2 + rng.random() ** 1.4 * .95, rng.random() < .3
        r = (2.5, 7.5, 11)[t] / 11 * reach * v + (0 if t else 2)
        X, Y = px + x + dx * r, py + y + dy * r
        if big:                                            # obłoczek kurzu
            q = (2.6, 2.2, 1.2)[t]
            for yy in range(int(Y - 3), int(Y + 4)):
                for xx in range(int(X - 4), int(X + 5)):
                    if 0 <= yy < H and 0 <= xx < W and free[yy, xx] and ((xx - X) / 1.4) ** 2 + (yy - Y) ** 2 < q * q:
                        out[yy, xx] = [*C["ash-light" if yy < Y else "panel"], 255]
        elif t < 2 or v > .6:
            for s in range((5, 3, 1)[t]):
                xx, yy = int(X + dx * s), int(Y + dy * s)
                if 0 <= yy < H and 0 <= xx < W and free[yy, xx]:
                    out[yy, xx] = [*C[cols[min(t + (s < 1), 2)]], 255]


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    OUT.mkdir(parents=True, exist_ok=True)
    for k, (w, h, px, py, n) in KINDS.items():
        if not (raw / f"{k}_{n - 1}_key.png").exists():
            continue
        fr = [draw(raw, k, i) for i in range(n)]
        up = lambda im: im.resize((im.width * 2, im.height * 2), 0)
        up(fr[-1].crop((px, py, px + w, py + h))).save(OUT / f"wave_calls_{k}.png", optimize=True)
        if n > 1:
            st = Image.new("RGBA", (fr[0].width * n, fr[0].height))
            for i, f in enumerate(fr):
                st.paste(f, (i * f.width, 0))
            up(st).save(OUT / f"wave_calls_{k}_in.png", optimize=True)
        a = np.asarray(fr[-1])[..., 3].copy()
        a[py:py + h, px:px + w] = 0
        print(k, (w * 2, h * 2), "klatka", (fr[0].width * 2, fr[0].height * 2), "x", n, "poza kadrem:", int((a > 0).sum()))
