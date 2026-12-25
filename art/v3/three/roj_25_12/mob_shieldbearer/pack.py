#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → mob_shieldbearer.png i taśmy _idle/_walk/_hit/_die (klatki 160×160, kratka 2 px)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
ID = "mob_shieldbearer"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 80, 8
COUNT = {"idle": 6, "walk": 8, "hit": 4, "die": 8}
FPS = {"idle": 6, "walk": 10, "hit": 12, "die": 10}
mix = lambda a, b, t=.5: C[a] * (1 - t) + C[b] * t
RAMP = {1: [C["scab-deep"], mix("scab-deep", "scab-dark"), C["scab-dark"], mix("scab-dark", "scab", .6), mix("scab", "flesh-dark", .45), mix("scab", "flesh-dark", .85), mix("flesh-dark", "flesh", .7)],
        2: [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
        3: [C["void"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "flesh"), C["flesh"]],
        4: [C["void"], C["panel"], C["ash-light"], mix("ash-light", "flesh"), C["flesh"], C["bone-shade"]],
        5: [C["scab-deep"], mix("scab-deep", "gold-dark"), C["gold-dark"], C["gold"], mix("gold", "bone")],
        6: [C["alarm"]], 7: [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood")],
        8: [C["grace"]], 9: [mix("void", "grace-dark", .35), mix("void", "grace-dark", .6), mix("void", "grace-dark", .85), C["grace-dark"], mix("grace-dark", "grace", .5), C["grace"]],
        10: [C["bone"]], 11: [C["void"], C["void-2"], C["panel"], C["ash-light"]]}
GAIN = {1: .88, 2: 1.5, 3: 1.25, 4: 1.35, 5: 1.45, 6: 1, 7: 1.4, 8: 1, 9: .74, 10: 1, 11: 1.2}
rng = np.random.default_rng(7)
soft = lambda n: np.asarray(Image.fromarray(rng.random((n, n)).astype(np.float32)).resize((N, N), Image.BICUBIC))
NOISE = .72 * soft(14) + .28 * soft(34)        # szum rozpadu, stały w kadrze
MELT = {2: .10, 3: .36, 4: .72}                                         # die: ile ciała już się rozpadło
MELT_SHIELD = {5: .3, 6: .68}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


AROUND = ((1, 0), (-1, 0), (0, 1), (0, -1))


def frame(raw, strip, f):
    ids, lit = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((N, N), int)
    for y in range(N):
        for x in range(N):
            v, c = np.unique(key[y, x], return_counts=True)
            small = np.isin(v // 256, (6, 8, 10)) & (c > S * S * .3)            # oczy, ektoplazma i iskry nie giną w większości
            k[y, x] = v[small][0] if small.any() else v[c.argmax()] if v[c.argmax()] or c.max() > S * S * .55 else v[1:][c[1:].argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, part = k // 256, k % 256
    z, lum, on = avg(ids)[..., 2] * 160 / 255, avg(lit)[..., 0] / 255, k > 0
    edge = np.zeros_like(on)
    if strip == "die":                                                          # rozpad: szum + od góry w dół
        Y = np.arange(N)[:, None] / N
        for body, amount in ((True, MELT.get(f)), (False, MELT_SHIELD.get(f))):
            if amount is None:
                continue
            sel = on & (mat != 9) & ((part < 100) == body)
            score = .65 * NOISE + (.35 * np.clip((Y - .25) / .7, 0, 1) if body else .35 * NOISE)
            order = np.sort(score[sel])
            if len(order):
                cut = order[min(int(amount * len(order)), len(order) - 1)]
                gone = sel & (score < cut)
                near = np.zeros_like(on)
                for d in AROUND:
                    near |= shift(gone, *d)
                edge |= sel & ~gone & near
                k[gone] = mat[gone] = 0
                on = k > 0
        edge &= on
        puff = on & (mat == 9)                                                  # dym rzednie dziurami, z klatki na klatkę coraz bardziej
        thin = puff & (np.roll(NOISE, (-3 * f, 2 * f), (0, 1)) < (0, 0, .22, .28, .34, .40, .44, .46)[f])
        k[thin] = mat[thin] = 0
        on = k > 0
        edge &= on
    seam, rim = np.zeros_like(on), np.zeros_like(on)
    for dx, dy in AROUND:
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        seam |= on & (q > 0) & (q != k) & (zq < z - 1.3) & ~np.isin(mat, (6, 8, 10))
        if dx == 1 or dy == 1:
            rim |= on & ((q == 0) | ((q != k) & (zq > z + 2)))
    val = np.clip(lum, 0, 1) ** .9
    val = np.where(rim & (mat != 11), val + .2, val)                            # jasna obwódka od światła – sylwetka na ciemnych kaflach
    if strip == "hit" and f < 2:
        val = np.where(np.isin(mat, (3, 4)), val + (.28, .14)[f], val)
    val = np.where(seam, val * .38, val)
    img = np.zeros((N, N, 3))
    for i, r in RAMP.items():
        r = np.array(r)
        img = np.where((mat == i)[..., None], r[np.clip((val * GAIN[i] * len(r)).astype(int), 0, len(r) - 1)], img)
    if strip == "idle":
        e = [0, 0, .25, .45, .25, 0][f]
        img[mat == 8] = mix("grace", "bone", e)
        img[mat == 6] = mix("alarm", "bone", e * .5)
    img[edge] = mix("grace-dark", "grace", .6)
    out = np.zeros((N, N, 4), np.uint8)
    out[on] = np.c_[img[on].round(), np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for d in AROUND:
        ring |= shift(on, *d)
    out[ring & ~on] = (*C["void-deep" if strip != "die" else "void"], 255)
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def gif(sets, path, floor):
    fr = []
    bg = floor.crop((0, 0, 640, 160))
    for t in range(60):                                                         # 20 kl./s; hit i die z przerwą na ostatniej klatce
        im = bg.copy()
        for i, (s, a) in enumerate(sets.items()):
            j = t % 60 * FPS[s] // 20 if s in ("idle", "walk") else min(t % 30 * FPS[s] // 20, len(a) - 1)
            a = a[j % len(a)]
            im.paste(a, (i * 160, 0), a)
        fr.append(im.resize((1280, 320), 0))
    pal = fr[8].quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(path, save_all=True, append_images=fr[1:], duration=50, loop=0, disposal=1)


def preview(sets, path, floor):
    sheet = Image.new("RGB", (1296, 1230), "#1b1a1d")
    for r, (s, a) in enumerate(sets.items()):
        for i, im in enumerate(a):
            if s in ("walk", "die"):
                sheet.paste(floor.crop((i * 40, 0, i * 40 + 160, 160)), (i * 162, r * 162))
            sheet.paste(im, (i * 162, r * 162), im)
    for j, (s, f) in enumerate((("idle", 0), ("walk", 2))):
        bg = floor.crop((100 + j * 200, 0, 260 + j * 200, 160)) if j else Image.new("RGB", (160, 160), "#1b1a1d")
        bg.paste(sets[s][f], (0, 0), sets[s][f])
        sheet.paste(bg.resize((480, 480), 0), (j * 484, 700))
    for j, flt in enumerate((0, Image.LANCZOS)):                                # skala 100 px, jak dzisiejsze demony
        bg = floor.crop((60, 0, 220, 160)); sm = sets["walk"][2].resize((112, 112), flt); bg.paste(sm, (24, 40), sm)
        sheet.paste(bg, (975, 700 + j * 164))
    sheet.save(path)


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    sets["idle"][0].save(OUT / f"{ID}.png", optimize=True)
    for s, ims in sets.items():
        tape = Image.new("RGBA", (160 * len(ims), 160))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 160, 0))
            b = im.getbbox()
            if not (b and b[0] > 0 and b[1] > 0 and b[2] < 160 and b[3] < 160):
                print("UWAGA kadr", s, i, b)
        tape.save(OUT / f"{ID}_{s}.png", optimize=True)
        a = [np.asarray(i).astype(int) for i in ims]
        print(s, tape.size, "dół/bbox:", [i.getbbox() for i in ims][:3], "zmienione komórki:", [int((a[i] != a[i - 1]).any(-1).sum() // 4) for i in range(len(a))])
    floor = Image.open(sys.argv[3]).convert("RGB").crop((300, 590, 1000, 750))
    preview(sets, work / "podglad.png", floor)
    gif(sets, work / "podglad.gif", floor)
