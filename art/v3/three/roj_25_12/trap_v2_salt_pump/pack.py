#!/usr/bin/env python3
"""Pompa Solna v2: python3 pack.py <surowe> [katalog podglądu] → assets/sprites/v3/roj/trap_v2_salt_pump{,_idle,_work}.png

Potok jak w v1 (kratka 120×120, ×2); części nieruchome biorą światło, głębokość i normalną z klatki 0.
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
N, S, PX = 120, 8, 2


def mix(a, b, t=.5):
    return C[a] * (1 - t) + C[b] * t


IRON = [C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light"), C["ash-light"], mix("ash-light", "flesh-dark", .45)]
RAMP = {
    "iron": IRON, "dark": [C["void-deep"]] + IRON[:6],
    "tank": IRON[1:] + [mix("ash-light", "flesh-dark", .75)],
    "stone": [C["iron-shadow"], C["pause-stripe"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .6)],
    "wood": [C["iron-shadow"], C["void"], mix("void-2", "scab-deep"), mix("wall-seam", "scab-dark", .4), mix("panel", "scab-dark", .35), mix("ash-light", "scab-dark", .3)],
    "brass": [C["void"], mix("void-2", "gold-dark", .3), mix("panel", "gold-dark", .55), mix("panel", "gold-dark", .8), C["gold-dark"], mix("gold-dark", "gold", .5)],
    "salt": [C["ash-light"], C["flesh-dark"], C["flesh"], C["bone-shade"], mix("bone-shade", "bone"), C["bone"]],
    "cross": [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]],
    "cloth": [C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood", .55), C["blood"]],
    "enamel": [C["scab-dark"], C["scab"], mix("scab", "blood", .6), C["blood"], mix("blood", "alarm", .45)],
    "glow": [C["blood"], C["alarm"], C["alarm"]], "needle": [C["iron-shadow"]], "zone": [C["blood"]],
    "steam": [C["ash-light"], mix("ash-light", "flesh-dark"), C["flesh-dark"], C["flesh"]],
}
PARTS = {1: "stone", 2: "stone", 4: "iron", 5: "tank", 6: "tank", 7: "iron", 8: "cross", 9: "iron", 10: "iron", 11: "brass", 12: "brass",
         13: "iron", 14: "glow", 15: "iron", 16: "cloth", 17: "enamel", 18: "salt", 19: "salt", 20: "cross", 21: "needle", 22: "zone",
         23: "iron", 24: "enamel", 25: "steam", 26: "dark"}
# części zlane z podłożem: bez linii między nimi
FUSED = {(18, 19), (20, 21), (20, 22), (21, 22), (8, 17)}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    h, w = a.shape[:2]
    o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return o


def blocks(a):
    return a.reshape(N, S, N, S, -1).swapaxes(1, 2).reshape(N, N, S * S, -1)


def noise(cx, cy, seed):
    """Gładki szum o oczku cx×cy komórek, -1..1."""
    g = np.random.default_rng(seed).random((N // cy + 3, N // cx + 3)).astype(np.float32)
    im = Image.fromarray(g).resize((g.shape[1] * cx, g.shape[0] * cy), Image.BICUBIC)
    return np.asarray(im)[:N, :N] * 2 - 1


def load(raw, i):
    f = lambda k: blocks(np.asarray(Image.open(raw / f"{k}_{i:03d}.png").convert("RGBA")).astype(float))
    idm, nrm, lit = f("id"), f("nrm"), f("lit")
    ids = np.where(idm[..., 3] > 128, idm[..., 0], 0).astype(int)
    cnt = np.stack([(ids == p).sum(2) for p in range(27)], -1).astype(float)
    cnt[..., 1:] *= 1.0
    for p in (21,):                          # drobiazgi nie giną w głosowaniu
        cnt[..., p] *= 1.7
    cnt[..., 0] *= .9
    part = cnt.argmax(-1)
    m = (ids == part[..., None]).astype(float)
    k = np.maximum(m.sum(2), 1)
    avg = lambda a: (a * m).sum(2) / k
    return part, avg(idm[..., 1]) / 255 * 120, avg(lit[..., 0]) / 255, np.stack([avg(nrm[..., c]) / 127.5 - 1 for c in range(3)], -1)


MOVING = [12, 14, 16, 18, 19, 21, 23, 24, 25]
# żar: rozmiar rdzenia, promień i siła odblasku (schodkami; w spoczynku pulsuje samo okienko)
GLOW = [(3, 1.2, 14, .45), (3.4, 1.4, 14, .45), (4, 1.8, 14, .45), (4.5, 2.2, 14, .45), (4, 1.8, 14, .45), (3.4, 1.4, 14, .45),
        (3, 1.2, 14, .45), (3.4, 1.4, 14, .45), (4, 1.8, 16, .5), (4.5, 2.2, 18, .55), (5.5, 3, 21, .65), (5, 2.6, 19, .6), (4.5, 2.2, 18, .55), (3.6, 1.6, 16, .5)]
JET = (9, 10, 11, 12)
FLOW = [0, 4, 8, 12, 16, 20, 0, 3, 6, 6, 12, 18, 24, 27]      # przesuw ziarna strumienia (okres 24 = 0)


def cells(raw):
    """Klatki po głosowaniu; nieruchome komórki dostają światło/głębokość/normalną z klatki 0."""
    fs = [load(raw, i) for i in range(14)]
    p0, z0, l0, n0 = fs[0]
    for k, (p, z, l, n) in enumerate(fs):
        same = ~np.isin(p0, MOVING) & ~np.isin(p, MOVING)       # nieruchome na nieruchomym = zawsze klatka 0
        p = np.where(same, p0, p)
        fs[k] = (p, np.where(same, z0, z), np.where(same, l0, l), np.where(same[..., None], n0, n))
    return fs


def paint(fs, i):
    part, z, lit, n = fs[i]
    rest = fs[0][0]
    core_r, hot_r, rad, power = GLOW[i]
    on = part > 0
    y, x = np.mgrid[0:N, 0:N]
    metal = np.isin(part, [4, 5, 6, 7, 9, 10, 13, 15, 23])
    v = np.clip(lit * .78 + .30 * np.clip(n @ np.array([-.55, .6, .58]), 0, 1) - .05, 0, 1)
    # zacieki na płaszczu (pionowe), kucie na żelazie, wyszczerbienia kamienia
    v += np.where(part == 5, .10 * noise(3, 22, 5) + .05 * noise(4, 4, 6), 0)
    v += np.where(metal & (part != 5), .07 * noise(4, 3, 7), 0)
    v += np.where(np.isin(part, [1, 2]), .11 * noise(6, 4, 8), 0) + np.where(part == 3, .10 * noise(2, 9, 9), 0)
    v += np.where(np.isin(part, [18]), .22 * np.random.default_rng(3).random((N, N)) - .11, 0)
    grain = np.random.default_rng(4).random((N, N))
    s0 = np.where((rest == 19).any(1))[0].min()
    if FLOW[i] % 24:
        grain = np.roll(grain[s0 - 2:s0 + 22], FLOW[i], 0)[np.clip(np.arange(N) - s0 + 2, 0, None) % 24]
    if i in JET:                                                # pod ciśnieniem ziarno rozciąga się w smugi
        grain = np.random.default_rng(40).random((1, N)) * .65 + .35 * grain
    v += np.where(part == 19, (.5 if i in JET else .28) * (grain - .5) + .2, 0)
    ph = 2 * np.pi * (i / 6 if i < 6 else (i - 6) / 8)
    v += np.where((part == 16) & (x > 88), .07 * np.sin(ph - y * .28), 0)
    v = np.where(part == 5, v - .16 * np.clip((y - 62) / 30, 0, 1), v)          # dół zbiornika tonie w cieniu
    v = np.where(part == 6, v * .82, np.where(part == 8, np.maximum(v, .8), v))   # kopuła ciemniejsza, krzyż czysty
    v = np.where(part == 5, np.maximum(v + .05, .3), np.where(part == 12, v + .1, v))   # prawa strona zbiornika nie znika w posadzce
    # okap: cień tuż pod częścią wyraźnie bliższą
    for d in (1, 2, 3):
        zq, pq = shift(z, 0, d), shift(part, 0, d)
        v -= np.where((pq > 0) & (pq != part) & (zq - z > 1.2) & ~np.isin(part, [18, 19, 14]) & ~np.isin(pq, [8, 18, 19]), .07, 0)
    rgb = np.zeros((N, N, 3))
    for p in np.unique(part[on]):
        r, m = np.array(RAMP[PARTS[p]]), part == p
        rgb[m] = r[np.clip((v[m] * len(r)).astype(int), 0, len(r) - 1)]
    # fugi bloków podestu
    front = (part == 1)
    y0 = np.where(front.any(1))[0].min() if front.any() else 0
    row = (y - y0) // 8
    seam = front & (((y - y0) % 8 == 7) | ((x + row * 11) % 22 == 0))
    rgb[seam] = C["iron-shadow"]
    # linie między częściami (na dalszej) i jasny brzeg od światła
    ln = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy)
        d = on & (q > 0) & ((q != part) & (zq > z + .3) | (zq > z + 5) & ~((part == q) & np.isin(part, [23, 24])))
        for a, b in FUSED:
            d &= ~(np.isin(part, [a, b]) & np.isin(q, [a, b])) | (zq > z + 5)
        ln |= d
    ln &= ~np.isin(part, [18, 19])
    solid = on & ~ln
    edge = ~solid
    rim = metal & solid & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True)) & (v > .42)
    rgb[rim] = np.maximum(rgb[rim], mix("ash-light", "flesh-dark", .5))
    gr = (part == 12) & solid & (shift(edge, 1, 0, True) | shift(edge, 0, 1, True))
    rgb[gr] = C["gold"]
    # żar okienka i odbite światło soli
    g = part == 14
    if g.any():
        gy, gx = y[g].mean(), x[g].mean()
        d = np.hypot((x - gx), (y - gy) * 1.1)
        core = np.clip(1 - d / 5, 0, 1)
        rgb[g] = (C["blood"] + (C["alarm"] - C["blood"]) * (d[g] < core_r + .8)[:, None])
        hot = g & (d < hot_r + .8)
        rgb[hot] = C["alarm"] * .6 + C["gold"] * .4
        k = np.floor(np.clip(1 - d / rad, 0, 1) * 5) / 5 * power
        k = np.where(solid & ~g & ~np.isin(part, [8, 12, 16, 17, 20, 21, 22, 24, 25]), k, 0)[..., None]
        rgb = rgb * (1 - k) + (C["scab"] * .75 + C["blood"] * .25) * k
    s = rest == 19                                              # odblask soli stały: bez migotania podestu
    if s.any():
        d = np.abs(x - x[s].mean()) + np.clip(y[s].min() - y, 0, None) * 1.5
        k = np.floor(np.clip(1 - d / 22, 0, 1) * 4) / 4 * .22
        k = np.where(solid & np.isin(part, [2, 3, 5, 9]) & (y > y[s].min() - 6), k, 0)[..., None]
        rgb = rgb * (1 - k) + C["flesh-dark"] * k
    rgb[ln] = C["void-deep"]
    out = np.zeros((N, N, 4), np.uint8)
    out[..., :3] = np.clip(np.round(rgb), 0, 255)
    out[..., 3] = on * 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    out[ring & ~on] = (*C["void-deep"], 255)
    return Image.fromarray(out).resize((N * PX, N * PX), Image.NEAREST)


HIT = 4


def preview(idle, work, to):
    shot = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png").convert("RGBA")
    floor = shot.crop((40, 760, 440, 1060)).crop((90, 0, 400, 300)).resize((310, 300))
    def bg(w, h):
        o = Image.new("RGBA", (w, h))
        for yy in range(0, h, 300):
            for xx in range(0, w, 310):
                t = floor if (xx // 310) % 2 == 0 else floor.transpose(Image.FLIP_LEFT_RIGHT)
                o.paste(t, (xx, yy))
        return o
    old = [Image.open(OUT / f"anim_trap_salt_pump_{k}.png").convert("RGBA") for k in ("idle", "work")]
    cut = lambda sh, f: sh.crop((f * 240, 0, f * 240 + 240, 240))
    pair = [cut(old[0], 0), idle[0], cut(old[1], HIT), work[HIT]]
    half = lambda im: im.convert("RGBa").resize((120, 120), Image.LANCZOS).convert("RGBA")
    out = bg(1920, 1360)
    for k, im in enumerate(pair):                               # v1 | v2 spoczynek, v1 | v2 uderzenie: 240 i 120 px
        out.alpha_composite(im, (20 + k * 260, 10)); out.alpha_composite(half(im), (1080 + k * 140, 130))
    row = bg(560, 130)
    for k, im in enumerate(pair):
        row.alpha_composite(half(im), (10 + k * 140, 5))
    out.paste(row.resize((1680, 390), Image.NEAREST), (20, 270))
    for r_, st in enumerate((idle, work)):
        for f, im in enumerate(st):
            out.alpha_composite(im, (f * 240, 670 + r_ * 240))
    for f in range(8):
        a0, a = np.asarray(work[0]), np.asarray(work[f])
        m = np.zeros((240, 240, 4), np.uint8)
        m[(a0[..., 3] > 0) | (a[..., 3] > 0)] = (58, 56, 62, 255)
        m[(a != a0).any(-1)] = (255, 210, 60, 255)
        out.alpha_composite(Image.fromarray(m).resize((180, 180), Image.NEAREST), (f * 240 + 30, 1160))
    out.convert("RGB").save(to / "podglad.png")
    fr, b0 = [], bg(1120, 520)
    for f in range(24):
        b = b0.copy()
        for k, (sh, n) in enumerate(((old[0], 6), (idle, 6), (old[1], 8), (work, 8))):
            im = sh[f % n] if isinstance(sh, list) else cut(sh, f % n)
            b.alpha_composite(im, (20 + k * 275, 20)); b.alpha_composite(half(im), (80 + k * 275, 330))
        fr.append(b.convert("RGB").quantize(128, dither=0))
    fr[0].save(to / "podglad.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)


def check(fs, idle, work):
    rest = np.asarray(Image.open(OUT / "trap_v2_salt_pump.png").convert("RGBA"))
    print("klatka 0 == spoczynek:", *(np.array_equal(np.asarray(s[0]), rest) for s in (idle, work)))
    for name, st, o in (("idle", idle, 0), ("work", work, 6)):
        a = [np.asarray(im)[::2, ::2] for im in st]
        for f in range(len(a)):
            near = np.isin(fs[o + f][0], MOVING) | np.isin(fs[o][0], MOVING)
            for _ in range(3):
                near = near | shift(near, 1, 0) | shift(near, -1, 0) | shift(near, 0, 1) | shift(near, 0, -1)
            d = (a[f] != a[0]).any(-1)
            solid = ~np.isin(fs[o + f][0], MOVING) & ~near & (np.hypot(np.mgrid[0:N, 0:N][1] - 70, np.mgrid[0:N, 0:N][0] - 88) > 24)

            if (d & solid).any():
                print("DRGNĘŁO", name, f, [(int(a_), int(b_), int(fs[o + f][0][a_, b_])) for a_, b_ in np.argwhere(d & solid)][:12])
            print(name, f, "zmienione", int(d.sum()), "| sam odblask żaru", int((d & ~near).sum()),
                  "| następna klatka", int((a[f] != a[(f + 1) % len(a)]).any(-1).sum()), "bbox", st[f].getbbox())


if __name__ == "__main__":
    fs = cells(Path(sys.argv[1]))
    ims = [paint(fs, i) for i in range(14)]
    idle, work = ims[:6], ims[6:]
    for name, st in (("idle", idle), ("work", work)):
        sheet = Image.new("RGBA", (240 * len(st), 240))
        for f, im in enumerate(st):
            sheet.paste(im, (240 * f, 0))
        sheet.save(OUT / f"trap_v2_salt_pump_{name}.png", optimize=True)
    idle[0].save(OUT / "trap_v2_salt_pump.png", optimize=True)
    check(fs, idle, work)
    if len(sys.argv) > 2:
        preview(idle, work, Path(sys.argv[2]))
