#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/mob_hexer{,_idle,_walk,_hit,_die}.png

Komórka = większość z próbek id; tony z przebiegu lit → rampy z tokenów. Dym zwoju, błysk trafienia i rozpad w
ektoplazmę powstają tutaj (deterministycznie), nie w scenie."""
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
FRAMES = {"idle": 6, "walk": 8, "hit": 4, "die": 8}
FPS = {"idle": 6, "walk": 10, "hit": 12, "die": 10}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    1: [C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "flesh-dark", .35), mix("scab", "flesh-dark", .7), C["flesh-dark"]],
    2: [C["panel"], C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"], C["bone-shade"], C["bone"], C["bone"]],
    3: [C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], mix("blood", "alarm", .4), mix("blood", "alarm", .7), mix("alarm", "flesh", .5)],
    4: [C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"]],
    5: [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood", .5), C["blood"], C["blood"], mix("blood", "alarm", .5)],
    6: [C["flesh-dark"], C["flesh"], mix("flesh", "bone-shade", .5), C["bone-shade"], C["bone-shade"], C["bone"], C["bone"]],
    7: [C["blood"]] * 7,
    8: [mix("void", "gold-dark", .5), C["gold-dark"], C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], C["gold"], mix("gold", "bone", .4)],
    9: [C["void-deep"]] * 7,
    10: [C["alarm"]] * 7,
    11: [C["void"], C["void-2"], C["panel"], C["ash-light"], C["ash-light"], C["flesh-dark"], C["flesh-dark"]],
    12: [C["scab"], C["blood"], C["blood"], C["alarm"], C["alarm"], C["alarm"], C["bone"]],
    14: [C["void-deep"], C["void"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"]],
    13: [C["void"], C["void"], C["void-2"], C["wall-seam"], C["wall-seam"], C["panel"], C["panel"]],
}
SMALL = {7: .3, 8: .3, 9: .34, 10: .3}      # drobne części wygrywają komórkę mimo mniejszości próbek
SMOKE = [mix("grace", "bone", .35), C["grace"], C["grace-dark"], mix("grace-dark", "void", .4)]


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


def puffs(out, src, u, rise, seeds, size, under, rough=0.):
    """Kłęby ektoplazmy; u = faza pętli 0…1. `under` – maska, której dym nie zakrywa."""
    lv, al = np.full((N, N), 9.), np.zeros((N, N))
    for k in range(seeds):
        f = (k / seeds + u) % 1
        cx = src[0] + np.sin(f * 5 + k * 2.1) * (1 + f * 4.5) - f * 3
        cy, rad = src[1] - f * rise, size * np.sin(np.pi * min(f * .8 + .2, 1)) ** .7
        d = np.hypot(XX - cx, (YY - cy) * .9) / max(rad, .01) + (((XX.astype(int) * 7 + YY.astype(int) * 13 + k * 5) % 5) - 2) * .05
        d = d + (noise(3, 31) - .5) * rough
        m = d < 1
        s = np.floor(d * 1.7 + f * 2.2)
        lv = np.where(m, np.minimum(lv, s), lv)
        al = np.maximum(al, m * (235 if f < .5 else 180 if f < .75 else 110))
    m = (al > 0) & ~under
    out[m, :3] = np.array(SMOKE)[np.clip(lv[m], 0, 3).astype(int)]
    out[m, 3] = np.maximum(out[m, 3], al[m])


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
    out[line & ~np.isin(mat, [7, 9, 10]), :3] *= .72
    out[on, 3] = 255
    return out, on, mat


def sprite(raw, name, fr, meta):
    n = FRAMES[name]
    out, on, mat = cell(raw, name, fr, meta)
    top, eye = meta["top"], meta["eye"]
    if name == "hit" and fr < 2:                         # błysk trafienia: kl. 0 cała sylwetka jasna, kl. 1 tylko tony w górę
        keep = np.isin(mat, [7, 9, 10])
        out[on & ~keep, :3] = out[on & ~keep, :3] * (.3 if fr == 0 else .72) + C["bone"] * (.7 if fr == 0 else .28)
    if name == "die":                                    # rozpad od dołu i brzegów w ektoplazmę
        k = [0, .02, .2, .38, .58, .78, .95, 1.2][fr]
        th = noise(5, 4) * .45 + noise(2, 8) * .2 + np.clip((78 - YY) / 62, 0, 1) * .42
        solid = on & (th >= k)
        near = sum(shift(solid, dx, dy, False).astype(int) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        th = np.where(solid & (near < 5), -1, th)            # bez pojedynczych okruchów z konturem
        gone, edge = on & (th < k), on & (th >= k) & (th < k + .12) & (fr > 0)
        out[edge, :3] = np.where((th < k + .05)[edge, None], SMOKE[0], SMOKE[1])
        tint = on & ~gone & ~edge
        out[tint, :3] = out[tint, :3] * (1 - k * .5) + C["grace-dark"] * k * .5
        out[gone] = 0
        on = on & ~gone
    ring = np.zeros((N, N), bool)
    for dx, dy in D4:
        ring |= shift(on, dx, dy, False)
    if name != "die" or fr < 4:
        out[ring & ~on] = (*C["void-deep"], 255)
    if name == "die":
        u = fr / 8
        if fr < 3:
            puffs(out, top, u, 17, 5, 3.4, on)
        if fr >= 1:                                      # kłęby z całego ciała, na końcu rzednące smugi
            rng = np.random.default_rng(21)
            for j in range(16):
                born = 1.6 + j * .2
                a = (fr - born) / 3.6
                if not 0 <= a < 1:
                    continue
                cx, cy = 23 + rng.random() * 34, 73 - rng.random() * 34
                puffs(out, (cx + a * 3, cy - a * 20), .22, 0, 1, (3.4 + j % 4) * (1 - a) ** .6 + .8, on & (th > .5), 1.5)
            for j in range(22):                          # iskry ektoplazmy
                a = (fr - 1.2 - (j % 7) * .55) / 3.4
                if 0 <= a < 1:
                    x, y = int(18 + (j * 37 % 43) + a * 4), int(70 - (j * 23 % 30) - a * 26)
                    if 0 <= y < N and 0 <= x < N:
                        out[y, x] = (*SMOKE[0 if a < .4 else 1 if a < .75 else 2], 255)
    else:
        puffs(out, top, fr / n, 19 if name != "hit" else 15, 5, 3.6, on)
    if name != "die" or fr < 4:                          # łuna oka na czaszce
        x, y = int(eye[0]), int(eye[1])
        if name != "hit" and fr % 3 == 0 and 0 <= y < N:
            out[y, x, :3] = mix("alarm", "bone", .55)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((N * 2, N * 2), Image.NEAREST)


def preview(st, dst):
    shot = Image.open(SHOT).convert("RGB")
    W = 1300
    sh = Image.new("RGB", (W, 4 * 164 + 180 + 500), "#1b1a1d")
    for r, ims in enumerate(st.values()):
        for i, im in enumerate(ims):
            sh.paste(im, (4 + i * 162, r * 164), im)
    f = shot.crop((250, 280, 250 + W, 460)); x = 330          # obok demonów z gry, na posadzce
    f = shot.crop((60, 290, 1360, 470))
    for im, px in ((st["idle"][0], 60), (st["walk"][2], 340), (st["hit"][1], 640), (st["walk"][6], 860), (st["die"][3], 1080)):
        f.paste(im, (px, -22 + 0), im)
    sh.paste(f, (0, 4 * 164))
    fl = shot.crop((560, 760, 980, 920)).copy()
    for i, im in enumerate((st["idle"][0], st["walk"][1], st["die"][4])):
        fl.paste(im, (i * 135 - 5, 0), im)
    sh.paste(fl.resize((1260, 480), Image.NEAREST), (0, 4 * 164 + 190))
    sh.save(dst / "podglad.png")
    gif = []
    for t in range(48):                                  # 12 kl./s
        c = shot.crop((560, 760, 1200, 920)).copy()
        for i, (k, ims) in enumerate(st.items()):
            f = int(t * FPS[k] / 12)
            f = f % len(ims) if k in ("idle", "walk") else min(f % (len(ims) + 5), len(ims) - 1)
            c.paste(ims[f], (i * 160, 0), ims[f])
        gif.append(c.resize((1280, 320), Image.NEAREST).quantize(128, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    strips = {}
    for name, n in FRAMES.items():
        ims = strips[name] = [sprite(raw, name, i, META[f"{name}{i}"]) for i in range(n)]
        s = Image.new("RGBA", (160 * n, 160))
        for i, im in enumerate(ims):
            s.paste(im, (160 * i, 0))
        s.save(OUT / f"mob_hexer_{name}.png", optimize=True)
        print(name, s.size, [i.getbbox() for i in ims])
    strips["idle"][0].save(OUT / "mob_hexer.png", optimize=True)
    preview(strips, dst)
