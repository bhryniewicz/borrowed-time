#!/usr/bin/env python3
"""python3 pack.py <katalog renderów> [podglad.png zrzut_gry.png] → assets/sprites/v3/roj/start_stamp_*.png

Render ×6 → kratka 160×100 → PNG ×2 (320×200, piksel 2 px). Tony z tokenów palety; druk, odcisk i pył rysowane tutaj.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
W, H, S = 160, 100, 6
PITCH, TX, Z = .84, 29, 3
FIELD = (10, 45, 92, 71)                       # pole na napis, komórki (x0, y0, x1, y1 włącznie)
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
IRON, WOOD, BRASS, PAPER, SHEET, LACQUER, RUBBER, INK, LOCK = range(1, 10)


def mix(a, b, t):
    return C[a] * (1 - t) + C[b] * t


RAMP = {
    IRON: [C["void-deep"], C["iron-shadow"], C["void-2"], C["wall-seam"], C["panel"], mix("panel", "ash-light", .5), C["ash-light"], mix("ash-light", "flesh-dark", .55)],
    LOCK: [C["void-deep"], C["void-2"], C["panel"], C["ash-light"], mix("ash-light", "flesh-dark", .5), C["flesh-dark"], C["flesh"], C["bone-shade"]],
    WOOD: [C["void-deep"], C["iron-shadow"], mix("void", "scab-deep", .4), mix("void-2", "scab-deep", .55), mix("wall-seam", "scab-deep", .6), mix("panel", "scab-deep", .5), mix("panel", "scab-dark", .5), mix("ash-light", "scab-dark", .5)],
    BRASS: [C["void-deep"], C["scab-deep"], mix("scab-deep", "gold-dark", .4), mix("scab-deep", "gold-dark", .7), C["gold-dark"], mix("gold-dark", "gold", .5), C["gold"], mix("gold", "bone", .5)],
    PAPER: [C["scab-deep"], mix("panel", "flesh-dark", .4), C["flesh-dark"], mix("flesh-dark", "flesh", .5), C["flesh"], mix("flesh", "bone-shade", .5), C["bone-shade"], mix("bone-shade", "bone", .5)],
    SHEET: [C["scab-deep"], C["panel"], mix("panel", "flesh-dark", .5), C["flesh-dark"], mix("flesh-dark", "flesh", .3), mix("flesh-dark", "flesh", .6), C["flesh"], C["flesh"]],
    LACQUER: [C["void-deep"], C["scab-deep"], C["scab-dark"], mix("scab-dark", "scab", .5), C["scab"], mix("scab", "blood", .5), C["blood"], C["alarm"]],
    RUBBER: [C["scab-deep"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"], C["alarm"], C["alarm"]],
    INK: [C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], C["scab"], C["scab"], C["blood"], C["blood"]],
}


def shift(a, dx, dy, fill=0):
    o = np.full_like(a, fill)
    o[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = a[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return o


def noise(seed, nx, ny):
    g = np.random.default_rng(seed).random((ny + 1, nx + 1)).astype(np.float32)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC))


def blk(a):
    return a.reshape(H, S, W, S).swapaxes(1, 2).reshape(H, W, S * S)


def load(raw, k):
    ii = np.asarray(Image.open(raw / f"{k}_id.png").convert("RGBA")).astype(int)
    code = blk(np.where(ii[..., 3] > 128, ii[..., 0] * 256 + ii[..., 1], 0))
    ch = lambda n: blk(np.asarray(Image.open(raw / f"{k}_{n}.png").convert("RGBA"))[..., 0].astype(float) / 255)
    best = np.zeros((H, W), int)
    for y in range(H):
        for x in range(W):
            v, c = np.unique(code[y, x], return_counts=True)
            if v[0] == 0:
                if c[0] > S * S * .55:
                    continue
                v, c = v[1:], c[1:]
            best[y, x] = v[c.argmax()]
    m = code == best[..., None]
    avg = lambda a: (a * m).sum(-1) / np.maximum(m.sum(-1), 1)
    return best >> 8, best & 255, avg(ch("dep")), avg(ch("key"))


def scr(x, z, y=1.4):
    """Punkt blatu → komórka obrazu."""
    return x + W / 2 - .5, H / 2 + 11 - y * math.cos(PITCH) + z * math.sin(PITCH) - .5


REF = None
yy, xx = np.mgrid[0:H, 0:W]
CX, CY = scr(TX, Z)
U, V = xx - CX, (yy - CY) / math.sin(PITCH)
RR = np.hypot(U, V)


def form(im, pap, lit, hot, wet):
    """Druk: nagłówek, pole napisu, rubryki, miejsce na odcisk; `lit` = ton światła 0..1, wet = None/0..1."""
    def ink(m, c, a=1.0):
        q = pap & m
        k = (np.clip(.45 + lit * .6, 0, 1) if hot < 0 else np.clip(.35 + lit * .75, 0, 1))[q][:, None]
        im[q] = im[q] * (1 - a) + np.asarray(c) * k * a
    x0, y0, x1, y1 = FIELD
    box = lambda a, b, c, d: (xx >= a) & (xx <= c) & (yy >= b) & (yy <= d)
    # nagłówek: godło z rogami, dwie linie pisma
    hx, hy = 13, 40
    r = np.hypot(xx - hx, yy - hy)
    dark = mix("scab-deep", "void", .3)
    ink(r < 2.6, C["scab"]); ink((np.abs(yy - hy + 3) < 1) & (np.abs(np.abs(xx - hx) - 3) < .6), C["scab"])
    words = lambda y, a, b, seed: (yy == y) & (xx >= a) & (xx <= b) & (np.random.default_rng(seed).random(W)[xx // 2 * 1] > .22)
    ink(box(18, 39, 50, 40), dark, .85); ink(words(42, 18, 78, 2), dark, .55)
    # pole napisu
    inner = box(x0, y0, x1, y1)
    edge = inner & ~box(x0 + 1, y0 + 1, x1 - 1, y1 - 1)
    q = pap & inner
    im[q] = im[q] * .55 + mix("bone-shade", "bone", .75 if hot > 0 else .35) * np.clip(.3 + lit[q] * .85, 0, 1)[:, None] * .45
    ink(edge, C["alarm"] if hot > 0 else C["scab"], .9)
    for a in (x0, x1):
        for b in (y0, y1):
            ink(box(a - 1, b - 1, a + 1, b + 1), C["alarm"] if hot > 0 else C["scab"], .9)
    # rubryki pod polem
    for i, y in enumerate((75, 79)):
        ink(words(y, 11, 48 - i * 9, 5 + i), dark, .55); ink((yy == y + 1) & (xx >= 54) & (xx <= 90), dark, .35)
    # miejsce na odcisk: kreskowany okrąg
    ang = (np.degrees(np.arctan2(V, U)) + 360) % 30
    if wet is None:
        ink((np.abs(RR - 12) < .75) & (ang < 19), C["alarm"] if hot > 0 else C["scab"], .95)
        ink((np.abs(RR - 3) < .6) | (RR < 1), C["scab"], .45)
        return
    n = noise(21, 80, 50) * .6 + noise(22, 30, 20) * .4
    arm = ((np.abs(U) < 1.1 + np.abs(V) * .3) & (np.abs(V) < 8.4)) | ((np.abs(V) < 1.2 + np.abs(U) * .3) & (np.abs(U) < 8.4))
    teeth = (np.abs(RR - 8.4) < .5) & (ang < 12)
    m = (np.abs(RR - 11.4) < 1.3) | teeth | arm
    m &= n > .24                                 # niedobity tusz
    col = mix("blood", "alarm", wet)
    ink(m, col, .96)
    ink(m & (n > .62), mix("scab", "blood", wet), .9)


def dust(out, k):
    """Uderzenie: pierścień pyłu i krople tuszu."""
    rng = np.random.default_rng(7)
    grow = {"press_3": 0, "press_4": 1}[k]
    for i in range(26):
        a = i / 26 * 2 * math.pi + rng.random() * .2
        d = 14.5 + grow * 4 + rng.random() * 3
        x, y = int(CX + math.cos(a) * d), int(CY + math.sin(a) * d * .74 - grow * 1.5)
        if math.sin(a) < -.55 or not (0 <= x < W - 1 and 0 <= y < H):
            continue
        c = C["bone"] if i % 3 else C["alarm"]
        if grow and i % 2:
            continue
        out[y, x] = [*c, 255]
        if not grow:
            out[y, x + 1] = [*(C["bone-shade"] if i % 3 else C["blood"]), 255]
    if not grow:                                 # jasna krawędź pod stopą
        e = (np.abs(RR - 13.3) < .8) & (V > 0)
        out[e, :3] = C["bone"]


def draw(raw, k):
    mat, part, z, key = load(raw, k)
    # daleki cień stempla nie może migotać na nieruchomych częściach: drobne różnice światła = światło spoczynku
    if REF is not None:
        key = np.where((mat == REF[0]) & (part == REF[1]) & (np.abs(key - REF[3]) < .07), REF[3], key)
    on = mat > 0
    hot = 1 if k in ("hover", "press_0", "press_1", "press_2") else -1 if k == "locked" else 0
    wet = {"press_5": 1.0, "press_6": .8, "press_7": .5, "locked": .1}.get(k)
    grain = (noise(3, 80, 50) - .5) * .9 + (noise(5, 26, 16) - .5) * 1.1
    veins = (noise(9, 12, 60) - .5) * 3.2
    line, rim = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q, zq, mq = shift(part, dx, dy), shift(z, dx, dy), shift(mat, dx, dy)
        line |= on & (mq > 0) & (q != part) & (zq - z > .016)
        if dy < 0:
            line |= (mat == WOOD) & (mq == WOOD) & (q != part)
        if dx > 0 or dy > 0:
            rim |= on & ((mq == 0) | ((q != part) & (z - zq > .004)))
    im = np.zeros((H, W, 3))
    for m, ramp in RAMP.items():
        s = mat == m
        gain = {PAPER: .84, SHEET: .7, WOOD: .72, IRON: .92}.get(m, 1.05)
        t = np.clip(key * gain, 0, 1) ** 1.15 * 7.6
        t = t + {PAPER: grain * .35, SHEET: grain * .4, WOOD: grain * .5 + veins}.get(m, 0)
        t = np.where(rim & (key > .3) & (m != PAPER), t + 1.3, t) + (.7 if hot > 0 and m == PAPER else 0)
        im[s] = np.array(ramp)[np.clip(t.astype(int), 0, 7)][s]
    im[line] = C["void-deep"]
    form(im, (mat == PAPER) & ~line, key, hot, wet)
    if hot < 0:                                  # nieaktywny: zgaszone światło, bez czerwieni
        g = (im @ np.array([.3, .59, .11]))[..., None]
        dim = (im * .45 + g * .55) * .62 + C["void"] * .24
        keep = np.where(np.isin(mat, [LOCK]), 1.0, 0)[..., None]
        im = im * keep + dim * (1 - keep)
        im[line] = C["void-deep"]
    out = np.zeros((H, W, 4))
    out[on] = np.c_[im[on], np.full(on.sum(), 255)]
    ring = np.zeros_like(on)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= shift(on, dx, dy, False)
    ring &= ~on
    out[ring] = [*(C["gold"] if k == "hover" else C["void-deep"]), 255]
    if k in ("press_3", "press_4"):
        dust(out, k)
    return Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8)).resize((W * 2, H * 2), 0)


def preview(st, press, dst, shot):
    ink = tuple(int(v) for v in C["void-deep"])
    F = lambda n: ImageFont.truetype(str(next((ROOT / "assets/fonts").glob("BTSilkscreen*.ttf"))), n)
    txt = lambda d, s, xy, n=16, c="bone": d.text(xy, s, font=F(n), fill=tuple(int(v) for v in C[c]))

    def label(im, lines, c=ink):
        im = im.copy(); d = ImageDraw.Draw(im); d.fontmode = "1"
        x0, y0, x1, y1 = [v * 2 for v in FIELD]
        for i, s in enumerate(lines):
            d.text(((x0 + x1) / 2 + 1, (y0 + y1) / 2 + 1 + (i - (len(lines) - 1) / 2) * 24), s, font=F(24), fill=c, anchor="mm")
        return im
    go, busy = ("ZACZNIJ", "FALĘ"), ("FALA", "TRWA")
    sh = Image.new("RGB", (2000, 2990), tuple(int(v) for v in C["void-2"]))
    d = ImageDraw.Draw(sh); d.fontmode = "1"
    for i, (n, im) in enumerate(st.items()):
        a = label(im, busy if n == "locked" else go, tuple(int(v) for v in C["flesh"]) if n == "locked" else ink)
        txt(d, n + " x1 (pusty / z napisem gry) i x2", (20 + i * 660, 10))
        sh.paste(im, (10 + i * 660, 30), im); sh.paste(a, (335 + i * 660, 30), a)
        b = a.resize((640, 400), 0); sh.paste(b, (10 + i * 660, 240), b)
    txt(d, "press: 8 klatek, uderzenie = klatka 3", (20, 655))
    for i in range(8):
        f = press.crop((i * 320, 0, i * 320 + 320, 200)); f = label(f, go).resize((480, 300), 0)
        sh.paste(f, (10 + i % 4 * 495, 675 + i // 4 * 310), f)
    base = Image.open(shot).convert("RGB")
    a = base.copy(); q = label(st["idle"], go); a.paste(q, (1500, 878), q)
    b = base.copy(); b.paste(q, (1050, 862), q)
    for i, (m, s) in enumerate(((a, "A: panel boczny"), (b, "B: pole gry"))):
        txt(d, s + " (1920x1080 w skali 1:2)", (20 + i * 990, 1310))
        sh.paste(m.resize((960, 540), Image.LANCZOS), (20 + i * 990, 1330))
        txt(d, s + " - wycinek 1:1", (20 + i * 990, 1880))
        sh.paste(m.crop((960, 0, 1920, 1080)), (20 + i * 990, 1905))
    sh.save(dst)


if __name__ == "__main__":
    raw = Path(sys.argv[1])
    REF = load(raw, "idle")
    st = {k: draw(raw, k) for k in ("idle", "hover", "locked")}
    fr = [draw(raw, f"press_{i}") for i in range(8)]
    press = Image.new("RGBA", (320 * 8, 200))
    for i, f in enumerate(fr):
        press.paste(f, (i * 320, 0))
    for k, im in {**st, "press": press}.items():
        im.save(OUT / f"start_stamp_{k}.png", optimize=True)
        print(k, im.size, im.getbbox())
    if len(sys.argv) > 3:
        preview(st, press, sys.argv[2], sys.argv[3])
