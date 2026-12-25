#!/usr/bin/env python3
"""python3 pack.py <surowe rendery> <katalog podglądu> → assets/sprites/v3/roj/trap_v2_exorcism_bell{,_idle,_work}.png

Pikselizacja jak w ../anim_trap_exorcism_bell/pack.py. Różnice dla animacji: części nieruchome biorą światło i łunę z jednego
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
        mix("void", "gold-dark", .76), C["gold-dark"], mix("gold-dark", "gold", .7)]
CLOTH = [C["void"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .6), C["blood"]]
DARK = [C["void-deep"]] * 7
MARK = [C["bone-shade"]] * 7
ENAMEL = [C["scab-dark"], C["scab"], mix("scab", "blood", .4), mix("scab", "blood", .7), C["blood"], mix("blood", "alarm", .35), mix("blood", "alarm", .7)]
ROD = [C["void"], C["panel"], C["ash-light"], C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"], C["bone-shade"]]
FACE = [C["flesh-dark"], C["flesh-dark"], C["flesh"], C["flesh"], C["bone-shade"], C["bone-shade"], C["bone"]]
RAMP = {11: ENAMEL, 12: ROD, 13: FACE, 14: [C["blood"]] * 7, 1: IRON, 2: BRASS, 3: STONE, 4: CLOTH, 7: BELL, 8: DARK, 9: MARK, 10: STEEL}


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
GLOW = {"idle": [0] * 6, "work": [0, 1, 4, 3, 3, 2, 2, 1]}             # 0 zimna emalia … 4 rozżarzony do białości
COAL = {"idle": [0, -.35, -.6, -.3, .15, .3], "work": [0, -.4, -.8, -.6, -.3, 0, .25, .2]}   # ujemne = jaśniej


# Para z rury: (wysokość nad wylotem, przesunięcie, promień, ton) – w klatkach 0 obu taśm nic, żeby przejście nie skakało.
PUFF = {"idle": {2: [(3, 0, 2.2, 1)], 3: [(7, 1, 2.6, 0)], 4: [(11, 2, 2, 0)]},
        "work": {2: [(3, 0, 3.6, 2)], 3: [(9, 1, 5, 2), (3, 0, 3, 1)], 4: [(16, 3, 5.4, 1), (8, 1, 3.6, 1)], 5: [(23, 4, 4.8, 1), (14, 3, 3.4, 0)],
                 6: [(29, 5, 3.6, 0), (20, 4, 2.4, 0)], 7: [(33, 6, 2, 0)]}}


def puffs(out, name, fr):
    px, py = META["idle0"]["pipe"]
    yy, xx = np.mgrid[0:N, 0:N]
    tone = [C["panel"], C["ash-light"], C["flesh-dark"]]
    for up, dx, rad, lv in PUFF[name].get(fr, []):
        for ox, oy, k in ((0, 0, 1), (-.7, .35, .7), (.7, .2, .75)):
            d = np.hypot(xx + .5 - px - dx - ox * rad, yy + .5 - py + up - oy * rad)
            out[(d < rad * k) & (out[..., 3] == 0)] = (*tone[max(lv - 1, 0)], 255)
        d = np.hypot(xx + .5 - px - dx + rad * .3, yy + .5 - py + up + rad * .3)
        hit = (d < rad * .6) & (np.abs(out[..., :3] - tone[max(lv - 1, 0)]).sum(-1) < 1)
        out[hit, :3] = tone[lv]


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
    t = np.clip(lum * 1.02, 0, 1) ** .85 * 6.1
    wear = noise(9, 3) * 1.5 + noise(3, 5) * 1.0 + noise(1, 7) * .5
    drip = np.asarray(Image.fromarray(np.random.default_rng(9).random((12, N)).astype(np.float32)).resize((N, N), Image.BICUBIC)) - .5
    smooth = np.isin(mat, [4, 11, 12, 13, 14])                         # tkanina, emalia, tarcza: bez zacieków
    tex = np.where(smooth, 0, (wear + drip * .9) * .75)
    glint = noise(3, 4)
    yy, xx = np.mgrid[0:N, 0:N]
    src, gsrc = tex.copy(), glint.copy()
    full = (wear + drip * .9) * .75
    for k, (px, py, rot, dy, *_) in meta["parts"].items():                 # tekstura w układzie części, nie ekranu
        m = (part == int(k)) & ~smooth
        if not m.any() or (abs(rot) < 1e-6 and abs(dy) < 1e-6):
            continue
        c, s, u, v = np.cos(rot), np.sin(rot), xx[m] + .5 - px, yy[m] + .5 - py - dy
        sx = np.clip(np.floor(px + u * c - v * s), 0, N - 1).astype(int)
        sy = np.clip(np.floor(py + u * s + v * c), 0, N - 1).astype(int)
        src[m], gsrc[m] = full[sy, sx], glint[sy, sx]
    t += src
    t += np.where(rim, 1.4, 0)
    t -= np.where(line, 2.4, 0)
    y = np.mgrid[0:N, 0:N][0]
    t -= np.clip((y - 100) / 20, 0, 1) * .8                            # dół ginie w mroku posadzki
    t += np.isin(part, [int(k) for k, v in meta["parts"].items() if v[4]]) * (2.8 if (name, fr) == ("work", HIT) else 1.8)   # serce ma być widać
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
    sig, lvl = mat == 6, GLOW[name][fr]                                # krzyż i emalia medalionu
    med = (mat == 11) & np.isin(part, [int(k) for k, v in meta["parts"].items() if v[5]])
    out[sig, :3] = [C["bone-shade"], C["bone-shade"], mix("bone-shade", "bone", .5), C["bone"], C["bone"]][lvl]
    if lvl:
        base = [None, mix("blood", "alarm", .2), mix("blood", "alarm", .5), C["alarm"], mix("alarm", "bone", .3)][lvl]
        out[med & ~line, :3] = base
        halo = np.zeros((N, N))
        for dx in range(-7, 8):
            for dy in range(-7, 8):
                halo = np.maximum(halo, shift(med.astype(float), dx, dy, 0.) * np.clip(1 - np.hypot(dx, dy) / (0, 2.5, 4, 5.5, 7.5)[lvl], 0, 1))
        h = (np.round(halo * 4) / 4 * (0, .3, .4, .5, .65)[lvl] * np.isin(mat, [2, 7]) * ~med)[..., None]
        out[..., :3] = out[..., :3] * (1 - h) + C["alarm"] * h
    out[on, 3] = 255
    ring = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    puffs(out, name, fr)
    if name == "work" and fr in (HIT, HIT + 1):                        # iskry 2×2 z wargi dzwonu
        lx, ly = (int(round(q)) for q in META[f"work{HIT}"]["lip"])
        near = [(-1, 0), (1, -1), (1, 1), (5, -2), (-3, 5), (6, 4), (2, 7)]
        far = [(8, 0), (7, 7), (-4, 9)]
        for i, (dx, dy) in enumerate(near if fr == HIT else far):
            out[ly + dy:ly + dy + 2, lx + dx:lx + dx + 2] = (*(C["bone"] if i < 3 and fr == HIT else C["alarm"] if fr == HIT else C["blood"]), 255)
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
        x, y = (int(round(q)) for q in META[f"work{HIT}"]["lip"]); allow[y - 3:y + 12, x - 5:x + 11] = True
    x, y = (int(round(q)) for q in META["idle0"]["pipe"]); allow[y - 38:y + 4, x - 8:x + 14] = True
    print(name, "zmienne komórki", int(diff.sum()), "poza ruchem:", int((diff & ~allow).sum()), np.argwhere(diff & ~allow)[:8].tolist(),
          "zmiany klatka→następna", [int((a[i] != a[(i + 1) % len(a)]).any(-1).sum()) for i in range(len(a))])
    return diff


def preview(strips, masks, dst):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGB")
    v1 = {n: [Image.open(ROOT / f"assets/sprites/v3/roj/anim_trap_exorcism_bell_{n}.png").convert("RGBA").crop((240 * i, 0, 240 * i + 240, 240)) for i in range(k)] for n, k in FRAMES.items()}
    floor = shot.crop((560, 920, 1040, 1070))                          # pusta posadzka
    def ground(w, h):
        c = Image.new("RGB", (w, h))
        for y in range(0, h, 150):
            for x in range(0, w, 480):
                c.paste(floor, (x, y))
        return c
    four = [v1["idle"][0], strips["idle"][0], v1["work"][HIT], strips["work"][HIT]]
    sheet = Image.new("RGB", (1930, 1130), "#1b1a1d")
    f = ground(1000, 250)
    for i, im in enumerate(four):
        f.paste(im, (10 + i * 245, 5), im)
    sheet.paste(f, (5, 5))
    f = ground(560, 130)
    for i, im in enumerate(four):
        h = im.resize((120, 120), Image.BILINEAR); f.paste(h, (10 + i * 135, 5), h)
    sheet.paste(f, (1015, 5))
    sheet.paste(f.resize((1120, 260), Image.NEAREST).crop((0, 0, 910, 260)), (1015, 140))
    for r, (name, ims) in enumerate(strips.items()):
        for i, im in enumerate(ims):
            sheet.paste(im, (5 + i * 240, 410 + r * 245), im)
        m = np.zeros((N, N, 3), np.uint8); m[:] = (27, 26, 29)
        m[np.asarray(ims[0])[::2, ::2, 3] > 0] = (70, 70, 78); m[masks[name]] = (222, 60, 50)
        sheet.paste(Image.fromarray(m), (1460 + r * 130, 480))
        for i, im in enumerate(ims):                                    # klatki w skali gry
            h = im.resize((120, 120), Image.BILINEAR); sheet.paste(h, (5 + i * 122 + r * 740, 905), h)
    sheet.save(dst / "podglad.png")
    gif = []
    for t in range(24):
        c = ground(960, 720)
        for i, name in enumerate(strips):
            im = strips[name][t % len(strips[name])].resize((480, 480), Image.NEAREST); c.paste(im, (i * 480, 0), im)
            for j, src in enumerate((v1, strips)):
                h = src[name][t % len(src[name])].resize((120, 120), Image.BILINEAR); c.paste(h, (i * 480 + 90 + j * 170, 540), h)
        gif.append(c.quantize(96, dither=Image.Dither.NONE))
    gif[0].save(dst / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0, optimize=True)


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
        s.save(ROOT / f"assets/sprites/v3/roj/trap_v2_exorcism_bell_{name}.png", optimize=True)
        print(name, s.size, "bbox klatek", [i.getbbox() for i in ims])
    strips["idle"][0].save(ROOT / "assets/sprites/v3/roj/trap_v2_exorcism_bell.png", optimize=True)
    print("klatka 0 pracy różni się od klatki 0 spoczynku w px:", int((np.asarray(strips["idle"][0]) != np.asarray(strips["work"][0])).any(-1).sum()))
    preview(strips, masks, dst)
