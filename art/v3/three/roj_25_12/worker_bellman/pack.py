#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/worker_bellman{,_idle,_attack,_shot}.png

Komórka = większość z próbek id; tony z przebiegu lit → rampy z tokenów. Poświata latarni, rozbłysk dzwonu, iskry i
kolory fali powstają tutaj (deterministycznie), nie w scenie."""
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
N, S, HIT = 80, 8, 4
FRAMES = {"idle": 6, "attack": 8}
FPS = {"idle": 6, "attack": 12}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    1: [C["void"], C["void-2"], C["panel"], mix("panel", "ash-light", .7), mix("ash-light", "flesh-dark", .25), mix("ash-light", "flesh", .5), C["bone-shade"]],
    2: [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "flesh-dark", .4), C["flesh"]],
    3: [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], mix("blood", "alarm", .5)],
    4: [mix("void", "gold-dark", .45), mix("void", "gold-dark", .75), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], mix("gold", "bone", .3), C["bone"]],
    5: [C["void-deep"], C["void"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh"]],
    6: [C["void-deep"]] * 7,
    7: [C["grace-dark"], C["grace-dark"], C["grace"], C["grace"], C["grace"], mix("grace", "bone", .4), mix("grace", "bone", .6)],
    8: [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "flesh-dark", .4), mix("scab-dark", "flesh-dark", .7), C["flesh-dark"], C["flesh"]],
    9: [C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"], C["bone"]],
    10: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "gold-dark", .4), mix("scab-dark", "gold-dark", .6), C["gold-dark"], C["gold-dark"], C["gold"]],
    11: [C["void-deep"], C["void"], C["void"], C["void-2"], C["void-2"], C["wall-seam"], C["panel"]],
    12: [C["gold-dark"], C["gold"], C["gold"], C["gold"], C["gold"], mix("gold", "bone", .4), C["bone"]],
}
SMALL = {12: .3, 9: .34}      # drobne części wygrywają komórkę mimo mniejszości próbek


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
    out[line & ~np.isin(mat, [6, 7]), :3] *= .72
    out[on, 3] = 255
    return out, on, mat


def ring(on, diag=False):
    o = np.zeros_like(on)
    for dx, dy in D4:
        o |= shift(on, dx, dy, False)
    return o & ~on


def sprite(raw, name, fr, meta):
    out, on, mat = cell(raw, name, fr, meta)
    lx, ly = meta["lamp"]
    # zielona poświata latarni na płaszczu (pulsuje w spoczynku)
    k = [.34, .28, .22, .22, .28, .34][fr] if name == "idle" else .34
    g = np.clip(1 - np.hypot(XX - lx, YY - ly) / 9, 0, 1) * k
    m = on & np.isin(mat, [1, 2, 5])
    out[m, :3] = out[m, :3] * (1 - g[m, None]) + C["grace"] * g[m, None]
    if name == "attack" and fr in (HIT, HIT + 1):        # dzwon rozbłyska przy uderzeniu serca
        mx, my = meta["mouth"]
        b = (mat == 4) & (np.hypot(XX - mx, YY - my) < 17)
        out[b, :3] = out[b, :3] * (.55 if fr == HIT else .82) + C["bone"] * (.45 if fr == HIT else .18)
    out[ring(on)] = (*C["void-deep"], 255)
    if name == "attack" and fr in (HIT, HIT + 1):        # krótkie iskry dźwięku wokół kielicha
        for a in (-.95, -.5, 0, .5, .95):
            r0 = 7 if fr == HIT else 10
            for r in range(r0, r0 + (4 if fr == HIT else 2)):
                x, y = int(mx - np.cos(a) * r), int(my - np.sin(a) * r * 1.3)
                if 0 <= x < N and 0 <= y < N and not on[y, x]:
                    out[y, x] = (*(C["bone"] if r < r0 + 2 else C["gold"]), 255)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST)


def wave(raw, fr):
    I, L = load(raw, f"shot{fr}_id"), load(raw, f"shot{fr}_lit")
    on = (I[..., 3] > 128).mean(-1) >= .4
    out = np.zeros((N, N, 4))
    near = np.where(I[..., 3] > 128, I[..., 2], 999).min(-1)
    for y, x in np.argwhere(on):
        c = I[y, x]; c = c[c[:, 3] > 128]
        green, front = np.median(c[:, 1]) == 14, near[y, x] / 255 < .5
        out[y, x, :3] = (C["grace"] if front else C["grace-dark"]) if green else (mix("gold", "bone", .75) if front else C["gold"])
    out[on, 3] = [255, 255, 255, 255, 225, 170][fr]
    # iskry ektoplazmy ciągnięte za falą
    for j in range(16):
        t = (fr + 1 - (j % 5) * .7) / 5
        if 0 < t < 1.1:
            x, y = int(76 - 58 * t + j % 3 * 4), int(40 + np.sin(j * 2.4) * (4 + 21 * t))
            if 0 <= x < N and 0 <= y < N and not on[y, x]:
                out[y, x] = (*(C["bone"] if t < .3 else C["grace"] if t < .8 else C["grace-dark"]), 255)
    solid = out[..., 3] > 0
    out[ring(solid)] = (*C["void-deep"], 110 if fr < 5 else 60)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST)


def preview(st, off, dst):
    shot = Image.open(SHOT).convert("RGB")
    sh = Image.new("RGB", (1300, 3 * 164 + 180 + 490), "#1b1a1d")
    for r, ims in enumerate(st.values()):
        for i, im in enumerate(ims):
            sh.paste(im, (4 + i * 162, r * 164), im)
    f = shot.crop((60, 290, 1360, 470))                  # obok demonów z gry
    for im, px in ((st["idle"][0], 640), (st["attack"][2], 850), (st["attack"][HIT], 1080)):
        f.paste(im, (px, 10), im)
    im = st["shot"][3]; f.paste(im, (1080 + off[0], 10 + off[1]), im)
    sh.paste(f, (0, 3 * 164))
    fl = shot.crop((560, 760, 980, 920)).copy()
    for i, im in enumerate((st["idle"][0], st["attack"][2], st["attack"][HIT])):
        fl.paste(im, (i * 135 - 5, 0), im)
    sh.paste(fl.resize((1260, 480), Image.NEAREST), (0, 3 * 164 + 190))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(36):                                  # 12 kl./s: spoczynek obok ataku ze strzałem
        c = shot.crop((560, 760, 1200, 920)).copy()
        a = st["idle"][t // 2 % 6]; c.paste(a, (480, 0), a)
        k = t % 18; a = st["attack"][k] if k < 8 else st["idle"][(k - 8) // 2 % 6]; c.paste(a, (230, 0), a)
        if HIT <= k < HIT + 6:
            a = st["shot"][k - HIT]; c.paste(a, (230 + off[0], off[1]), a)
        gif.append(c.resize((1280, 320), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    strips = {k: [sprite(raw, k, i, META[f"{k}{i}"]) for i in range(n)] for k, n in FRAMES.items()}
    strips["shot"] = [wave(raw, i) for i in range(6)]
    for name, ims in strips.items():
        s = Image.new("RGBA", (160 * len(ims), 160))
        for i, im in enumerate(ims):
            s.paste(im, (160 * i, 0))
        s.save(OUT / f"worker_bellman_{name}.png", optimize=True)
        print(name, s.size, [i.getbbox() for i in ims])
    strips["idle"][0].save(OUT / "worker_bellman.png", optimize=True)
    # przesunięcie klatki strzału względem klatki postaci: źródło fali = wylot dzwonu w hit_frame
    a, b = META[f"attack{HIT}"]["mouth"], META["shot0"]["mouth"]
    off = [int(round(a[i] - b[i])) * 2 for i in (0, 1)]
    print("wylot dzwonu w hit_frame (px klatki):", [round(v * 2) for v in a], "przesuniecie strzalu:", off)
    preview(strips, off, dst)
