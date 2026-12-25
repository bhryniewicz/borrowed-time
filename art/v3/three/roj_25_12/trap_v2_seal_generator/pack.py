#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_seal_generator{,_idle,_work}.png.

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
IRON, STONE, BRASS, GLASS, FIRE, CLOTH, DIAL, DARK, SEAL, FLASH, DIE, RING, WAX, MARK, ENAMEL = range(1, 16)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    STONE: [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "ash-light", .35), mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4)],
    DIE: [C["void"], C["void-2"], C["panel"], mix("panel", "ash-light", .6), C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh"]],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .3), mix("scab-deep", "gold-dark", .55), mix("scab-deep", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"]],
    CLOTH: [C["scab-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"]],
    DARK: [C["void-deep"]] * 8,
    DIAL: [C["bone-shade"]] * 3 + [C["bone"]] * 5,
    WAX: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .6), C["scab"], C["scab"], mix("scab", "blood", .6), C["blood"], C["alarm"]],
    ENAMEL: [C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["scab"], C["scab"], C["blood"], C["blood"]],
    SEAL: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"]],
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GAIN = {IRON: 1.12, STONE: .95, DIE: 1.1, BRASS: 1.05, CLOTH: 1.15, DIAL: 1.1, SEAL: .8}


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
    d = {n: (ch(n) * m).sum(-1) / np.maximum(m.sum(-1), 1) for n in ("dep", "key", "red", "burst")}
    return d | {"code": best, "mat": best >> 16, "part": best >> 8 & 255, "mv": best & 255}


def settle(fr):
    """Części nieruchome biorą głębokość i światło z pierwszej klatki, w której je widać – zero migotania."""
    zc, zd, zk = np.zeros((N, N), int), np.zeros((N, N)), np.zeros((N, N))
    for d in fr:
        s = d["mv"] == 0
        new = s & (zc == 0)
        zc[new], zd[new], zk[new] = d["code"][new], d["dep"][new], d["key"][new]
        same = s & (zc == d["code"])
        d["dep"], d["key"] = np.where(same, zd, d["dep"]), np.where(same, zk, d["key"])


def pick(ramp, t):
    return np.array(ramp)[np.clip(t.astype(int), 0, len(ramp) - 1)]


def draw(d, f, rest):
    """d – przebiegi klatki, f – wpis z frames.json, rest – przebiegi spoczynku (punkty odniesienia)."""
    mat, part, z, key, ram = d["mat"], d["part"], d["dep"], d["key"], d["mv"] == 1
    on, n_, heat, turn = mat > 0, f["n"], f.get("heat", 0), f.get("turn", 0) * 2 * np.pi
    # nieruchome części trzymają blask spoczynku; w pracy dochodzi tylko wyraźna poświata (bez pojedynczych punktów)
    same = (d["mv"] == 0) & (d["code"] == rest["code"])
    more = d["red"] * (1 + heat * .12) - rest["red"]
    calm = rest["red"] + (np.where(more > .12, more, 0) if f["loop"] == "work" else 0)
    burst = d["burst"] * f.get("burst", 0)
    red = np.where(same, calm, d["red"] * (1 + heat * .06)) + np.where(burst > .07, burst, 0)
    yy, xx = np.mgrid[0:N, 0:N]
    grain = (noise(3, 60) - .5) * 1.0 + (noise(5, 24) - .5) * 1.1
    grain0, grain = grain, np.where(ram, np.roll(grain, -n_, 0), grain)          # faktura jedzie z suwakiem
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
            t = t + grain * (1.0 if m in (STONE, DIE) else .5)
        t = np.where(rim & (key > .3) & (m not in (DARK, DIAL, ENAMEL)), t + 1.3, t)
        im[s] = pick(ramp, np.where(t < 0, 0, t))[s]
    im[line] = C["void-deep"]
    # gruby jasny krzyż na proporcu
    c = mat == CLOTH
    ys, xs = np.nonzero(rest["mat"] == CLOTH)
    cv = np.clip((yy - ys.min()) / 38, 0, 1)
    bx, by = xs.min() + 7 + np.round(2.2 * cv * (np.sin(f["wind"] - cv * 1.6) + np.sin(cv * 1.6))), ys.min() + 14
    im[c & ~line & ((np.abs(xx - bx) < 1.6) & (np.abs(yy - by) < 8.6) | (np.abs(yy - by + 2) < 1.6) & (np.abs(xx - bx) < 4.6))] = C["bone-shade"]
    # tabliczka: ciemna ramka, jasny „napis” z trzech klocków
    ys, xs = np.nonzero(mat == ENAMEL)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    e = mat == ENAMEL
    im[e & ((yy == y1) | (xx == x1))] = C["scab-dark"]
    im[e & ((yy == y0) | (xx == x0))] = C["blood"]
    tx = xx - x0
    im[e & (np.abs(yy - (y0 + y1) / 2) < 1.1) & ((tx >= 5) & (tx < 11) | (tx >= 13) & (tx < 22) | (tx >= 24) & (tx < 30))] = C["bone-shade"]
    # manometr: czerwone pole i gruba wskazówka
    d_ = mat == DIAL
    ys, xs = np.nonzero(d_)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    an, rr = np.arctan2(xx - cx, cy - yy), np.hypot(xx - cx, yy - cy)      # 0 = góra, plus = w prawo
    im[d_ & (an > .75) & (an < 2.5) & (rr > 3.4)] = C["blood"]
    hx, hy = np.sin(-f["hand"]), -np.cos(f["hand"])
    al, ac = (xx - cx) * hx + (yy - cy) * hy, np.abs((xx - cx) * hy - (yy - cy) * hx)
    im[d_ & (al > -1.6) & (al < 6.2) & (ac < 1.05)] = C["void-deep"]
    # wżery w kamieniu, zadrapania na żelazie
    rng = np.random.default_rng(4)
    pts = rng.integers(0, N, (110, 2))
    for y, x in [(y, x) for y, x in pts if not ram[y, x]] + [(y - n_, x) for y, x in pts if 0 <= y - n_ < N and ram[y - n_, x]]:
        if mat[y, x] == STONE and not line[y, x]:
            im[y, x] = C["void-2"]
        elif mat[y, x] == IRON and not line[y, x] and key[y, x] > .5 and x + 1 < N and mat[y, x + 1] == IRON:
            im[y, x:x + 2] = C["ash-light"] if x % 2 else C["wall-seam"]
    # blask żaru na żelazie i kamieniu: skokami
    lit = on & ~np.isin(mat, [GLASS, FIRE, FLASH, RING, MARK, CLOTH, DIAL, WAX, ENAMEL])
    e = np.floor(np.clip(red + grain * .06, 0, 1) * 7) / 7
    hot = pick(HEAT, e * 5.2)
    a = (np.clip(e * 1.15 - .08, 0, .8) * np.where(line, .35, 1))[..., None]
    im = np.where(lit[..., None], im * (1 - a) + hot * a, im)
    # szklany cylinder: jądro żaru od dołu, języki, ciemne ścianki, refleks z lewej
    g = mat == GLASS
    if g.any():
        ys, xs = np.nonzero(rest["mat"] == GLASS)
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min() - n_, ys.max() - n_
        u, v = (xx - (x0 + x1) / 2) / ((x1 - x0) / 2), (yy - y0) / (y1 - y0)
        n = .5 + (noise(11, 34) * .6 + noise(12, 17) * .4 - .5) * np.cos(turn) + (noise(21, 34) * .6 + noise(22, 17) * .4 - .5) * np.sin(turn)
        n = np.roll(n, -n_, 0)
        h = 1.6 + 4.6 * v * (1 - .55 * u * u) + (n - .5) * 4.2 - 2.0 * u ** 4 + heat
        col = pick(HEAT, np.clip(h, 0, 7))
        im[g] = col[g]
        im[g & (np.abs(u) > .93)] = C["scab-dark"]
        im[g & (np.abs(xx - x0 - 4.5) < 1) & (v < .75) & (v > .1)] = C["flesh"]
        im[g & (np.abs(xx - x0 - 4.5) < 1) & (v < .4) & (v > .1)] = C["bone"]
        im[g & (xx == x1 - 4) & (v > .2) & (v < .55)] = mix("blood", "flesh", .4)
    fi = mat == FIRE
    ys, xs = np.nonzero(fi)
    q = np.hypot((xx - xs.mean()) / 4, (yy - ys.max() + 1.5) / 5)
    im[fi] = pick(HEAT, np.clip(6.6 + f.get("oven", 0) - q * (3.4 + .5 * np.sin(turn)) + grain0 * 1.5 * np.cos(turn) + (noise(31, 40) - .5) * 3 * np.sin(turn), 1, 7))[fi]
    im[mat == MARK] = [C["bone-shade"], C["bone"], HEAT[7]][f.get("mark", 0)]
    w = (mat == WAX) & ~line
    im[w] = np.minimum(im[w] * (1 + .16 * f.get("mark", 0)), 255)
    # stół: pieczęć w spoczynku tli się obrysem i krzyżem
    s = mat == SEAL
    ys, xs = np.nonzero(rest["mat"] == SEAL)
    cx, cy = 60.75, (ys.min() + ys.max()) / 2
    rr = np.hypot((xx - cx) / 20.5, (yy - cy) / ((ys.max() - ys.min() + 1) / 2))
    sig = s & ((rr > .7) | (np.abs(xx - cx) < 2.1) | (np.abs(yy - cy) < 1.1))
    sh = f.get("seal", 0)                                 # świeżo wybita pieczęć stygnie
    if sh:
        im[s] = pick(HEAT, np.full((N, N), sh - 3))[s]
    im[sig] = HEAT[max(sh, 3)]
    out = np.zeros((N, N, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    # kontur zewnętrzny
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = [*C["void-deep"], 255]
    if f.get("flash"):
        fl = mat == FLASH
        ys, xs = np.nonzero(fl)
        cx, cy = 60.75, ys.max() - 7.0
        rr = np.hypot((xx - cx) / 25, (yy - cy) / 7.5)
        out[fl, :3] = pick(HEAT, np.clip(9.4 - rr * 3.6, 5, 7))[fl]
        out[fl & (xx % 5 == 0) & (rr > .86), :3] = C["blood"]     # znaki pieczęci na obwodzie
        out[mat == RING, :3] = C["alarm"]
        # snopy światła spod matrycy na boki i iskry
        rng = np.random.default_rng(8)
        for x in range(29, 93):
            u = abs(x - cx) / 30
            hgt = int((1 - abs(u - .82) * 3.2) * 9 + rng.integers(-1, 3)) if u > .6 else 0
            for i in range(max(hgt, 0)):
                y = int(cy + 7 * np.sqrt(max(0, 1 - min(u, 1) ** 2))) - i
                q = .8 * (1 - i / hgt) ** 1.2
                c = HEAT[6] if i < 2 else HEAT[5] if i < 5 else HEAT[3]
                if out[y, x, 3] == 0 or mat[y, x] == DIE:
                    base = out[y, x]
                    out[y, x] = [*(c if base[3] == 0 else base[:3] * (1 - q) + c * q), max(base[3], round(q * 4) / 4 * 255)]
                else:
                    out[y, x, :3] = out[y, x, :3] * (1 - q) + c * q
    # iskry: ten sam rój w kolejnych klatkach po uderzeniu (t = 1, 2, 3)
    t = f.get("sparks", 0)
    if t:
        rng = np.random.default_rng(12)
        for i in range(16):
            sd = -1 if i % 2 else 1
            vx, vy, x0, life = sd * rng.uniform(1, 9), rng.uniform(-16, -4), cx + sd * rng.uniform(20, 27), rng.uniform(1.9, 3.8)
            if t > life:
                continue
            x, y = x0 + vx * (t - .4), cy + 1 + vy * (t - .4) + 3.2 * (t - .4) ** 2
            c = max(7 - (t - 1) - i % 3, 3)
            for j in range(3 - t if t < 3 else 1):        # smuga w stronę, z której leci
                X, Y = int(x - sd * j), int(y - np.sign(vy + 6.4 * (t - .4)) * j)
                if 0 <= X < N - 1 and 0 <= Y < N - 1:
                    out[Y:Y + 2, X:X + 2] = [*HEAT[max(c - 2 * j, 1)], 255]
    # para z wydmuchu: kłęby z twardą krawędzią, rosną, unoszą się i rzedną
    ys, xs = np.nonzero(on & (np.abs(xx - 61) < 4))
    top = ys.min()
    for k, (dx, dy, rad, a) in enumerate(f.get("steam", [])):
        X, Y = 61 + dx, top - dy
        q = np.hypot(xx - X, (yy - Y) * 1.1) + (noise(40 + k, 30) - .5) * 3.2
        for lim, c in ((rad, "ash-light"), (rad * .75, "flesh-dark")):
            s = (q < lim) & (yy < top + 1) & ~on
            shade = C[c] if lim == rad else np.where(((xx - X) + (yy - Y) < 0)[..., None], C["flesh"], C[c])
            out[..., :3] = np.where(s[..., None], shade, out[..., :3])
            out[..., 3] = np.where(s, np.maximum(out[..., 3], a * 255), out[..., 3])
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8)).resize((N * 2, N * 2), 0)


SCR = Path("/tmp/claude-0/s/944135267093/scratchpad")


def preview(strips, dst):
    """podglad.png: v1/v2 w 240 i 120 px na posadzce gry, taśmy i maska zmian; podglad.gif: v1 nad v2, 240 i 120 px."""
    board = Image.open(SCR / "poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    big, low = board.crop((130, 570, 430, 830)), board.crop((520, 930, 1000, 1070))
    cut = lambda q: [q.crop((x, 0, x + 240, 240)) for x in range(0, q.width, 240)]
    old = [cut(Image.open(OUT / f"anim_trap_seal_generator_{k}.png").convert("RGBA")) for k in ("idle", "work")]

    def scene(a, b, c=None, d=None):
        im = Image.new("RGB", (1080, 260), (0x1b, 0x1a, 0x1d))
        for i, q in enumerate((a, b)):
            im.paste(big, (i * 300, 0)); im.paste(q, (i * 300 + 30, 10), q)
        im.paste(low, (600, 0))
        for i, q in enumerate((a, b, c, d)):
            if q:
                h = q.resize((120, 120), Image.BOX); im.paste(h, (600 + i * 120, 10), h)
        return im
    sh = Image.new("RGB", (1920, 520 + 720), (0x1b, 0x1a, 0x1d))
    sh.paste(scene(old[0][0], strips[0][0], old[1][5], strips[1][5]), (0, 0))
    sh.paste(scene(old[1][5], strips[1][5], old[1][3], strips[1][3]), (0, 260))
    z = scene(old[0][0], strips[0][0]).crop((600, 0, 840, 140)); sh.paste(z.resize((720, 420), 0), (1120, 40))
    for r, ims in enumerate(strips):
        st = np.stack([np.asarray(i).astype(int) for i in ims]); chg = (st != st[:1]).any(-1)
        for i, im in enumerate(ims):
            sh.paste(im, (i * 240, 520 + r * 480), im)
            if r:
                m = np.asarray(im.convert("L").convert("RGB")) // 2
                m[chg[i]] = (0xe0, 0x30, 0x40)
                sh.paste(Image.fromarray(m), (i * 240, 760))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(30):
        w = t >= 12 and t < 28
        i, k = (int(w), (t - 12) % 8 if w else t % 6)
        gif.append(scene(old[i][k], strips[i][k], old[1][t % 8], strips[1][t % 8]).quantize(128, dither=0))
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
        sheet.save(OUT / f"trap_v2_seal_generator_{loop}.png", optimize=True)
        strips.append(ims)
        base = np.asarray(strips[0][0]).astype(int)
        for k, im in zip(ks, ims):
            a = np.asarray(im).astype(int)
            c = (a != base).any(-1)[::2, ::2]
            fixed = (D[k]["mv"] == 0) & (rest["mv"] == 0) & (D[k]["code"] == rest["code"]) & (rest["mat"] > 0) & ~np.isin(rest["mat"], [FIRE, DIAL, SEAL])
            glow = D[k]["burst"] * F[k].get("burst", 0) + np.maximum(D[k]["red"] * (1 + F[k]["heat"] * .12) - rest["red"], 0)
            mv = (D[k]["mv"] > 0) | (rest["mv"] > 0) | (D[k]["code"] != rest["code"])
            edge = np.logical_or.reduce([shift(mv, *o, False) for o in ((1, 0), (-1, 0), (0, 1), (0, -1))])   # kontur na styku z ruchem
            st = c & fixed & ~edge & ~np.isin(rest["mat"], [WAX, MARK])
            ys, xs = np.nonzero(a[..., 3])
            print(f"{k}: zmienione {int(c.sum())}, nieruchome bez poświaty {int((st & (glow < .02)).sum())}, w poświacie {int((st & (glow >= .02)).sum())}, bbox {xs.min()},{ys.min()},{xs.max()},{ys.max()}")
    strips[0][0].save(OUT / "trap_v2_seal_generator.png", optimize=True)
    print("praca 0 = spoczynek 0:", strips[0][0].tobytes() == strips[1][0].tobytes())
    if len(sys.argv) > 2:
        preview(strips, Path(sys.argv[2]))
