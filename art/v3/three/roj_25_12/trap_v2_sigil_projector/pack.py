#!/usr/bin/env python3
"""python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_sigil_projector{,_idle,_work}.png

Przebiegi z scene.js (×8) schodzą na kratkę 120 × 120, piksel = 2 px ekranu. Części nieruchome biorą się zawsze z klatki
idle_0, więc nie migoczą; ruch opisuje poses.json."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
N, S, PX = 120, 8, 2
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
IRON = ["void-deep", "iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"]
RAMP = {"iron": IRON, "horn": IRON, "stone": ["void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"],
        "stone_hi": ["iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark"],
        "rim": ["iron-shadow", "void-2", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade"],
        "brass": ["iron-shadow", "scab-deep", "scab-dark", "scab-dark", "gold-dark", "gold-dark", "gold"],
        "copper": ["iron-shadow", "scab-deep", "scab-dark", "scab", "flesh-dark", "flesh-dark", "flesh"],
        "cloth": ["scab-deep", "scab-dark", "scab", "scab", "blood", "blood", "alarm"],
        "enamel": ["scab-deep", "scab-dark", "scab", "blood", "blood", "alarm", "alarm"],
        "hole": ["void-deep", "void-deep", "void-deep", "iron-shadow", "iron-shadow", "void", "void"],
        "throat": ["void-deep", "void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"]}
FLAT = {"emblem": "bone-shade", "dial": "bone-shade", "needle": "void-deep", "zone": "alarm"}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32
yy, xx = np.mgrid[0:N, 0:N]
DITH = BAYER[yy % 4, xx % 4]


def sh(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def ramp(names, t):
    """Schodki co pół tokena: materiał ma 6-10 płaskich tonów, bez gradientu."""
    k = np.clip(np.round(np.clip(t, 0, 1) * 12) / 2, 0, 6)
    a, c = k.astype(int), np.array([C[n] for n in names])
    f = (k - a)[..., None]
    return c[a] * (1 - f) + c[np.minimum(a + 1, 6)] * f


def blocks(p):
    return p.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)


def read(raw):
    ld = lambda k: np.asarray(Image.open(raw / f"{k}.png").convert("RGBA")).astype(float)
    i, l = blocks(ld("id")), blocks(ld("lit"))
    ids = np.where(i[..., 3] > 0, i[..., 0], 0).astype(int)
    part = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            c = np.bincount(ids[y, x])
            if c[0] > S * S * .55 and c.size:
                continue
            c[0] = 0
            part[y, x] = c.argmax()
    m = (ids == part[..., None]) & (part[..., None] > 0)
    w = m / np.maximum(m.sum(-1, keepdims=True), 1)
    avg = lambda a: (a * w).sum(-1)
    return part, avg(i[..., 1]), avg(l[..., 0]) / 255


def noise(seed, cell, dx=0, dy=0):
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2))
    return g[((yy - dy) % N) // cell, ((xx - dx) % N) // cell] - .5


def glow(rgb, on, at, col, r, k):
    d = np.hypot(xx - at[0], (yy - at[1]) * 1.1) / r
    f = np.clip(1 - d, 0, 1) ** 1.6 * k
    f = np.floor(f * 7 + .35 + DITH * .3) / 7 * on
    return rgb + (C[col] - rgb) * np.clip(f, 0, .8)[..., None] * (.35 + .65 * (rgb.mean(-1, keepdims=True) / 75).clip(0, 1))


def surf(D, part, z, lit, at, sway):
    """Materiały bez świateł; faktura Tuby jedzie razem z nią (at = przesunięcie soczewki w komórkach)."""
    on = part > 0
    mat = np.array(D["mats"])[part]
    rgb = np.zeros((N, N, 3))
    # zagłębienia: komórka leżąca głębiej niż średnia sąsiedztwa ciemnieje
    zz, cnt, acc = np.where(on, z, 0), 0, 0
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            q, a = sh(zz, dx, dy), sh(on.astype(float), dx, dy)
            acc, cnt = acc + np.where(a > 0, np.clip(q - z, 0, 22), 0), cnt + a
    ao = np.clip(acc / np.maximum(cnt, 1) / 22, 0, 1)
    horn = np.isin(part, [i for i, k in enumerate(D["kind"]) if k == "horn"])
    nz = lambda s, c: np.where(horn, noise(s, c, *at), noise(s, c))
    wear = nz(3, 3) * .5 + nz(5, 2) * .2 + nz(9, 6) * .5
    t = lit * .86 - ao * .55 + wear * .17
    # krawędzie części
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = sh(part, dx, dy), sh(z, dx, dy)
        d = on & (q != part)
        line |= d & (q > 0) & (zq > z + 3)
        if dx + dy > 0:
            rim |= d & ((q == 0) | (zq < z - 1))
    t = np.where(rim & (lit > .3), t + .24 + wear * .35, t)
    t = np.where(line, t - .36, t)
    st = (mat == "stone") & ~rim                             # spoiny kamienia
    row = (yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) // 9
    t = np.where(st & (((yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) % 9 == 0) | ((xx + row * 7) % 15 == 0)), t - .2, t)
    t = np.where(mat == "cloth", .42 + .3 * np.sin((xx - 100 - sway * ((yy - 54) / 33).clip(0, 1)) * .85 + yy * .05) - (yy - 50) * .006 + wear * .25, t)   # fałdy proporca
    for m, names in RAMP.items():
        gain, lift = {"stone": (1, .06), "stone_hi": (1, .06), "iron": (1, .06), "horn": (1.05, .05), "cloth": (.85, .12), "enamel": (.9, .12), "brass": (1.05, .1), "throat": (.7, 0)}.get(m, (1, 0))
        rgb = np.where((mat == m)[..., None], ramp(names, t * gain + lift), rgb)
    rust = (nz(31, 3) * .6 + nz(32, 1) * .3 > .36) & np.isin(mat, ["iron", "horn", "rim", "stone_hi"]) & ~line
    rgb[rust] = rgb[rust] * .62 + C["scab"] * .38 * (.45 + lit[rust, None] * .6)
    for m, c in FLAT.items():
        rgb[mat == m] = C[c]
    return rgb, line | rim * 2, t


def load(raw, base=None, p=None):
    """Klatka → (dane, części, głębokość, jasność, materiały, krawędzie, ton). Wszystko, co nieruchome, pochodzi z klatki
    bazowej: nowe piksele tylko tam, gdzie część ruchoma jest albo była, i tam, gdzie zmienił się jej obrys."""
    D = json.loads((raw / "data.json").read_text())
    part, z, lit = read(raw)
    if base is None:
        return D, part, z, lit, *surf(D, part, z, lit, (0, 0), 0)
    B, bpart, bz, blit, bsf, bln, bt = base
    mv = np.array([k != "" for k in D["kind"]])
    same = (part == bpart) & ~mv[part]
    lit, z = np.where(same, blit, lit), np.where(same, bz, z)
    at = [round(a - b) for a, b in zip(D["lens"], B["lens"])]
    sf, ln, t = surf(D, part, z, lit, at, p["sway"])
    keep = same & (ln == bln)
    return D, part, z, lit, np.where(keep[..., None], bsf, sf), np.where(keep, bln, ln), np.where(keep, bt, t)


def draw(raw, base, p):
    """raw = None: poza bazowa. Zwraca RGBA, maskę efektów (snop, łuki) i maskę części ruchomych.
    Każde światło zależy tylko od pozy, więc praca 0 = spoczynek 0."""
    B, bpart = base[:2]
    D, part, z, lit, sf, ln, t = base if raw is None else load(raw, base, p)
    on, rgb, mat = part > 0, sf.copy(), np.array(D["mats"])[part]
    moving = np.array(D["kind"])[part] == "horn"
    mix = lambda a, b, k: C[a] * (1 - k) + C[b] * k
    # latarnia: czerwony żar od środka, schodkami
    g, (lx, ly) = mat == "glass", D["lamp"]
    d = np.hypot((xx - lx) / 7, (yy - ly - 2) / 11) - p["lamp"] * .7 + noise(12, 3) * .1
    for lim, c in ((9, C["scab"]), (1.05, C["blood"]), (.72, C["alarm"]), (.2, mix("bone", "alarm", .5))):
        rgb[g & (d < lim)] = c
    rgb[g & (np.abs(xx - int(lx) + 4) < 1) & (yy < ly + 1)] = C["flesh"]
    # soczewka z sigilem: krzyż stoi prosto, dookoła obraca się pierścień z czterema wycięciami (symetria 90°)
    le, (px, py), L = mat == "lens", D["lens"], p["glow"]
    ys, xs = yy[le], xx[le]
    cx, cy = round((xs.min() + xs.max()) / 2), round((ys.min() + ys.max()) / 2)
    b = np.array(B["mats"])[bpart] == "lens"
    rx, ry = np.ptp(xx[b]) / 2, np.ptp(yy[b]) / 2
    e, th = np.hypot((xx - cx) / rx, (yy - cy) / ry), np.degrees(np.arctan2((yy - cy) / ry, (xx - cx) / rx))
    rgb[le] = mix("void", "grace-dark", .35 + .65 * L)
    rgb[le & (e < .55 + .1 * L)] = mix("wall-seam", "grace", .25 + .6 * L)
    ring = (e > .7) & (e < .97) & ((th - p["ring"]) % 90 > 26)
    cross = ((np.abs(xx - cx + .5) < 1) & (yy >= cy - 7) & (yy <= cy + 7)) | ((xx >= cx - 4) & (xx <= cx + 3) & (np.abs(yy - cy + 2.5) < 1))
    rgb[le & ring] = mix("grace", "bone", .1 + .55 * L)
    rgb[le & cross] = mix("grace", "bone", .35 + .65 * L)
    # kula cewki
    sp, V = mat == "spark", p["volt"]
    bx, by = D["ball"]
    rgb[sp] = ramp(["void-2", "wall-seam", "volt-dark", "volt-dark", "volt", "volt", "bone"], t * .8 + .08 + .3 * V)[sp]
    solid = on & ~np.isin(mat, ["glass", "lens", "spark", "emblem", "dial", "zone", "needle"])
    rgb = glow(rgb, solid, (lx, ly), "alarm", 25, .62 + p["lamp"] * .6)
    fixed = glow(rgb, solid, B["lens"], "grace", 24, .75 * L)
    rgb = np.where(moving[..., None], glow(rgb, solid, (px, py), "grace", 24, 1.0 * L), fixed)
    rgb = glow(rgb, solid, (bx, by), "volt", 19, .3 + .7 * V)
    a = on.astype(float)
    ring = (sh(on, 1, 0) | sh(on, -1, 0) | sh(on, 0, 1) | sh(on, 0, -1)) & ~on
    rgb[ring], a[ring] = C["void-deep"], 1
    fx = np.zeros((N, N), bool)
    if p["beam"]:
        fx |= beam(rgb, a, D, mat, p["beam"], p["ring"] / 22.5)
    paths = [[(bx + x, by + y) for x, y in ARC[k]] for k in p["spark"]]
    lip = mat == "rim"
    if p["rim"]:                                             # wyładowania pełzną po wardze tuby
        mx, my, qx, qy = (xx[lip].min() + xx[lip].max()) / 2, (yy[lip].min() + yy[lip].max()) / 2, np.ptp(xx[lip]) / 2, np.ptp(yy[lip]) / 2
        for k in p["rim"]:
            a0, a1 = RIM[k]
            paths.append([(mx + np.cos(np.radians(q)) * (qx + j), my + np.sin(np.radians(q)) * (qy + j)) for q, j in zip(np.linspace(a0, a1, 6), (0, 4, -1, 5, 1, 4))])
    fx |= bolts(rgb, a, paths)
    return np.dstack([np.clip(rgb, 0, 255), a * 255]).round().astype(np.uint8), fx, np.array([k != "" for k in D["kind"]])[part]


def beam(rgb, a, D, mat, k0, step):
    """Snop: trzy płaskie stopnie zieleni z postrzępionym brzegiem, jasny rdzeń."""
    p, u = np.array(D["lens"]), np.array([.985, -.17])
    s, w = (xx - p[0]) * u[0] + (yy - p[1]) * u[1], -(xx - p[0]) * u[1] + (yy - p[1]) * u[0]
    go = (round(step * 5), -round(step))
    puff = noise(21, 6, *go) * .34 + noise(23, 3, *go) * .22
    half, end = (7 + s * .27) * (.5 + .55 * k0), 12 + (N - 6 - p[0] - 12) * min(1, .25 + .8 * k0)
    k = np.minimum(1 - np.abs(w) / half, (end - s) / 24) + puff
    ok = (s > 0) & (xx < N - 3) & (mat != "lens")
    f = np.select([k > .62, k > .32, k > .06], [.85, .62, .34], 0) * ok * (.55 + .45 * k0)
    f = np.where((mat == "rim") | (mat == "throat"), f * .55, f)
    col = np.where((k > .32)[..., None], C["grace"], C["grace-dark"])
    core = ok & (np.abs(w) < 2.6 * k0) & (k > .3) & (k0 > .3) & (s > 8)
    col = np.where(core[..., None], C["grace"] * .3 + C["bone"] * .7, col)
    f = np.where(core & (a == 0), 1, f)
    na = f + a * (1 - f)
    rgb[:] = np.where(na[..., None] > 0, (col * f[..., None] + rgb * (a * (1 - f))[..., None]) / np.maximum(na, 1e-6)[..., None], rgb)
    a[:] = na
    return f > 0


ARC = {"a": [(-4, -4), (-9, -6), (-7, -11), (-11, -14)], "b": [(3, -5), (6, -9), (3, -14), (6, -19)], "c": [(0, -6), (-3, -11), (1, -14), (-2, -20)],
       "d": [(2, -6), (4, -11), (1, -16), (4, -22)], "e": [(4, -4), (6, -8), (4, -12)], "f": [(-2, -6), (-5, -11), (-3, -16), (-7, -20)],
       "g": [(-5, -2), (-10, -2), (-11, -7)], "h": [(-5, -3), (-9, -4), (-12, -8), (-12, -12)], "p": [(-3, -5), (-6, -8), (-4, -11)], "q": [(2, -5), (5, -8), (3, -11), (5, -14)]}   # w prawo ≤ 7: dalej stoi latarnia
RIM = {"1": (195, 245), "2": (95, 150), "3": (265, 315), "4": (40, 88)}


def bolts(rgb, a, paths):
    """Łuk: rdzeń `bone`, obwódka `volt`, na zewnątrz `volt-dark` – czytelny w 120 px."""
    core, out = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for pts in paths:
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
            for t in np.linspace(0, 1, n):
                x, y = round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)
                if 1 <= x < N - 1 and 1 <= y < N - 1:
                    core[y, x] = True
    near = sh(core, 1, 0) | sh(core, 0, 1)
    out = (sh(core, -1, 0) | sh(core, 0, -1)) & ~near & ~core
    rgb[out], a[out] = C["volt-dark"], 1
    rgb[near & ~core], a[near & ~core] = C["volt"], 1
    rgb[core], a[core] = C["bone"], 1
    return core | near | out


HIT = 4
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def main(raw, prev):
    W, ID = N * PX, "trap_v2_sigil_projector"
    base, poses, loops = load(raw / "idle_0"), json.loads((HERE / "poses.json").read_text()), {}
    for name, ps in poses.items():
        fr = [draw(raw / f"{name}_{i}" if i else None, base, p) for i, p in enumerate(ps)]
        loops[name] = [Image.fromarray(f[0]).resize((W, W), Image.NEAREST) for f in fr]
        st = Image.new("RGBA", (W * len(fr), W))
        for i, im in enumerate(loops[name]):
            st.paste(im, (i * W, 0))
        st.save(OUT / f"{ID}_{name}.png", optimize=True)
        px = np.stack([f[0] for f in fr]).astype(int)
        chg = (px != px[0]).any((0, 3))
        ok = np.any([f[1] | f[2] for f in fr], 0) | np.isin(np.array(base[0]["mats"])[base[1]], ["glass", "spark"])
        ok |= sh(ok, 1, 0) | sh(ok, -1, 0) | sh(ok, 0, 1) | sh(ok, 0, -1)
        # poza ruchem dopuszczalna jest tylko płynna zmiana światła (żar, volt, sigil); jasność nie może skakać tam i z powrotem
        far = chg & ~ok
        lum = px[..., :3].sum(-1)[:, far]
        turns = (np.diff(np.sign(np.diff(np.concatenate([lum, lum[:1]]), axis=0)), axis=0) != 0).sum(0) if far.any() else np.zeros(1)
        al = px[..., 3][:, ~ok]
        ys, xs = np.nonzero((px[..., 3] > 0).any(0))
        print(name, len(fr), "kl. | sylwetka części nieruchomych różna:", int((al != al[0]).sum()), "| zmiany światła poza ruchem:", int(far.sum()),
              "maks. RGB", int(np.abs(px - px[0]).max(-1)[:, far].max()) if far.any() else 0, "| zasięg x", xs.min(), xs.max(), "y", ys.min(), ys.max(),
              "| kl.→kl.:", [int((px[i] != px[i - 1]).any(-1).sum()) for i in range(len(fr))])
        loops[name + "_mask"] = np.where(chg & ~ok, 2, chg * 1)
    print("praca 0 = spoczynek 0:", loops["idle"][0].tobytes() == loops["work"][0].tobytes())
    loops["idle"][0].save(OUT / f"{ID}.png", optimize=True)
    if prev:
        preview(prev, loops, W)


def preview(prev, loops, W):
    prev.mkdir(parents=True, exist_ok=True)
    floor = Image.open(SHOT).convert("RGB")
    tile = lambda w, h: floor.crop((60, 750, 440, 940)).resize((w, h), Image.NEAREST) if w > 380 or h > 190 else floor.crop((60, 750, 60 + w, 750 + h))
    cut = lambda n: [Image.open(OUT / n).convert("RGBA").crop((i * W, 0, i * W + W, W)) for i in range(Image.open(OUT / n).width // W)]
    v1 = {k: cut(f"anim_trap_sigil_projector_{k}.png") for k in ("idle", "work")}
    small = lambda im: im.resize((120, 120), Image.LANCZOS)
    o = Image.new("RGB", (W * 8, 250 + 380 + 2 * (W + 10)), "#1b1a1d")
    for x, im in enumerate((v1["idle"][0], loops["idle"][0], v1["work"][HIT], loops["work"][HIT])):      # 240: v1 | v2 spoczynek, v1 | v2 uderzenie
        o.paste(tile(W, 190).resize((W, W), Image.NEAREST), (x * W, 0)); o.paste(im, (x * W, 0), im)
        t = tile(130, 130); s = small(im); t.paste(s, (5, 5), s)
        o.paste(t, (4 * W + 20 + x * 140, 50))                                                              # 120 px 1:1
        o.paste(t.resize((390, 390), Image.NEAREST).crop((0, 0, 390, 375)), (x * 400, 250))                # 120 px ×3
    for r, name in enumerate(("idle", "work")):
        for i, im in enumerate(loops[name]):
            o.paste(im, (i * W, 630 + r * (W + 10)), im)
    m = np.array([[27, 26, 29], [240, 230, 200], [110, 23, 25]], np.uint8)
    for k, name in enumerate(("idle", "work")):
        o.paste(Image.fromarray(m[loops[name + "_mask"]]).resize((W, W), Image.NEAREST), (6 * W + k * W, 630))
    o.save(prev / "podglad.png")
    gif = []
    for i in range(24):
        b = Image.new("RGB", (W * 4, W + 130), "#1b1a1d")
        for k, (src, name) in enumerate(((v1, "idle"), (loops, "idle"), (v1, "work"), (loops, "work"))):
            im = src[name][i % len(src[name])]
            b.paste(tile(W, 190).resize((W, W), Image.NEAREST), (k * W, 0)); b.paste(im, (k * W, 0), im)
            b.paste(tile(W, 130), (k * W, W)); s = small(im); b.paste(s, (k * W + 60, W + 5), s)
        gif.append(b.quantize(96, dither=Image.NONE))
    gif[0].save(prev / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0, optimize=True)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None)
