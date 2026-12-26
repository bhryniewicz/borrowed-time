#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → ability_sin_archive_{cast,card,on,seal,off,stamp}.png (kratka 2 px).
Tony z tokenów palety (stal odbarwiona jak w trap_v3_*), kontur void-deep, twarde krawędzie, alfa 0/255."""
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
S = 6
#        klatki, (kratka), pod kotwicą, fps, hit, still, warstwa, pętla
T = {"cast": (10, (112, 128), 35, 14, 4, 3, "over", False),
     "card": (8, (24, 24), 12, 16, 0, 0, "over", True),
     "on": (8, (40, 48), 25, 14, 3, 7, "over", False),
     "seal": (6, (40, 48), 25, 7, 0, 0, "over", True),
     "off": (8, (40, 48), 25, 14, 1, 1, "over", False),
     "stamp": (10, (72, 94), 32, 14, 3, 9, "over", False)}
RAMP = {1: ["void-deep", "void", "void-2", "panel", "ash-light", "steel-1"],
        2: ["flesh-dark", "flesh", "bone-shade", "bone-shade", "bone", "bone"],
        3: ["void", "void-2", "panel", "ash-light", "steel-1", "steel-2", "steel-3"],
        4: ["scab-deep", "scab-dark", "scab", "blood", "blood"],
        11: ["panel", "ash-light", "steel-1", "steel-2", "steel-3"]}
WAX = [["scab-deep", "scab-dark", "scab", "scab", "blood"],            # zimny
       ["scab-dark", "scab", "blood", "blood", "alarm"],              # w rzędzie
       ["blood", "alarm", "alarm", "bone-shade", "bone"]]             # świeży
RED = [(0, C["scab-dark"]), (.3, C["scab"]), (.5, C["blood"]), (.72, C["alarm"]), (.84, C["alarm"] * .6 + C["bone"] * .4), (1, C["bone"])]


def heat(v):
    v = np.round(np.asarray(v) * 12) / 12
    return np.stack([np.interp(v, [a for a, _ in RED], [c[i] for _, c in RED]) for i in range(3)], -1)


def ramp(names, t):
    r = np.array([C[c] for c in names])
    t = np.round(np.clip(t, 0, 1) * 10) / 10 * (len(r) - 1)
    lo = np.minimum(t.astype(int), len(r) - 2)
    return r[lo] + (r[lo + 1] - r[lo]) * (t - lo)[..., None]


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(raw, strip, f):
    W, H = T[strip][1]
    load = lambda k: np.asarray(Image.open(raw / f"{k}_{strip}{f}.png").convert("RGBA")).astype(float) \
        .reshape(H, S, W, S, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, S * S, 4)
    ids, lit = load("id"), load("lit")
    key = np.where(ids[..., 3] > 128, ids[..., 0].round() * 256 + ids[..., 1].round(), 0).astype(int)
    k = np.zeros((H, W), int)
    thin = np.isin(key // 256, (6, 7, 9, 12))
    for y in range(H):
        for x in range(W):
            t = key[y, x][thin[y, x]]
            v, c = np.unique(t if len(t) > S * S * .42 else key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, par, lum = k // 256, avg(ids)[..., 2], avg(lit)[..., 0] / 255
    on = k > 0
    solid = np.isin(mat, (1, 2, 3, 4, 5, 11))
    val = np.clip(lum, 0, 1) ** .9
    for dx, dy, g in ((1, 0, .16), (0, 1, .16), (-1, 0, .62), (0, -1, .62)):   # jasny brzeg z lewej-góry, cień z prawej-dołu
        q = shift(k, dx, dy)
        e = solid & (q != k) & ~np.isin(q // 256, (6, 7, 9, 12)) & ((q // 256 != mat) | (mat != 5))
        val = np.where(e, val + g if g < .5 else val * g, val)
    img = np.zeros((H, W, 3))
    for i, names in RAMP.items():
        img = np.where((mat == i)[..., None], ramp(names, val), img)
    h = np.clip(par / 128, 0, 2)                                       # lak: 0 zimny, 1 w rzędzie, 2 świeży
    lo = np.minimum(h.astype(int), 1)
    wx = [ramp(n, val) for n in WAX]
    a, b = np.where(lo[..., None] == 0, wx[0], wx[1]), np.where(lo[..., None] == 0, wx[1], wx[2])
    img = np.where((mat == 5)[..., None], a + (b - a) * (h - lo)[..., None], img)
    src = np.where(mat == 6, par / 255, np.where((mat == 5) & (par > 140), par / 255 * .7, 0))    # odblask żaru na karcie i stali
    near = np.zeros((H, W))
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            near = np.maximum(near, shift(src, dx, dy) * max(0, 1 - np.hypot(dx, dy) / 4.6))
    n = (np.round(near * 5) / 5 * .5 * np.isin(mat, (1, 2, 3, 4, 5, 11)))[..., None]
    img = img * (1 - n) + C["alarm"] * n * np.clip(val + .25, 0, 1)[..., None]
    img = np.where(np.isin(mat, (6, 7, 12))[..., None], heat(par / 255), img)
    img = np.where((mat == 9)[..., None], C["scab-dark"], img)
    if strip == "stamp":                                              # odcisk tuszu: jasny brzeg z góry, dziurki w środku
        edge = (mat == 12) & (shift(mat, 0, 1) != 12)
        img = np.where(edge[..., None], heat(np.minimum(par / 255 + .16, 1)), img)
    out = np.zeros((H, W, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    body = solid | (mat == 9) | (mat == 12)
    ring = (shift(body, 1, 0) | shift(body, -1, 0) | shift(body, 0, 1) | shift(body, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((W * 2, H * 2), 0)


def preview(sets, work, shot):
    """Scena jak w grze: rząd pieczęci nad pierścieniami, stwory pod nimi, pułapki niżej; 1 px pliku = 1 px świata."""
    base = Image.open(shot).convert("RGB").crop((330, 510, 850, 900))
    get = lambda n, s: Image.open(OUT / f"{n}.png").convert("RGBA").resize((s, s), 0)
    mobs = [Image.open(OUT / f"{n}.png").convert("RGBA").crop((0, 0, 160, 160)) for n in ("mob_brute", "mob_imp")]
    traps = [get(f"trap_v3_{n}", 120) for n in ("horn_crusher", "sin_archive", "salt_pump")]
    TX, CY = (60, 260, 460), 320
    seats, at = [(50 + 84 * i, 54) for i in range(6)], (248, 316)      # miejsca w rzędzie i szuflada pułapki
    rings = [(160, 180, mobs[0]), (400, 212, mobs[1])]
    N, seq = 74, []

    def blit(im, s, f, x, y):
        _, (w, h), foot, *_ = T[s]
        t = sets[s][f]
        im.paste(t, (round(x / 2) * 2 - w, round(y / 2) * 2 - (h - foot) * 2), t)
    for f in range(N):
        im = base.copy()
        hits = (30, 46)
        for (x, y, t), h in zip(rings, hits):
            if f >= h - 1:
                im.paste(t, (x - 80, y - (90 if x < 300 else 112)), t)
        for x, t in zip(TX, traps):
            im.paste(t, (x - 60, CY - 60), t)
        for n, (x, y) in enumerate(seats):
            a = f - 7 - n
            gone = {1: hits[0] + 3, 4: hits[1] + 3}.get(n, 60 + n)
            if -5 <= a < 0:
                u = (a + 5) / 5
                blit(im, "card", f % 8, at[0] + (x - at[0]) * u, at[1] + (y + 20 - at[1]) * u - 60 * u * (1 - u))
            elif 0 <= a < 8: blit(im, "on", a, x, y)
            elif 0 <= a and f < gone: blit(im, "seal", f // 2 % 6, x, y)
            elif 0 <= f - gone < 8: blit(im, "off", f - gone, x, y)
        if 1 <= f < 11: blit(im, "cast", f - 1, 260, CY)
        for (x, y, _), h in zip(rings, hits):
            if f >= h: blit(im, "stamp", min(f - h, 9), x, y)
        seq.append(im)
    big = [s.resize((1040, 780), 0) for s in seq]
    big[0].save(work / "podglad.gif", save_all=True, append_images=big[1:], duration=71, loop=0)
    sheet = Image.new("RGB", (2090, 2800), "#1b1a1d")
    for n, f in enumerate((3, 5, 8, 12, 26, 32, 33, 35, 37, 41, 49, 66)):
        sheet.paste(seq[f], (n % 4 * 522, n // 4 * 392))
    for n, (f, c) in enumerate(((5, (150, 130, 380, 390)), (33, (60, 60, 290, 320)), (56, (180, 0, 410, 260)))):
        sheet.paste(seq[f].crop(c).resize((690, 780), 0), (n * 696, 1180))
    y = 1966
    for s, ims in sets.items():
        x = 0
        if s in ("card", "on", "seal", "off"):
            x = {"card": 0, "on": 420, "seal": 0, "off": 500}[s]
        for im in ims:
            sheet.paste(im, (x, y), im); x += (im.width if s != "cast" else 206) + 2
        if s not in ("card", "seal"):
            y += ims[0].height + 2
    sheet.save(work / "podglad.png")


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(t[0])] for s, t in T.items()}
    tapes = {}
    for s, ims in sets.items():
        _, _, foot, fps, hit, still, layer, loop = T[s]
        w, h = ims[0].size
        tape = Image.new("RGBA", (w * len(ims), h))
        for i, im in enumerate(ims):
            tape.paste(im, (i * w, 0))
        tape.save(OUT / f"ability_sin_archive_{s}.png", optimize=True)
        a = np.asarray(tape).astype(int); v = a[..., 3] > 0
        q = np.stack([np.asarray(i).astype(int) for i in ims])
        edge = [i for i, im in enumerate(q) if (im[[0, -1], :, 3] > 0).any() or (im[:, [0, -1], 3] > 0).any()]
        print(s, tape.size, "złote", int((v & (a[..., 1] - a[..., 2] > 8)).sum()), "niebieskie", int((v & (a[..., 2] - a[..., 0] > 30)).sum()),
              "dotyka brzegu", edge)
        if s == "seal":
            d = (q.max(0) != q.min(0)).any(-1)
            print("  pętla: zmienne px", int(d.sum()), "z", int((q[..., 3].max(0) > 0).sum()), "| zmienne w górnych 32 px (zacisk):", int(d[:22].sum()))
        tapes[s] = {"texture": f"res://assets/sprites/v3/roj/ability_sin_archive_{s}.png", "frame_w": w, "frame_h": h, "frames": len(ims),
                    "fps": fps, "anchor": [w // 2, h - foot * 2], "hit_frame": hit, "still": still, "scale": 1, "layer": layer,
                    "loop": loop, "filter": "nearest"}
    print("on 7 → seal 0, różne px:", int((np.asarray(sets["on"][7]) != np.asarray(sets["seal"][0])).any(-1).sum()))
    (work / "fx_fragment.json").write_text(json.dumps({
        "_note": "Efekt umiejętności PIECZĘĆ PROGU (Archiwum grzechów) · ROBOCZE. cast przy pułapce, card = lot do rzędu (fly), "
                 "on → seal (pętla) → off = jedna pieczęć w rzędzie, stamp = uderzenie na piersi stwora (hold: zostaje znak).",
        "tapes": tapes, "params": {"fly_s": 0.35, "seat_step_s": 0.07, "seat_arc": 60}}, ensure_ascii=False, indent=2) + "\n")
    preview(sets, work, sys.argv[3])
