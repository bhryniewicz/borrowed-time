#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [katalog podglądu] → assets/sprites/v3/roj/trap_v3_seal_generator{,_idle,_work}.png.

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
IRON, STONE, STEEL, GLASS, FIRE, CLOTH, DIAL, DARK, SEAL, FLASH, DIE, RING, HAND, MARK = range(1, 15)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    STONE: [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "ash-light", .35), mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4)],
    DIE: [C["void"], C["void-2"], C["panel"], mix("panel", "ash-light", .6), C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh"]],
    # jasna stal zamiast mosiądzu: nad korpusem, pod tarczą manometru; kość tylko w bliku od lewej-góry
    STEEL: [C["void-deep"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "bone", .14), mix("ash-light", "bone", .26), mix("ash-light", "bone", .4), mix("ash-light", "bone", .74)],
    # proporzec w bordo: nie jaśniej niż `scab`
    CLOTH: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .5), mix("scab-dark", "scab", .75), C["scab"]],
    DARK: [C["void-deep"]] * 8,
    DIAL: [C["flesh-dark"]] * 4 + [C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"]],
    HAND: [C["scab"]] * 8,
    SEAL: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"]],
}
HEAT = [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .6), C["alarm"], mix("alarm", "bone", .35), mix("alarm", "bone", .75)]
GAIN = {IRON: 1.0, STONE: .86, DIE: 1.0, STEEL: .93, CLOTH: 1.15, DIAL: 1.1, SEAL: .8}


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
        if m in (IRON, STONE, DIE, CLOTH, STEEL):
            t = t + grain * (1.5 if m in (STONE, DIE) else .9)
        t = np.where(rim & (key > .3) & (m not in (DARK, HAND, DIAL)), t + 1.3, t)
        im[s] = pick(ramp, np.where(t < 0, 0, t))[s]
    im[line] = C["void-deep"]
    # znak pieczęci na proporcu: pierścień z krzyżem
    c = mat == CLOTH
    ys, xs = np.nonzero(rest["mat"] == CLOTH)
    cv = np.clip((yy - ys.min()) / 38, 0, 1)
    bx, by = xs.min() + 5.5 + np.round(1.7 * cv * (np.sin(f["wind"] - cv * 1.6) + np.sin(cv * 1.6))), ys.min() + 15
    rr = np.hypot(xx - bx, yy - by)
    im[c & ((np.abs(rr - 3.6) < .55) | (np.abs(xx - bx) < .6) & (np.abs(yy - by) < 6.5) | (np.abs(yy - by + 1) < .6) & (rr < 3.6))] = mix("scab", "flesh", .35)
    # wżery w kamieniu, zadrapania na żelazie
    rng = np.random.default_rng(4)
    pts = rng.integers(0, N, (420, 2))
    for y, x in [(y, x) for y, x in pts if not ram[y, x]] + [(y - n_, x) for y, x in pts if 0 <= y - n_ < N and ram[y - n_, x]]:
        if mat[y, x] == STONE and not line[y, x]:
            im[y, x] = C["void-2"]
        elif mat[y, x] == IRON and not line[y, x] and key[y, x] > .5 and x + 1 < N and mat[y, x + 1] == IRON:
            im[y, x:x + 2] = C["ash-light"] if x % 2 else C["wall-seam"]
    # blask żaru na żelazie i kamieniu: skokami
    lit = on & ~np.isin(mat, [GLASS, FIRE, FLASH, RING, MARK, CLOTH, DIAL, HAND])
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
        im[g & (xx == x0 + 3) & (v < .72) & (v > .1)] = C["flesh"]
        im[g & (xx == x0 + 3) & (v < .3) & (v > .1)] = C["bone"]
        im[g & (xx == x1 - 3) & (v > .2) & (v < .55)] = mix("blood", "flesh", .4)
    fi = mat == FIRE
    ys, xs = np.nonzero(fi)
    q = np.hypot((xx - xs.mean()) / 4, (yy - ys.max() + 1.5) / 5)
    im[fi] = pick(HEAT, np.clip(6.6 + f.get("oven", 0) - q * (3.4 + .5 * np.sin(turn)) + grain0 * 1.5 * np.cos(turn) + (noise(31, 40) - .5) * 3 * np.sin(turn), 1, 7))[fi]
    im[mat == MARK] = HEAT[f.get("mark", 3)]
    # stół: pieczęć w spoczynku tli się obrysem i krzyżem
    s = mat == SEAL
    ys, xs = np.nonzero(rest["mat"] == SEAL)
    cx, cy = 60.75, (ys.min() + ys.max()) / 2
    rr = np.hypot((xx - cx) / 17, (yy - cy) / 4.3)
    sig = s & ((rr > .72) & (rr < .98) | (np.abs(xx - cx) < 1) | (np.abs(yy - cy) < .6) & (np.abs(xx - cx) < 9))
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
    # iskry: ten sam rój w kolejnych klatkach po uderzeniu (t = 1, 2, 3)
    t = f.get("sparks", 0)
    if t:
        rng = np.random.default_rng(12)
        for i in range(22):
            sd = -1 if i % 2 else 1
            vx, vy, x0, life = sd * rng.uniform(1, 9), rng.uniform(-16, -4), cx + sd * rng.uniform(18, 25), rng.uniform(1.9, 3.8)
            if t > life:
                continue
            x, y = x0 + vx * (t - .4), cy + 1 + vy * (t - .4) + 3.2 * (t - .4) ** 2
            c = max(7 - (t - 1) - i % 3, 3)
            for j in range(3 - t if t < 3 else 1):        # smuga w stronę, z której leci
                X, Y = int(x - sd * j), int(y - np.sign(vy + 6.4 * (t - .4)) * j)
                if 0 <= X < N and 0 <= Y < N:
                    out[Y, X] = [*HEAT[max(c - 2 * j, 1)], 255]
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8)).resize((N * 2, N * 2), 0)


SCR = Path("/tmp/claude-0/s/944135267093/scratchpad")


def check():
    """Złoto = 0, sylwetka jak w pierwszej wersji, niebieski/zielony."""
    for new, old in (("", "trap_seal_generator"), ("_idle", "anim_trap_seal_generator_idle"), ("_work", "anim_trap_seal_generator_work")):
        a, b = (np.asarray(Image.open(OUT / f"{n}.png").convert("RGBA")).astype(int) for n in (f"trap_v3_seal_generator{new}", old))
        px, on = a[..., :3], a[..., 3] > 0
        gold = sum(int((on & (px == C[k]).all(-1)).sum()) for k in ("gold", "gold-dark"))
        r, g, bl = px[..., 0], px[..., 1], px[..., 2]
        warm = int((on & (r - bl > 25) & (g - bl > 12)).sum())       # też odcienie pośrednie złota
        print(f"trap_v3_seal_generator{new}: {a.shape[1]}x{a.shape[0]} złoto {gold}, złotawe {warm}, alfa różna "
              f"{int((a[..., 3] != b[..., 3]).sum())}, zmienione kolory {int((a[..., :3] != b[..., :3]).any(-1).sum())}, "
              f"niebieskie {int((on & (bl - r > 40)).sum())}, zielone {int((on & (g - r > 20)).sum())}")


def preview(dst):
    """podglad.png: stara | nowa w 240 i 120 px na posadzce walki, pod spodem klatki pracy starej i nowej."""
    fl = Image.open(SCR / "poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB").crop((760, 930, 1300, 1080))
    sh = Image.new("RGB", (1920, 1290), (0x1b, 0x1a, 0x1d))
    big = fl.resize((1080, 300), 0)
    op = lambda n: Image.open(OUT / f"{n}.png").convert("RGBA")
    for i, n in enumerate(("trap_seal_generator", "trap_v3_seal_generator")):
        im = op(n)
        big.paste(im, (20 + i * 260, 40), im)
        q = im.resize((120, 120), Image.LANCZOS)
        big.paste(q, (600 + i * 160, 150), q)
        z = im.resize((480, 480), 0)
        sh.paste(z, (960 + i * 480, 800), z)
    sh.paste(big, (0, 0))
    for i, n in enumerate(("anim_trap_seal_generator_work", "trap_v3_seal_generator_work")):
        im = op(n)
        sh.paste(im, (0, 310 + i * 245), im)
    im = op("trap_v3_seal_generator_idle").crop((0, 0, 960, 240))
    sh.paste(im, (0, 900), im)
    sh.save(dst / "podglad.png")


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
        sheet.save(OUT / f"trap_v3_seal_generator_{loop}.png", optimize=True)
        strips.append(ims)
        if loop == "idle":
            ims[0].save(OUT / "trap_v3_seal_generator.png", optimize=True)
        base = np.asarray(ims[0]).astype(int)
        ref = np.asarray(Image.open(OUT / "trap_v3_seal_generator.png").convert("RGBA")).astype(int)
        print(loop, sheet.size, "klatka 0 vs sprite spoczynku:", int((base != ref).any(-1).sum()) // 4, "komórek różnicy")
        for k, im in zip(ks, ims):
            c = (np.asarray(im).astype(int) != base).any(-1)[::2, ::2]
            st = c & (D[k]["mv"] == 0) & (rest["mv"] == 0) & (D[k]["mat"] == rest["mat"]) & (rest["mat"] > 0) & ~np.isin(rest["mat"], [GLASS, FIRE, MARK, SEAL])
            print(f"  {k}: zmienione {int(c.sum())}, w tym części nieruchome {int(st.sum())}")
    check()
    if len(sys.argv) > 2:
        preview(Path(sys.argv[2]))
