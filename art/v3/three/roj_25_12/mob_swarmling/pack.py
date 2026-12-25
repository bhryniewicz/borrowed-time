#!/usr/bin/env python3
"""Rój: python3 pack.py <surowe> <katalog podglądu> → assets/sprites/v3/roj/mob_swarmling{,_idle,_walk,_hit,_die}.png

Głosowanie części w kratce 80×80 (×2 = 160×160), schodkowe rampy z tokenów, światło z lewej-góry, kontur void-deep,
jasny brzeg od światła (czytelność na ciemnej posadzce).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], float) for k, v in TOK.items() if v[0] == "#"}
N, S, PX = 80, 8, 2
TAPES = {"idle": (0, 6), "walk": (6, 8), "hit": (14, 4), "die": (18, 8)}
FPS = {"idle": 8, "walk": 12, "hit": 12, "die": 12}


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


# skóra osobna dla każdego czorta: kościany, czerwony, popielaty
SKIN = [
    [mix("scab-dark", "flesh-dark", .35), C["flesh-dark"], mix("flesh-dark", "flesh"), C["flesh"], C["bone-shade"]],
    [C["scab-dark"], C["scab"], mix("scab", "blood", .6), mix("blood", "flesh", .35), mix("blood", "flesh", .75)],
    [C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .6), mix("flesh-dark", "flesh", .5), C["flesh"]],
]
WING = [
    [C["scab-dark"], C["scab"], mix("scab", "blood", .45), mix("blood", "flesh-dark", .4)],
    [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "flesh-dark", .4)],
    [C["scab-deep"], mix("scab-dark", "panel"), mix("scab", "ash-light", .5), mix("scab", "flesh-dark", .6)],
]
HORN = [
    [C["scab-dark"], C["scab"], C["blood"], C["alarm"]],
    [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
    [C["scab-dark"], C["scab"], C["blood"], mix("blood", "flesh", .4)],
]
BRASS = [C["gold-dark"], mix("gold-dark", "gold"), C["gold"], mix("gold", "bone", .5)]
IRON = [C["wall-seam"], C["ash-light"], C["flesh-dark"], C["flesh"]]
SMOKE = [mix("grace-dark", "void", .62), mix("grace-dark", "void", .3), C["grace-dark"], mix("grace-dark", "grace", .6), C["grace"]]
EYE = (C["alarm"], C["gold"], C["alarm"])
WEIGHT = {4: 1.3, 6: 1.5, 7: 2.4, 8: 1.4, 9: 2.2, 10: 1.7, 11: 1.6, 12: 1.7, 13: 1.7}


def ramp(p, k):
    if p in (1, 2, 3, 10, 15, 16):
        return SKIN[k]
    return {4: HORN[k], 11: HORN[k], 5: WING[k], 6: SKIN[k][1:4], 8: [C["void-deep"]], 9: [C["bone"]], 12: BRASS, 13: IRON, 14: SMOKE,
            7: [EYE[k]]}[p]


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


def load(raw, name, i):
    a = np.asarray(Image.open(raw / f"{name}_{i:03d}.png").convert("RGBA")).astype(float)
    return a.reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)


def paint(raw, st, i):
    idm, nrm = load(raw, "id", i), load(raw, "nrm", i)
    ids = np.where(idm[..., 3] > 128, np.round(idm[..., 0]), 0).astype(int)
    cnt = np.stack([(ids == p).sum(2) * WEIGHT.get(p % 20, 1.) for p in range(60)], -1).astype(float)
    cnt[..., 0] *= .85
    full = cnt.argmax(-1)
    m = (ids == full[..., None]).astype(float)
    k = np.maximum(m.sum(2), 1)
    z = (idm[..., 1] * m).sum(2) / k / 255 * 120
    n = np.stack([(nrm[..., c] * m).sum(2) / k / 127.5 - 1 for c in range(3)], -1)
    part, who = full % 20, full // 20
    y, x = np.mgrid[0:N, 0:N]
    grain = np.random.default_rng(12).random((N, N))
    soft = np.asarray(Image.fromarray(np.random.default_rng(5).random((22, 22)).astype(np.float32)).resize((N, N), Image.BICUBIC))
    fading = np.zeros((N, N), bool)
    for c in range(3):                                          # rozpad: skóra znika kępkami od dołu, dym rzednie
        g, t = st[c]["gone"], st[c]["puff"]
        mine = who == c
        if g:
            q = .65 * soft + .35 * grain
            drop = mine & (part > 0) & (part != 14) & (q < g)
            fading |= mine & (part > 0) & (part != 14) & (q < g + .14) & ~drop
            part = np.where(drop, 0, part)
        if t > .25:
            part = np.where(mine & (part == 14) & (.7 * soft + .3 * grain < .08 + (t - .45) * 1.0), 0, part)
    on = part > 0
    for _ in range(1):                                          # pojedyncze komórki dymu bez sąsiada – precz
        nb = sum(shift(on, dx, dy, False).astype(int) for dx, dy in N4)
        on &= ~((part == 14) & (nb == 0))
    part = np.where(on, part, 0)
    v = np.clip(.12 + .95 * np.clip(n @ np.array([-.52, .66, .54]), 0, 1), 0, .999)
    v = np.where(part == 5, np.clip(.30 + .45 * np.abs(n @ np.array([-.4, .5, .75])) + .16 * (soft - .5), 0, .999), v)
    for c in range(3):                                          # dym: warstwy szumu płynące w górę, jaśniej u góry – nie kule
        q = (part == 14) & (who == c)
        if q.any():
            flow = np.roll(soft, -int(st[c]["puff"] * 18), 0)
            top = (y[q].max() - y[q]) / max(np.ptp(y[q]), 1)
            v[q] = np.clip(.18 + .22 * v[q] + .55 * flow[q] + .22 * top - .25 * st[c]["puff"], 0, .999)
    v = np.where((part == 15), np.clip(v + .14, 0, .999), v)
    # cień pod głową na tułowiu
    for d in (1, 2):
        v = np.where(np.isin(part, [1, 15]) & (shift(part, 0, d) == 2), v * .6, v)
    rgb = np.zeros((N, N, 3))
    for c in range(3):
        for p in np.unique(part[on]):
            q = on & (part == p) & (who == c)
            r = np.array(ramp(p, c))
            rgb[q] = r[(v[q] * len(r)).astype(int)]
    # linie między częściami: na dalszej, gdy bliższa wyraźnie wystaje, i zawsze między czortami
    ln = np.zeros((N, N), bool)
    for dx, dy in N4:
        q, zq, wq = shift(part, dx, dy), shift(z, dx, dy), shift(who, dx, dy)
        near = on & (q > 0) & (zq > z + .4)
        diff = near & (q != part) & (np.isin(q, [1, 2, 3, 5, 12]) & np.isin(part, [1, 2, 3, 5, 15, 16])) & ~((q == 3) & (part == 1)) & (zq > z + 1.6)
        ln |= diff | (near & (wq != who) & (q != 14))
    ln &= ~np.isin(part, [7, 9, 14])
    rgb[ln] = C["scab-deep"]
    edge = ~on
    rim = on & ~ln & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & np.isin(part, [1, 2, 3, 5, 6, 10, 16])
    for c, col in enumerate((C["bone"], mix("alarm", "flesh", .55), C["bone-shade"])):
        q = rim & (who == c)
        rgb[q] = np.where(np.isin(part[q], [5, 6])[:, None], col * .55 + rgb[q] * .45, col)
    # oczy: oczodół wokół, błysk w lewym górnym rogu
    eye = on & (part == 7)
    sock = np.zeros_like(eye)
    for dx, dy in N4:
        sock |= shift(eye, dx, dy, False)
    rgb[sock & ~eye & np.isin(part, [2])] = C["scab-deep"]
    hot = eye & ~shift(eye, 1, 0, False) & ~shift(eye, 0, 1, False)
    rgb[hot] = C["bone"]
    rgb[fading] = C["grace"]
    fl = np.array([s["flash"] for s in st])[who] > 0            # błysk uderzenia: jasna sylwetka, oczy zostają
    q = fl & on & ~np.isin(part, [7, 8])
    lum = (rgb @ np.array([.3, .55, .15])) / 255
    rgb[q] = np.array([C["flesh"], C["bone-shade"], C["bone"]])[np.clip((lum[q] * 4).astype(int), 0, 2)]
    out = np.zeros((N, N, 4), np.uint8)
    out[..., :3], out[..., 3] = np.clip(np.round(rgb), 0, 255), on * 255
    ring = np.zeros_like(on)
    for dx, dy in N4:
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


def preview(t, to):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
    W = 1280
    out = Image.new("RGBA", (W, 640 + 180 + 540), "#1b1a1d")
    for r, st in enumerate(t.values()):
        for f, im in enumerate(st):
            out.alpha_composite(im, (f * 160, r * 160))
    fl = shot.crop((290, 280, 890, 460))                        # razem z dzisiejszą hordą: skala i jasność
    fl.alpha_composite(t["idle"][0], (90, 0)); fl.alpha_composite(t["walk"][2], (400, 0))
    out.paste(fl, (0, 640)); out.paste(shot.crop((300, 620, 900, 800)), (640, 640))
    for k, im in enumerate((t["idle"][0], t["walk"][3], t["die"][3])):
        out.alpha_composite(im, (660 + k * 190, 650))
    big = shot.crop((300, 620, 726, 800)); big.alpha_composite(t["idle"][0], (20, 10)); big.alpha_composite(t["walk"][5], (230, 10))
    out.paste(big.resize((1278, 540), Image.NEAREST), (0, 820))
    out.convert("RGB").save(to / "podglad.png")
    fr = []
    for f in range(48):                                         # 12 kl./s; idle co 1,5 klatki
        bg = shot.crop((300, 620, 960, 790))
        seq = f % 24
        for k, im in enumerate((t["idle"][(f * 2 // 3) % 6], t["walk"][f % 8], t["hit"][seq] if seq < 4 else t["idle"][(seq - 4) * 2 // 3 % 6], t["die"][seq - 6] if 6 <= seq < 14 else t["idle"][seq % 6] if seq < 6 else None)):
            if im:
                bg.alpha_composite(im, (k * 165, 5))
        fr.append(bg.convert("RGB").resize((1320, 340), Image.NEAREST).quantize(128, dither=0))
    fr[0].save(to / "podglad.gif", save_all=True, append_images=fr[1:], duration=83, loop=0)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    st = json.loads((raw / "data.json").read_text())
    t = {}
    for name, (o, n) in TAPES.items():
        t[name] = [paint(raw, st[o + f], o + f) for f in range(n)]
        sheet = Image.new("RGBA", (160 * n, 160))
        for f, im in enumerate(t[name]):
            sheet.paste(im, (160 * f, 0))
        sheet.save(OUT / f"mob_swarmling_{name}.png", optimize=True)
        print(name, [im.getbbox() for im in t[name]])
    t["idle"][0].save(OUT / "mob_swarmling.png", optimize=True)
    preview(t, Path(sys.argv[2]))
