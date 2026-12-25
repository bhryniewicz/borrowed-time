#!/usr/bin/env python3
"""python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/anim_trap_sigil_projector_{idle,work}.png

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
        "cloth": ["scab-deep", "scab-deep", "scab-dark", "scab-dark", "scab", "scab", "blood"],
        "hole": ["void-deep", "void-deep", "void-deep", "iron-shadow", "iron-shadow", "void", "void"],
        "throat": ["void-deep", "void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel"]}
FLAT = {"emblem": "alarm", "dial": "bone-shade", "needle": "blood"}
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
    wear = nz(3, 2) * .6 + nz(5, 1) * .4 + nz(9, 5) * .5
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
    row = (yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) // 6
    t = np.where(st & (((yy + (np.abs(xx - 54) ** 2 / 260).astype(int)) % 6 == 0) | ((xx + row * 5) % 11 == 0)), t - .2, t)
    t = np.where(mat == "cloth", .42 + .3 * np.sin((xx - 100 - sway * ((yy - 45) / 38).clip(0, 1)) * 1.25 + yy * .07) - (yy - 50) * .006 + wear * .25, t)   # fałdy proporca
    for m, names in RAMP.items():
        gain, lift = {"stone": (1, .06), "horn": (1.04, .02), "cloth": (.8, .1), "brass": (.95, .02), "throat": (.7, 0)}.get(m, (1, 0))
        rgb = np.where((mat == m)[..., None], ramp(names, t * gain + lift), rgb)
    rust = (nz(31, 3) * .6 + nz(32, 1) * .3 > .27) & np.isin(mat, ["iron", "horn", "rim", "stone_hi"]) & ~line
    rgb[rust] = rgb[rust] * .62 + C["scab"] * .38 * (.45 + lit[rust, None] * .6)
    for m, c in FLAT.items():
        rgb[mat == m] = C[c] * (.8 if m != "dial" else .85)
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


def draw(raw, base, p, work):
    """raw = None: poza bazowa. Zwraca RGBA i maskę pikseli przykrytych efektem (snop, iskry)."""
    B, bpart = base[:2]
    D, part, z, lit, sf, ln, t = base if raw is None else load(raw, base, p)
    on, rgb, mat = part > 0, sf.copy(), np.array(D["mats"])[part]
    moving = np.array(D["kind"])[part] == "horn"
    # szkło latarni i okienko: żar od środka, schodkami
    def heat(mask, cx, cy, rx, ry, k):
        d = np.hypot((xx - cx) / rx, (yy - cy) / ry) - k + noise(12, 2) * .3
        for lim, c in ((9, "scab-dark"), (1.1, "scab"), (.85, "blood"), (.52, "alarm"), (.2, "bone")):
            rgb[mask & (d < lim)] = C[c] if c != "bone" else (C["bone"] * .55 + C["alarm"] * .45)
    g = mat == "glass"
    lx, ly = D["lamp"]
    heat(g, lx, ly + 2, 6, 11, p["lamp"] + (.12 if work else 0))
    rgb[g & (xx == int(lx) - 4) & (yy < ly + 2)] = C["flesh-dark"]
    e = mat == "ember"
    ey, ex = yy[e].mean(), xx[e].mean()
    heat(e, ex, ey, 3.2, 5, p["lamp"] + (.1 if work else -.1))
    # soczewka
    le = mat == "lens"
    px, py = D["lens"]
    d = np.hypot((xx - px) / 6, (yy - py) / 9)            # szkło: jaśniej pośrodku
    mix = lambda a, b, k: C[a] * (1 - k) + C[b] * k
    L = p["lens"]
    for lim, c in ((9, mix("void-2", "grace-dark", min(1, L * 1.6))), (.7 + .35 * L, mix("wall-seam", "grace", L)), (.55 * (L > .9), mix("grace", "bone", .45))):
        rgb[le & (d < lim)] = c
    b = np.array(B["mats"])[bpart] == "lens"
    rx, ry = np.ptp(xx[b]) / 2 - .6, np.ptp(yy[b]) / 2 - .6
    cx, cy = round((xx[le].min() + xx[le].max()) / 2), round((yy[le].min() + yy[le].max()) / 2)
    an = np.radians(p["sig"])
    U, V = (xx - cx) / rx, (yy - cy) / ry
    e2, th = np.hypot(U, V), np.degrees(np.arctan2(V, U) - an)
    sig = (e2 > .8) & (e2 < 1.02)
    if p["sig"] % 360:                                         # obręcz ma trzy szczeliny – widać obrót
        sig &= (th + 30) % 120 > 34
    def turn(x, y):
        u, v = x / rx, y / ry
        return cx + (u * np.cos(an) - v * np.sin(an)) * rx, cy + (u * np.sin(an) + v * np.cos(an)) * ry
    for p0, p1 in (((0, -6), (0, 6)), ((-3, -2), (3, -2))):
        for x, y in zip(*(np.linspace(i, j, 40) for i, j in zip(turn(*p0), turn(*p1)))):
            sig[int(np.floor(y + .5)), int(np.floor(x + .5))] = True
    rgb[le & sig] = mix("grace", "bone", .25 + .7 * L) if work else C["grace"] * (.82 + p["sig_glow"])
    sp = mat == "spark"
    rgb[sp] = ramp(["grace-dark"] * 3 + ["grace"] * 2 + ["bone"] * 2 if work else IRON, t + .1)[sp]
    solid = on & ~np.isin(mat, ["glass", "ember", "lens", "sigil", "spark", "emblem"])
    rgb = glow(rgb, solid, (lx, ly), "alarm", 24, .75 if work else .6)
    rgb = glow(rgb, solid, (ex, ey), "alarm", 11, .5)
    if work:
        rgb = np.where(moving[..., None], glow(rgb, solid, (px, py), "grace", 24, .3 + .95 * L), glow(rgb, solid, B["lens"], "grace", 24, .95))
        rgb = glow(rgb, solid, D["ball"], "grace", 16, .8)
    a = on.astype(float)
    # kontur zewnętrzny
    ring = (sh(on, 1, 0) | sh(on, -1, 0) | sh(on, 0, 1) | sh(on, 0, -1)) & ~on
    rgb[ring], a[ring] = C["void-deep"], 1
    fx = np.zeros((N, N), bool)
    if p["beam"]:
        fx |= beam(rgb, a, D, mat, p["beam"], p["spark"])
    if work:
        fx |= sparks(rgb, a, D, p["spark"])
    return np.dstack([np.clip(rgb, 0, 255), a * 255]).round().astype(np.uint8), fx, np.array([k != "" for k in D["kind"]])[part]


def beam(rgb, a, D, mat, k0, step):
    p = np.array(D["lens"])
    u = np.array([.98, -.2])                                  # na ekranie prawie poziomo
    s, w = (xx - p[0]) * u[0] + (yy - p[1]) * u[1], -(xx - p[0]) * u[1] + (yy - p[1]) * u[0]
    half = (6 + s * .30) * (.55 + .5 * k0)
    end = (N - 3 - p[0]) * (.45 + .6 * k0)
    go = (step * 4, -step)                                    # kłęby płyną od soczewki w prawo
    puff = noise(21, 5, *go) * .3 + noise(23, 3, *go) * .26 + noise(22, 2, *go) * .1
    k = np.clip(1 - np.abs(w) / half + puff, 0, 1) * np.clip(1.12 - s / end + puff * .5, 0, 1) * (s > 0) * (.35 + .75 * k0)
    k = np.floor(np.clip(k * 1.9, 0, 1) * 6 + .1).clip(0, 6) / 6
    k *= np.clip((N - 2 - xx) / 5, 0, 1)                      # wygaszenie przed krawędzią kadru
    # snop wychodzi przed prawą krawędź tuby; na wargę i wnętrze kładzie się półprzejrzyście
    f = k * np.where(mat == "lens", .12, np.where(a > 0, .75, .82))
    col = C["grace-dark"] + (C["grace"] - C["grace-dark"]) * np.clip(k * 1.5 - .3, 0, 1)[..., None]
    core = (np.abs(w) < 3.4 * k0 * np.clip(1.15 - s / (end * .8) + puff * .7, 0, 1)) & (s > 7) & (k > .45) & (k0 > .4)
    col[core] = C["grace"] * .45 + C["bone"] * .55
    na = f + a * (1 - f)
    rgb[:] = np.where(na[..., None] > 0, (col * f[..., None] + rgb * (a * (1 - f))[..., None]) / np.maximum(na, 1e-6)[..., None], rgb)
    a[:] = na
    return f > 0


ARC = {"a": [(-3, -4), (-5, -5), (-6, -7), (-5, -9)], "b": [(3, -4), (4, -6), (6, -7), (7, -10), (9, -10)], "c": [(0, -5), (-1, -7), (1, -9), (0, -12)],
       "d": [(-3, -3), (-6, -4), (-7, -7), (-9, -8)], "e": [(3, -4), (3, -7), (5, -9), (4, -12)], "f": [(-1, -5), (-3, -8), (-2, -11), (-4, -13)],
       "g": [(4, -2), (7, -3), (8, -6), (11, -6)], "h": [(1, -5), (2, -8), (0, -11), (2, -14)]}
FRAMES = ["", "a", "eg", "dbc", "dfhg", "abc", "ge", "d"]     # łuki cewki w kolejnych klatkach pracy


def sparks(rgb, a, D, i):
    hit, (bx, by) = np.zeros((N, N), bool), map(int, D["ball"])
    for pts in (ARC[k] for k in FRAMES[i]):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for t in np.linspace(0, 1, 6):
                x, y = round(bx + x0 + (x1 - x0) * t), round(by + y0 + (y1 - y0) * t)
                if 0 <= x < N and 0 <= y < N:
                    rgb[y, x], a[y, x], hit[y, x] = (C["bone"] if t < .5 else C["grace"]), 1, True
    return hit


def main(raw, prev):
    from PIL import ImageDraw
    W = N * PX
    base, poses, loops = load(raw / "idle_0"), json.loads((HERE / "poses.json").read_text()), {}
    for name, ps in poses.items():
        fr = [draw(raw / f"{name}_{i}" if name + str(i) != "idle0" else None, base, p, name == "work") for i, p in enumerate(ps)]
        loops[name] = [Image.fromarray(f[0]).resize((W, W), Image.NEAREST) for f in fr]
        st = Image.new("RGBA", (W * len(fr), W))
        for i, im in enumerate(loops[name]):
            st.paste(im, (i * W, 0))
        st.save(OUT / f"anim_trap_sigil_projector_{name}.png", optimize=True)
        # kontrola: poza częściami ruchomymi (z obrysem), szkłem/soczewką/iskiernikiem i efektami nic się nie zmienia
        px = np.stack([f[0] for f in fr]).astype(int)
        chg = (px != px[0]).any((0, 3))
        ok = np.any([f[1] | f[2] for f in fr], 0) | np.isin(np.array(base[0]["mats"])[base[1]], ["glass", "ember", "spark"])
        edge = sh(ok, 1, 0) | sh(ok, -1, 0) | sh(ok, 0, 1) | sh(ok, 0, -1)          # kontur przesuwa się z częścią
        print("  zmiany na styku (1 komórka od ruchomej):", int((chg & ~ok & edge).sum()))
        ok |= edge
        print(name, len(fr), "kl.; zmienione komórki", int(chg.sum()), "| zmienione w częściach nieruchomych:", int((chg & ~ok).sum()),
              "| zmiana kl.→kl.:", [int((px[i] != px[i - 1]).any(-1).sum()) for i in range(len(fr))])
        loops[name + "_mask"] = np.where(chg & ~ok, 2, chg * 1)
    old = np.asarray(Image.open(OUT / "trap_sigil_projector.png").convert("RGBA")).astype(int)
    new = np.asarray(loops["idle"][0]).astype(int)
    print("idle 0 a dzisiejszy sprite – różne piksele:", int((old != new).any(-1).sum()))
    if not prev:
        return
    prev.mkdir(parents=True, exist_ok=True)
    fl = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB").crop((480, 590, 480 + 2 * W, 590 + W + 60))
    o = Image.new("RGB", (W * 9, W * 2 + 10), "#1b1a1d")
    for r, name in enumerate(("idle", "work")):
        for i, im in enumerate(loops[name]):
            o.paste(im, (i * W, r * (W + 10)), im)
        m = np.array([[27, 26, 29], [240, 230, 200], [255, 0, 0]], np.uint8)[loops[name + "_mask"]]
        o.paste(Image.fromarray(m).resize((W, W), Image.NEAREST), (8 * W, r * (W + 10)))
    o.save(prev / "podglad.png")
    gif = []
    for i in range(24):
        b = fl.crop((0, 30, 2 * W, 30 + W + 20))
        for k, name in enumerate(("idle", "work")):
            im = loops[name][i % len(loops[name])]
            b.paste(im, (k * W, 10), im)
        gif.append(b.resize((b.width * 2, b.height * 2), Image.NEAREST))
    gif[0].save(prev / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
    s = Image.new("RGB", (4 * 130, 140))                      # 120 px: Nearest | Lanczos, spoczynek i uderzenie
    for x in range(0, s.width, fl.width):
        s.paste(fl.crop((0, 60, fl.width, 200)), (x, 0))
    for k, (name, i, how) in enumerate((("idle", 0, Image.NEAREST), ("idle", 0, Image.LANCZOS), ("work", HIT, Image.NEAREST), ("work", HIT, Image.LANCZOS))):
        im = loops[name][i].resize((120, 120), how)
        s.paste(im, (k * 130 + 5, 10), im)
    both = Image.new("RGB", (s.width * 3, s.height * 4 + 10))
    both.paste(s, (0, 0))
    both.paste(s.resize((s.width * 3, s.height * 3), Image.NEAREST), (0, s.height + 10))
    both.save(prev / "podglad_120.png")


HIT = 4
if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None)
