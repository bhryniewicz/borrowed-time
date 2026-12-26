#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → ability_seal_generator_{rise,wall,shatter}.png (kratka 2 px).
Tony z tokenów palety (stal: ash-light → bone, odbarwione jak w trap_v3_*), kontur void-deep, twarde krawędzie."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
for _n, _t in (("steel-1", .22), ("steel-2", .42), ("steel-3", .68), ("steel-4", .95)):
    _c = C["ash-light"] + (C["bone"] - C["ash-light"]) * _t
    C[_n] = _c.mean() + (_c - _c.mean()) * .35 + np.array([-2, -1, 3])
S, FOOT = 6, 5
COUNT = {"rise": 8, "wall": 12, "shatter": 10}
SIZE = {"rise": (32, 52), "wall": (32, 52), "shatter": (72, 104)}
FPS = {"rise": 14, "wall": 6, "shatter": 14}
HIT = {"rise": 3, "wall": 0, "shatter": 4}
RAMP = {1: ["void-deep", "void", "void-2", "panel", "ash-light"],
        2: ["void-deep", "void", "void-2", "wall-seam", "panel", "ash-light"],
        3: ["void", "void-2", "panel", "ash-light", "ash-light", "steel-1", "steel-2"],
        5: ["void-deep", "void-deep", "void"],
        8: ["panel", "ash-light", "ash-light", "steel-1", "steel-2"],
        10: ["void", "void-2", "panel", "ash-light", "steel-1"],
        11: ["panel", "ash-light", "steel-1", "steel-2", "steel-3"],
        12: ["void", "void-2", "panel", "ash-light", "steel-1", "steel-2", "steel-3"]}
# Jasność pieczęci 0 (zgasła) … 1 (alarm) … 1.5 (rozbłysk)
GLOW = {"rise": [0, .1, .2, .3, .45, .9, 1.5, 1],
        "wall": [1, 1.2, 1, .8, .6, .72, .6, .48, .4, .5, .4, .3],
        "shatter": [1.2, 1.1, .85, .7, .6, .5, .45, .4, .35, .35]}
RED = [(0, C["scab-dark"] if "scab-dark" in C else C["void-2"]), (.35, C["scab"]), (.65, C["blood"]), (1, C["alarm"]), (1.5, C["alarm"] * .4 + C["bone"] * .6)]


def heat(v):
    return np.stack([np.interp(v, [a for a, _ in RED], [c[i] for _, c in RED]) for i in range(3)], -1)


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(raw, strip, f):
    W, H = SIZE[strip]
    load = lambda k: np.asarray(Image.open(raw / f"{k}_{strip}{f}.png").convert("RGBA")).astype(float) \
        .reshape(H, S, W, S, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, S * S, 4)
    ids, lit = load("id"), load("lit")
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((H, W), int)
    thin = np.isin(key // 256, (7, 9))
    for y in range(H):
        for x in range(W):
            t = key[y, x][thin[y, x]]
            v, c = np.unique(t if len(t) > S * S * .34 else key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()]
    Y, X = np.mgrid[0:H, 0:W]
    low = Y >= H - FOOT                                              # płyta wysuwa się zza krawędzi szczeliny
    k[low & np.isin(k // 256, (1, 2, 3, 11))] = 0
    if strip != "shatter":
        k[low & (k // 256 == 9)] = 0
        k[(Y >= H - FOOT + 1) & (k // 256 == 6)] = 0                 # pieczęć płyty jeszcze ukrytej pod posadzką
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, par, lum = k // 256, avg(ids)[..., 2], avg(lit)[..., 0] / 255
    on = k > 0
    solid = on & ~np.isin(mat, (6, 7, 9))
    val = np.clip(lum, 0, 1) ** .9
    for dx, dy in ((1, 0), (0, 1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & ((q == 0) | (shift(par, dx, dy) < par - 4)), val + .16, val)
        val = np.where(solid & (shift(mat, -dx, -dy) == 9) & (mat == 3), val + .2, val)      # zadzior przy rysie
    for dx, dy in ((-1, 0), (0, -1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & (mat != 8) & (q // 256 != 6), val * .6, val)
    img = np.zeros((H, W, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val, 0, 1) * 10) / 10 * (len(r) - 1)
        if i == 8:
            t = np.round(np.clip(val * 1.1 * (1 - f * .07), 0, 1) * 4) / 4 * (len(r) - 1)
        lo = np.minimum(t.astype(int), len(r) - 2)
        img = np.where((mat == i)[..., None], r[lo] + (r[lo + 1] - r[lo]) * (t - lo)[..., None], img)
    g = GLOW[strip][f]
    seal = mat == 6
    near = np.zeros((H, W))                                          # odblask pieczęci na stali
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            near = np.maximum(near, shift(seal.astype(float), dx, dy) * max(0, 1 - np.hypot(dx, dy) / 4.6))
    n = (np.round(near * 4) / 4 * min(g, 1.2) * .5 * np.isin(mat, (1, 2, 3, 11, 12)))[..., None]
    img = img * (1 - n) + C["alarm"] * n * np.clip(val + .2, 0, 1)[..., None]
    img = np.where(seal[..., None], heat(np.where(par > 250, g, par / 255 * 1.2)), img)
    sp = np.where((par > 140)[..., None], C["steel-4"], np.where((par > 80)[..., None], C["alarm"], C["blood"]))
    img = np.where((mat == 7)[..., None], sp, img)
    img = np.where((mat == 9)[..., None], C["void-deep"], img)
    out = np.zeros((H, W, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    body = on & ~np.isin(mat, (7, 8))
    ring = (shift(body, 1, 0) | shift(body, -1, 0) | shift(body, 0, 1) | shift(body, 0, -1)) & ~on
    if strip != "shatter" or f == 0:                                 # styk z sąsiadem (krok 20 komórek) bez podwójnego konturu
        ring &= np.abs(X + .5 - W / 2) < 10
    ring &= Y < H - 1
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((W * 2, H * 2), 0)


def preview(sets, work, shot):
    """Scena jak w grze: stwory nad ścianą, pułapki przed nią; 1 px pliku = 1 px świata."""
    shot = Image.open(shot).convert("RGB")
    base = shot.crop((330, 590, 850, 890))
    get = lambda n, s: Image.open(OUT / f"{n}.png").convert("RGBA").resize((s, s), 0)
    mobs = [Image.open(OUT / f"{n}.png").convert("RGBA").crop((0, 0, 160, 160)) for n in ("mob_brute", "mob_imp")]
    traps = [get(f"trap_v3_{n}", 120) for n in ("horn_crusher", "seal_generator", "salt_pump")]
    TX, TOP = (60, 260, 460), 176                                    # środki pułapek i góra ich prostokąta
    foot, xs = TOP + 40, [x - 20 + 40 * i for x in (20, ) for i in range(14)]
    put = lambda im, t, x, y, s: im.paste(t, (x - s[0] * 1, y - (s[1] - FOOT) * 2), t)
    seq = []
    for f in range(50):
        im = base.copy()
        for n, t in enumerate(mobs):
            im.paste(t, (120 + n * 170, 18), t)
        for x in xs:
            a = f - 1 - round(abs(x - 260) * .0012 * 14)
            stage = 0 if f < 18 else (1 if f < 26 else 2)
            if f >= 34:
                i, g = (x // 40) % 3, f - 34 - round(abs(x - 260) * .0008 * 14)
                if g < 0: put(im, sets["wall"][8], x, foot, SIZE["wall"])
                elif g < 10:
                    t = sets["shatter"][g]
                    put(im, t.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if i == 1 else t, x, foot, SIZE["shatter"])
            elif 0 <= a < 8: put(im, sets["rise"][a], x, foot, SIZE["rise"])
            elif a >= 8: put(im, sets["wall"][stage * 4 + a // 2 % 4], x, foot, SIZE["wall"])
        for x, t in zip(TX, traps):
            im.paste(t, (x - 60, TOP), t)
        seq.append(im)
    big = [s.resize((1040, 600), 0) for s in seq]
    big[0].save(work / "podglad.gif", save_all=True, append_images=big[1:], duration=71, loop=0)
    sheet = Image.new("RGB", (2090, 2240), "#1b1a1d")
    for n, f in enumerate((2, 3, 5, 8, 14, 20, 30, 34, 35, 36, 38, 40)):
        sheet.paste(seq[f], (n % 4 * 522, n // 4 * 302))
    for n, f in enumerate((14, 30, 37)):
        sheet.paste(seq[f].crop((150, 60, 380, 300)).resize((690, 720), 0), (n * 696, 910))
    y = 1640
    for s in ("rise", "wall", "shatter"):
        x = 0
        for im in sets[s]:
            if x + im.width > 2090:
                x, y = 0, y + im.height + 2
            sheet.paste(im, (x, y), im); x += im.width + 2
        y += im.height + 2
    sheet.save(work / "podglad.png")


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(n)] for s, n in COUNT.items()}
    tapes = {}
    for s, ims in sets.items():
        w, h = ims[0].size
        tape = Image.new("RGBA", (w * len(ims), h))
        for i, im in enumerate(ims):
            tape.paste(im, (i * w, 0))
        tape.save(OUT / f"ability_seal_generator_{s}.png", optimize=True)
        a = np.asarray(tape).astype(int); v = a[..., 3] > 0
        q = np.stack([np.asarray(i).astype(int) for i in ims])
        groups = [q[i:i + 4] for i in (0, 4, 8)] if s == "wall" else []
        edge = [i for i, im in enumerate(q) if (im[[0, -1], :, 3] > 0).any() or (im[:, [0, -1], 3] > 0).any()]
        print(s, tape.size, "złote/ciepłe", int((v & (a[..., 1] - a[..., 2] > 8)).sum()), "niebieskie", int((v & (a[..., 2] - a[..., 0] > 30)).sum()),
              "dotyka brzegu", edge, "zmienna alfa w pętli", [int((g[..., 3].max(0) != g[..., 3].min(0)).sum()) for g in groups],
              "zmienne px w pętli", [int((g.max(0) != g.min(0)).any(-1).sum()) for g in groups])
        tapes[s] = {"texture": f"res://assets/sprites/v3/roj/ability_seal_generator_{s}.png", "frame_w": w, "frame_h": h, "frames": len(ims),
                    "fps": FPS[s], "anchor": [w // 2, h - FOOT * 2], "hit_frame": HIT[s], "still": {"rise": 7, "wall": 0, "shatter": 3}[s],
                    "scale": 1, "layer": "under" if s != "shatter" else "over", "loop": s == "wall", "filter": "nearest"}
    print("rise 7 → wall 0, różne px:", int((np.asarray(sets["rise"][7]) != np.asarray(sets["wall"][0])).any(-1).sum()))
    (work / "fx_fragment.json").write_text(json.dumps({
        "_note": "Efekt umiejętności ŚCIANA PIECZĘCI (Generator pieczęci) · ROBOCZE. wall = 3 stopnie zniszczenia po 4 klatki pętli "
                 "(0-3 cała, 4-7 porysowana, 8-11 pęknięta); płyty co plate_step px, kotwica = podstawa płyty.",
        "tapes": tapes,
        "params": {"line_s": 0.4, "fly_s": 0.28, "chips_s": 0.35, "plate_step": 40, "stage_frames": 4}}, ensure_ascii=False, indent=2) + "\n")
    preview(sets, work, sys.argv[3])
