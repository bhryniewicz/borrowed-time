#!/usr/bin/env python3
"""python3 pack.py <render> <katalog podglądu> <zrzut gry> → ability_curse_splitter_{cast,mirror,ray,shatter}.png (kratka 2 px).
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
S = 6
# nazwa: (klatki, (szer., wys.) w komórkach, kl./s, hit_frame, still, kotwica w komórkach, warstwa, pętla)
STRIP = {"cast": (9, (80, 72), 14, 4, 8, (40, 36), "mid", False),
         "mirror": (12, (48, 60), 10, 0, 0, (24, 30), "mid", True),
         "ray": (6, (48, 16), 18, 2, 2, (0, 8), "over", False),
         "shatter": (11, (80, 92), 14, 1, 2, (40, 34), "over", False)}
RAMP = {1: ["void-deep", "void", "void-2", "panel", "ash-light"],
        2: ["panel", "ash-light", "steel-1", "steel-2", "steel-3", "steel-4"],
        3: ["void", "panel", "ash-light", "steel-1", "steel-1", "steel-2", "steel-3"],
        11: ["panel", "ash-light", "steel-1", "steel-2", "steel-3"]}
GLOW = {"cast": [.8, 1, 1.2, 1.3, 1.5, 1.4, 1.2, 1.1, 1],
        "mirror": [1, 1, 1, .85, .85, .85, .85, .85, .85, .85, 1, 1],
        "ray": [1.2] * 6, "shatter": [1.5, 1.3, 1.1, 1, .9, .8, .7, .6, .55, .5, .5]}
RED = [(0, C["scab-dark"]), (.35, C["scab"]), (.65, C["blood"]), (1, C["alarm"]), (1.5, C["alarm"] * .4 + C["bone"] * .6)]


def heat(v):
    return np.stack([np.interp(v, [a for a, _ in RED], [c[i] for _, c in RED]) for i in range(3)], -1)


def shift(a, dx, dy):
    o = np.zeros_like(a)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def frame(raw, strip, f):
    W, H = STRIP[strip][1]
    load = lambda k: np.asarray(Image.open(raw / f"{k}_{strip}{f}.png").convert("RGBA")).astype(float) \
        .reshape(H, S, W, S, 4).transpose(0, 2, 1, 3, 4).reshape(H, W, S * S, 4)
    ids, lit = load("id"), load("lit")
    key = np.where(ids[..., 3] > 128, ids[..., 0] * 256 + ids[..., 1], 0).astype(int)
    k = np.zeros((H, W), int)
    thin = np.isin(key // 256, (7, 9))
    for y in range(H):
        for x in range(W):
            t = key[y, x][thin[y, x]]
            v, c = np.unique(t if len(t) > S * S * .36 else key[y, x], return_counts=True)
            k[y, x] = v[c.argmax()]
    m = (key == k[..., None])[..., None]
    avg = lambda a: (a * m).sum(2) / np.maximum(m.sum(2), 1)
    mat, par, lum = k // 256, avg(ids)[..., 2], avg(lit)[..., 0] / 255
    on = k > 0
    solid = on & np.isin(mat, (1, 3, 11))
    val = np.clip(lum, 0, 1) ** .9
    for dx, dy in ((1, 0), (0, 1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & ((q == 0) | (shift(par, dx, dy) < par - 3)), val + .18, val)
    for dx, dy in ((-1, 0), (0, -1)):
        q = shift(k, dx, dy)
        val = np.where(solid & (q != k) & (q // 256 != 6), val * .6, val)
    glass = mat == 2
    g2 = np.round(par / 255 * 8) / 8 * (.55 + .5 * np.clip(lum, 0, 1))      # połysk pasami, przygaszony przy obrocie
    for dx, dy in ((1, 0), (0, 1)):                                          # cień ramy i jasny brzeg pęknięcia
        q = shift(mat, dx, dy)
        g2 = np.where(q == 3, g2 * .55, g2)
        g2 = np.where((q == 9) | (q == 0), g2 + .25, g2)
    val = np.where(glass, g2, val)
    img = np.zeros((H, W, 3))
    for i, names in RAMP.items():
        r = np.array([C[c] for c in names])
        t = np.round(np.clip(val, 0, 1) * 10) / 10 * (len(r) - 1)
        lo = np.minimum(t.astype(int), len(r) - 2)
        img = np.where((mat == i)[..., None], r[lo] + (r[lo + 1] - r[lo]) * (t - lo)[..., None], img)
    g = GLOW[strip][f]
    seal = mat == 6
    near = np.zeros((H, W))                                                  # odblask pieczęci na szkle i stali
    for dx in range(-4, 5):
        for dy in range(-4, 5):
            near = np.maximum(near, shift(seal.astype(float), dx, dy) * max(0, 1 - np.hypot(dx, dy) / 4.2))
    n = (np.round(near * 4) / 4 * min(g, 1.2) * .5 * np.isin(mat, (1, 2, 3, 11)))[..., None]
    img = img * (1 - n) + C["blood"] * n * np.clip(val + .35, 0, 1)[..., None]
    img = np.where(seal[..., None], heat(np.where(par > 250, g, par / 255 * 1.2)), img)
    sp = np.where((par > 140)[..., None], C["steel-4"], np.where((par > 80)[..., None], C["alarm"], C["blood"]))
    img = np.where((mat == 7)[..., None], sp, img)
    img = np.where((mat == 9)[..., None], C["void-deep"], img)
    out = np.zeros((H, W, 4), np.uint8)
    out[on] = np.c_[np.clip(img[on], 0, 255).round(), np.full(on.sum(), 255)]
    body = on & ~np.isin(mat, (6, 7))
    ring = (shift(body, 1, 0) | shift(body, -1, 0) | shift(body, 0, 1) | shift(body, 0, -1)) & ~on
    out[ring] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((W * 2, H * 2), 0)


def preview(sets, work, shot):
    """Scena jak w grze: stwór nad lustrem, lustro przed pułapką; 1 px pliku = 1 px świata."""
    base = Image.open(shot).convert("RGB").crop((330, 590, 850, 890))
    get = lambda n: Image.open(OUT / f"{n}.png").convert("RGBA").resize((120, 120), 0)
    mobs = [Image.open(OUT / f"{n}.png").convert("RGBA").crop((0, 0, 160, 160)) for n in ("mob_brute", "mob_imp")]
    traps, tx, top = [get(f"trap_v3_{n}") for n in ("salt_pump", "curse_splitter", "horn_crusher")], (60, 260, 460), 176
    at = (260, top + 6)
    def put(im, s, f, p):
        t, a = sets[s][f], STRIP[s][5]
        im.paste(t, (p[0] - a[0] * 2, p[1] - a[1] * 2), t)
    seq = []
    for f in range(64):                                                      # 14 kl./s
        im = base.copy()
        for x, t in zip(tx, traps):
            im.paste(t, (x - 60, top), t)
        if 2 <= f < 11: put(im, "cast", f - 2, at)
        elif 11 <= f < 49: put(im, "mirror", int((f - 11) / 14 * 10) % 12, at)
        for n, t in enumerate(mobs):
            im.paste(t, (110 + n * 150, 14), t)
        for s, n, dx in ((18, 0, -70), (27, 1, 80), (38, 0, -70)):           # smuga jak ctx.span: obrót i rozciągnięcie
            i = int((f - s) / 14 * 18)
            if f >= s and i < 6:
                d = np.array([dx, -76]); L = float(np.hypot(*d)); t = sets["ray"][i].resize((int(L), 32), 0)
                pad = Image.new("RGBA", (int(L) * 2, int(L) * 2)); pad.paste(t, (int(L), int(L) - 16))
                pad = pad.rotate(-np.degrees(np.arctan2(d[1], d[0])), 0); im.paste(pad, (at[0] - int(L), at[1] - int(L)), pad)
        if 49 <= f < 60: put(im, "shatter", f - 49, at)
        seq.append(im)
    big = [s.resize((1040, 600), 0) for s in seq]
    big[0].save(work / "podglad.gif", save_all=True, append_images=big[1:], duration=71, loop=0)
    sheet = Image.new("RGB", (2090, 2160), "#1b1a1d")
    for n, f in enumerate((2, 4, 6, 7, 11, 14, 19, 20, 49, 50, 52, 56)):
        sheet.paste(seq[f], (n % 4 * 522, n // 4 * 302))
    for n, f in enumerate((5, 11, 20)):
        sheet.paste(seq[f].crop((150, 60, 380, 300)).resize((690, 720), 0), (n * 696, 910))
    y = 1636
    for s in STRIP:
        x = 0
        for im in sets[s]:
            sheet.paste(im, (x, y), im); x += im.width + 2
        y += sets[s][0].height + 2
    sheet.save(work / "podglad.png")


if __name__ == "__main__":
    raw, work = Path(sys.argv[1]), Path(sys.argv[2])
    sets = {s: [frame(raw, s, f) for f in range(v[0])] for s, v in STRIP.items()}
    tapes = {}
    for s, ims in sets.items():
        n, _, fps, hit, still, anc, layer, loop = STRIP[s]
        w, h = ims[0].size
        tape = Image.new("RGBA", (w * n, h))
        for i, im in enumerate(ims):
            tape.paste(im, (i * w, 0))
        tape.save(OUT / f"ability_curse_splitter_{s}.png", optimize=True)
        a = np.asarray(tape).astype(int); v = a[..., 3] > 0
        edge = [i for i, q in enumerate(map(np.asarray, ims)) if (q[[0, -1], :, 3] > 0).any() or (q[:, [0, -1], 3] > 0).any()]
        print(s, tape.size, "złote/ciepłe", int((v & (a[..., 1] - a[..., 2] > 8)).sum()), "niebieskie",
              int((v & (a[..., 2] - a[..., 0] > 30)).sum()), "dotyka brzegu", edge, "wypełnienie", [int((np.asarray(i)[..., 3] > 0).sum() // 4) for i in ims])
        tapes[s] = {"texture": f"res://assets/sprites/v3/roj/ability_curse_splitter_{s}.png", "frame_w": w, "frame_h": h, "frames": n,
                    "fps": fps, "anchor": [anc[0] * 2, anc[1] * 2], "hit_frame": hit, "still": still,
                    "scale": 1, "layer": layer, "loop": loop, "filter": "nearest"}
    c, m = np.asarray(sets["cast"][8].crop((32, 12, 128, 132))), np.asarray(sets["mirror"][0])
    print("cast 8 → mirror 0, różne komórki:", int((c != m).any(-1).sum() // 4))
    (work / "fx_fragment.json").write_text(json.dumps({
        "_note": "Efekt umiejętności PIECZĘĆ ZWIERCIADLANA (Rozdzielacz Klątw) · ROBOCZE. Kotwica cast/mirror/shatter = środek lustra; "
                 "ray = odbity cios, ctx.span od lustra do piersi bijącego.",
        "tapes": tapes,
        "params": {"mirror_dy": 6, "ray_gap_s": 0.35}}, ensure_ascii=False, indent=2) + "\n")
    preview(sets, work, sys.argv[3])
