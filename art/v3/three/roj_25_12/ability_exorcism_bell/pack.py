#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/ability_exorcism_bell_{cast,wave,hit}.png + podgląd"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
S = 6
TAPES = {"cast": 10, "wave": 8, "hit": 8}
HIT = {"cast": 4, "wave": 1, "hit": 2}
FPS = {"cast": 12, "wave": 12, "hit": 14}


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "bone", .2), mix("ash-light", "bone", .36), mix("ash-light", "bone", .6)]
BELL = [C["void"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "bone", .13), mix("ash-light", "bone", .27), mix("ash-light", "bone", .5)]
WAVE = [C["ash-light"], mix("ash-light", "steel-dark", .6), C["steel-dark"], mix("steel-dark", "steel", .5), C["steel"], mix("steel", "bone", .35), mix("steel", "bone", .75)]
RAMP = {1: IRON, 2: BELL, 3: STEEL, 5: WAVE, 6: WAVE, 7: [C["bone"]] * 7}
SIGIL = [None, "scab", "blood", "alarm", "hot", "alarm", "blood", "scab", None, None]     # żar znaku w kolejnych klatkach
LIFT = {"cast": [0] * 4 + [1.1] + [0] * 5, "wave": [1, .7, .4, 0, -.5, -1, -1.6, -2.2], "hit": [-.6, .2, 1.6, .4, 0, -.5, -1, -1.6]}
GONE = [0] * 7 + [.2, .5, .74]                                                 # cast: ile dzwonu już się rozsypało


def shift(a, dx, dy, fill=0):
    h, w = a.shape
    o = np.full_like(a, fill)
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def noise(h, w, cell, seed):
    g = np.random.default_rng(seed).random((h // cell + 2, w // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC)) - .5


def load(raw, name):
    a = np.asarray(Image.open(raw / f"{name}.png").convert("RGBA")).astype(float)
    h, w = a.shape[0] // S, a.shape[1] // S
    return a.reshape(h, S, w, S, 4).swapaxes(1, 2).reshape(h, w, S * S, 4)


def frame(raw, tape, f):
    ids, lit = load(raw, f"{tape}{f}_id"), load(raw, f"{tape}{f}_lit")
    h, w = ids.shape[:2]
    part, mat, z, lum = np.zeros((h, w), int), np.zeros((h, w), int), np.full((h, w), 999.), np.zeros((h, w))
    for y, x in np.argwhere((ids[..., 3] > 128).mean(-1) >= .4):
        c = ids[y, x]
        on = c[:, 3] > 128
        v, k = np.unique(c[on, 0], return_counts=True)
        sig = on & (c[:, 1] == 4)
        p = c[sig, 0][0] if sig.mean() > .4 else v[k.argmax()]
        m = on & (c[:, 0] == p)
        part[y, x], mat[y, x], z[y, x], lum[y, x] = p, c[m, 1][0], c[m, 2].mean(), lit[y, x][m, 0].mean() / 255
    on = part > 0
    line, rim = np.zeros((h, w), bool), np.zeros((h, w), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 3)
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 1.5)
    t = np.clip(lum, 0, 1) ** .9 * 5.6 + np.where(rim, 1, 0) - np.where(line & (mat < 5), 2.4, 0) + LIFT[tape][f]
    if tape == "cast":
        t += np.where(mat < 4, noise(h, w, 9, 3) * 1.4 + noise(h, w, 3, 5), 0)
    idx = np.clip(np.round(t), 0, 6).astype(int)
    rgb = np.zeros((h, w, 3))
    for k, ramp in RAMP.items():
        rgb[mat == k] = np.array(ramp)[idx[mat == k]]
    if tape == "cast":
        s, sig = SIGIL[f], mat == 4
        rgb[sig] = mix("void", "scab-dark", .5) if s is None else mix("alarm", "bone", .6) if s == "hot" else C[s]
        if s in ("alarm", "hot"):                                       # łuna znaku na płaszczu
            near = np.zeros((h, w), bool)
            for dx in range(-3, 4):
                for dy in range(-3, 4):
                    if np.hypot(dx, dy) < (3.2 if s == "hot" else 1.6):
                        near |= shift(sig, dx, dy, False)
            m = near & ~sig & (mat == 2)
            rgb[m] = rgb[m] * .55 + C["blood"] * .45
        if GONE[f]:                                                    # rozsypka od dołu, bloki 4×4, spadają
            yy, xx = np.mgrid[0:h, 0:w]
            n = np.random.default_rng(21).random((h // 4 + 1, w // 4 + 1))[yy // 4, xx // 4]
            lost = on & (mat < 5) & (n * .45 + (1 - (yy - 12) / 62) * .55 < GONE[f])
            sub = np.random.default_rng(4).random((h, w)) < .2
            drop = np.argwhere(lost & sub & (n * .45 + (1 - (yy - 12) / 62) * .55 > GONE[f] - .3))
            on = on & ~lost
            for y, x in drop:
                ny = y + int(4 + 9 * np.random.default_rng(y * 97 + x).random())
                if ny < h - 1:
                    rgb[ny, x], on[ny, x] = np.array(STEEL)[3 + (x + y) % 2], True
    out = np.zeros((h, w, 4))
    out[on, :3], out[on, 3] = rgb[on], 255
    ring = shift(on, 1, 0, False) | shift(on, -1, 0, False) | shift(on, 0, 1, False) | shift(on, 0, -1, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return Image.fromarray(np.round(out).astype(np.uint8), "RGBA").resize((w * 2, h * 2), Image.NEAREST)


def preview(st, dst):
    board = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    tile = board.crop((150, 700, 440, 950))
    W, H = 640, 400
    bg = Image.new("RGB", (W, H))
    for x in range(0, W, tile.width):
        for y in range(0, H, tile.height):
            bg.paste(tile, (x, y))
    work = Image.open(OUT / "trap_v3_exorcism_bell_work.png").convert("RGBA")
    foe = Image.open(ROOT / "assets/sprites/v3/roj" / FOE).convert("RGBA").crop((0, 0, 160, 160)) if FOE else None
    cx, cy, scenes = W // 2, 270, []

    def put(im, src, at, anc):
        im.paste(src, (at[0] - anc[0], at[1] - anc[1]), src)
    for t in range(22):                                                 # 12 kl./s: cast od 0, fala od uderzenia, trafienia, gdy czoło dojdzie
        im = bg.copy()
        w = t - HIT["cast"]
        if 0 <= w < 8:
            q = st["wave"][w]; put(im, q.resize((q.width * 2, q.height * 2), Image.NEAREST), (cx, cy + 20), (q.width, q.height))
        for x in (-150, 0, 150):
            if foe:
                put(im, foe, (cx + x, cy - 72), (80, 160))
        tr = work.crop((0, 0, 240, 240)).resize((120, 120), Image.LANCZOS); put(im, tr, (cx, cy), (60, 60))
        for x in (-150, 0, 150):
            k = w - (2 if x else 1)
            if 0 <= k < 8:
                put(im, st["hit"][k], (cx + x, cy - 170), (56, 48))
        if t < 10:
            put(im, st["cast"][t], (cx, cy - 6), ANCHOR["cast"])
        scenes.append(im)
    scenes = [s.resize((960, 600), Image.NEAREST) for s in scenes]
    scenes[0].save(dst / "podglad.gif", save_all=True, append_images=scenes[1:], duration=83, loop=0)
    # arkusz: taśmy 1:1, dwie chwile sceny i ×3
    sheet = Image.new("RGB", (1960, 1810), "#1b1a1d")
    y = 5
    for k in ("cast", "hit"):
        for i, im in enumerate(st[k]):
            sheet.paste(bg.crop((0, 0, *im.size)), (5 + i * (im.width + 3), y)); sheet.paste(im, (5 + i * (im.width + 3), y), im)
        y += st[k][0].height + 5
    for i, im in enumerate(st["wave"]):
        p = (5 + i % 4 * 485, y + i // 4 * 243)
        sheet.paste(bg.crop((0, 0, 480, 240)), p); sheet.paste(im, p, im)
    y += 490
    for i, t in enumerate((4, 6, 8)):
        sheet.paste(scenes[t].resize((W, H), Image.NEAREST), (5 + i * 645, y))
    y += 405
    for i, im in enumerate((st["cast"][4], st["cast"][6], st["hit"][2])):
        b = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
        sheet.paste(bg.crop((0, 0, *im.size)).resize(b.size, Image.NEAREST), (5 + i * 590, y)); sheet.paste(b, (5 + i * 590, y), b)
    sheet.save(dst / "podglad.png")


ANCHOR = {"cast": (96, 88), "wave": (240, 120), "hit": (56, 48)}
FOE = sys.argv[3] if len(sys.argv) > 3 else ""

if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    st, tapes = {}, {}
    for k, n in TAPES.items():
        ims = [frame(raw, k, i) for i in range(n)]
        w, h = ims[0].size
        s = Image.new("RGBA", (w * n, h))
        for i, im in enumerate(ims):
            s.paste(im, (w * i, 0))
        s.save(OUT / f"ability_exorcism_bell_{k}.png", optimize=True)
        a = np.asarray(s).astype(int)
        gold = int(((a[..., 3] > 0) & (a[..., 1] - a[..., 2] > 12) & (a[..., 0] >= a[..., 1])).sum())
        cut = [i for i, im in enumerate(ims) if (lambda b: b and (b[0] == 0 or b[1] == 0 or b[2] == w or b[3] == h))(im.getbbox())]
        print(k, s.size, "żółte px:", gold, "| dotyka krawędzi kadru:", cut, "| bbox", [im.getbbox() for im in ims])
        if k == "cast":                                                # poza zamarła: kielich bez migotania (poza znakiem, sercem, łukami)
            box = np.stack([np.asarray(im).astype(int)[2 * 14:2 * 28, 2 * 42:2 * 62] for im in ims[5:8]])
            print("cast 5–7, różne px w nieruchomej koronie dzwonu:", int((box != box[:1]).any((0, 3)).sum()))
        st[k] = ims
        tapes[k] = {"texture": f"res://assets/sprites/v3/roj/ability_exorcism_bell_{k}.png", "frame_w": w, "frame_h": h, "frames": n, "fps": FPS[k],
                    "anchor": list(ANCHOR[k]), "hit_frame": HIT[k], "still": {"cast": 5, "wave": 3, "hit": 3}[k],
                    "scale": 2 if k == "wave" else 1, "layer": "under" if k == "wave" else "over", "loop": False, "filter": "nearest"}
    (dst / "fx_fragment.json").write_text(json.dumps({"_note": "Efekt umiejętności GŁUCHY DZWON (Dzwonnica Egzorcyzmów) · ROBOCZE", "tapes": tapes}, ensure_ascii=False, indent=2) + "\n")
    preview(st, dst)
