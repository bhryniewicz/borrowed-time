#!/usr/bin/env python3
"""Render → taśmy: python3 pack.py <katalog renderu> [katalog podglądu]. Komórka 2 px, 120×120 komórek (klatka 240×240 px).

Część nieruchoma bierze ton i poświatę z klatki 0 (bez migotania); proporzec to przesunięcie wierszy o całe komórki;
błysk, smuga i iskry są domalowane na siatce. Klatka 0 obu taśm jest ta sama (assert).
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
    "cloth": "scab-dark scab scab+blood blood blood blood+alarm",
    "cross": "bone-shade bone", "mark": "panel ash-light+flesh-dark flesh-dark flesh",
    "powder": "flesh-dark flesh flesh bone-shade bone-shade bone", "salt": "ash-light flesh-dark flesh flesh bone-shade bone-shade bone",
    "silver": "wall-seam panel ash-light flesh-dark flesh bone-shade", "herb": "void-2+grace-dark grace-dark grace-dark grace-dark+grace grace",
    "bone": "flesh-dark flesh bone-shade bone", "dial": "flesh-dark flesh bone-shade bone",
    "wood_d": "void-deep scab-deep scab-deep+void scab-deep+void-2",
    "bone_l": "flesh bone-shade bone bone", "card": "ash-light flesh-dark flesh-dark+flesh flesh flesh+bone-shade bone-shade",
    "mark_r": "scab-dark scab scab blood", "book_r": "scab-deep scab-dark scab-dark+scab scab",
    "book_b": "iron-shadow void-2 wall-seam panel ash-light", "book_g": "scab-deep void+gold-dark panel+gold-dark gold-dark",
    "glass": "scab-dark scab blood blood alarm alarm", "glow": "scab blood alarm", "ember": "scab-deep scab-dark scab blood alarm", "wax": "scab-dark scab blood blood alarm alarm",
    "enamel": "scab scab+blood blood blood+alarm alarm alarm",
}
ROUGH = {"stone_l": .24, "stone": .2, "stone_d": .15, "iron": .09, "iron_l": .08, "hopper": .10, "brass": .26, "wood": .12, "powder": .16, "salt": .2, "silver": .1, "herb": .2, "cloth": .10}
# papier z dzisiejszego dokumentu gry
FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"
_b = np.asarray(Image.open(ROOT / "art/v3/three/roj_25_12/fx_hits_seal/form_credit.png").convert("RGB")).astype(float)[300:900, 60:820]; _l = _b.mean(-1)
PAPER = [_b[np.abs(_l - np.percentile(_l, q)) < 1.5].mean(0) * k for q, k in ((2, .5), (2, .72), (4, .88), (25, 1), (60, 1), (95, 1))]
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
    """Krzyż i fałda są częścią tkaniny. Proporzec: wiersze komórek przesunięte o całe komórki (fala idzie w dół). Zwraca też przesunięcie ziarna."""
    part = c[0]
    cloth = np.isin(part, [q for q, v in parts.items() if v in ("cloth", "cross")])
    ys = np.where(cloth.any(1))[0]; off = np.zeros((N, N), int)
    cr = [q for q, v in parts.items() if v == "cross"][0]; mx = int(round(np.where(cloth)[1].mean())); t0 = ys[0] + 7
    c = [a.copy() for a in c]
    c[2][cloth] = .62; c[2][:, mx + 4:][cloth[:, mx + 4:]] = .34; c[2][:, :mx - 3][cloth[:, :mx - 3]] = .85
    part = c[0]; part[t0:t0 + 13, mx - 1:mx + 1] = cr; part[t0 + 3:t0 + 5, mx - 3:mx + 3] = cr
    new = [a.copy() for a in c]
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


def pack(c, parts, p, base, off, marks):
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
    gain = {"wax": p["seal"], "ember": p["ember"]}
    for q in np.unique(part[on]):
        mat = parts[q]; m = part == q
        col = RAMP.get(mat, "void").split() + (["alarm+bone", "bone"] if mat == "wax" and gain[mat] > .4 else [])
        ramp = np.array(PAPER[2:] if mat == "paper_l" else PAPER) if mat in ("paper", "paper_l", "paper_w", "dial") else np.array([C(s) for s in col])
        t = np.clip(lum / .92, 0, 1) ** .8 + grain * ROUGH.get(mat, 0) + by * .05
        if mat in ("glow", "ember", "glass"):
            t = .3 + grain * .5 + gain[mat]
        elif mat == "wax":
            t = .52 - ((xx - marks["seal"][0]) + (yy - marks["seal"][1])) * .022 + grain * .15 + gain[mat]
        elif mat not in ("powder", "groove"):
            t = t + rim * .17
        if mat == "paper_w": t = t - .12 - ((xx - marks["wheel"][0]) * .6 + yy - marks["wheel"][1]) * .013   # światło z lewej-góry, stałe przy obrocie
        k = np.clip((t * len(ramp)).astype(int), 0, len(ramp) - 1)
        im[m, :3] = ramp[k][m]
    glowing = np.isin(part, [q for q, v in parts.items() if v in ("wax", "ember")])
    w = np.floor(np.clip(red * .62 * p.get("red", 1), 0, .7) * 6) / 6           # poświata żaru schodkami
    if p.get("burst"): w = np.maximum(w, np.floor(np.clip(burst * p["burst"], 0, .8) * 6) / 6)
    w = np.where(glowing, 0, w)[..., None]
    im[..., :3] = im[..., :3] * (1 - w * .75) + (C("blood") * .85 + im[..., :3] * .25) * w * .75
    im[ln & ~glowing, :3] = im[ln & ~glowing, :3] * .25 + C("void-deep") * .75
    im[on, 3] = 255
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): ring |= shift(on, dx, dy, False)
    im[ring & ~on] = (*C("void-deep"), 255)
    paint(im, marks, p)
    fx(im, on, p, np.isin(part, [q for q, v in parts.items() if v in ("paper_l", "mark_r")]), marks)
    return Image.fromarray(np.clip(im, 0, 255).round().astype(np.uint8)).resize((N * 2, N * 2), Image.NEAREST)


def paint(im, marks, p):
    """Znaki stawiane wprost na siatce: znak rodziny na laku, krzyż proporca, tarcza manometru."""
    def dot(x, y, col):
        if 0 <= x < N and 0 <= y < N: im[y, x] = (*(C(col) if isinstance(col, str) else col), 255)
    cx, cy = (int(round(v)) for v in marks["seal"])
    ink = "bone" if p["seal"] < .4 else "scab-dark"                 # przy uderzeniu lak bieleje, znak ciemnieje
    for y, row in enumerate(SIGN):
        for x, ch in enumerate(row):
            if ch == "#": dot(cx - len(row) // 2 + x, cy - len(SIGN) // 2 + y, ink)
    cx, cy = (int(round(v)) for v in marks["dial"]); a = p["needle"]
    for y in range(-8, 9):
        for x in range(-8, 9):
            r = np.hypot(x, y); t = np.arctan2(x, -y)               # 0 = góra, + = w prawo
            if r > 7.4: continue
            col = PAPER[4] if x + y < 3 else PAPER[3]
            if r > 3.6 and .55 < t < 1.75: col = "alarm" if r < 6.6 else "blood"
            if y >= 5: col = PAPER[1]
            u, v = x * np.sin(a) - y * np.cos(a), x * np.cos(a) + y * np.sin(a)   # wzdłuż i w poprzek wskazówki
            if -1.5 < u < 6.4 and abs(v) < 1.05 - .05 * u: col = "void"
            if r < 1.6: col = "void"
            dot(cx + x, cy + y, col)


def fx(im, on, p, card, marks):
    """Efekty na siatce: smuga za kartą, czerwony błysk szuflady, kłęby wypalonego grzechu nad dachem."""
    def dot(x, y, col, a=1., behind=False):
        x, y = int(round(x)), int(round(y))
        if not (0 <= x < N and 0 <= y < N) or card[y, x] or (behind and on[y, x]): return
        im[y, x, :3] = C(col) * a + im[y, x, :3] * (1 - a) if im[y, x, 3] else C(col); im[y, x, 3] = 255
    for x0, y0, x1, y1 in p.get("trail", []):
        n = int(max(abs(x1 - x0), abs(y1 - y0)))
        for i in range(n + 1):
            for d in (0, 1): dot(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n + d, FLASH[1 + int(i / n * 2.9)])
    if p.get("flash"):
        (cx, cy), k = FLASH_AT, p["flash"]
        for i in range(-16, 17):                                    # grube promienie po 3 komórki, środek najwyższy
            h = int(k * (19 - abs(i) * .75) * (1 if (i + 16) // 3 % 2 == 0 else .55))
            for j in range(h):
                t = (1 - j / max(h, 1)) * k + .15; dot(cx + i * (1 + j * .02), cy - j, FLASH[min(5, int(t * 5.4))], .55 + .4 * min(t, 1))
        for i in range(-17, 18):
            for d in (0, 1): dot(cx + i, cy + d, "bone" if abs(i) < 14 * k else "alarm")
    if p.get("smoke"):                                              # trzy fazy: bucha zza dachu, unosi się, rwie się
        blobs, cols, thr = SMOKE[p["smoke"] - 1]
        yy, xx = np.mgrid[:N, :N]; d = np.full((N, N), 9.); X = marks["seal"][0]
        for x, y, r in blobs:
            q = np.hypot(xx - X - x, yy - y) / r; d = np.minimum(d, q)
        d += (noise(21 + p["smoke"], 3) * .7); lit_ = shift(d, 1, 1, 9.) - d       # postrzępiony brzeg, światło z lewej-góry
        for y, x in np.argwhere(d < thr): dot(x, y, cols[2] if lit_[y, x] > .13 else cols[1] if lit_[y, x] > -.06 else cols[0], behind=True)


SMOKE = [([(-17, 32, 6), (-20, 27, 4.5), (17, 32, 6), (20, 26, 4.5), (-8, 16, 5), (6, 15, 5.5)], ("wall-seam", "panel+scab-dark", "ash-light+scab"), 1.25),
         ([(-21, 25, 6), (-17, 18, 5), (20, 24, 6), (17, 17, 5), (-6, 11, 6), (4, 7, 5)], ("wall-seam", "panel", "ash-light"), 1.15),
         ([(-22, 17, 5), (-17, 10, 4), (21, 15, 5), (15, 9, 4), (-3, 5, 4)], ("wall-seam", "panel", "ash-light"), .8)]
SIGN = ["###########", "###########", " ##     ## ", " ## ### ## ", "  ##   ##  ", "  ### ###  ", "   #####   ", "    ###    ", "     #     "]
FLASH_AT = [48, 59]
STILL = {"cokół": (0, 218, 240, 240), "szufladki": (62, 165, 130, 200), "dach": (40, 78, 58, 88)}


def preview(R, old, dst):
    """v1 kontra v2 w 240 i 120 px na posadzce, taśmy v2, maska zmian."""
    P = Image.open(FLOOR).convert("RGBA"); fl = P.crop((560, 330, 1160, 440)); W = Image.new("RGBA", (1920, 1330), "#1b1a1d")
    f2 = P.crop((180, 560, 440, 820))
    for q, s in enumerate((old["idle"][0], R["idle"][0], old["work"][5], R["work"][5])):
        t = f2.resize((280, 260)); t.alpha_composite(s, (20, 10)); W.paste(t, (q * 290, 0))
        t = f2.crop((60, 60, 200, 200)); t.alpha_composite(s.resize((120, 120), Image.NEAREST), (10, 10)); W.paste(t, (1170 + q * 150, 0))
        t = f2.crop((60, 60, 200, 200)); t.alpha_composite(s.resize((120, 120), Image.LANCZOS), (10, 10)); W.paste(t, (1170 + q * 150, 150))
    y = 300
    for a in ("idle", "work"):
        s0 = np.asarray(R[a][0], int); ever = np.zeros((240, 240), bool)
        for i, s in enumerate(R[a]):
            W.alpha_composite(s, (i * 240, y)); d = np.abs(np.asarray(s, int) - s0).max(-1) > 0; ever |= d
        g = np.zeros((240, 240, 4), np.uint8); g[..., 3] = 255; g[..., :3] = s0[..., :3] * .35 * (s0[..., 3:] > 0); g[ever, :3] = (230, 50, 60)
        W.paste(Image.fromarray(g), (480 + 240 * (a == "work"), 800))
        t = f2.crop((0, 0, 240, 240)); t.alpha_composite(R[a][0] if a == "idle" else R[a][4]); W.paste(t.resize((480, 480), 0), (960 if a == "idle" else 0, 800))
        y += 245
        print(a, "zmienne px:", ever.sum(), {k: int(ever[y0:y1, x0:x1].sum()) for k, (x0, y0, x1, y1) in STILL.items()})
    t = f2.crop((0, 0, 240, 240)); t.alpha_composite(R["work"][5]); W.paste(t.resize((480, 480), 0), (1440, 800))
    W.save(dst / "podglad.png")
    G = []
    for i in range(24):
        t = Image.new("RGBA", (760, 400), "#1b1a1d")
        for x, a in ((0, "idle"), (380, "work")):
            b = f2.resize((380, 400)); s = R[a][i % len(R[a])]; b.alpha_composite(s, (0, 80)); b.alpha_composite(s.resize((120, 120), 0), (250, 260)); b.alpha_composite(old[a][i % len(old[a])].resize((120, 120), 0), (250, 60)); t.paste(b, (x, 0))
        G.append(t.convert("RGB").quantize(128, dither=0))
    G[0].save(dst / "podglad.gif", save_all=True, append_images=G[1:], duration=100, loop=0)


def sheet(fr):
    W = Image.new("RGBA", (240 * len(fr), 240))
    for i, a in enumerate(fr): W.paste(a, (i * 240, 0))
    return W


if __name__ == "__main__":
    raw = Path(sys.argv[1]); out = ROOT / "assets/sprites/v3/roj"
    parts = {int(k): v for k, v in json.loads((raw / "parts.json").read_text()).items()}
    J = json.loads((HERE / "frames.json").read_text()); base = cells(raw, "idle0")
    marks = json.loads((raw / "marks.json").read_text()); print(marks); R = {}
    old = {a: [Image.open(out / f"anim_trap_sin_archive_{a}.png").convert("RGBA").crop((i * 240, 0, i * 240 + 240, 240)) for i in range(n)] for a, n in (("idle", 6), ("work", 8))}
    for a in ("idle", "work"):
        R[a] = []
        for i, p in enumerate(J[a]):
            c, off = wave(cells(raw, f"{a}{i}"), parts, i, len(J[a]), J["cloth_amp"][a])
            R[a].append(pack(c, parts, {**J["base"], **p}, base, off, marks))
            # kontrola: część stała, ten sam cień, bez poświaty tej klatki i bez sąsiedztwa ruchu – musi być identyczna
            skip = set(json.loads((raw / "moving.json").read_text())) | {q for q, v in parts.items() if v in ("wax", "ember", "cloth", "cross", "dial")}
            near = (c[0] != base[0]) | np.isin(c[0], list(skip)) | np.isin(base[0], list(skip))
            near |= shift(near, 1, 0) | shift(near, -1, 0) | shift(near, 0, 1) | shift(near, 0, -1)
            lit_by = (np.abs(c[2] - base[2]) >= .05) | (c[4] * p.get("burst", 0) > .12) | ((c[3] > .2) if p.get("red", 1) != 1 else False)
            st = (base[0] > 0) & ~near & ~lit_by
            df = (np.abs(np.asarray(R[a][i], int) - np.asarray(R[a][0], int)).max(-1) > 0)[::2, ::2] & st
            print(f"  {a}{i}: drgające komórki nieruchome {df.sum()} z {st.sum()}", np.argwhere(df)[:14].tolist())
        assert (np.asarray(R[a][0]) == np.asarray(R["idle"][0])).all(), "klatka 0 pracy != spoczynku"
        sheet(R[a]).save(out / f"trap_v2_sin_archive_{a}.png", optimize=True)
    R["idle"][0].save(out / "trap_v2_sin_archive.png", optimize=True)
    a0 = np.asarray(R["idle"][0])[..., 3] > 0; yy, xx = np.where(a0); print("bryła px:", xx.min(), xx.max(), yy.min(), yy.max())
    if len(sys.argv) > 2: preview(R, old, Path(sys.argv[2]))
