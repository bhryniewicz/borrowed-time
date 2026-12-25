#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> → assets/sprites/v3/roj/trap_seal_generator{,_work}.png (240×240, piksel 2 px).

Render ×8 schodzi do kratki 120×120: materiał i część = większość, ton = średnia; ton na rampę z tokenów palety,
kontur `void-deep`, brzeg od światła, zadrapania; żar, płomień i błysk pieczęci rysowane tutaj.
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
IRON, STONE, BRASS, GLASS, FIRE, CLOTH, DIAL, DARK, SEAL, FLASH, DIE, RING, HAND, MARK = range(1, 15)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    STONE: [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "ash-light", .35), mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4)],
    DIE: [C["void"], C["void-2"], C["panel"], mix("panel", "ash-light", .6), C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .3), mix("scab-deep", "gold-dark", .55), mix("scab-deep", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    CLOTH: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .4)],
    DARK: [C["void-deep"]] * 8,
    DIAL: [C["flesh-dark"]] * 4 + [C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"]],
    HAND: [C["scab"]] * 8,
    SEAL: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"]],
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GAIN = {IRON: 1.0, STONE: .86, DIE: 1.0, BRASS: 1.05, CLOTH: 1.15, DIAL: 1.1, SEAL: .8}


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
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 256 + ii[..., 1], 0))
    ch = lambda n: blk(np.asarray(Image.open(raw / f"{k}_{n}.png").convert("RGBA"))[..., 0].astype(float) / 255)
    dep, key, red = ch("dep"), ch("key"), ch("red")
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
    avg = lambda a: (a * m).sum(-1) / np.maximum(m.sum(-1), 1)
    return best >> 8, best & 255, avg(dep), avg(key), avg(red)


def pick(ramp, t):
    return np.array(ramp)[np.clip(t.astype(int), 0, len(ramp) - 1)]


def draw(raw, k):
    mat, part, z, key, red = load(raw, k)
    on, work = mat > 0, k == "work"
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
        if m in (IRON, STONE, DIE, CLOTH, BRASS):
            t = t + grain * (1.5 if m in (STONE, DIE) else .9)
        t = np.where(rim & (key > .3) & (m not in (DARK, HAND, DIAL)), t + 1.3, t)
        im[s] = pick(ramp, np.where(t < 0, 0, t))[s]
    im[line] = C["void-deep"]
    # znak pieczęci na proporcu: pierścień z krzyżem
    c = mat == CLOTH
    ys, xs = np.nonzero(c)
    bx, by = xs.min() + 5.5, ys.min() + 15
    rr = np.hypot(xx - bx, yy - by)
    im[c & ((np.abs(rr - 3.6) < .55) | (np.abs(xx - bx) < .6) & (np.abs(yy - by) < 6.5) | (np.abs(yy - by + 1) < .6) & (rr < 3.6))] = mix("scab", "flesh", .35)
    # wżery w kamieniu, zadrapania na żelazie
    rng = np.random.default_rng(4)
    for y, x in rng.integers(0, N, (420, 2)):
        if mat[y, x] == STONE and not line[y, x]:
            im[y, x] = C["void-2"]
        elif mat[y, x] == IRON and not line[y, x] and key[y, x] > .5 and x + 1 < N and mat[y, x + 1] == IRON:
            im[y, x:x + 2] = C["ash-light"] if x % 2 else C["wall-seam"]
    # blask żaru na żelazie i kamieniu: skokami
    lit = on & ~np.isin(mat, [GLASS, FIRE, FLASH, RING, MARK, CLOTH, DIAL, HAND])
    e = np.floor(np.clip(red * (1.0 if not work else .95) + grain * .06, 0, 1) * 7) / 7
    hot = pick(HEAT, e * 5.2)
    a = (np.clip(e * 1.15 - .08, 0, .8) * np.where(line, .35, 1))[..., None]
    im = np.where(lit[..., None], im * (1 - a) + hot * a, im)
    # szklany cylinder: jądro żaru od dołu, języki, ciemne ścianki, refleks z lewej
    g = mat == GLASS
    if g.any():
        ys, xs = np.nonzero(g)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        u, v = (xx - (x0 + x1) / 2) / ((x1 - x0) / 2), (yy - y0) / (y1 - y0)
        n = noise(11, 34) * .6 + noise(12, 17) * .4
        h = 1.6 + 4.6 * v * (1 - .55 * u * u) + (n - .5) * 4.2 - 2.0 * u ** 4 + (1.6 if work else 0)
        col = pick(HEAT, np.clip(h, 0, 7))
        im[g] = col[g]
        im[g & (np.abs(u) > .93)] = C["scab-dark"]
        im[g & (xx == x0 + 3) & (v < .72) & (v > .1)] = C["flesh"]
        im[g & (xx == x0 + 3) & (v < .3) & (v > .1)] = C["bone"]
        im[g & (xx == x1 - 3) & (v > .2) & (v < .55)] = mix("blood", "flesh", .4)
    f = mat == FIRE
    ys, xs = np.nonzero(f)
    d = np.hypot((xx - xs.mean()) / 4, (yy - ys.max() + 1.5) / 5)
    im[f] = pick(HEAT, np.clip(6.6 - d * 3.4 + grain * 1.5, 1, 7))[f]
    im[mat == MARK] = C["alarm"] if work else C["blood"]
    # stół: pieczęć w spoczynku tli się obrysem i krzyżem
    s = mat == SEAL
    if s.any() and not work:
        ys, xs = np.nonzero(s)
        cx = 60.75
        cy = (ys.min() + ys.max()) / 2
        rr = np.hypot((xx - cx) / 17, (yy - cy) / 4.3)
        im[s & (rr > .72) & (rr < .98)] = C["blood"]
        im[s & (np.abs(xx - cx) < 1) | s & (np.abs(yy - cy) < .6) & (np.abs(xx - cx) < 9)] = C["blood"]
    out = np.zeros((N, N, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    # kontur zewnętrzny
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    if work:
        fl = mat == FLASH
        ys, xs = np.nonzero(fl)
        cx, cy = 60.75, ys.max() - 5.0
        rr = np.hypot((xx - cx) / 23, (yy - cy) / 5.8)
        out[fl, :3] = pick(HEAT, np.clip(9.4 - rr * 3.6, 5, 7))[fl]
        out[fl & (xx % 5 == 0) & (rr > .86), :3] = C["blood"]     # znaki pieczęci na obwodzie
        out[mat == RING, :3] = C["alarm"]
        # snopy światła spod matrycy na boki i iskry
        rng = np.random.default_rng(8)
        for x in range(33, 88):
            u = abs(x - cx) / 27
            hgt = int((1 - abs(u - .82) * 3.2) * 9 + rng.integers(-1, 3)) if u > .6 else 0
            for i in range(max(hgt, 0)):
                y = int(cy + 5 * np.sqrt(max(0, 1 - min(u, 1) ** 2))) - i
                q = .8 * (1 - i / hgt) ** 1.2
                c = HEAT[6] if i < 2 else HEAT[5] if i < 5 else HEAT[3]
                if out[y, x, 3] == 0 or mat[y, x] == DIE:
                    base = out[y, x]
                    out[y, x] = [*(c if base[3] == 0 else base[:3] * (1 - q) + c * q), max(base[3], round(q * 4) / 4 * 255)]
                else:
                    out[y, x, :3] = out[y, x, :3] * (1 - q) + c * q
        for x, y, c in ((29, 72, 6), (33, 66, 5), (25, 79, 5), (90, 70, 6), (86, 64, 5), (94, 77, 5), (37, 60, 4), (82, 59, 4), (22, 70, 4), (39, 74, 7), (81, 73, 7)):
            out[y, x] = [*HEAT[c], 255]
            if c > 5:
                out[y + 1, x] = [*HEAT[c - 1], 255]
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8)).resize((N * 2, N * 2), 0)


def preview(ims, dst):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB").crop((300, 600, 860, 860))
    dark = Image.new("RGB", (560, 260), (0x1b, 0x1a, 0x1d))
    rows = []
    for bg in (dark, floor):
        b = bg.copy()
        for i, im in enumerate(ims):
            b.paste(im, (20 + i * 270, 10), im)
        rows.append(b)
    sh = Image.new("RGB", (1680, 260 + 1560))
    sh.paste(rows[0], (0, 0)); sh.paste(rows[1], (570, 0))
    for i, b in enumerate(rows):
        sh.paste(b.resize((1680, 780), 0), (0, 260 + i * 780))
    sh.save(dst)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    ims = [draw(raw, k) for k in ("idle", "work")]
    OUT.mkdir(parents=True, exist_ok=True)
    for im, n in zip(ims, ("", "_work")):
        im.save(OUT / f"trap_seal_generator{n}.png", optimize=True)
        print(n or "idle", im.size, im.getbbox())
    if len(sys.argv) > 2:
        preview(ims, sys.argv[2])
