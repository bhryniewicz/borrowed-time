#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/worker_catcher{,_idle,_attack,_shot}.png

Komórka = większość z próbek id; tony z przebiegu lit → rampy z tokenów. Wciągany dym, blask butli, bąble i para
powstają tutaj (deterministycznie), nie w scenie."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 80, 8
FRAMES = {"idle": 6, "attack": 8, "shot": 6}
FPS = {"idle": 6, "attack": 10, "shot": 12}
HIT = 3


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


BRASS = [mix("void", "gold-dark", .45), mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], mix("gold", "bone", .25), mix("gold", "bone", .6)]
RAMP = {
    1: [C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .45), C["flesh-dark"], mix("flesh-dark", "flesh", .5)],
    2: [C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], mix("blood", "alarm", .5), mix("alarm", "flesh", .4)],
    3: [C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"], C["bone-shade"]],
    4: [C["void-deep"]] * 7,
    5: [C["alarm"]] * 7,
    6: BRASS,
    7: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "flesh-dark", .4), mix("scab", "flesh-dark", .8), C["flesh-dark"]],
    8: [C["void-deep"], C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"]],
    9: BRASS,
    10: [mix("grace-dark", "void", .3), C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"], C["grace"], mix("grace", "bone", .3), mix("grace", "bone", .55)],
    11: [mix("void", "grace-dark", .35), mix("panel", "grace-dark", .5), mix("panel", "grace-dark", .5), mix("ash-light", "grace-dark", .5), mix("ash-light", "grace", .4), mix("flesh", "grace", .5), C["bone-shade"]],
    13: [C["void-deep"], C["void-deep"], C["void"], mix("void", "grace-dark", .4), mix("void", "grace-dark", .6), C["gold-dark"], C["gold-dark"]],
    14: [C["scab-deep"], mix("void", "gold-dark", .4), mix("void", "gold-dark", .6), C["gold-dark"], C["gold-dark"], mix("gold-dark", "flesh", .5), C["flesh"]],
    15: [C["void"], C["void-2"], C["panel"], C["ash-light"], C["ash-light"], C["flesh-dark"], C["flesh-dark"]],
    16: [C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"], C["bone"]],
    17: [C["bone-shade"]] * 3 + [C["bone"]] * 4,
    18: [C["void"], C["void-2"], C["panel"], C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"]],
    19: [C["void-deep"], C["void"], C["void"], C["void-2"], C["wall-seam"], C["wall-seam"], C["panel"]],
    20: [mix("grace-dark", "void", .4), C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"], mix("grace", "bone", .3), mix("grace", "bone", .5), C["bone"]],
    21: [mix("grace-dark", "void", .5), mix("grace-dark", "void", .3), C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"], C["grace"], mix("grace", "bone", .3)],
    22: [mix("grace-dark", "void", .55), mix("grace-dark", "void", .4), mix("grace-dark", "void", .2), C["grace-dark"], C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"]],
    23: [C["grace"], mix("grace", "bone", .3), mix("grace", "bone", .5), mix("grace", "bone", .7), C["bone"], C["bone"], C["bone"]],
    24: [mix("grace-dark", "void", .7)] * 7,
}
SMALL = {5: .3, 17: .4, 18: .4, 24: .34}      # drobne części wygrywają komórkę mimo mniejszości próbek
FLAT = [4, 5, 13, 17, 24]
SMOKE = [mix("grace", "bone", .4), C["grace"], mix("grace-dark", "grace", .35), mix("grace-dark", "void", .3)]


def noise(cell, seed):
    g = np.random.default_rng(seed).random((N // cell + 2, N // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((N, N), Image.BICUBIC))


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


D4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
YY, XX = np.mgrid[0:N, 0:N] + .5


def load(raw, k):
    a = np.asarray(Image.open(raw / f"{k}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def cell(raw, name, fr, meta):
    I, L = load(raw, f"{name}{fr}_id"), load(raw, f"{name}{fr}_lit")
    part, mat = np.zeros((N, N), int), np.zeros((N, N), int)
    z, lum = np.ones((N, N)) * 999, np.zeros((N, N))
    for y, x in np.argwhere((I[..., 3] > 128).mean(-1) >= .4):
        c = I[y, x]; on = c[:, 3] > 128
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
    out[line & ~np.isin(mat, FLAT), :3] *= .72
    out[on, 3] = 255
    return out, on, mat


def blobs(out, items, under, ramp=SMOKE):
    """Kłęby [x, y, promień, alfa]: jasne serce, ciemniejszy brzeg; `under` – maska nad dymem."""
    lv, al = np.full((N, N), 9.), np.zeros((N, N))
    jit = (((XX.astype(int) * 7 + YY.astype(int) * 13) % 5) - 2) * .05
    for cx, cy, rad, a in items:
        d = np.hypot(XX - cx, (YY - cy) * 1.1) / max(rad, .01) + jit
        lv = np.where(d < 1, np.minimum(lv, np.floor(d * 2.2 + (255 - a) / 90)), lv)
        al = np.maximum(al, (d < 1) * a)
    m = (al > 0) & ~under
    k = al[m, None] / 255
    k = np.where(out[m, 3:] > 0, k, 1)
    out[m, :3] = np.array(ramp)[np.clip(lv[m], 0, 3).astype(int)] * k + out[m, :3] * (1 - k)
    out[m, 3] = np.maximum(out[m, 3], al[m])


def suction(mouth, u, power):
    """Smugi wciągane do tuby: u – faza 0…1, power 0…1 (zasięg i gęstość)."""
    it, n = [], int(5 + 11 * power)
    reach = 9 + 15 * power
    for j in range(n):
        f = (j * .618 + u) % 1                           # 0 = daleko, 1 = w tubie
        e = f ** 1.5
        a = (j * j * 1.7 + j * 2.9) % 6.283 + f * 4
        r = (1 - e) * (2.5 + 10 * power) + .8
        x, y = mouth[0] - 1 - (1 - e) * reach, mouth[1] + np.sin(a) * r
        rad = (1.1 + 1.3 * power) * (.45 + .75 * np.sin(np.pi * min(f + .15, 1)))
        al = 90 + 150 * min(f * 1.6, 1)
        rad = min(rad, x - 1.5)                          # nic nie dotyka brzegu klatki
        if rad > .7:
            it += [(x, y, rad, al), (x + 1.8, y - np.sin(a) * 1.0, rad * .75, al)]
    return it


def sprite(raw, name, fr, meta):
    out, on, mat = cell(raw, name, fr, meta)
    if name == "shot":
        dim = on & (mat != 23) & (mat != 24)
        out[dim, 3] = 235 if fr < 4 else 215
        rng = np.random.default_rng(5)
        for j in range(16):                              # iskry ściągane do tuby
            f = (j * .37 + fr * .2) % 1
            x, y = int(3 + f * 72), int(40 + (rng.random() - .5) * 32 * (1 - f * .8))
            if not on[y, x] and (fr or f > .5) and (fr < 5 or f > .65):
                out[y, x] = (*SMOKE[j % 3], 255)
        glow = {0: 1., 5: .6}.get(fr, 0)                 # błysk u wylotu tuby
        if glow:
            blobs(out, [(75, 40, 5 * glow + 1, 240)], mat == 23)
        return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST).crop((0, 40, 160, 120))
    fx, fy = meta["flask"]
    # bąble i wir w butli
    liq = mat == 10
    for j in range(4):
        f = (j / 4 + fr / FRAMES[name] * (1 if name == "idle" else 2)) % 1
        x, y = int(fx - 4 + (j * 3) % 8), int(fy + 5 - f * 8)
        if liq[y, x]:
            out[y, x, :3] = mix("grace", "bone", .7)
    x, y = int(fx - 3), int(fy - 4)                      # blik na szkle
    for dx, dy in ((0, 0), (-1, 1), (-1, 2)):
        if mat[y + dy, x + dx] in (10, 11):
            out[y + dy, x + dx, :3] = C["bone"]
    # blask butli na płaszczu (dwa stopnie)
    pw = [1, 1.1, 1.2, 1.2, 1.1, 1][fr] if name == "idle" else [1, .9, .8, 1.1, 1.4, 1.7, 1.8, 1.3][fr]
    dist = np.hypot(XX - fx, YY - fy)
    for rad, k in ((10.5 + 2.5 * pw, .16), (8 + 1.8 * pw, .2)):
        m = on & (dist < rad) & np.isin(mat, [1, 3, 14, 15, 19])
        out[m, :3] = out[m, :3] * (1 - k) + C["grace"] * k
    ring = np.zeros((N, N), bool)
    for dx, dy in D4:
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    front = on & (mat != 13)
    if name == "idle":
        blobs(out, suction(meta["mouth"], fr / 6, .12), front)
    else:
        p = [.12, .0, .0, .75, 1, .85, .35, .12][fr]
        if p:
            blobs(out, suction(meta["mouth"], fr * .3, p), front)
        if 5 <= fr:                                      # para z zaworu przy domykaniu
            a, (vx, vy) = (fr - 5) / 3, meta["valve"]
            ST = [C["bone"], C["bone-shade"], C["flesh"], C["flesh-dark"]]
            blobs(out, [(vx + 2 + a * 4 + j * 1.6, vy - 2 - a * 9 - j * 2.2, 3.5 - a * 1 - j * .4, 225 - a * 110) for j in range(3)], np.zeros((N, N), bool), ST)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST)


def preview(st, dst, mouth):
    shot = Image.open(SHOT).convert("RGB")
    W, H0 = 1300, 2 * 164 + 90
    sh = Image.new("RGB", (W, H0 + 190 + 480), "#1b1a1d")
    for r, k in enumerate(("idle", "attack", "shot")):
        for i, im in enumerate(st[k]):
            sh.paste(im, (4 + i * 162, r * 164), im)
    f = shot.crop((60, 290, 1360, 470))
    for im, px in ((st["idle"][0], 60), (st["attack"][2], 360), (st["attack"][4], 700), (st["attack"][6], 1000)):
        f.paste(im, (px, -10), im)
    sh.paste(f, (0, H0))
    fl = shot.crop((560, 760, 980, 920)).copy()
    for im, px in ((st["idle"][0], -20), (st["attack"][4], 250)):
        fl.paste(im, (px, 0), im)
    fl.paste(st["shot"][2], (int(250 + mouth[0] * 2 - 150), int(mouth[1] * 2 - 40)), st["shot"][2])
    sh.paste(fl.resize((1260, 480), Image.NEAREST), (0, H0 + 190))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(48):                                  # 12 kl./s: spoczynek | atak ze strzałem
        c = shot.crop((560, 760, 1040, 920)).copy()
        im = st["idle"][int(t / 2) % 6]; c.paste(im, (0, 0), im)
        k = int(t * 10 / 12) % 20
        im = st["attack"][k] if k < 8 else st["idle"][(k - 8) // 2 % 6]; c.paste(im, (310, 0), im)
        if HIT <= k < HIT + 6:
            s = st["shot"][k - HIT]; c.paste(s, (int(310 + mouth[0] * 2 - 150), int(mouth[1] * 2 - 40)), s)
        gif.append(c.resize((960, 320), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    strips = {}
    for name, n in FRAMES.items():
        ims = strips[name] = [sprite(raw, name, i, META[f"{name}{i}"]) for i in range(n)]
        w, h = ims[0].size
        s = Image.new("RGBA", (w * n, h))
        for i, im in enumerate(ims):
            s.paste(im, (w * i, 0))
        s.save(OUT / f"worker_catcher_{name}.png", optimize=True)
        print(name, s.size, [i.getbbox() for i in ims])
    strips["idle"][0].save(OUT / "worker_catcher.png", optimize=True)
    print("wylot tuby (px klatki):", [[round(v * 2) for v in META[f"attack{i}"]["mouth"]] for i in range(8)], "idle0", [round(v * 2) for v in META["idle0"]["mouth"]])
    preview(strips, dst, META["attack4"]["mouth"])
