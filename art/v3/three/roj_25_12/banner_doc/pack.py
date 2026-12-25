#!/usr/bin/env python3
"""python3 pack.py <katalog renderu> – render three.js + papier druków UNDEVIL INC. → PNG 1:1 (gładko, filtr liniowy).
Papier, pasek, kreski, pola na pieczątkę i tusz pochodzą z generatorów dzisiejszych druków i stempli (art/v3)."""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
sys.path.insert(0, str(ROOT / "art/v3"))
import gen_level_orders as lo  # noqa: E402
import gen_stamp_signs as sg  # noqa: E402
import gen_undevil_stamp as us  # noqa: E402
import gen_work_form as wf  # noqa: E402
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = lambda s: np.mean([[int(TOK[k][i:i + 2], 16) for i in (1, 3, 5)] for k in s.split("+")], 0)
K, U = 3, 2  # próbek na px, px na jednostkę
MATS = ["sheet", "roll", "brass", "iron", "wax", "wax_in", "ribbon", "brass_d"]
RAMP = {
    "brass": "scab-deep void+gold-dark panel+gold-dark gold-dark gold-dark+gold-dark+gold gold-dark+gold",
    "brass_d": "void-deep scab-deep void+gold-dark panel+gold-dark gold-dark",
    "iron": "void-deep iron-shadow void void-2 panel ash-light",
    "ribbon": "scab-deep scab-dark scab scab", "wax": "scab-dark scab scab+blood blood blood+alarm alarm+flesh",
    "wax_in": "scab-deep scab-dark scab scab+blood blood"}
SHEET, BH, SH, PITCH = 784, 264, 74, 104
FIELD_SMALL = (6, 10, 98, 64)


def doc(w, h, seed, draw, tex=720):
    """Papier druku bez paska i linii marginesu; góra i dół oderwane (torn_ends); `draw` – nadruk."""
    class Bare(wf.Form):
        TOP = BOT = -14
        BAND, TEX = (-60, -50), tex

        def __init__(self):
            super().__init__(w + 120, seed, False)
            self.HT, self.HB = h, -60
    wf.XM = -40
    img = Bare().paper(h).crop((60, 0, 60 + w, h))
    if draw:
        img.alpha_composite(ink(w, h, seed, draw))
    return img


def ink(w, h, seed, draw):
    i = Image.new("RGBA", (w, h), (0, 0, 0, 0)); draw(ImageDraw.Draw(i))
    a = np.asarray(i.getchannel("A")) * np.clip(.66 + .5 * lo.noise(w, h, 1.2, seed + 9), 0, 1)
    i.putalpha(Image.fromarray(a.clip(0, 255).astype(np.uint8))); return i


def print_big(d):
    P = wf.PRINT; x0, x1 = 48, SHEET - 48
    for x in (38, 42, SHEET - 43, SHEET - 39): d.line([(x, 0), (x, BH + 8)], fill=P + (110,))
    d.rectangle([x0, 18, x1, 38], fill=P + (235,)); d.rectangle([x0, 41, x1, 42], fill=P + (200,))
    d.rectangle([x0, 108, x1, 109], fill=P + (210,))


def dashes_small(d, off=0):
    for i in range(-2, 9):
        x = SHEET // 2 - 312 + i * PITCH - off; a, b, c, e = FIELD_SMALL
        wf.Form._dashes(d, x + a, b, x + c, e, 9, 6)


def arr(i): return np.asarray(i).astype(np.float32)


def load(raw, n):
    g = lambda k: np.asarray(Image.open(raw / f"{n}_{k}.png").convert("RGBA")).astype(int)
    i, l = g("id"), g("lit"); on = i[..., 3] > 128
    return i[..., 0] * on, i[..., 1] * on, l[..., 0] / 255.


def ramp(name, t):
    r = np.array([C(s) for s in RAMP[name].split()]); t = np.clip(t, 0, .999) * (len(r) - 1); i = t.astype(int); f = (t - i)[..., None]
    f = np.clip((f - .5) * 1.7 + .5, 0, 1)          # przejścia lekko schodkowe – jak malowane, nie plastik
    return r[i] * (1 - f) + r[np.minimum(i + 1, len(r) - 1)] * f


def pack(raw, n, f, A):
    mat, part, lit = load(raw, n); h, w = [v // K for v in mat.shape]
    s, X = f["s"], f["X"] * U; hh = int(round((66 + (18.5 - 66) * s) * U)) * 2
    # --- arkusz (skala 1)
    im = np.zeros((h, w, 4), np.float32); cx, cy = w // 2, h // 2
    if s == 0: tex = A["big"]; ty = (tex.shape[0] - hh) // 2
    elif s < 1:
        tex = A["blank"][:, :, :]; q = (tex.shape[0] - hh) // 2; tex = tex[q:q + hh]; ty = 0
    else:
        off = f.get("off", 0); t = off / PITCH; b = A["strip"]; m = b.shape[1] // 2 - SHEET // 2; r = lambda o: np.roll(b, -o, 1)[:, m:m + SHEET]
        q0, q1 = r(int(off)), r(int(off) - PITCH); k0, k1 = q0[..., 3:] / 255 * (1 - t), q1[..., 3:] / 255 * t   # koniec przewinięcia = klatka spoczynku
        tex = np.dstack([(q0[..., :3] * k0 + q1[..., :3] * k1) / np.maximum(k0 + k1, 1e-3), np.clip((k0 + k1 - .5) * 6 + .5, 0, 1) * 255 if t else q0[..., 3:]])
        p = Image.fromarray(tex.clip(0, 255).astype(np.uint8)); p.alpha_composite(ink(SHEET, SH, 3, lambda d: dashes_small(d, int(off))))
        a = tex[..., 3:]; tex = arr(p); tex[..., 3:] = np.minimum(tex[..., 3:], a); ty = 0
    y0, x0 = cy - hh // 2 - ty, cx - SHEET // 2
    ys, ye, xs, xe = max(0, y0), min(h, y0 + tex.shape[0]), max(0, x0), min(w, x0 + SHEET)
    im[ys:ye, xs:xe] = tex[ys - y0:ye - y0, xs - x0:xe - x0]
    xx = np.arange(w) + .5 - cx; im[:, np.abs(xx) > X] = 0
    r0, r1 = 13 - 4 * s, 21 - 7 * s; R = np.sqrt(r0 ** 2 + (r1 ** 2 - r0 ** 2) * f["frac"]) * U
    d = X - R - np.abs(xx)                                          # odległość od wałka: podgięcie i cień
    im[..., :3] *= (1 - .42 * np.exp(-np.clip(d, 0, None) / 9) - .16 * np.exp(-np.clip(d, 0, None) / 34))[None, :, None]
    im[..., :3] *= (1 - .16 * np.exp(-np.clip(d - 4, 0, None) / 12) * (xx < 0))[None, :, None]
    im = np.repeat(np.repeat(im, K, 0), K, 1); H, W = mat.shape; rgb, al = im[..., :3], im[..., 3] / 255
    # --- wałek: ten sam papier, strona bez nadruku, owinięty wokół osi
    px = (np.arange(W) + .5) / K - cx
    for sd in (-1, 1):
        e = np.clip((px - sd * X) / R, -1, 1); m = (mat == 2) & (np.sign(px) == sd)[None, :]
        u = np.arcsin(e) * R - (sd * X - sd * 392) + 200 * sd; off = f.get("off", 0); b = A["blank"]; col = 0
        yy = (np.arange(H) / K).astype(int) % b.shape[0]
        for o, k in ((off, 1 - off / PITCH), (off - PITCH, off / PITCH)):
            col = col + b[yy][:, ((u + o) % b.shape[1]).astype(int), :3] * k
        sh = np.clip(1.10 - .62 * np.clip(e + .30, 0, 1.3) ** 1.5 - .75 * np.clip(-e - .52, 0, 1) ** 1.2, .2, 1.05)
        seam = np.abs(((u + (off if n[0] == "s" else 0)) % (2 * np.pi * R)) - 20) < .7                      # krawędź zwoju
        col = col * (sh * np.where(seam, .72, 1))[None, :, None]; rgb[m] = col[m] * (.97, .94, .93); al[m] = 1
    # cień obręczy na papierze zwoju
    met = np.isin(mat, [3, 4, 8]); c2 = np.zeros_like(met); c2[4 * K:] = met[:-4 * K]
    m = c2 & (mat == 2); rgb[m] *= .72
    # --- metal, lak
    g = lo.fbm(W, H, 40, 5) - .5; g2 = np.random.default_rng(3).normal(0, .02, (H, W))
    for i, name in enumerate(MATS[2:], 3):
        m = mat == i
        if m.any(): rgb[m] = ramp(name, np.clip(lit, 0, 1) ** (1.0 if "wax" in name else 1.15) + (g * .28 + g2) * (s == 0))[m]; al[m] = 1
    key = np.where(mat > 0, mat * 256 + part, 0).astype(np.float32); k3 = np.ones((3, 3), np.uint8)
    ln = (cv2.dilate(key, k3) != cv2.erode(key, k3)) & (mat > 0)
    rgb[ln] = rgb[ln] * .3 + C("void-deep") * .7
    if f["wax"] == 1:                                               # godło: rogata czaszka wyciśnięta w laku
        q = A["seal"]; sh_, sw = q.shape; y, x = H // 2 + int(64.2 * U * K) - sh_ // 2, W // 2 - sw // 2
        for dy, col, k in ((2, "alarm+flesh", .55), (0, "scab-deep", .9)):
            v = rgb[y + dy:y + dy + sh_, x + dy:x + dy + sw]; a = (q * k)[..., None]; v[:] = v * (1 - a) + C(col) * a
    ring = cv2.dilate((mat > 0).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0; ring &= mat == 0
    rgb[ring] = C("void-deep"); al[ring] = 1
    pre = np.dstack([rgb * al[..., None], al * 255]).reshape(h, K, w, K, 4).mean((1, 3))
    a = pre[..., 3:] / 255; out = np.where(a > 0, pre[..., :3] / np.maximum(a, 1e-4), 0)
    return Image.fromarray(np.dstack([out, pre[..., 3]]).clip(0, 255).round().astype(np.uint8), "RGBA")


# ------------------------------------------------------------------ znaki fal: jeden rysunek na rodzaj (płótno 1000×1000)
curve = sg.curve
def both(a, pts, v=255):
    for k in (-1, 1): a.poly([(700 + k * x * .68, y * .68 + 10) for x, y in pts], v)
def wave():  # zwykła fala: diabelskie widły
    a = sg.Art()
    a.poly([(700 + x * .68, y * .68 + 10) for x, y in [(-62, 330), (-62, 210), (-118, 210), (0, 10), (118, 210), (62, 210), (62, 330)]])
    both(a, [(0, 560), (0, 430), (180, 430), (232, 380), (232, 250), (168, 250), (296, 30), (424, 250), (360, 250), (360, 430), (252, 560)])
    both(a, [(0, 300), (62, 300), (62, 960), (0, 960)]); both(a, [(0, 690), (150, 690), (150, 780), (0, 780)])
    return a
def head(a, top=250):
    side = curve((0, top), (170, top - 6), (262, top + 90), (262, top + 240)) + [(236, top + 330), (270, top + 400), (232, top + 480), (166, top + 500), (166, top + 640), (0, top + 640)]
    both(a, side)
    both(a, [(48, top + 320), (70, top + 210), (222, top + 150), (228, top + 290), (180, top + 360), (92, top + 372)], 0)
    both(a, [(0, top + 400), (44, top + 482), (0, top + 482)], 0)
    for x in (32, 100): both(a, [(x, top + 548), (x + 32, top + 548), (x + 32, top + 660), (x, top + 660)], 0)
def mini():  # mini-boss: czaszka z byczymi rogami w górę
    a = sg.Art()
    both(a, curve((190, 330), (350, 330), (400, 190), (330, 20)) + curve((330, 20), (560, 200), (560, 520), (250, 520)))
    head(a, 270); return a
def boss():  # boss: korona i baranie rogi zawinięte w dół
    a = sg.Art()
    out = curve((200, 330), (430, 230), (590, 400), (560, 640), (420, 790), (300, 700)); inn = curve((300, 700), (430, 680), (450, 560), (400, 470), (320, 440), (230, 500))
    both(a, out + inn); head(a, 330)
    both(a, [(0, 330), (290, 330), (290, 250), (0, 250)], 0)
    both(a, [(0, 296), (262, 296), (262, 232), (0, 232)])
    both(a, [(0, 204), (262, 204), (330, 0), (196, 110), (120, 100), (0, -14)]); both(a, [(0, 204), (0, -14), (110, 130), (110, 204)])
    return a


def mark(fn, seed, n=192, pad=6, wear=.55):
    """Odcisk 192×192 (na taśmie 48): biel × ton tuszu – barwę nadaje `modulate`; obok kontur z tej samej maski."""
    im = fn().done(); q = (n - 2 * pad) * us.SS; k = min(q / im.width, q / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    old = us.sign_mask
    def m(W, H, box):
        c = Image.new("L", (W, H), 0); c.paste(im, ((W - im.width) // 2, (H - im.height) // 2)); return np.asarray(c, np.float32) / 255
    us.sign_mask = m; rgb, a = us.imprint(n, n, (pad, pad, n - pad, n - pad), False, seed, (.8, .8, .8), wear); us.sign_mask = old
    v = np.clip(rgb[..., 0] / rgb[..., 0].max() * 1.12, .6, 1)
    full = np.asarray(Image.fromarray((m(n * us.SS, n * us.SS, 0) * 255).astype(np.uint8)).resize((n, n), Image.LANCZOS), np.float32) / 255
    core = cv2.erode(full, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (19, 19))); line = np.clip(full - core, 0, 1) * (.55 + .45 * np.clip(a / np.maximum(full, .01), 0, 1))
    mk = lambda vv, aa: Image.fromarray((np.dstack([vv, vv, vv, np.clip(aa, 0, 1)]) * 255).astype(np.uint8), "RGBA")
    return mk(v, a), mk(np.ones_like(v), line)


def tick():
    a = sg.Art(); a.poly([(400, 330), (490, 270), (590, 420), (850, 60), (960, 130), (610, 620)]); return a


def frame():  # świeża ramka pieczątki wokół pola bieżącej fali
    W, H = 200, 116; old = us.sign_mask; us.sign_mask = lambda w, h, b: np.zeros((h, w), np.float32)
    rgb, a = us.imprint(W * 2, H * 2, (6, 6, W * 2 - 6, H * 2 - 6), True, 77, (.8, .8, .8), .5); us.sign_mask = old
    v = np.clip(rgb[..., 0] / rgb[..., 0].max() * 1.12, .6, 1)
    return Image.fromarray((np.dstack([v, v, v, np.clip(a, 0, 1)]) * 255).astype(np.uint8), "RGBA").resize((W, H), Image.LANCZOS)


if __name__ == "__main__":
    raw = Path(sys.argv[1]); F = json.loads((HERE / "frames.json").read_text())
    sv = lambda i, n: (i.save(OUT / f"banner_doc_{n}.png", optimize=True), print(n, i.size))
    big = lo.torn_ends(doc(SHEET, BH + 8, 173, print_big), 5)
    strip = arr(lo.torn_ends(doc(1200, SH + 10, 211, None, 300), 8, .3))[:SH]
    A = dict(big=arr(big), blank=arr(doc(1200, 300, 171, None)), strip=strip)
    A["blank"][..., 3] = 255
    A["seal"] = np.asarray(mini().done().resize((33 * K, 33 * K), Image.LANCZOS), np.float32) / 255
    I = {n: pack(raw, n, f, A) for n, f in F.items()}
    sv(I["m0"], "big"); sv(I["s0"], "small"); w0 = I["m0"].width; last = Image.new("RGBA", I["m0"].size); last.paste(I["s0"], (70, 128)); I["m11"] = last
    I["e9"], I["o7"] = I["m0"], I["s0"]
    for n, k, c in (("enter", "e", 10), ("morph", "m", 12), ("shift", "s", 6), ("strip_open", "o", 8)):
        w, h = I[k + "0"].size; T = Image.new("RGBA", (w * c, h)); [T.paste(I[f"{k}{i}"], (i * w, 0)) for i in range(c)]; sv(T, n)
    for n, fn, sd in (("wave", wave, 41), ("mini", mini, 47), ("main", boss, 53)):
        a, b = mark(fn, sd); sv(a, f"mark_{n}"); sv(b, f"mark_{n}_line")
    sv(mark(tick, 61, 96, 4)[0], "tick"); sv(frame(), "frame")
    sv(ink(88, 64, 31, lambda d: wf.Form._dashes(d, 2, 2, 85, 61, 9, 6)), "field")
