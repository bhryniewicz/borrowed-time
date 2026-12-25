#!/usr/bin/env python3
"""Render → taśmy: python3 pack.py <katalog renderu> [katalog podglądu]. Komórka 2 px, 120×120 komórek (klatka 240×240 px).

Część nieruchoma bierze ton i poświatę z klatki 0 (bez migotania); proporzec to przesunięcie wierszy o całe komórki;
błysk, smuga i iskry są domalowane na siatce. Klatka 0 obu taśm musi być równa sprite'owi spoczynku (assert).
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import zoom

HERE = Path(__file__).resolve().parent; ROOT = HERE.parents[4]
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
def C(s):
    """'token' albo 'token+token' = ton w połowie drogi."""
    v = [np.array([int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)], float) for k in s.split("+")]
    return sum(v) / len(v)
N, S = 120, 6
RAMP = {
    "iron": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "iron_l": "iron-shadow void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "rivet": "void void-2 panel ash-light flesh-dark",
    "chain": "iron-shadow void-2 panel ash-light ash-light+flesh-dark",
    "hopper": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone_d": "iron-shadow void void-2 wall-seam panel panel+ash-light ash-light",
    "stone": "void void-2 wall-seam panel ash-light ash-light+flesh-dark",
    "stone_l": "void-2 wall-seam panel ash-light ash-light ash-light+ash-light+flesh-dark ash-light+flesh-dark flesh-dark",
    "groove": "void-deep iron-shadow void void-2",
    "brass": "scab-deep void+gold-dark void+gold-dark panel+gold-dark panel+gold-dark gold-dark gold-dark gold-dark+gold gold",
    "wood": "void-deep scab-deep scab-deep+void scab-deep+void-2+gold-dark scab-dark+panel+gold-dark scab-dark+panel",
    "cloth": "scab-deep scab-dark scab-dark scab-dark+scab scab-dark+scab scab scab",
    "cross": "scab-dark scab+flesh-dark flesh-dark", "mark": "panel ash-light+flesh-dark flesh-dark flesh",
    "powder": "flesh-dark flesh flesh bone-shade bone-shade bone", "salt": "ash-light flesh-dark flesh flesh bone-shade bone-shade bone",
    "silver": "wall-seam panel ash-light flesh-dark flesh bone-shade", "herb": "void-2+grace-dark grace-dark grace-dark grace-dark+grace grace",
    "bone": "flesh-dark flesh bone-shade bone", "dial": "flesh-dark flesh bone-shade bone",
    "wood_d": "void-deep scab-deep scab-deep+void scab-deep+void-2",
    "bone_l": "flesh bone-shade bone bone", "card": "ash-light flesh-dark flesh-dark+flesh flesh flesh+bone-shade bone-shade",
    "mark_r": "scab-dark scab scab blood", "book_r": "scab-deep scab-dark scab-dark+scab scab",
    "book_b": "iron-shadow void-2 wall-seam panel ash-light", "book_g": "scab-deep void+gold-dark panel+gold-dark gold-dark",
    "glass": "scab-dark scab blood blood alarm alarm", "glow": "scab blood alarm", "ember": "scab blood alarm",
}
ROUGH = {"stone_l": .24, "stone": .2, "stone_d": .15, "iron": .09, "iron_l": .08, "hopper": .10, "brass": .26, "wood": .12, "powder": .16, "salt": .2, "silver": .1, "herb": .2, "cloth": .10}
BAYER = np.array([[0, 2], [3, 1]]) / 4 - .375


def noise(seed, k):
    a = np.random.default_rng(seed).random((N // k + 2, N // k + 2))
    return zoom(a, k, order=1)[:N, :N] - .5


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):N + min(dy, 0), max(dx, 0):N + min(dx, 0)] = a[max(-dy, 0):N + min(-dy, 0), max(-dx, 0):N + min(-dx, 0)]
    return o


def cells(raw, f):
    def get(k):
        return np.asarray(Image.open(raw / f"{k}_{f}.png").convert("RGBA")).astype(float).reshape(N, S, N, S, 4).swapaxes(1, 2).reshape(N, N, S * S, 4)
    i, src = get("id"), [get(k) for k in ("lit", "red", "burst")]
    part, z, out = np.zeros((N, N), int), np.ones((N, N)), np.zeros((3, N, N))
    for y in range(N):
        for x in range(N):
            ids = np.where(i[y, x, :, 3] > 128, i[y, x, :, 0], 0).astype(int)
            v, c = np.unique(ids, return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .5: continue
                v, c = v[1:], c[1:]
            p = v[c.argmax()]; m = ids == p
            part[y, x] = p
            z[y, x] = (i[y, x, m, 1] + i[y, x, m, 2] / 255).mean() / 255
            for q in range(3): out[q, y, x] = src[q][y, x, m, 0].mean() / 255
    return part, z, *out


def wave(c, parts, fi, nf, amp):
    """Proporzec: wiersze komórek przesunięte o całe komórki (fala idzie w dół). Zwraca też przesunięcie ziarna."""
    part = c[0]
    cloth = np.isin(part, [q for q, v in parts.items() if v in ("cloth", "cross")])
    ys = np.where(cloth.any(1))[0]; off = np.zeros((N, N), int); new = [a.copy() for a in c]
    for a, e in zip(new, (0, 1., 0, 0, 0)): a[cloth] = e
    for y in ys:
        d = (y - ys[0]) / (ys[-1] - ys[0]); w = 2 * np.pi * fi / nf
        o = int(round(amp * d * (np.sin(w - 2.2 * d) + np.sin(2.2 * d))))
        for x in np.where(cloth[y])[0]:
            if new[0][y, x + o] == 0:
                off[y, x + o] = o
                for a, b in zip(new, c): a[y, x + o] = b[y, x]
    return new, off


FLASH = ["scab-dark", "scab", "blood", "alarm", "alarm+bone", "bone"]


def pack(c, parts, p, base, off):
    """p – stan klatki; base – komórki klatki 0: część nieruchoma bez zmiany cienia bierze ton stamtąd."""
    part, z, lum, red, burst = c
    same = (part == base[0]) & (np.abs(lum - base[2]) < .05)
    lum, red, z = np.where(same, base[2], lum), np.where(same, base[3], red), np.where(same & (np.abs(z - base[1]) < .001), base[1], z)
    on = part > 0
    im = np.zeros((N, N, 4))
    grain = noise(3, 2) * .9 + noise(8, 5) * 1.1
    yy, xx = np.mgrid[:N, :N]; grain = grain[yy, xx - off]
    by = np.tile(BAYER, (N // 2, N // 2))
    is_block = np.isin(part, [q for q, v in parts.items() if v == "stone_d"])
    ln = np.zeros((N, N), bool); rim = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq = shift(part, dx, dy), shift(z, dx, dy, 1.)
        ln |= on & (q > 0) & (q != part) & ((z - zq > .0065) | (is_block & shift(is_block, dx, dy) & ((dx, dy) in ((1, 0), (0, 1)))))
        if (dx, dy) in ((1, 0), (0, 1)):
            rim |= on & ((q == 0) | ((q != part) & (zq - z > .006)))
    gain = {"glass": p["lamp"], "glow": p["seal"], "ember": p["ember"], "mark_r": p.get("tabs", 0)}
    for q in np.unique(part[on]):
        mat = parts[q]; m = part == q
        col = RAMP[mat].split() + (["alarm+bone", "bone"] if mat in ("glass", "glow") and gain[mat] > .5 else [])
        ramp = np.array([C(s) for s in col])
        t = np.clip(lum / .92, 0, 1) ** .8 + grain * ROUGH.get(mat, 0) + by * .05
        if mat in ("glow", "ember", "glass"):
            t = .55 + grain * .9 + gain[mat]
        elif mat not in ("powder", "groove"):
            t = t + rim * .17
        k = np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1)
        im[m, :3] = ramp[k][m]
    glowing = np.isin(part, [q for q, v in parts.items() if v in ("glow", "ember", "glass")])
    w = np.floor(np.clip(red * .62 * p.get("red", 1), 0, .7) * 6) / 6           # poświata żaru schodkami
    if p.get("burst"): w = np.maximum(w, np.floor(np.clip(burst * p["burst"], 0, .8) * 6) / 6)
    w = np.where(glowing, 0, w)[..., None]
    im[..., :3] = im[..., :3] * (1 - w * .75) + (C("blood") * .85 + im[..., :3] * .25) * w * .75
    im[ln & ~glowing, :3] = im[ln & ~glowing, :3] * .25 + C("void-deep") * .75
    im[on, 3] = 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring |= shift(on, dx, dy, False)
    im[ring & ~on] = (*C("void-deep"), 255)
    fx(im, on, p, np.isin(part, [q for q, v in parts.items() if v == "bone_l" or (v == "mark_r" and q > max(k for k, w in parts.items() if w == "bone_l"))]))
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


def fx(im, on, p, card):
    """Efekty domalowane na siatce: smuga za kartą, błysk szuflady, iskry przekładni."""
    def dot(x, y, col, a=1.):
        x, y = int(round(x)), int(round(y))
        if 0 <= y < N and 0 <= x < N and card[y, x]: return     # karta zostaje przed błyskiem
        if 0 <= x < N and 0 <= y < N:
            im[y, x, :3] = C(col) * a + im[y, x, :3] * (1 - a) if im[y, x, 3] else C(col); im[y, x, 3] = 255
    rng = np.random.default_rng(p.get("seed", 1))
    for x0, y0, x1, y1 in p.get("trail", []):                 # smuga: przerywana, gaśnie ku tyłowi
        n = int(max(abs(x1 - x0), abs(y1 - y0)))
        for i in range(n):
            t = i / n
            if (i % 3 != 2) if t > .5 else (i % 2 == 0): dot(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, FLASH[1 + int(t * 3)])
    if p.get("flash"):
        cx, cy, k = *p["flash_at"], p["flash"]
        for j in range(16):                                    # pełny snop nad kartami: biel u dołu, czerwień wyżej
            t = k * (1 - j / 16); half = int(16 - j * .35)
            if t < .2: break
            for i in range(-half, half + 1):
                u = t - (abs(i) / half) ** 2 * .35
                if u > .12: dot(cx + i, cy - j, FLASH[min(5, int(u * 5.6))], .35 + .5 * min(u, 1))
        for i in range(-7, 8):                                 # promienie w górę z otwartej szuflady
            h = int(k * (15 - abs(i) * 1.1) * (1. if i % 2 == 0 else .5))
            for j in range(h):
                t = 1 - j / max(h, 1)
                dot(cx + i * (1.8 + j * .035), cy - j, FLASH[min(5, int(t * 4.2 * k + 1.2))], .45 + .5 * t)
        for i in range(-13, 14): dot(cx + i, cy, "bone" if abs(i) < 9 * k else "alarm", 1.)
    for _ in range(p.get("motes", 0)):
        a = rng.uniform(-2.6, -.5); r = rng.uniform(*p["mote_r"]); dot(p["flash_at"][0] + np.cos(a) * r * 1.2, p["flash_at"][1] + np.sin(a) * r, ["blood", "alarm", "bone"][rng.integers(3)])
    for _ in range(p.get("sparks", 0)):
        dot(rng.normal(97, 5), rng.normal(88, 4), ["alarm", "gold", "bone"][rng.integers(3)])


STILL = {"cokół": (0, 218, 240, 240), "korpus lewy": (44, 76, 58, 190), "szufladki": (62, 165, 140, 196), "dach": (52, 50, 90, 72), "hełm lampy": (80, 4, 120, 20)}


def preview(R, dst):
    floor = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA").crop((600, 600, 860, 860))
    W = Image.new("RGBA", (1920, 1300), "#1b1a1d")
    for r, a in enumerate(("idle", "work")):
        s0 = np.asarray(R[a][0], int); ever = np.zeros((240, 240), bool)
        for i, s in enumerate(R[a]):
            W.alpha_composite(s, (i * 240, r * 480))
            d = np.abs(np.asarray(s, int) - s0).max(-1) > 0; ever |= d
            g = np.zeros((240, 240, 4), np.uint8); g[..., 3] = 255; g[..., :3] = (s0[..., :3] * .3 * (s0[..., 3:] > 0)); g[d, :3] = (230, 50, 60)
            W.paste(Image.fromarray(g), (i * 240, r * 480 + 240))
        print(a, "zmienne px (kiedykolwiek):", ever.sum(), {k: int(ever[y0:y1, x0:x1].sum()) for k, (x0, y0, x1, y1) in STILL.items()})
    for q, (flt, x0) in enumerate(((Image.NEAREST, 0), (Image.LANCZOS, 960))):
        for i, s in enumerate((R["idle"][0], R["work"][3], R["work"][5], R["work"][6])):
            t = floor.resize((240, 260)); t.alpha_composite(s.resize((120, 120), flt), (60, 70)); W.paste(t, (x0 + i * 240, 980))
    W.save(dst / "podglad.png")
    G = []
    for i in range(24):
        t = Image.new("RGBA", (1000, 500), "#1b1a1d")
        for x, a in ((10, "idle"), (510, "work")): t.alpha_composite(R[a][i % len(R[a])].resize((480, 480), 0), (x, 10))
        G.append(t.convert("RGB").quantize(96, dither=0))
    G[0].save(dst / "podglad.gif", save_all=True, append_images=G[1:], duration=100, loop=0)


def sheet(fr):
    W = Image.new("RGBA", (240 * len(fr), 240))
    for i, a in enumerate(fr): W.paste(a, (i * 240, 0))
    return W


if __name__ == "__main__":
    raw = Path(sys.argv[1]); out = ROOT / "assets/sprites/v3/roj"
    parts = {int(k): v for k, v in json.loads((raw / "parts.json").read_text()).items()}
    J = json.loads((HERE / "frames.json").read_text()); base = cells(raw, "idle0")
    rest = Image.open(out / "trap_sin_archive.png").convert("RGBA"); R = {}
    for a in ("idle", "work"):
        R[a] = []
        for i, p in enumerate(J[a]):
            c, off = wave(cells(raw, f"{a}{i}"), parts, i, len(J[a]), J["cloth_amp"][a])
            R[a].append(pack(c, parts, {**J["base"], **p}, base, off))
            # kontrola: część stała, ten sam cień, bez poświaty tej klatki i bez sąsiedztwa ruchu – musi być identyczna
            skip = set(json.loads((raw / "moving.json").read_text())) | {q for q, v in parts.items() if v in ("glass", "glow", "ember", "cloth", "cross")}
            near = (c[0] != base[0]) | np.isin(c[0], list(skip)) | np.isin(base[0], list(skip))
            near |= shift(near, 1, 0) | shift(near, -1, 0) | shift(near, 0, 1) | shift(near, 0, -1)
            lit_by = (np.abs(c[2] - base[2]) >= .05) | (c[4] * p.get("burst", 0) > .12) | ((c[3] > .2) if p.get("red", 1) != 1 else False)
            st = (base[0] > 0) & ~near & ~lit_by
            df = (np.abs(np.asarray(R[a][i], int) - np.asarray(R[a][0], int)).max(-1) > 0)[::2, ::2] & st
            print(f"  {a}{i}: drgające komórki nieruchome {df.sum()} z {st.sum()}", np.argwhere(df)[:14].tolist())
        d = np.abs(np.asarray(R[a][0], int) - np.asarray(rest, int)).max(-1) > 0
        print(a, "klatka 0 kontra sprite spoczynku: różnych px", d.sum()); assert d.sum() == 0
        sheet(R[a]).save(out / f"anim_trap_sin_archive_{a}.png", optimize=True)
    if len(sys.argv) > 2: preview(R, Path(sys.argv[2]))
