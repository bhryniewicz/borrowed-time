#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/anim_trap_exorcism_bell_{idle,work}.png

Pikselizacja jak w ../trap_exorcism_bell/pack.py. Różnice dla animacji: części nieruchome biorą światło i łunę z jednego
wspólnego renderu (poza 0), a zacieki części ruchomych jadą razem z nimi – nic poza ruchem nie zmienia się między klatkami."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S = 120, 8


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .55), C["ash-light"]]
STEEL = [C["void"], C["void-2"], C["wall-seam"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), C["flesh-dark"]]
STONE = [C["void-deep"], C["void"], C["void-2"], C["wall-seam"], mix("wall-seam", "panel", .5), C["panel"], mix("panel", "ash-light", .5)]
BRASS = [C["void"], mix("void", "gold-dark", .2), mix("void", "gold-dark", .4), mix("void", "gold-dark", .6),
         mix("void", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .6)]
BELL = [C["void"], mix("void", "gold-dark", .16), mix("void", "gold-dark", .34), mix("void", "gold-dark", .54),
        mix("void", "gold-dark", .76), C["gold-dark"], mix("gold-dark", "gold", .5)]
CLOTH = [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .4), mix("scab", "blood", .6)]
DARK = [C["void-deep"]] * 7
MARK = [mix("scab", "flesh-dark", .4)] * 7
RAMP = {1: IRON, 2: BRASS, 3: STONE, 4: CLOTH, 7: BELL, 8: DARK, 9: MARK, 10: STEEL}


def noise(cell, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((N // cell + 2, N // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((N, N), Image.BICUBIC)) - .5


def shift(a, dx, dy, fill):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def load(raw, kind, name):
    a = np.asarray(Image.open(raw / f"{kind}_{name}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


FRAMES = {"idle": 6, "work": 8}
HIT = 2                                                                # klatka uderzenia serca o dzwon
GLOW = {"idle": [0] * 6, "work": [1, 1, 4, 3, 3, 2, 2, 1]}             # 0 zimny rowek … 4 rozżarzony do białości
COAL = {"idle": [0, -.35, -.6, -.3, .15, .3], "work": [0, -.4, -.8, -.6, -.3, 0, .25, .2]}   # ujemne = jaśniej


def sprite(raw, name, fr):
    kind, meta = f"{name}{fr}", META[f"{name}{fr}"]
    I, L, E = (load(raw, kind, k) for k in ("id", "lit", "ember"))
    moving = np.isin(I[..., 0], [int(k) for k in meta["parts"]])[..., None]
    L, E = np.where(moving, L, STAT[0]), np.where(moving, E, STAT[1])
    part, mat = np.zeros((N, N), int), np.zeros((N, N), int)
    z, lum, emb = np.ones((N, N)) * 999, np.zeros((N, N)), np.zeros((N, N))
    for y in range(N):
        for x in range(N):
            c = I[y, x]
            on = c[:, 3] > 128
            if on.mean() < .42:
                continue
            v, k = np.unique(c[on, 0], return_counts=True)
            sig = on & (c[:, 1] == 6)
            p = c[sig, 0][0] if sig.mean() > .42 else v[k.argmax()]     # rowek znaku nie ginie w większości
            m = on & (c[:, 0] == p)
            part[y, x], mat[y, x], z[y, x] = p, c[m, 1][0], c[m, 2].mean()
            lum[y, x], emb[y, x] = L[y, x][m, 0].mean() / 255, E[y, x][m, 0].mean() / 255
    on = part > 0
    line, rim = np.zeros((N, N), bool), np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy, 0), shift(z, dx, dy, 999.)
        line |= on & (q > 0) & (q != part) & (z - zq > 3.2)            # kontur na dalszej części
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & (q != part) & (zq - z > 1.5)
    t = np.clip(lum * 1.02, 0, 1) ** .9 * 5.6
    wear = noise(9, 3) * 1.5 + noise(3, 5) * 1.0 + noise(1, 7) * .5
    drip = np.asarray(Image.fromarray(np.random.default_rng(9).random((12, N)).astype(np.float32)).resize((N, N), Image.BICUBIC)) - .5
    tex = np.where(mat == 4, 0, wear + drip * .9)
    glint = noise(3, 4)
    yy, xx = np.mgrid[0:N, 0:N]
    src, gsrc = tex.copy(), glint.copy()
    full = wear + drip * .9
    for k, (px, py, rot, dy, _) in meta["parts"].items():                 # tekstura w układzie części, nie ekranu
        m = (part == int(k)) & (mat != 4)
        if not m.any() or (abs(rot) < 1e-6 and abs(dy) < 1e-6):
            continue
        c, s, u, v = np.cos(rot), np.sin(rot), xx[m] + .5 - px, yy[m] + .5 - py - dy
        sx = np.clip(np.floor(px + u * c - v * s), 0, N - 1).astype(int)
        sy = np.clip(np.floor(py + u * s + v * c), 0, N - 1).astype(int)
        src[m], gsrc[m] = full[sy, sx], glint[sy, sx]
    t += src
    t += np.where(rim, 1.1, 0)
    t -= np.where(line, 2.4, 0)
    y = np.mgrid[0:N, 0:N][0]
    t -= np.clip((y - 96) / 24, 0, 1) * 1.1                            # dół ginie w mroku posadzki
    if name == "work":                                                 # serce wystaje spod dzwonu: musi być widać, że uderza
        t += np.isin(part, [int(k) for k, v in meta["parts"].items() if v[4]]) * (2.6 if fr == HIT else 1.6)
    idx = np.clip(np.round(t), 0, 6).astype(int)
    out = np.zeros((N, N, 4))
    for k, ramp in RAMP.items():
        m = mat == k
        out[m, :3] = np.array(ramp)[idx[m]]
    red = np.round(np.clip(emb * .8, 0, .34) * 9) / 9                 # łuna skokowo, nie gładko
    k = on & ~line & (mat != 5)
    out[k, :3] = out[k, :3] * (1 - red[k, None] * .6) + C["blood"] * red[k, None] * .75
    # żar: rdzeń jasny u dołu, brzeg ciemny
    for p in np.unique(part[mat == 5]):
        yy, xx = np.where((part == p))
        cx, y1, w, h = xx.mean(), yy.max(), max(np.ptp(xx) / 2, 1), max(np.ptp(yy), 1)
        d = np.abs(xx - cx) / w * .9 + (y1 - yy) / h * .8 + noise(2, 11)[yy, xx] * .7
        out[yy, xx, :3] = np.array([mix("alarm", "bone", .35), C["alarm"], C["blood"], C["scab"]])[np.clip(np.floor(d * 2.6 + COAL[name][fr]).astype(int), 0, 3)]
    sig = mat == 6
    lvl = GLOW[name][fr]
    if lvl:
        hot = {1: ("scab", "blood"), 2: ("blood", "alarm"), 3: ("alarm", None), 4: (None, "bone")}[lvl]
        lo, hi = (mix("alarm", "bone", .4) if c is None else C[c] for c in hot)
        out[sig, :3] = np.where(gsrc[sig, None] > .16, hi, lo)
        halo = np.zeros((N, N))
        for dx in range(-5, 6):
            for dy in range(-5, 6):
                halo = np.maximum(halo, shift(sig.astype(float), dx, dy, 0.) * np.clip(1 - np.hypot(dx, dy) / (0, 1.5, 2.4, 3.4, 5.4)[lvl], 0, 1))
        h = (np.round(halo * 4) / 4 * (0, .35, .5, .6, .75)[lvl])[..., None] * (np.isin(mat, [7]))[..., None]
        out[..., :3] = out[..., :3] * (1 - h) + C["blood"] * h
    else:
        out[sig, :3] = mix("void", "scab-dark", .5)
        lip = shift(sig, 1, 1, False) & (mat == 7)                     # jasna krawędź rowka od prawej-dołu
        out[lip, :3] = BELL[5]
    out[on, 3] = 255
    ring = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    if name == "work" and fr in (HIT, HIT + 1):                        # iskry z wargi dzwonu
        lx, ly = (int(round(q)) for q in META[f"work{HIT}"]["lip"])
        near = [(1, 0), (2, 1), (1, 2), (3, 0), (4, 1), (2, 3), (5, -1), (5, 3), (1, 5), (4, 5), (7, 1)]
        far = [(7, 0), (9, 3), (7, 6), (3, 8), (10, -1)]
        for i, (dx, dy) in enumerate(near if fr == HIT else far):
            out[ly + dy, lx + dx] = (*(C["bone"] if i < 3 and fr == HIT else C["alarm"] if i < 7 and fr == HIT else C["blood"]), 255)
    im = Image.fromarray(np.round(out).astype(np.uint8), "RGBA")
    touch = moving.any((2, 3)) | (mat == 5)
    return im.resize((N * 2, N * 2), Image.NEAREST), touch


def grow(m, n=1):
    for _ in range(n):
        m = m | shift(m, 1, 0, False) | shift(m, -1, 0, False) | shift(m, 0, 1, False) | shift(m, 0, -1, False)
    return m


def check(name, ims, touch):
    """Maska zmian: komórka może się zmienić tylko tam, gdzie przechodzi część ruchoma (+1 na kontur) albo żar/iskry."""
    a = np.stack([np.asarray(i)[::2, ::2].astype(int) for i in ims])
    diff = (a != a[:1]).any((0, 3))
    allow = grow(np.any(touch, 0))
    if name == "work":
        x, y = (int(round(q)) for q in META[f"work{HIT}"]["lip"]); allow[y - 2:y + 9, x:x + 11] = True
    print(name, "zmienne komórki", int(diff.sum()), "poza ruchem:", int((diff & ~allow).sum()), np.argwhere(diff & ~allow)[:8].tolist(),
          "zmiany klatka→następna", [int((a[i] != a[(i + 1) % len(a)]).any(-1).sum()) for i in range(len(a))])
    return diff


def preview(strips, masks, dst):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGB")
    sheet = Image.new("RGB", (1930, 1260), "#1b1a1d")
    for r, (name, ims) in enumerate(strips.items()):
        for i, im in enumerate(ims):
            sheet.paste(im, (5 + i * 240, 5 + r * 245), im)
        m = np.zeros((N, N, 3), np.uint8); m[:] = (27, 26, 29)
        m[np.asarray(ims[0])[::2, ::2, 3] > 0] = (70, 70, 78); m[masks[name]] = (222, 60, 50)
        sheet.paste(Image.fromarray(m).resize((240, 240), Image.NEAREST), (5 + r * 250, 500))
    f = shot.crop((520, 580, 1400, 830))                               # 240 i 120 px (Nearest | Lanczos) na posadzce
    seq = [strips["idle"][0], strips["work"][HIT]]
    f.paste(seq[1], (5, 5), seq[1])
    for i, im in enumerate(seq):
        for j, flt in enumerate((Image.NEAREST, Image.LANCZOS)):
            h = im.resize((120, 120), flt); f.paste(h, (270 + (i * 2 + j) * 145, 60), h)
    sheet.paste(f, (520, 495))
    sheet.paste(f.crop((260, 50, 850, 190)).resize((1770, 420), Image.NEAREST), (5, 780))
    sheet.save(dst / "podglad.png")
    gif = []
    for t in range(24):
        c = Image.new("RGB", (960, 480), "#1b1a1d")
        for i, name in enumerate(strips):
            im = strips[name][t % len(strips[name])].resize((480, 480), Image.NEAREST); c.paste(im, (i * 480, 0), im)
        gif.append(c.quantize(128, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)


if __name__ == "__main__":
    raw, dst = Path(sys.argv[1]), Path(sys.argv[2])
    META = json.loads((raw / "meta.json").read_text())
    STAT = load(raw, "idle0", "litstat"), load(raw, "idle0", "emberstat")
    strips, masks = {}, {}
    for name, n in FRAMES.items():
        ims, touch = zip(*(sprite(raw, name, i) for i in range(n)))
        strips[name], masks[name] = ims, check(name, ims, touch)
        s = Image.new("RGBA", (240 * n, 240))
        for i, im in enumerate(ims):
            s.paste(im, (240 * i, 0))
        s.save(ROOT / f"assets/sprites/v3/roj/anim_trap_exorcism_bell_{name}.png", optimize=True)
        print(name, s.size, "bbox klatek", [i.getbbox() for i in ims])
    ref = np.asarray(Image.open(ROOT / "assets/sprites/v3/roj/trap_exorcism_bell.png").convert("RGBA"))
    print("klatka 0 różni się od sprite'a spoczynku w px:", int((np.asarray(strips["idle"][0]) != ref).any(-1).sum()))
    preview(strips, masks, dst)
