#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> <kadr gry> → assets/sprites/v3/roj/worker_tesla{,_idle,_attack,_hit,_shot}.png

Komórka = większość z próbek id; tony z przebiegu lit → rampy z tokenów. Łuki na cewce i lancy, blask i błysk wylotu
powstają tutaj (deterministycznie). Bez niebieskiego: rdzeń `bone`, otoczka `alarm`, poświata `blood`."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 80, 8
FRAMES = {"idle": 6, "attack": 8, "hit": 4}
FPS = {"idle": 6, "attack": 12, "hit": 12, "shot": 18}
HIT = 4


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    1: [C["void-2"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .4), mix("ash-light", "flesh", .5), C["flesh"]],
    2: [C["panel"], C["ash-light"], C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"], C["bone-shade"], C["bone"]],
    3: [C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], mix("blood", "alarm", .5), C["alarm"]],
    4: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"]],
    6: [C["void-deep"]] * 7,
    7: [C["void"], C["void-2"], C["panel"], C["panel"], C["ash-light"], C["ash-light"], C["flesh-dark"]],
    8: [C["void-2"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
    9: [mix("void", "gold-dark", .5), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], C["gold"], mix("gold", "bone", .45)],
    10: [C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["scab"], C["blood"]],
    11: [C["blood"], C["blood"], C["alarm"], C["alarm"], C["alarm"], mix("alarm", "bone", .4), C["bone"]],
    12: [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"], C["bone"], C["bone"]],
    13: [C["void"], C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], C["ash-light"]],
    14: [C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "gold-dark", .5), C["gold-dark"], mix("gold-dark", "flesh", .4), C["flesh"]],
    15: [C["void"], C["panel"], C["panel"], C["ash-light"], C["ash-light"], C["flesh-dark"], C["flesh"]],
    16: [C["void-deep"], C["void"], C["void"], C["void-2"], C["void-2"], C["wall-seam"], C["panel"]],
}
SMALL = {9: .34, 12: .36, 11: .34}         # drobne części wygrywają komórkę mimo mniejszości próbek
D4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def shift(a, dx, dy, fill):
    h, w = a.shape[:2]
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def load(raw, k):
    a = np.asarray(Image.open(raw / f"{k}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)


def body(raw, name, fr):
    I, L = load(raw, f"{name}{fr}_id"), load(raw, f"{name}{fr}_lit")
    part, mat = np.zeros((N, N), int), np.zeros((N, N), int)
    z, lum = np.ones((N, N)) * 999, np.zeros((N, N))
    for y, x in np.argwhere((I[..., 3] > 128).mean(-1) >= .4):
        c = I[y, x]
        on = c[:, 3] > 128
        v, k = np.unique(c[on, 1], return_counts=True)
        g = v[k.argmax()]
        for s, lim in SMALL.items():
            if (on & (c[:, 1] == s)).mean() > lim:
                g = s
        m = on & (c[:, 1] == g)
        v, k = np.unique(c[m, 0], return_counts=True)
        m &= c[:, 0] == v[k.argmax()]
        part[y, x], mat[y, x], z[y, x], lum[y, x] = v[k.argmax()], g, c[m, 2].mean() / 255 * 120, L[y, x][m, 0].mean() / 255
    on = part > 0
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in D4:
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 2.2)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 2.)
    t = np.clip(lum, 0, 1) ** .85 * 6.2 + .2 + rim * 1.3 - line * 2.2
    idx = np.clip(np.round(t), 0, 6).astype(int)
    out = np.zeros((N, N, 4))
    for k, ramp in RAMP.items():
        m = mat == k
        out[m, :3] = np.array(ramp)[idx[m]]
    out[line & ~np.isin(mat, [6, 11]), :3] *= .72
    out[on, 3] = 255
    ring = np.zeros((N, N), bool)
    for dx, dy in D4:
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return out, on, mat


def zig(a, b, amp, n, rng):
    p = [np.array(a, float)]
    d = np.array(b, float) - p[0]
    nrm = np.array([-d[1], d[0]]) / max(np.hypot(*d), .01)
    for i in range(1, n):
        p.append(p[0] + d * i / n + nrm * (rng.random() * 2 - 1) * amp)
    return p + [np.array(b, float)]


def trace(pts, h=N, w=N):
    m = np.zeros((h, w), bool)
    for a, b in zip(pts, pts[1:]):
        for u in np.linspace(0, 1, int(max(abs(b - a)) * 2) + 2):
            x, y = np.floor(a + (b - a) * u).astype(int)
            if 0 <= x < w and 0 <= y < h:
                m[y, x] = True
    return m


def fat(m, corners=False):
    o = m.copy()
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if corners or dx * dy == 0:
                o |= shift(m, dx, dy, False)
    return o


def energy(out, core, shell=None, glow=True):
    """Rdzeń `bone`, otoczka `alarm`, poświata `blood` z alfą (na ciele tylko podbarwienie)."""
    shell = fat(core) if shell is None else shell
    if glow:
        g1 = fat(shell, True) & ~shell
        g2 = fat(fat(shell), True) & ~shell & ~g1
        for g, a in ((g1, .5), (g2, .22)):
            s = g & (out[..., 3] > 0)
            out[s, :3] = out[s, :3] * (1 - a * .7) + C["blood"] * a * .7
            e = g & (out[..., 3] == 0)
            out[e] = (*C["blood"], round(255 * a))
    out[shell] = (*C["alarm"], 255)
    out[core] = (*C["bone"], 255)


CHARGE = {"idle": [.15, .15, .3, .45, .3, .15], "attack": [.25, .5, .8, 1, 1, .75, .4, .2], "hit": [.6, .3, .1, .1]}


def sprite(raw, name, fr, meta):
    out, on, mat = body(raw, name, fr)
    P = {k: np.array(v) for k, v in meta.items()}
    rng = np.random.default_rng(100 * list(FRAMES).index(name) + fr)
    ch = CHARGE[name][fr]
    y = np.mgrid[0:N, 0:N][0]
    # żar wspina się po uzwojeniu razem z ładunkiem
    lvl = P["c0"][1] + (P["c1"][1] - P["c0"][1]) * ch
    hot = (mat == 10) & (y >= lvl)
    out[hot, :3] = C["alarm"] if ch < .9 else mix("alarm", "bone", .35)
    if name == "hit" and fr < 2:
        k = ~np.isin(mat, [6, 11]) & on
        out[k, :3] = out[k, :3] * (.3 if fr == 0 else .72) + C["bone"] * (.7 if fr == 0 else .28)
    core = np.zeros((N, N), bool)
    # łuk w widełkach
    gap = {"idle": [1, 1, 0, 1, 0, 1], "attack": [1, 1, 1, 1, 0, 0, 1, 0], "hit": [0, 1, 0, 0]}[name][fr]
    if gap:
        core |= trace(zig(P["pa"], P["pb"], 1.1, 3, rng))
    # wyładowania z toroidu
    arcs = {"idle": {2: [("tl", -5, -5)], 3: [("tl", -7, -2), ("tr", 5, -6)], 4: [("tr", 7, 1)]},
            "attack": {1: [("tl", -6, -4)], 2: [("tl", -8, 1), ("tr", 6, -6)], 3: [("tl", -10, -5), ("tr", 8, 3), ("top", 1, -7)],
                       4: [("tl", -8, -6), ("tr", 9, -2)], 5: [("tr", 6, 4)]},
            "hit": {0: [("tl", -6, -5), ("tr", 4, 3)], 1: [("tr", 3, -4)]}}[name].get(fr, [])
    for k, dx, dy in arcs:
        core |= trace(zig(P[k], P[k] + (dx, dy), 1.8, 4, rng))
    if name == "attack" and fr == 3:                     # ładunek zbiega się w kulę
        core |= np.hypot(*(np.mgrid[0:N, 0:N][::-1] + .5 - P["tip"][:, None, None])) < 2.3
    if name == "attack" and fr in (HIT, HIT + 1):        # błysk wylotu
        big = fr == HIT
        c = P["tip"] - (1, 0)
        core |= np.hypot(*(np.mgrid[0:N, 0:N][::-1] + .5 - c[:, None, None])) < (4.2 if big else 2.4)
        for a, l in ((180, 8.5), (150, 8), (212, 8), (115, 9), (245, 9), (75, 7), (285, 6)):
            l = l if big else l * .55
            v = np.array([np.cos(np.radians(a)), -np.sin(np.radians(a))]) * l
            core |= trace(zig(c, c + v, .9, 3, rng))
    if core.any():
        energy(out, core)
    if name == "attack" and fr in (6, 7):                # iskry po strzale
        for j in range(6 if fr == 6 else 3):
            x, yy = (P["tip"] + (rng.random(2) * (12, 12) - (8, 4))).astype(int)
            if 0 <= x < N and 0 <= yy < N:
                out[yy, x] = (*(C["alarm"] if j % 2 else C["bone"]), 255)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST)


def shot(raw, fr):
    I = load(raw, f"shot{fr}_id")
    on = I[..., 3] > 128
    core = (on & (I[..., 1] == 20)).mean(-1) > .4
    shell = on.mean(-1) > .3
    out = np.zeros((*core.shape, 4))
    energy(out, core, shell, glow=fr < 5)
    if fr >= 4:                                          # gaśnięcie: rdzeń stygnie
        out[core, :3] = C["bone-shade"] if fr == 4 else C["alarm"]
        out[shell & ~core, :3] = C["blood"]
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((256, 96), Image.NEAREST)


def preview(st, tip, dst, src):
    full = Image.open(src).convert("RGB")
    W = 1288
    sh = Image.new("RGB", (W, 3 * 164 + 2 * 100 + 170 + 490), "#1b1a1d")
    for r, k in enumerate(FRAMES):
        for i, im in enumerate(st[k]):
            sh.paste(im, (4 + i * 160, r * 164), im)
    for i, im in enumerate(st["shot"]):
        sh.paste(im, (4 + i % 5 * 257, 492 + i // 5 * 100), im)

    def field(t, box):
        c = full.crop(box).copy()
        f = t % 26
        a = st["idle"][t // 2 % 6] if f < 12 else st["attack"][min(f - 12, 7)] if f < 20 else st["idle"][t // 2 % 6]
        w, h = c.size
        at = (w - 170, h - 172)
        c.paste(a, at, a)
        k = f - 12 - HIT
        if 0 <= k < 4:
            s = st["shot"][[1, 2, 3, 4][k]]
            c.paste(s, (at[0] + tip[0] - 252, at[1] + tip[1] - 48), s)
        return c
    y = 492 + 200
    mob = [Image.open(OUT / f"mob_{n}.png") for n in ("brute", "hexer")]
    f = full.crop((60, 600, 60 + W, 770))
    for im, x in ((mob[0], 40), (mob[1], 200), (st["idle"][0], 420), (st["attack"][3], 640), (st["attack"][4], 960)):
        f.paste(im, (x, 4), im)
    f.paste(st["shot"][1], (960 + tip[0] - 252, 4 + tip[1] - 48), st["shot"][1])
    sh.paste(f, (0, y))
    fl = full.crop((300, 700, 729, 860))
    for i, im in enumerate((st["idle"][0], st["attack"][3], st["attack"][4])):
        fl.paste(im, (i * 142 - 8, 0), im)
    sh.paste(fl.resize((W - 1, 480), Image.NEAREST), (0, y + 176))
    sh.save(dst / "podglad.png")
    gif = [field(t, (300, 620, 760, 820)).resize((920, 400), Image.NEAREST).quantize(128, dither=Image.Dither.NONE) for t in range(78)]
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    st = {k: [sprite(raw, k, i, META[f"{k}{i}"]) for i in range(n)] for k, n in FRAMES.items()}
    st["shot"] = [shot(raw, i) for i in range(6)]
    for k, ims in st.items():
        w, h = ims[0].size
        s = Image.new("RGBA", (w * len(ims), h))
        for i, im in enumerate(ims):
            s.paste(im, (w * i, 0))
        s.save(OUT / f"worker_tesla_{k}.png", optimize=True)
        print(k, s.size, [i.getbbox() for i in ims])
    st["idle"][0].save(OUT / "worker_tesla.png", optimize=True)
    tip = [round(v * 2) for v in META[f"attack{HIT}"]["tip"]]
    print("wylot lancy w klatce", HIT, tip, "w 5:", [round(v * 2) for v in META["attack5"]["tip"]])
    preview(st, tip, dst, sys.argv[3])
