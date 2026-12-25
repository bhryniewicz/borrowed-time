#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> [taśma:klatka …] → mob_boss_{idle,attack,hit,die,enrage}.png
Klatka 320×320 (kratka 160×160 ×2), kotwica: środek dołu. Efekty 2D (żar, dym, ektoplazma, pył, iskry) powstają tutaj."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, HIT = 160, 4, 5
COUNT = {"idle": 6, "attack": 8, "hit": 4, "die": 12, "enrage": 6}
FPS = {"idle": 6, "attack": 12, "hit": 12, "die": 12, "enrage": 8}
IRON = ["void-deep", "iron-shadow", "void", "panel", "ash-light", "flesh-dark"]
RAMP = {1: ["scab-deep", "gold-dark", "flesh-dark", "flesh"], 2: ["void-2", "flesh-dark", "flesh", "bone-shade"],
        3: IRON, 4: ["void", "panel", "ash-light", "flesh-dark", "bone-shade"], 5: ["scab-deep", "gold-dark", "gold", "bone"],
        6: ["scab-deep", "scab-dark", "scab", "blood"], 7: ["scab-deep", "scab-dark", "scab", "blood", "flesh"],
        8: ["void", "flesh-dark", "flesh", "bone-shade", "bone"], 9: ["void-deep", "void-2", "panel", "ash-light", "flesh-dark"],
        10: ["void-deep", "void", "void-2", "panel", "ash-light"], 11: ["alarm"], 12: ["void-deep", "iron-shadow", "void"],
        13: ["alarm"], 14: ["flesh-dark", "bone-shade", "bone", "bone"], 15: ["scab", "blood", "alarm"],
        16: ["void-deep", "scab-deep", "scab-dark", "scab", "flesh-dark"], 17: ["scab", "blood", "alarm"], 18: ["flesh", "bone-shade", "bone"]}
GAIN = {1: .62, 2: .66, 3: .8, 4: .85, 5: .95, 7: 1.05, 8: 1.05, 9: 1.1, 14: 1.0}
STEPS = 9
YY, XX = np.mgrid[0:N, 0:N].astype(float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]])[np.arange(N)[:, None] % 4, np.arange(N) % 4] / 16 - .47


def noise(seed, cell, oy=0.0, ox=0.0):
    """Gładki szum wartości 0–1 na kratce; oy/ox przesuwa pole."""
    g = np.random.default_rng(seed).random((64, 64))
    y, x = (YY + oy) / cell, (XX + ox) / cell
    i, j = np.floor(y).astype(int), np.floor(x).astype(int)
    fy, fx = y - i, x - j
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    q = lambda a, b: g[(i + a) % 64, (j + b) % 64]
    return (q(0, 0) * (1 - fx) + q(0, 1) * fx) * (1 - fy) + (q(1, 0) * (1 - fx) + q(1, 1) * fx) * fy


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def blocks(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).transpose(0, 2, 1, 3, 4).reshape(N, N, S * S, 4)


CANON = {}


def layer(out, mask, col, a=255):
    out[mask] = (*np.round(C[col] if isinstance(col, str) else col), a)


def ring(on):
    return (shift(on, 1, 0) | shift(on, -1, 0) | shift(on, 0, 1) | shift(on, 0, -1)) & ~on


def puffs(out, dens, cols, under=None):
    """Kłąb: próg gęstości z ditherem na skali kolorów (od brzegu do środka)."""
    n = len(cols)
    lv = np.floor((dens + BAYER * .16) * n).astype(int)
    for i, c in enumerate(cols):
        m = lv == i + 1 if i < n - 1 else lv >= n
        if under is not None:
            m &= ~under
        layer(out, m, c)


def blob(cx, cy, rx, ry):
    return np.clip(1.25 - np.hypot((XX - cx) / rx, (YY - cy) / ry), 0, 1.2)


def frame(raw, meta, strip, f):
    ids, lit, glo = (blocks(raw / f"{k}_{strip}{f}.png") for k in ("id", "lit", "glow"))
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    srt = np.sort(key, 2)
    k = np.zeros((N, N), int)
    for y, x in zip(*np.nonzero(srt[..., -1])):
        v, c = np.unique(key[y, x], return_counts=True)
        k[y, x] = v[c.argmax()] if v[c.argmax()] or c.max() > S * S * .55 else v[1:][c[1:].argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    code, z = k // 256, avg(ids)[..., 2] * 180 / 255
    mat, body, on = code % 32, code >= 32, k > 0
    lum, gl = avg(lit)[..., 0] / 255, avg(glo)[..., 0] / 255
    seam, rim, back = (np.zeros_like(on) for _ in range(3))
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(k, dx, dy), shift(z, dx, dy)
        thr = np.where(np.isin(mat, (1, 2)), 2.0, 2.4)
        seam |= on & (q > 0) & (q != k) & (z > zq + thr)
        edge = on & (q != k) & ((q == 0) | (z < zq - 5))
        if dx == 1 or dy == 1:
            rim |= edge
        elif dx == -1:
            back |= edge
    if strip != "die":                                               # nieruchomy tron: światło liczone raz
        for y, x in zip(*np.nonzero(on & ~body & ~np.isin(mat, (4, 5, 17)))):
            lum[y, x], gl[y, x], seam[y, x], rim[y, x], back[y, x] = CANON.setdefault((y, x, k[y, x]), (lum[y, x], gl[y, x], seam[y, x], rim[y, x], back[y, x]))
    rage = strip == "enrage"
    pulse = {"idle": [.75, .85, 1, 1.05, 1, .85], "attack": [.8, .95, 1.2, 1.35, 1.4, 1.6, 1.2, .9], "hit": [.5, .4, .6, .75],
             "die": [.6, .5, .5, .4, .3, .2, .1, 0, 0, 0, 0, 0], "enrage": [1.5, 1.7, 1.95, 2.05, 1.9, 1.65]}[strip][f]
    val = np.clip(lum, 0, 1) ** .9
    val = np.where(~body, val * (.62 + .25 * (YY < 60)), val)        # tron ciemniejszy od postaci
    val = np.where(rim, val + np.where(body, .3, .16), val)
    val = np.where(seam, val * .35, val)
    img = np.zeros((N, N, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val * GAIN.get(i, 1), 0, 1) * STEPS) / STEPS * (len(r) - 1)
        lo = np.minimum(t.astype(int), max(len(r) - 2, 0))
        img = np.where((mat == i)[..., None], r[lo] + (r[np.minimum(lo + 1, len(r) - 1)] - r[lo]) * (t - lo)[..., None], img)
    g = np.round(np.clip(gl * pulse * .75, 0, .8) * 6) / 6 * ~seam * ~np.isin(mat, (11, 13, 17))
    g = np.where(back & on & (pulse > .3), np.maximum(g, .5), g)[..., None]          # czerwona kontra z prawej odcina sylwetkę
    img = img * (1 - g * .75) + (C["blood"] + (C["alarm"] - C["blood"]) * np.clip(g - .3, 0, 1)) * g * .75
    # palenisko i oczy
    em = mat == 13
    fl = noise(5, 3, f * 4.7) + (YY - 140) / 40 + pulse * .25
    img[em] = np.where((fl > .95)[..., None], (C["alarm"] + C["gold"]) / 2, np.where((fl > .45)[..., None], C["alarm"], C["blood"]))[em]
    if pulse < .3:
        img[em] = C["scab-deep"]
    eye = mat == 11
    img[eye] = C["bone"] if strip == "hit" and f < 2 else (C["alarm"] * .45 + C["bone"] * .55 if pulse > .5 else C["grace"])
    if strip == "hit" and f == 0:                                    # błysk trafienia: jasny brzeg i cała sylwetka o stopień wyżej
        img = np.where(body[..., None], img * .62 + C["bone"] * .38, img)
    if rage:                                                         # rozżarzone pęknięcia w skórze i futrze
        cr = np.abs(noise(9, 6) - .5) < .022 + .02 * (pulse - 1.5)
        cr &= np.isin(mat, (7, 16)) & on & ~seam
        img[cr] = (C["alarm"] + C["gold"] * .4) * .85
    out = np.zeros((N, N, 4), np.uint8)
    me = meta[f"{strip}{f}"]
    back_fx(out, strip, f, pulse)
    vis = on.copy()
    if strip == "die" and f >= 2:                                    # rozpad ciała w ektoplazmę od góry
        cut = noise(21, 7) * .55 + noise(22, 3) * .2 + (YY - 20) / 150 * .55
        p = [0, 0, .12, .24, .36, .5, .64, .78, .92, 1.08, 1.3, 1.4][f]
        gone = body & (cut < p)
        edge = body & ~gone & (cut < p + .07)
        img[edge] = np.where((cut < p + .03)[..., None], C["grace"] * .6 + C["bone"] * .4, C["grace"])[edge]
        tint = body & ~edge & ~gone
        a = min(.55, .1 * (f - 1))
        img[tint] = img[tint] * (1 - a) + C["grace-dark"] * a
        vis &= ~gone
    out[vis] = np.c_[np.clip(img[vis], 0, 255).round(), np.full(vis.sum(), 255)]
    layer(out, ring(vis), "void-deep")
    front_fx(out, strip, f, me, pulse)
    out[0], out[-1], out[:, 0], out[:, -1] = 0, 0, 0, 0
    return Image.fromarray(out).resize((N * 2, N * 2), 0)


def back_fx(out, strip, f, pulse):
    if strip == "enrage":                                            # płomienie za oparciem; pętla: fala o pełnej liczbie okresów
        ph = f / 6 * 2 * np.pi
        ax = np.abs(XX - 80)
        sway = XX + 2.5 * np.sin(YY * .11 + ph)                      # języki: ostre szczyty, kołyszą się i pełzną w górę
        tong = np.abs(np.sin(sway * .155 + .6)) ** 1.6 * 24 + np.abs(np.sin(sway * .31 + 1.9)) ** 2 * 9
        top = 20 + np.maximum(ax - 34, 0) ** 1.35 * .34 + tong * (1 + .22 * np.sin(XX * .21 + ph)) + 3 * np.sin(XX * .5 - 2 * ph)
        d = np.clip((YY - top) / 24, 0, 1) * np.clip((78 - ax + 2 * np.sin(YY * .3 + ph)) / 8, 0, 1) * np.clip((150 - YY) / 10, 0, 1)
        d *= .8 + .35 * np.sin(YY * .21 + ph + 1.8 * np.sin(XX * .3))
        puffs(out, d, ["scab", "blood", "alarm"])
    if strip == "die" and f >= 2:
        d = np.zeros((N, N))
        q = f - 2
        amp = [.55, .8, 1, 1, 1, .95, .9, .75, .5, .3][q]
        rng = np.random.default_rng(4)
        for i in range(16):
            x0, y0, sp = 80 + rng.normal() * 26, 118 - rng.random() * 62, 4 + rng.random() * 6
            r = 9 + rng.random() * 9 + q * .9
            y = y0 - q * sp
            if y > 14:
                d = np.maximum(d, blob(x0 + 5 * np.sin(q * .7 + i), y, r, r * 1.15) * np.clip((y - 10) / 26, 0, 1))
        d = d * amp * (.55 + .75 * noise(31, 8, q * 5))
        puffs(out, d, ["void", "grace-dark", "grace"])


def paper_bits(out, seed, n, cx, cy, t, spread, up):
    rng = np.random.default_rng(seed)
    for i in range(n):
        a, v, y0 = rng.uniform(-1, 1), rng.uniform(.5, 1), rng.uniform(-16, 12)
        x, y = int(cx + a * spread * t * v), int(cy + y0 - up * v * t + 5.5 * t * t)
        w, h = ((4, 3), (3, 4), (5, 2))[(i + int(t * 3)) % 3]
        if 4 < x < N - 9 and 4 < y < N - 8:
            out[y - 1:y + h + 1, x - 1:x + w + 1] = (*C["void-deep"], 255)
            out[y:y + h, x:x + w] = (*C["bone" if i % 2 else "bone-shade"], 255)
            out[y + h // 2, x + 1:x + w - 1] = (*C["flesh-dark"], 255)


def front_fx(out, strip, f, me, pulse):
    if strip == "attack" and f in (5, 6, 7):                         # stempel: czerwona fala po posadzce, pył, kartki
        cx, cy = me["stamp"] if f < 7 else (125, 149)
        t = f - 4
        e = np.hypot((XX - cx) / (18, 25, 29)[t - 1], (YY - cy) / (6, 8, 9)[t - 1])
        free = out[..., 3] == 0
        band = np.abs(e - 1) < (.34, .2, .1)[t - 1]
        fr = band & (free | (YY > cy - 1)) & (noise(40 + t, 4) > (.0, .3, .55)[t - 1])
        layer(out, fr, "alarm" if t == 1 else "blood" if t == 2 else "scab")
        if t == 1:
            layer(out, band & fr & (np.abs(e - 1) < .13), "bone")
            for i, a in enumerate(np.linspace(-2.9, -.2, 9)):        # iskry
                for r in range(17, 25 + i % 3 * 3):
                    x, y = int(cx + np.cos(a) * r), int(cy + np.sin(a) * r * .8)
                    if 1 < x < N - 2 and 1 < y < N - 2:
                        out[y, x] = (*C["bone" if r < 20 else "alarm"], 255)
        if t < 3:
            d = np.maximum(blob(cx - 17 - 3 * t, cy - 2 * t, 7 + t, 5 + t), blob(cx + 15 + 2 * t, cy - 3 * t, 7 + t, 5 + t)) * (.9, .6)[t - 1] * (.6 + .6 * noise(50, 4, t * 3))
            puffs(out, d, ["panel", "ash-light", "flesh-dark"])
        paper_bits(out, 8, 7, cx - 6, cy - 14, t * .7 + .8, 34, 20)
    if strip == "hit" and f < 3:
        paper_bits(out, 3, 8, 78, 70, f + .7, 26, 9)
        if f == 0:
            hx, hy = me["head"]
            for a in np.linspace(0, 2 * np.pi, 9)[:-1]:
                for r in range(6, 14):
                    x, y = int(hx - 14 + np.cos(a) * r), int(hy + 24 + np.sin(a) * r)
                    out[y, x] = (*C["bone" if r < 11 else "alarm"], 255)
    if strip == "die":
        if 3 <= f <= 8:
            paper_bits(out, 12, 12, 80, 74, (f - 2) * .62, 24, 12)
        if f >= 3:                                                   # rzadkie strzępy ektoplazmy przed bryłą
            q = f - 3
            d = np.zeros((N, N))
            rng = np.random.default_rng(6)
            for i in range(7):
                x, y = 80 + rng.normal() * 24, 122 - rng.random() * 46 - q * (3 + 4 * rng.random())
                d = np.maximum(d, blob(x + 4 * np.sin(q + i), y, 5 + rng.random() * 5, 7 + rng.random() * 6))
            d *= [.7, .8, .85, .9, .85, .75, .65, .55, .32][q] * (.5 + .8 * noise(33, 5, q * 6))
            puffs(out, d, ["grace-dark", "grace", C["grace"] * .5 + C["bone"] * .5])
    if strip == "idle" or strip == "enrage":                         # iskry z palenisk, pętla
        rng = np.random.default_rng(2)
        for i in range(6 if strip == "idle" else 20):
            x0, p0 = (24 if i % 2 else 128) + rng.integers(-8, 9), rng.random()
            t = (p0 + f / 6) % 1
            x, y = int(x0 + 4 * np.sin(6 * t + i)), int(124 - t * (34 if strip == "idle" else 95))
            if 2 < x < N - 3 and y > 2:
                out[y, x] = (*C["alarm" if t < .6 else "blood"], 255)
                if strip == "enrage" and t < .6:
                    out[y - 1, x] = (*C["gold"], 255)


def floor_tile(shot, w, h):
    im = Image.open(shot).convert("RGB").crop((560, 620, 1200, 940))
    t = Image.new("RGB", (w, h))
    for x in range(0, w, 640):
        for y in range(0, h, 320):
            t.paste(im, (x, y))
    return t


if __name__ == "__main__":
    raw, work, shot, pick = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], sys.argv[4:]
    meta = json.loads((raw / "meta.json").read_text())
    if pick:
        ims = [frame(raw, meta, *(lambda a, b: (a, int(b)))(*p.split(":"))) for p in pick]
        sh = floor_tile(shot, 320 * len(ims), 320)
        for i, im in enumerate(ims):
            sh.paste(im, (320 * i, 0), im)
        sh.save(work / "proba.png")
        sys.exit()
    sets = {s: [frame(raw, meta, s, f) for f in range(n)] for s, n in COUNT.items()}
    sheet = floor_tile(shot, 320 * 12, 320 * 5)
    for r, (s, ims) in enumerate(sets.items()):
        tape = Image.new("RGBA", (320 * len(ims), 320))
        for i, im in enumerate(ims):
            tape.paste(im, (i * 320, 0))
            sheet.paste(im, (i * 320, r * 320), im)
            assert np.array_equal(np.asarray(im)[::2, ::2], np.asarray(im)[1::2, 1::2])
        tape.save(OUT / f"mob_boss_{s}.png", optimize=True)
        a = np.array([np.asarray(i).astype(int) for i in ims])
        print("góra klatek [px]:", [i.getbbox()[1] for i in ims], end=" ")
        print(s, tape.size, "bbox 0:", ims[0].getbbox(), "zmiana względem poprzedniej [komórki]:", [int((a[i] != a[i - 1]).any(-1).sum() // 4) for i in range(len(ims))])
    sheet.save(work / "podglad_klatki.png")
    # podgląd: 1:1 na void i posadzce, ×3 na posadzce
    im = sets["idle"][0]
    pv = Image.new("RGB", (640 + 960, 960), "#1b1a1d")
    pv.paste(im, (0, 0), im)
    fl = floor_tile(shot, 320, 320)
    fl.paste(im, (0, 0), im)
    pv.paste(fl, (320, 0)); pv.paste(fl.resize((960, 960), 0), (640, 0))
    for i, (s, f) in enumerate((("attack", HIT), ("enrage", 3))):
        t = floor_tile(shot, 320, 320); t.paste(sets[s][f], (0, 0), sets[s][f]); pv.paste(t, (i * 320, 330))
    pv.save(work / "podglad.png")
    order = [("idle", 2), ("attack", 1), ("idle", 1), ("hit", 1), ("enrage", 3), ("die", 1)]
    fr, dur = [], []
    for s, rep in order:
        for _ in range(rep):
            for i, q in enumerate(sets[s]):
                t = floor_tile(shot, 640, 320).crop((0, 0, 480, 320)); t.paste(q, (80, 0), q); fr.append(t)
                dur.append(round(1000 / FPS[s] / 10) * 10 if not (s == "die" and i == 11) else 900)
    mix = Image.new("RGB", (480 * 3, 320))
    for i, j in enumerate((0, 25, len(fr) - 6)):
        mix.paste(fr[j], (480 * i, 0))
    pal = mix.quantize(255, dither=0)
    fr = [q.quantize(palette=pal, dither=0) for q in fr]
    fr[0].save(work / "podglad.gif", save_all=True, append_images=fr[1:], duration=dur, loop=0, disposal=1)
