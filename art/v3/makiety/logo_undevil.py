#!/usr/bin/env python3
"""Makiety logotypu „UNDEVIL INC.” (Grafik, 21.12.2026) – 5 wersji, tylko obraz (w grze nic się nie zmienia).

  L1 – gotyk Grenze Gotisch Black „DEVIL”, czerwona pieczątka „UN” przybita z lewej, „INC.” jak stempel firmowy (Silkscreen)
  L2 – szyld: kuta żelazna tablica na łańcuchach (Pirata One), dwa bordowe sztandary z krzyżem, tabliczka „INC.” z nitami
  L3 – pieczęć lakowa (otok „UNDEVIL INC. · EST. MDCLXVI”, w środku rogi pod znakiem zakazu) + napis frakturą
  L4 – pikselowy logotyp UI (Silkscreen ×10, twardy cień) ze znakiem: rogata czaszka przekreślona
  L5 – New Rocker: „D” z odpiłowanymi rogami, ogon diabła z „L” przechodzi pod „INC” i kończy się kropką

Dla każdej: logo solo 1600×900, wstawka w menu 1920×1080, ikona 256 i 64, wersja jednokolorowa; arkusz zbiorczy.
Kolory: 21 tokenów z assets/palette/tokens.json (logo to ilustracja – przejścia między tokenami dozwolone).
Tło menu: klatka 0 pętli `menu_graveyard_loop` + tabliczki przycisków wycięte ze zrzutu gry (menu_przed.png).
Moduł jest też biblioteką dla pieczatka_undevil.py.

Uruchom: python3 art/v3/makiety/logo_undevil.py <katalog_wyjścia>   (w katalogu musi leżeć menu_przed.png)
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
FP = os.path.join(ROOT, "art/v3/src/fonty_proba")
F_GRENZE = os.path.join(FP, "GrenzeGotisch[wght].ttf")
F_PIRATA = os.path.join(FP, "PirataOne-Regular.ttf")
F_ROCKER = os.path.join(FP, "NewRocker-Regular.ttf")
F_FRAKTUR = os.path.join(FP, "UnifrakturCook-Bold.ttf")
F_SERIF = "/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf"
F_STAMP = os.path.join(FP, "BlackOpsOne-Regular.ttf")
F_SILK = os.path.join(ROOT, "assets/fonts/BTSilkscreenPL.ttf")
SS = 2  # nadpróbkowanie (antyaliasing)

_tok = json.load(open(os.path.join(ROOT, "assets/palette/tokens.json")))["color"]["tokens"]
PAL = {}
for t in _tok:
    v = t["value"]
    if v.startswith("#"):
        PAL[t["name"]] = np.array([int(v[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0


def C(name):
    return PAL[name]


def mix(a, b, t):
    return C(a) * (1 - t) + C(b) * t


# =================================================================== maski i warstwy
class Canvas:
    """Warstwa RGBA (premultiplied) w rozdzielczości SS."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.W, self.H = w * SS, h * SS
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)

    def paint(self, mask, color, opacity=1.0):
        m = np.clip(mask * opacity, 0, 1)
        col = color if (isinstance(color, np.ndarray) and color.ndim == 3) else np.asarray(color, np.float32)
        self.rgb = col * m[..., None] + self.rgb * (1 - m[..., None])
        self.a = m + self.a * (1 - m)

    def add_light(self, mask, color, amount=1.0):
        """Przejście koloru tylko tam, gdzie już coś jest (bez zmiany alfy)."""
        m = np.clip(mask * amount, 0, 1)[..., None]
        col = np.asarray(color, np.float32)
        self.rgb = self.rgb * (1 - m) + col * m * self.a[..., None]

    def zeros(self):
        return np.zeros((self.H, self.W), np.float32)

    def image(self):
        rgb = cv2.resize(self.rgb, (self.w, self.h), interpolation=cv2.INTER_AREA)
        a = cv2.resize(self.a, (self.w, self.h), interpolation=cv2.INTER_AREA)
        out = np.zeros((self.h, self.w, 4), np.float32)
        out[..., :3] = np.where(a[..., None] > 1e-4, rgb / np.maximum(a[..., None], 1e-4), 0)
        out[..., 3] = a
        return Image.fromarray(np.clip(out * 255 + 0.5, 0, 255).astype(np.uint8), "RGBA")


def font(path, size, wght=None):
    f = ImageFont.truetype(path, max(1, int(round(size))))
    if wght:
        f.set_variation_by_axes([wght])
    return f


def text_small(txt, path, size, wght=None, tracking=0.0, kern=None):
    """Maska tekstu (SS) przycięta do treści + pudełka znaków (x0, y0, x1, y1) w tej masce."""
    f = font(path, size * SS, wght)
    asc, desc = f.getmetrics()
    xs, x = [], 0.0
    for i, ch in enumerate(txt):
        xs.append(x)
        x += f.getlength(ch) + tracking * SS
        if kern and i + 1 < len(txt):
            x += kern.get(txt[i:i + 2], 0) * SS
    pad = int(size * SS * 0.6)
    im = Image.new("L", (int(x) + pad * 2, asc + desc + pad * 2))
    d = ImageDraw.Draw(im)
    boxes = []
    for ch, x0 in zip(txt, xs):
        d.text((pad + x0, pad + asc), ch, font=f, fill=255, anchor="ls")
        boxes.append(d.textbbox((pad + x0, pad + asc), ch, font=f, anchor="ls"))
    bb = im.getbbox()
    im = im.crop(bb)
    boxes = [(b[0] - bb[0], b[1] - bb[1], b[2] - bb[0], b[3] - bb[1]) for b in boxes]
    return np.asarray(im, np.float32) / 255.0, boxes


def place(cv, small, cx, cy, angle=0.0):
    """Wkleja małą maskę na płótno (środek w px 1x); zwraca pełną maskę i lewy-górny róg (SS)."""
    im = Image.fromarray((np.clip(small, 0, 1) * 255).astype(np.uint8), "L")
    if angle:
        im = im.rotate(angle, resample=Image.BICUBIC, expand=True)
    a = np.asarray(im, np.float32) / 255.0
    h, w = a.shape
    x0 = int(round(cx * SS - w / 2))
    y0 = int(round(cy * SS - h / 2))
    full = cv.zeros()
    sx0, sy0 = max(0, -x0), max(0, -y0)
    dx0, dy0 = max(0, x0), max(0, y0)
    dx1, dy1 = min(cv.W, x0 + w), min(cv.H, y0 + h)
    if dx1 > dx0 and dy1 > dy0:
        full[dy0:dy1, dx0:dx1] = a[sy0:sy0 + dy1 - dy0, sx0:sx0 + dx1 - dx0]
    return full, (x0, y0)


def grow(mask, r):
    if r <= 0:
        return mask
    b = (mask > 0.5).astype(np.uint8)
    dt = cv2.distanceTransform(1 - b, cv2.DIST_L2, 5)
    return np.maximum(mask, np.clip(r * SS + 0.5 - dt, 0, 1))


def shrink(mask, r):
    return 1 - grow(1 - mask, r)


def shift(mask, dx, dy):
    dx, dy = int(round(dx * SS)), int(round(dy * SS))
    out = np.zeros_like(mask)
    h, w = mask.shape[:2]
    out[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = \
        mask[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
    return out


def extrude(mask, dx, dy):
    n = int(max(abs(dx), abs(dy)) * SS)
    out = mask.copy()
    for i in range(1, n + 1):
        out = np.maximum(out, shift(mask, dx * i / n, dy * i / n))
    return out


def blur(mask, sigma):
    if sigma <= 0:
        return mask
    return cv2.GaussianBlur(mask, (0, 0), sigma * SS)


def bevel(mask, size, k=1.0):
    """Światło z lewej-góry: (jasne, ciemne) w obrębie maski."""
    h = blur(mask, size)
    gy, gx = np.gradient(h)
    s = (gx + gy) / math.sqrt(2) * size * SS * 2.2 * k
    return np.clip(s, 0, 1) * mask, np.clip(-s, 0, 1) * mask


def noise(h, w, cell, seed, octaves=4):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = max(2, cell / (2 ** o))
        g = rng.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32)
        big = cv2.resize(g, (int(g.shape[1] * c), int(g.shape[0] * c)), interpolation=cv2.INTER_CUBIC)
        out += big[:h, :w] * amp
        tot += amp
        amp *= 0.5
    return out / tot


def vgrad(cv, y0, y1, stops):
    """Gradient pionowy (y w px 1x) przez listę (t, token)."""
    ys = (np.arange(cv.H, dtype=np.float32) / SS - y0) / max(1e-3, (y1 - y0))
    ys = np.clip(ys, 0, 1)
    col = np.zeros((cv.H, 3), np.float32)
    for (t0, c0), (t1, c1) in zip(stops[:-1], stops[1:]):
        m = (ys >= t0) & (ys <= t1)
        tt = ((ys - t0) / max(1e-6, t1 - t0))[m][:, None]
        col[m] = C(c0) * (1 - tt) + C(c1) * tt
    return np.broadcast_to(col[:, None, :], (cv.H, cv.W, 3)).copy()


def bbox_y(mask):
    ys = np.where(mask.max(1) > 0.5)[0]
    xs = np.where(mask.max(0) > 0.5)[0]
    return xs[0] / SS, ys[0] / SS, xs[-1] / SS, ys[-1] / SS


def drips(cv, mask, seed, count, lmin, lmax, wmin, wmax, xr=None):
    """Zacieki spod dolnych krawędzi maski."""
    rng = np.random.default_rng(seed)
    b = mask > 0.5
    below = np.zeros_like(b)
    below[:-1] = b[1:]
    edge = b & ~below
    ys, xs = np.nonzero(edge)
    if xr:
        keep = (xs >= xr[0] * SS) & (xs <= xr[1] * SS)
        ys, xs = ys[keep], xs[keep]
    if len(xs) == 0:
        return cv.zeros()
    im = Image.new("L", (cv.W, cv.H))
    d = ImageDraw.Draw(im)
    used = []
    for _ in range(count * 8):
        if len(used) >= count:
            break
        i = rng.integers(len(xs))
        x, y = xs[i], ys[i]
        if any(abs(x - u) < 30 * SS for u in used):
            continue
        used.append(x)
        L = rng.uniform(lmin, lmax) * SS
        w = rng.uniform(wmin, wmax) * SS
        d.polygon([(x - w * 0.9, y - 6 * SS), (x + w * 0.9, y - 6 * SS), (x + w * 0.45, y + L), (x - w * 0.45, y + L)], fill=255)
        r = w * 0.85
        d.ellipse([x - r, y + L - r * 0.8, x + r, y + L + r * 1.2], fill=255)
        d.ellipse([x - w * 1.6, y - 8 * SS, x + w * 1.6, y + w * 1.2], fill=255)
    return blur(np.asarray(im, np.float32) / 255.0, 0.6)


def lettering(cv, m, top, bot, face=("bone", "bone-shade", "flesh"), inner=("blood", 3), outer=("ink", 6),
              ext=("scab-deep", 9, 12), bev=6, grime=0.0, seed=1, glow=None):
    """Styl napisów: poświata → wytłoczka → obrys → obwódka → lico z gradientem, fazą i brudem."""
    o = grow(m, inner[1])
    oo = grow(o, outer[1])
    if glow:
        g = blur(grow(m, 10), glow[1])
        cv.paint(g, C(glow[0]), glow[2])
    if ext:
        e = extrude(oo, ext[1], ext[2])
        cv.paint(grow(e, 2), C("ink"))
        cv.paint(e, C(ext[0]))
        hi, lo = bevel(e, 3)
        cv.add_light(lo, C("ink"), 0.4)
    cv.paint(oo, C(outer[0]))
    cv.paint(o, C(inner[0]))
    cv.paint(m, vgrad(cv, top, bot, [(0, face[0]), (0.55, face[1]), (1, face[2])]))
    hi, lo = bevel(m, bev)
    cv.add_light(hi, C("bone"), 0.9)
    cv.add_light(lo, C("flesh-dark"), 0.85)
    if grime:
        n = noise(cv.H, cv.W, 18 * SS, seed)
        cv.add_light(np.clip((n - 0.55) * 4, 0, 1) * m, C("flesh-dark"), grime)
    return oo


def content_bb(im, pad=8):
    bb = im.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox()
    return (max(0, bb[0] - pad), max(0, bb[1] - pad), min(im.width, bb[2] + pad), min(im.height, bb[3] + pad))


# =================================================================== kształty pomocnicze
def poly_mask(cv, pts):
    im = Image.new("L", (cv.W, cv.H))
    ImageDraw.Draw(im).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    return np.asarray(im, np.float32) / 255.0


def ellipse_mask(cv, cx, cy, rx, ry):
    im = Image.new("L", (cv.W, cv.H))
    ImageDraw.Draw(im).ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=255)
    return np.asarray(im, np.float32) / 255.0


def ring_mask(cv, cx, cy, r_out, r_in):
    return np.clip(ellipse_mask(cv, cx, cy, r_out, r_out) - ellipse_mask(cv, cx, cy, r_in, r_in), 0, 1)


def bez(p0, p1, p2, p3, n=80):
    p0, p1, p2, p3 = (np.asarray(p, float) for p in (p0, p1, p2, p3))
    t = np.linspace(0, 1, n)[:, None]
    return ((1 - t) ** 3) * p0 + 3 * ((1 - t) ** 2) * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3


def stroke_mask(cv, pts, w0, w1, cap_end=True):
    """Pociągnięcie o zmiennej grubości (px 1x) wzdłuż punktów."""
    im = Image.new("L", (cv.W, cv.H))
    d = ImageDraw.Draw(im)
    n = len(pts)
    left, right = [], []
    for i in range(n):
        a = np.array(pts[max(0, i - 1)])
        b = np.array(pts[min(n - 1, i + 1)])
        t = (b - a) / (np.linalg.norm(b - a) + 1e-6)
        nn = np.array([-t[1], t[0]])
        w = (w0 + (w1 - w0) * i / (n - 1)) / 2
        p = np.array(pts[i])
        left.append(tuple((p + nn * w) * SS))
        right.append(tuple((p - nn * w) * SS))
    d.polygon(left + right[::-1], fill=255)
    for i, w in ((0, w0), (n - 1, w1)):
        if i == 0 or cap_end:
            p = np.array(pts[i]) * SS
            r = w / 2 * SS
            d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)
    return np.asarray(im, np.float32) / 255.0


def horn_pts(base, tip, bend, n=60):
    b, t, k = np.array(base, float), np.array(tip, float), np.array(bend, float)
    return bez(b, b + (t - b) * 0.33 + k, b + (t - b) * 0.75 + k * 0.6, t, n)


def rivet(cv, cx, cy, r):
    m = ellipse_mask(cv, cx, cy, r, r)
    cv.paint(ellipse_mask(cv, cx + 1.5, cy + 2.5, r + 1.5, r + 1.5), C("ink"), 0.85)
    cv.paint(m, C("panel"))
    cv.paint(blur(ellipse_mask(cv, cx - r * 0.35, cy - r * 0.35, r * 0.55, r * 0.5), r * 0.2) * m, C("ash-light"))
    cv.paint(blur(ellipse_mask(cv, cx - r * 0.4, cy - r * 0.45, r * 0.22, r * 0.18), r * 0.1) * m, C("bone-shade"), 0.8)
    hi, lo = bevel(m, r * 0.4)
    cv.add_light(lo, C("void-deep"), 0.9)


def chain(cv, p0, p1, link=30, thick=7):
    """Łańcuch: na przemian ogniwo płasko i bokiem."""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    L = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / L
    ang = math.degrees(math.atan2(d[1], d[0]))
    n = int(L / (link * 0.72))
    allm = cv.zeros()
    for i in range(n + 1):
        c = p0 + d * (i * link * 0.72)
        z = np.zeros((cv.H, cv.W), np.uint8)
        if i % 2 == 0:
            q = cv2.ellipse(z, (int(c[0] * SS), int(c[1] * SS)), (int(link * 0.62 * SS), int(link * 0.36 * SS)),
                            ang, 0, 360, 255, int(thick * SS))
        else:
            q = cv2.ellipse(z, (int(c[0] * SS), int(c[1] * SS)), (int(link * 0.6 * SS), int(thick * 0.55 * SS)),
                            ang, 0, 360, 255, -1)
        m = blur(q.astype(np.float32) / 255.0, 0.5)
        cv.paint(blur(shift(m, 2, 3), 1.2), C("ink"), 0.7)
        cv.paint(grow(m, 1.2), C("void"))
        cv.paint(m, C("panel"))
        hi, lo = bevel(m, 2.5, 1.3)
        cv.add_light(hi, C("ash-light"), 1.0)
        cv.add_light(lo, C("void-deep"), 0.8)
        allm = np.maximum(allm, m)
    return allm


# =================================================================== tła
def solo_bg(w=1600, h=900, seed=3):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    r = np.sqrt(((xx - w / 2) / (w * 0.62)) ** 2 + ((yy - h * 0.45) / (h * 0.7)) ** 2)
    t = np.clip(r, 0, 1)[..., None] ** 1.4
    img = C("void-2") * (1 - t) + C("void-deep") * t
    n = noise(h, w, 60, seed)[..., None]
    img = img * (0.94 + 0.1 * n)
    g = np.exp(-(((xx - w / 2) / (w * 0.32)) ** 2 + ((yy - h * 0.42) / (h * 0.3)) ** 2))[..., None]
    img = img * (1 - 0.06 * g) + C("bone") * 0.06 * g
    return Image.fromarray(np.clip(img * 255, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def menu_bg(btn_dy=0):
    strip = Image.open(os.path.join(ROOT, "assets/anim/menu_graveyard/menu_graveyard_loop.png")).convert("RGBA")
    fr = strip.crop((0, 0, 1106, 618))
    k = max(1920 / 1106, 1080 / 618)
    W, H = round(1106 * k), round(618 * k)
    fr = fr.resize((W, H), Image.NEAREST)
    bg = Image.new("RGBA", (1920, 1080), tuple(int(v * 255) for v in C("void")) + (255,))
    bg.alpha_composite(fr, ((1920 - W) // 2, (1080 - H) // 2))
    shot = Image.open(os.path.join(OUT, "menu_przed.png")).convert("RGBA")
    btn = shot.crop((672, 378, 1248, 744))
    bg.alpha_composite(btn, (672, 378 + btn_dy))
    return bg


def fit(im, maxw, maxh):
    k = min(maxw / im.width, maxh / im.height)
    return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)


def shadowed(im, blur_r=18, alpha=0.75):
    """Ciemna aura pod logo (czytelność na każdym tle)."""
    a = np.asarray(im.getchannel("A"), np.float32) / 255.0
    pad = blur_r * 3
    big = np.zeros((a.shape[0] + pad * 2, a.shape[1] + pad * 2), np.float32)
    big[pad:-pad, pad:-pad] = a
    big = cv2.GaussianBlur(big, (0, 0), blur_r) * alpha
    sh = np.zeros(big.shape + (4,), np.uint8)
    sh[..., :3] = (C("void-deep") * 255).astype(np.uint8)
    sh[..., 3] = (np.clip(big, 0, 1) * 255).astype(np.uint8)
    out = Image.fromarray(sh, "RGBA")
    out.alpha_composite(im, (pad, pad))
    return out


def compose(bg, logo, cx, cy):
    bg = bg.copy()
    bg.alpha_composite(logo, (int(cx - logo.width / 2), int(cy - logo.height / 2)))
    return bg


# =================================================================== L1 – gotyk + pieczątka UN
KERN_DEVIL = {"DE": -6, "EV": -10, "VI": -6, "IL": -4}


def worn(cv, seed, coarse=26, fine=4, thr=0.33):
    n1 = noise(cv.H, cv.W, coarse * SS, seed, 3)
    n2 = noise(cv.H, cv.W, fine * SS, seed + 1, 2)
    return np.clip((n1 * 0.6 + n2 * 0.4 - thr) * 6, 0, 1), n1, n2


def un_stamp(cv, cx, cy, size, angle, seed, mono=None):
    """Czerwona pieczątka „UN” w podwójnej ramce, starty tusz."""
    t, _ = text_small("UN", F_STAMP, size, tracking=size * 0.04)
    h, w = t.shape
    pw, ph = int(size * 0.3 * SS), int(size * 0.22 * SS)
    lw = int(size * 0.075 * SS)
    gap = int(size * 0.05 * SS)
    box = np.zeros((h + ph * 2, w + pw * 2), np.float32)
    box[ph:ph + h, pw:pw + w] = t
    H, W = box.shape
    box[:lw], box[-lw:], box[:, :lw], box[:, -lw:] = 1, 1, 1, 1
    i0, i1 = lw + gap, lw + gap + max(2, lw // 3)
    box[i0:i1, i0:W - i0] = 1
    box[H - i1:H - i0, i0:W - i0] = 1
    box[i0:H - i0, i0:i1] = 1
    box[i0:H - i0, W - i1:W - i0] = 1
    m, _ = place(cv, box, cx, cy, angle)
    wear, n1, n2 = worn(cv, seed)
    ink = m * wear
    cv.paint(blur(grow(m, 3), 3), C("void-deep"), 0.55)
    col = np.where((n2 > 0.5)[..., None], C("alarm") * 0.55 + C("blood") * 0.45, C("blood") * 0.8 + C("alarm") * 0.2)
    cv.paint(ink, col, 0.97)
    cv.add_light(np.clip((n1 - 0.62) * 5, 0, 1) * ink, C("scab"), 0.6)
    if mono is not None:
        mono[:] = np.maximum(mono, ink)
    return m


def L1(seed=11):
    cv = Canvas(1500, 640)
    mono = cv.zeros()
    t, boxes = text_small("Devil", F_GRENZE, 430, 900, tracking=6, kern={"De": -8, "ev": -2, "vi": 0, "il": 0})
    m, (x0, y0) = place(cv, t, 900, 280)
    l, top, r, bot = bbox_y(m)
    lettering(cv, m, top, bot, inner=("blood", 4), outer=("ink", 7), ext=("scab-deep", 8, 13), bev=7, grime=0.35,
              seed=seed, glow=("blood", 26, 0.32))
    dr = drips(cv, grow(m, 4), seed, 6, 22, 70, 7, 12, xr=(l + 40, r - 20))
    dr = np.clip(dr - shrink(m, 2), 0, 1)
    cv.paint(np.clip(grow(dr, 3) - m, 0, 1), C("ink"))
    cv.paint(dr, vgrad(cv, bot - 10, bot + 70, [(0, "blood"), (1, "scab")]))
    hi, lo = bevel(dr, 3)
    cv.add_light(hi, C("alarm"), 0.7)
    mono[:] = np.maximum(mono, shrink(m, 1))
    un_stamp(cv, l - 130, top + (bot - top) * 0.52, 190, 9, seed + 5, mono)
    # linia firmowa: EST. MDCLXVI ——— [INC.]
    y = bot + 66
    inc, _ = text_small("INC.", F_SILK, 48, tracking=6)
    ih, iw = inc.shape
    bw, bh = iw + 44 * SS, ih + 30 * SS
    box = np.zeros((bh, bw), np.float32)
    lw = 5 * SS
    box[:lw], box[-lw:], box[:, :lw], box[:, -lw:] = 1, 1, 1, 1
    box[15 * SS:15 * SS + ih, 22 * SS:22 * SS + iw] = inc
    bm, _ = place(cv, box, r - bw / SS / 2 + 10, y, -2.5)
    wear = np.clip((noise(cv.H, cv.W, 10 * SS, seed + 9, 3) - 0.16) * 8, 0, 1)
    cv.paint(blur(grow(bm, 4), 2), C("void-deep"), 0.6)
    cv.paint(bm * wear, C("bone-shade"))
    mono[:] = np.maximum(mono, bm * wear)
    est, _ = text_small("EST. MDCLXVI", F_SILK, 24, tracking=4)
    ex = l - 250
    em, _ = place(cv, est, ex + est.shape[1] / SS / 2, y)
    cv.paint(grow(em, 2), C("ink"))
    cv.paint(em, C("flesh"))
    mono[:] = np.maximum(mono, em)
    ex0 = ex + est.shape[1] / SS + 26
    ex1 = r - bw / SS - 4
    rule = poly_mask(cv, [(ex0, y - 3), (ex1, y - 3), (ex1, y + 3), (ex0, y + 3)])
    cv.paint(grow(rule, 2), C("ink"))
    cv.paint(rule, C("flesh-dark"))
    mono[:] = np.maximum(mono, rule)
    return cv, mono


def I1(seed=11):
    cv = Canvas(256, 256)
    mono = cv.zeros()
    t, _ = text_small("D", F_GRENZE, 250, 900)
    m, _ = place(cv, t, 146, 110)
    l, top, r, bot = bbox_y(m)
    lettering(cv, m, top, bot, inner=("blood", 3), outer=("ink", 5), ext=("scab-deep", 5, 8), bev=5, grime=0.3, seed=seed)
    mono[:] = np.maximum(mono, shrink(m, 1))
    un_stamp(cv, 88, 182, 88, 9, seed + 5, mono)
    return cv, mono


# =================================================================== L2 – żelazny szyld
def banner(cv, x0, x1, y0, y1, seed, mono=None):
    """Bordowy sztandar z krzyżem, jaskółczy ogon, fałdy pionowe."""
    w = x1 - x0
    notch = w * 0.42
    m = poly_mask(cv, [(x0, y0), (x1, y0), (x1, y1), (x0 + w / 2, y1 - notch), (x0, y1)])
    n = noise(cv.H, cv.W, 9 * SS, seed, 3)
    yy = np.arange(cv.H, dtype=np.float32)[:, None] / SS
    m = m * np.clip((n - 0.18) * 8 + (1 - np.clip((yy - (y1 - notch - 30)) / 60, 0, 1)) * 3, 0, 1)
    xx = np.arange(cv.W, dtype=np.float32) / SS
    fold = (np.sin((xx - x0) / w * math.pi * 3.0 + 0.6) * 0.5 + 0.5)[None, :]
    col = mix("scab", "blood", 0.15) * (1 - fold[..., None]) + mix("blood", "scab", 0.3) * fold[..., None]
    col = np.broadcast_to(col, (cv.H, cv.W, 3))
    cv.paint(blur(shift(m, 8, 10), 5), C("void-deep"), 0.7)
    cv.paint(grow(m, 3), C("ink"))
    cv.paint(m, col)
    shade = np.clip(1 - fold, 0, 1) * 0.55
    cv.add_light(m * shade, C("scab-deep"), 1.0)
    cx = x0 + w / 2
    cy = y0 + (y1 - y0) * 0.42
    a, b = w * 0.1, (y1 - y0) * 0.22
    cr = np.maximum(poly_mask(cv, [(cx - a / 2, cy - b), (cx + a / 2, cy - b), (cx + a / 2, cy + b * 1.25), (cx - a / 2, cy + b * 1.25)]),
                    poly_mask(cv, [(cx - b * 0.62, cy - b * 0.42), (cx + b * 0.62, cy - b * 0.42),
                                   (cx + b * 0.62, cy - b * 0.42 + a), (cx - b * 0.62, cy - b * 0.42 + a)]))
    cr = cr * m
    cv.paint(cr, C("bone-shade"), 0.9)
    cv.add_light(cr * shade, C("flesh-dark"), 1.0)
    cv.paint(poly_mask(cv, [(x0, y0), (x1, y0), (x1, y0 + 14), (x0, y0 + 14)]), C("scab-dark"))
    if mono is not None:
        mono[:] = np.maximum(mono, np.clip(m - grow(cr, 3), 0, 1))
    return m


def iron_plate(cv, pts, seed, bev=12):
    m = poly_mask(cv, pts)
    n = noise(cv.H, cv.W, 40 * SS, seed, 5)
    n2 = noise(cv.H, cv.W, 6 * SS, seed + 3, 2)
    base = mix("void-2", "panel", 0.75)
    col = base[None, None, :] * (0.82 + 0.3 * n[..., None]) + (n2[..., None] - 0.5) * 0.05
    cv.paint(blur(shift(m, 12, 16), 8), C("void-deep"), 0.85)
    cv.paint(grow(m, 4), C("ink"))
    cv.paint(m, col)
    hi, lo = bevel(m, bev, 1.4)
    cv.add_light(hi, C("ash-light"), 1.0)
    cv.add_light(lo, C("void-deep"), 1.0)
    cv.add_light(np.clip((n - 0.62) * 3, 0, 1) * m, C("scab"), 0.45)
    return m


def octa(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def L2(seed=21):
    cv = Canvas(1600, 900)
    mono = cv.zeros()
    X0, X1, Y0, Y1 = 170, 1430, 250, 560
    banner(cv, 210, 360, 470, 800, seed, mono)
    banner(cv, 1240, 1390, 470, 800, seed + 1, mono)
    chm = np.maximum(chain(cv, (250, -20), (330, Y0 + 6)), chain(cv, (1350, -20), (1270, Y0 + 6)))
    mono[:] = np.maximum(mono, chm)
    c = 40
    pm = iron_plate(cv, octa(X0, Y0, X1, Y1, c), seed)
    ins = 30
    im_ = poly_mask(cv, octa(X0 + ins, Y0 + ins, X1 - ins, Y1 - ins, c - 12))
    groove = np.clip(grow(im_, 3) - im_, 0, 1)
    cv.paint(groove, C("void-deep"), 0.9)
    cv.paint(np.clip(shift(groove, 2, 2) - groove, 0, 1), C("ash-light"), 0.7)
    mono[:] = np.maximum(mono, np.clip(pm - grow(groove, 2), 0, 1))
    rv = [(X0 + 15, Y0 + c + 12), (X1 - 15, Y0 + c + 12), (X0 + 15, Y1 - c - 12), (X1 - 15, Y1 - c - 12)]
    rv += [(x, Y0 + 15) for x in np.linspace(X0 + 120, X1 - 120, 7)] + [(x, Y1 - 15) for x in np.linspace(X0 + 120, X1 - 120, 7)]
    rmask = cv.zeros()
    for (x, y) in rv:
        rmask = np.maximum(rmask, ellipse_mask(cv, x, y, 9, 9))
    st = drips(cv, rmask, seed + 4, 7, 30, 120, 4, 7) * pm
    cv.paint(st, C("scab"), 0.55)
    for (x, y) in rv:
        rivet(cv, x, y, 9)
    mono[:] = np.clip(mono - grow(rmask, 2) + rmask, 0, 1)
    t, _ = text_small("UNDEVIL", F_SERIF, 200, tracking=26, kern={"EV": -14, "VI": -8})
    m, _ = place(cv, t, (X0 + X1) / 2 + 6, (Y0 + Y1) / 2 + 2)
    l, top, r, bot = bbox_y(m)
    cv.paint(blur(shift(grow(m, 5), 9, 12), 4), C("ink"), 0.75)
    lettering(cv, m, top, bot, inner=("scab", 3), outer=("ink", 5), ext=None, bev=6, grime=0.3, seed=seed)
    mono[:] = np.clip(mono - grow(m, 7), 0, 1)
    mono[:] = np.maximum(mono, m)
    tx0, tx1, ty0, ty1 = 680, 920, 612, 712
    chm = np.maximum(chain(cv, (720, Y1 - 6), (720, ty0 + 8), link=22, thick=5),
                     chain(cv, (880, Y1 - 6), (880, ty0 + 8), link=22, thick=5))
    mono[:] = np.maximum(mono, chm)
    tm = iron_plate(cv, octa(tx0, ty0, tx1, ty1, 14), seed + 7, bev=6)
    for (x, y) in [(tx0 + 16, ty0 + 16), (tx1 - 16, ty0 + 16), (tx0 + 16, ty1 - 16), (tx1 - 16, ty1 - 16)]:
        rivet(cv, x, y, 6)
    inc, _ = text_small("INC.", F_SILK, 48, tracking=6)
    imk, _ = place(cv, inc, (tx0 + tx1) / 2 + 3, (ty0 + ty1) / 2 + 1)
    cv.paint(shift(imk, 3, 3), C("ink"))
    cv.paint(imk, C("bone"))
    mono[:] = np.maximum(mono, np.clip(tm - grow(imk, 4), 0, 1))
    return cv, mono


def I2(seed=21):
    cv = Canvas(256, 256)
    mono = cv.zeros()
    chm = np.maximum(chain(cv, (60, -10), (78, 64), link=20, thick=5), chain(cv, (196, -10), (178, 64), link=20, thick=5))
    mono[:] = np.maximum(mono, chm)
    X0, X1, Y0, Y1 = 28, 228, 60, 236
    pm = iron_plate(cv, octa(X0, Y0, X1, Y1, 22), seed, bev=8)
    for (x, y) in [(X0 + 16, Y0 + 16), (X1 - 16, Y0 + 16), (X0 + 16, Y1 - 16), (X1 - 16, Y1 - 16)]:
        rivet(cv, x, y, 7)
    t, _ = text_small("U", F_SERIF, 170)
    m, _ = place(cv, t, 128, 150)
    l, top, r, bot = bbox_y(m)
    cv.paint(blur(shift(grow(m, 4), 6, 8), 3), C("ink"), 0.75)
    lettering(cv, m, top, bot, inner=("scab", 3), outer=("ink", 4), ext=None, bev=5, grime=0.25, seed=seed)
    mono[:] = np.maximum(mono, np.clip(pm - grow(m, 6), 0, 1))
    mono[:] = np.maximum(mono, m)
    return cv, mono


# =================================================================== L3 – pieczęć lakowa
def ring_text(cv, txt, path, size, wght, cx, cy, R, start_deg=-90, spread=1.0, inward=False):
    """Napis po okręgu, wyśrodkowany na start_deg (zgodnie z ruchem wskazówek; inward=True – od dołu, czytelny)."""
    f = font(path, size * SS, wght)
    widths = [f.getlength(ch) / SS for ch in txt]
    total = sum(widths) * spread
    full = cv.zeros()
    sgn = -1 if inward else 1
    ang = math.radians(start_deg) - sgn * (total / R) / 2
    for ch, w in zip(txt, widths):
        a = ang + sgn * (w * spread / 2) / R
        if ch.strip():
            t, _ = text_small(ch, path, size, wght)
            pad = np.zeros((t.shape[0] + 8, t.shape[1] + 8), np.float32)
            pad[4:-4, 4:-4] = t
            rot = -math.degrees(a) - 90 if not inward else -math.degrees(a) + 90
            m, _ = place(cv, pad, cx + math.cos(a) * R, cy + math.sin(a) * R, rot)
            full = np.maximum(full, m)
        ang += sgn * w * spread / R
    return full


def emblem(cv, cx, cy, r):
    """Rogi (głowa diabła) pod znakiem zakazu: koło + ukośna kreska."""
    m = cv.zeros()
    head = ellipse_mask(cv, cx, cy + r * 0.22, r * 0.34, r * 0.3)
    for sx in (-1, 1):
        pts = horn_pts((cx + sx * r * 0.2, cy + r * 0.05), (cx + sx * r * 0.6, cy - r * 0.6), (sx * r * 0.32, r * 0.05))
        m = np.maximum(m, stroke_mask(cv, [tuple(p) for p in pts], r * 0.22, r * 0.03))
    m = np.maximum(m, head)
    for sx in (-1, 1):
        m = np.clip(m - ellipse_mask(cv, cx + sx * r * 0.13, cy + r * 0.2, r * 0.075, r * 0.06), 0, 1)
    ring = ring_mask(cv, cx, cy, r * 0.86, r * 0.72)
    a = math.radians(45)
    dx, dy = math.cos(a) * r * 0.8, math.sin(a) * r * 0.8
    sl = stroke_mask(cv, [(cx - dx, cy - dy), (cx + dx, cy + dy)], r * 0.14, r * 0.14, True)
    m = np.clip(m - grow(sl, max(1.5, r * 0.04)), 0, 1)
    return np.maximum(np.maximum(m, ring), sl)


def wax_seal(cv, cx, cy, R, seed, txt="UNDEVIL INC. † EST. MDCLXVI † ", txt_size=44, mono=None, center=None,
             font_path=None, wght=800, spread=1.0, start=-90):
    """Pieczęć z wosku (bordo): nieregularny brzeg, wgłębione pole, wypukły otok z napisem i znak w środku."""
    rng = np.random.default_rng(seed)
    th = np.linspace(0, 2 * math.pi, 360, endpoint=False)
    nn = np.zeros_like(th)
    for k, a in ((3, 0.025), (5, 0.02), (9, 0.012), (17, 0.006)):
        nn += a * np.sin(k * th + rng.uniform(0, 6.28))
    rr = R * (1.0 + nn)
    wax = poly_mask(cv, [(cx + math.cos(t) * r, cy + math.sin(t) * r) for t, r in zip(th, rr)])
    for _ in range(5):
        a = rng.uniform(0, 2 * math.pi)
        rb = R * rng.uniform(0.07, 0.13)
        wax = np.maximum(wax, ellipse_mask(cv, cx + math.cos(a) * R * 0.97, cy + math.sin(a) * R * 0.97, rb, rb * 0.9))
    wax = blur(wax, 1.2)
    disc = ellipse_mask(cv, cx, cy, R * 0.84, R * 0.84)
    raised = np.maximum(ring_mask(cv, cx, cy, R * 0.81, R * 0.79), ring_mask(cv, cx, cy, R * 0.555, R * 0.535))
    if txt:
        raised = np.maximum(raised, ring_text(cv, txt, font_path or F_GRENZE, txt_size, wght, cx, cy, R * 0.675, start, spread))
    emb = center if center is not None else emblem(cv, cx, cy + R * 0.02, R * 0.5)
    raised = np.maximum(raised, emb)
    h = blur(wax, R * 0.09) - blur(disc, R * 0.02) * 0.32 + blur(raised, 1.6) * 0.30
    gy, gx = np.gradient(h)
    s = (gx + gy) / math.sqrt(2) * SS * R * 0.05
    lit, dark = np.clip(s, 0, 1), np.clip(-s, 0, 1)
    cv.paint(blur(shift(wax, R * 0.04, R * 0.055), R * 0.035), C("void-deep"), 0.85)
    cv.paint(grow(wax, 2), C("ink"), 0.9)
    base = np.broadcast_to(mix("blood", "scab", 0.35), (cv.H, cv.W, 3)).copy()
    deep = disc * (1 - raised)
    base = base * (1 - deep[..., None] * 0.35) + C("scab-dark") * deep[..., None] * 0.35
    cv.paint(wax, base)
    cv.add_light(lit * wax, C("alarm"), 0.55)
    cv.add_light(np.clip(lit * 2.2 - 1, 0, 1) * wax, C("bone-shade"), 0.55)
    cv.add_light(dark * wax, C("scab-deep"), 0.95)
    cv.add_light(raised * wax, mix("blood", "alarm", 0.35), 0.35)
    n = noise(cv.H, cv.W, 14 * SS, seed + 2, 3)
    cv.add_light(np.clip((n - 0.6) * 3, 0, 1) * wax, C("scab-dark"), 0.35)
    gl = blur(ellipse_mask(cv, cx - R * 0.48, cy - R * 0.55, R * 0.22, R * 0.08), R * 0.04)
    cv.add_light(gl * wax * (1 - disc), C("bone"), 0.35)
    if mono is not None:
        mono[:] = np.maximum(mono, np.clip(wax - np.clip(grow(raised, 2) - raised, 0, 1), 0, 1))
    return wax


def ribbon(cv, p0, p1, w, seed, mono=None):
    p0, p1 = np.array(p0, float), np.array(p1, float)
    d = (p1 - p0) / np.linalg.norm(p1 - p0)
    nrm = np.array([-d[1], d[0]])
    a, b = p0 + nrm * w / 2, p0 - nrm * w / 2
    c, e = p1 - nrm * w / 2, p1 + nrm * w / 2
    notch = p1 - d * w * 0.55
    m = poly_mask(cv, [tuple(a), tuple(e), tuple(notch), tuple(c), tuple(b)])
    yy, xx = np.mgrid[0:cv.H, 0:cv.W].astype(np.float32) / SS
    t = np.clip(((xx - p0[0]) * nrm[0] + (yy - p0[1]) * nrm[1]) / w + 0.5, 0, 1)
    col = C("scab")[None, None] * (1 - t[..., None]) + C("scab-dark")[None, None] * t[..., None]
    cv.paint(blur(shift(m, 6, 9), 5), C("void-deep"), 0.7)
    cv.paint(grow(m, 3), C("ink"))
    cv.paint(m, col)
    cv.add_light(np.clip(m - shrink(m, 5), 0, 1), C("blood"), 0.5)
    if mono is not None:
        mono[:] = np.maximum(mono, m)
    return m


def L3(seed=31):
    cv = Canvas(1720, 700)
    mono = cv.zeros()
    scx, scy, R = 340, 320, 255
    ribbon(cv, (scx - 60, scy + 120), (scx - 190, scy + 345), 92, seed, mono)
    ribbon(cv, (scx + 60, scy + 120), (scx + 170, scy + 350), 92, seed + 1, mono)
    mono[:] = np.clip(mono - grow(ellipse_mask(cv, scx, scy, R * 1.04, R * 1.04), 6), 0, 1)
    wax_seal(cv, scx, scy, R, seed, txt_size=46, mono=mono)
    t, _ = text_small("Undevil", F_FRAKTUR, 300, tracking=2, kern={"Un": -10})
    m, _ = place(cv, t, 1150, 260)
    l, top, r, bot = bbox_y(m)
    lettering(cv, m, top, bot, inner=("blood", 4), outer=("ink", 6), ext=("scab-deep", 6, 10), bev=6, grime=0.25,
              seed=seed, glow=("blood", 22, 0.25))
    mono[:] = np.maximum(mono, shrink(m, 0.5))
    y = bot + 74
    sub, _ = text_small("INCORPORATED", F_GRENZE, 74, 800, tracking=13)
    sm2, _ = place(cv, sub, (l + r) / 2 + 10, y)
    sl, st, sr, sb = bbox_y(sm2)
    cv.paint(grow(sm2, 4), C("ink"))
    cv.paint(sm2, vgrad(cv, st, sb, [(0, "bone-shade"), (1, "flesh")]))
    mono[:] = np.maximum(mono, sm2)
    for x0, x1 in ((l - 30, sl - 24), (sr + 24, r + 40)):
        yc = (st + sb) / 2
        rl = poly_mask(cv, [(x0, yc - 3), (x1, yc - 3), (x1, yc + 3), (x0, yc + 3)])
        cv.paint(grow(rl, 2), C("ink"))
        cv.paint(rl, C("blood"))
        mono[:] = np.maximum(mono, rl)
    return cv, mono


def I3(seed=31):
    cv = Canvas(256, 256)
    sm = cv.zeros()
    wax_seal(cv, 126, 124, 112, seed, txt=None, mono=sm)
    return cv, sm


# =================================================================== L4 – pikselowy
SKULL = [
    "x..............x",
    "xx............xx",
    ".xx..........xx.",
    ".xxx.oooooo.xxx.",
    "..xxoBBBBBBoxx..",
    "...oBBBBBBBBo...",
    "..oBBBBBBBBBBo..",
    "..oBBBBBBBBBBo..",
    "..oBooBBBBooBo..",
    "..oBooBBBBooBo..",
    "..oBBBBooBBBBo..",
    "...oBBBooBBBo...",
    "....oBBBBBBo....",
    "....oBoBBoBo....",
    ".....oooooo.....",
    "................",
]


def _rgb8(name):
    return (C(name) * 255 + 0.5).astype(np.uint8)


def pix_mark(cross=True):
    """Znak 16×16: rogata czaszka przekreślona."""
    g = np.zeros((16, 16, 4), np.uint8)
    cols = {"x": "scab", "o": "ink", "B": "bone"}
    for y, row in enumerate(SKULL):
        for x, ch in enumerate(row):
            if ch in cols:
                g[y, x, :3] = _rgb8(cols[ch])
                g[y, x, 3] = 255
    for y, row in enumerate(SKULL):
        for x, ch in enumerate(row):
            if ch == "B" and ((x + 1 < 16 and row[x + 1] == "o") or (y + 1 < 16 and SKULL[y + 1][x] in "o.")):
                g[y, x, :3] = _rgb8("bone-shade")
    for (x, y) in ((0, 0), (15, 0)):
        g[y, x, :3] = _rgb8("blood")
    if cross:
        for i in range(0, 15):
            for (x, y, c) in ((i, 15 - i, "alarm"), (i + 1, 15 - i, "alarm")):
                g[y, x, :3] = _rgb8(c)
                g[y, x, 3] = 255
            for (x, y) in ((i + 1, 16 - i), (i + 2, 16 - i)):
                if 0 <= x < 16 and 0 <= y < 16 and not (g[y, x, :3] == _rgb8("alarm")).all():
                    g[y, x, :3] = _rgb8("scab")
                    g[y, x, 3] = 255
    return g


def pix_text(txt, size=16, tracking=1):
    f = ImageFont.truetype(F_SILK, size)
    w = int(f.getlength(txt) + tracking * len(txt) + 4)
    im = Image.new("L", (w, size + 4))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    x = 1
    for ch in txt:
        d.text((x, 1), ch, font=f, fill=255)
        x += f.getlength(ch) + tracking
    im = im.crop(im.getbbox())
    return np.asarray(im) > 127


def pix_style(mask, face="bone", shade="bone-shade", sh=("blood", 2), pad=4):
    """Litery pikselowe: lico + dolny piksel ciemniejszy, obrys ink 1, twardy cień."""
    h, w = mask.shape
    H, W = h + pad * 2 + sh[1], w + pad * 2 + sh[1]
    m = np.zeros((H, W), bool)
    m[pad:pad + h, pad:pad + w] = mask

    def dil(a):
        o = a.copy()
        o[1:] |= a[:-1]
        o[:-1] |= a[1:]
        o[:, 1:] |= a[:, :-1]
        o[:, :-1] |= a[:, 1:]
        return o

    shadow = np.zeros_like(m)
    for i in range(1, sh[1] + 1):
        shadow[i:, i:] |= m[:-i, :-i]
    out = np.zeros((H, W, 4), np.uint8)

    def put(msk, c):
        out[msk, :3] = _rgb8(c)
        out[msk, 3] = 255

    put(dil(m | shadow), "ink")
    put(shadow, sh[0])
    put(m, face)
    below = np.zeros_like(m)
    below[:-1] = m[1:]
    put(m & ~below, shade)
    return out, m


def L4():
    K = 10
    word, wm = pix_style(pix_text("UNDEVIL", 16, 1))
    incm = pix_text("INC.", 8, 1)
    mark = pix_mark()
    ih, iw = incm.shape
    tag = np.zeros((ih + 6, iw + 8, 4), np.uint8)
    tag[..., :3] = _rgb8("ink")
    tag[..., 3] = 255
    tag[1:-1, 1:-1, :3] = _rgb8("blood")
    tag[1, 1:-1, :3] = _rgb8("alarm")
    tag[-2, 1:-1, :3] = _rgb8("scab")
    tag[3:3 + ih, 4:4 + iw][incm] = np.append(_rgb8("bone"), 255)
    tagm = np.zeros(tag.shape[:2], bool)
    tagm[1:-1, 1:-1] = True
    tagm[3:3 + ih, 4:4 + iw] &= ~incm
    W = 16 + 3 + word.shape[1]
    H = word.shape[0] + tag.shape[0] - 1
    g = np.zeros((H, W, 4), np.uint8)
    mono = np.zeros((H, W), bool)
    my = (word.shape[0] - 16) // 2 - 1
    s = mark[..., 3] > 0
    g[my:my + 16, 0:16][s] = mark[s]
    mono[my:my + 16, 0:16] |= s & ~((mark[..., :3] == _rgb8("ink")).all(-1))
    wx = 19
    s = word[..., 3] > 0
    g[0:word.shape[0], wx:wx + word.shape[1]][s] = word[s]
    mono[0:word.shape[0], wx:wx + word.shape[1]] |= wm
    ty = word.shape[0] - 1
    tx = W - tag.shape[1] - 2
    s = tag[..., 3] > 0
    g[ty:ty + tag.shape[0], tx:tx + tag.shape[1]][s] = tag[s]
    mono[ty:ty + tag.shape[0], tx:tx + tag.shape[1]] = False
    mono[ty:ty + tag.shape[0], tx:tx + tag.shape[1]] |= tagm
    im = Image.fromarray(g, "RGBA")
    mono_im = Image.fromarray((mono * 255).astype(np.uint8), "L")
    return im, mono_im, K  # skala logiczna ×K


def I4():
    mark = pix_mark()
    mono = (mark[..., 3] > 0) & ~((mark[..., :3] == _rgb8("ink")).all(-1))
    return Image.fromarray(mark, "RGBA"), Image.fromarray((mono * 255).astype(np.uint8), "L")


# =================================================================== L5 – rogi odpiłowane, ogon-kropka
def sawn_horn(cv, base, tip, bend, w0, cut_t, mono=None):
    """Róg ucięty na cut_t długości: trzon scab→blood, płaszczyzna cięcia bone-shade ze słojami."""
    pts = horn_pts(base, tip, bend)
    n = int(len(pts) * cut_t)
    seg = pts[:n]
    w1 = w0 * (1 - cut_t * 0.75)
    m = stroke_mask(cv, [tuple(p) for p in seg], w0, w1, cap_end=False)
    p, q = seg[-1], seg[-2]
    d = (p - q) / np.linalg.norm(p - q)
    ang = math.degrees(math.atan2(d[1], d[0]))
    face = cv2.ellipse(np.zeros((cv.H, cv.W), np.uint8), (int(p[0] * SS), int(p[1] * SS)),
                       (int(w1 * 0.24 * SS), int(w1 * 0.5 * SS)), ang, 0, 360, 255, -1).astype(np.float32) / 255
    face = blur(face, 0.6)
    m = np.maximum(m, face)
    oo = grow(m, max(3, w0 * 0.1))
    cv.paint(extrude(oo, w0 * 0.11, w0 * 0.2), C("scab-deep"))
    cv.paint(oo, C("ink"))
    cv.paint(m, vgrad(cv, p[1] - 10, base[1], [(0, "blood"), (0.6, "scab"), (1, "scab-dark")]))
    hi, lo = bevel(m, w0 * 0.1)
    cv.add_light(hi, C("alarm"), 0.6)
    cv.add_light(lo, C("scab-deep"), 0.9)
    for k in np.linspace(0.12, cut_t - 0.08, 4):
        i = int(len(pts) * k)
        c, c2 = pts[i], pts[i + 1]
        dd = (c2 - c) / np.linalg.norm(c2 - c)
        a2 = math.degrees(math.atan2(dd[1], dd[0]))
        ww = w0 + (w1 - w0) * k / cut_t
        r = cv2.ellipse(np.zeros((cv.H, cv.W), np.uint8), (int(c[0] * SS), int(c[1] * SS)),
                        (int(ww * 0.14 * SS), int(ww * 0.55 * SS)), a2, -90, 90, 255, max(1, int(w0 * 0.04 * SS))).astype(np.float32) / 255
        cv.add_light(r * m, C("scab-deep"), 0.7)
    cv.paint(face, mix("bone-shade", "flesh", 0.3))
    ringf = cv2.ellipse(np.zeros((cv.H, cv.W), np.uint8), (int(p[0] * SS), int(p[1] * SS)),
                        (int(w1 * 0.12 * SS), int(w1 * 0.28 * SS)), ang, 0, 360, 255, max(1, int(w0 * 0.04 * SS)))
    cv.paint(blur(ringf.astype(np.float32) / 255, 0.5), C("flesh-dark"), 0.8)
    if mono is not None:
        mono[:] = np.maximum(mono, np.clip(m - face + shrink(face, max(1.5, w0 * 0.05)), 0, 1))
    return m


def L5(seed=51):
    cv = Canvas(1960, 720)
    mono = cv.zeros()
    t, boxes = text_small("UNDEVIL", F_ROCKER, 330, tracking=2, kern={"UN": -6, "ND": -4, "EV": -10, "VI": -4})
    m, (x0, y0) = place(cv, t, 860, 370)
    l, top, r, bot = bbox_y(m)
    db = boxes[2]
    dx0, dy0, dx1 = (x0 + db[0]) / SS, (y0 + db[1]) / SS, (x0 + db[2]) / SS
    sawn_horn(cv, (dx0 + 72, dy0 + 40), (dx0 - 40, dy0 - 190), (-70, -10), 66, 0.66, mono)
    sawn_horn(cv, (dx1 - 72, dy0 + 44), (dx1 + 50, dy0 - 190), (70, -10), 66, 0.66, mono)
    inc, _ = text_small("INC", F_ROCKER, 150, tracking=4)
    lb = boxes[6]
    lx1, ly1 = (x0 + lb[2]) / SS, (y0 + lb[3]) / SS
    im_, _ = place(cv, inc, r + 150, bot - 56)
    il, it, ir, ibt = bbox_y(im_)
    dot_c = (ir + 34, ibt - 16)
    tail_pts = np.concatenate([
        bez((lx1 - 30, ly1 - 8), (lx1 + 60, ly1 + 34), (il - 40, ibt + 74), (il + 40, ibt + 40), 60),
        bez((il + 40, ibt + 40), (il + 150, ibt + 12), (dot_c[0] - 40, ibt + 54), (dot_c[0] - 6, dot_c[1] + 12), 60)[1:],
    ])
    tail = stroke_mask(cv, [tuple(p) for p in tail_pts], 22, 9)
    dot = ellipse_mask(cv, dot_c[0], dot_c[1], 21, 21)
    tail = np.maximum(tail, dot)
    word = np.maximum(m, im_)
    allm = np.maximum(word, tail)
    lettering(cv, allm, top, bot + 40, inner=("blood", 4), outer=("ink", 7), ext=("scab-deep", 8, 13), bev=7,
              grime=0.25, seed=seed, glow=("blood", 26, 0.3))
    tl = np.clip(tail - word, 0, 1)
    cv.paint(tl, vgrad(cv, ly1 - 10, ibt + 60, [(0, "blood"), (1, "scab")]))
    hi, lo = bevel(tl, 4)
    cv.add_light(hi, C("alarm"), 0.7)
    cv.add_light(lo, C("scab-deep"), 0.8)
    cv.paint(dot, vgrad(cv, dot_c[1] - 21, dot_c[1] + 21, [(0, "alarm"), (0.5, "blood"), (1, "scab")]))
    cv.paint(blur(ellipse_mask(cv, dot_c[0] - 7, dot_c[1] - 8, 6, 5), 1.5), C("bone-shade"), 0.7)
    mono[:] = np.maximum(mono, shrink(allm, 0.5))
    return cv, mono


def I5(seed=51):
    cv = Canvas(256, 256)
    mono = cv.zeros()
    t, _ = text_small("D", F_ROCKER, 220)
    m, _ = place(cv, t, 128, 164)
    l, top, r, bot = bbox_y(m)
    sawn_horn(cv, (l + 20, top + 20), (l - 40, top - 105), (-32, -6), 34, 0.62, mono)
    sawn_horn(cv, (r - 32, top + 22), (r + 30, top - 105), (32, -6), 34, 0.62, mono)
    lettering(cv, m, top, bot, inner=("blood", 3), outer=("ink", 5), ext=("scab-deep", 5, 8), bev=5, grime=0.2, seed=seed)
    mono[:] = np.maximum(mono, shrink(m, 0.5))
    return cv, mono


# =================================================================== wyjście
def mono_from(cv, mono):
    a = cv2.resize(np.clip(mono, 0, 1), (cv.w, cv.h), interpolation=cv2.INTER_AREA)
    return Image.fromarray((a * 255).astype(np.uint8), "L")


def tint(maskim, color, bg=None):
    im = Image.new("RGBA", maskim.size, tuple(int(v) for v in _rgb8(color)) + (0,))
    im.putalpha(maskim)
    if bg:
        b = Image.new("RGBA", maskim.size, tuple(int(v) for v in _rgb8(bg)) + (255,))
        b.alpha_composite(im)
        return b
    return im


def icon_tile(im, size, bgname="void-deep"):
    bg = Image.new("RGBA", (size, size), tuple(int(v) for v in _rgb8(bgname)) + (255,))
    if im.size != (size, size):
        im = im.resize((size, size), Image.LANCZOS)
    bg.alpha_composite(im)
    return bg


def label(img, txt, xy, size=24, color="flesh"):
    ImageDraw.Draw(img).text(xy, txt, font=ImageFont.truetype(F_SILK, size), fill=tuple(int(v) for v in _rgb8(color)))


# menu: (maks. szer., maks. wys., środek x, środek y, przesunięcie tabliczek w dół)
MENU = {
    "L1": (1180, 330, 960, 196, 0),
    "L2": ("top", 0.8, -130, 100),  # łańcuchy wychodzą za górną krawędź
    "L3": (1220, 330, 960, 196, 0),
    "L4": (1100, 300, 960, 196, 0),
    "L5": (1220, 350, 960, 196, 0),
}


def build():
    designs = {}
    for name, fn, ifn in (("L1", L1, I1), ("L2", L2, I2), ("L3", L3, I3), ("L5", L5, I5)):
        cv, mono = fn()
        full = cv.image()
        bb = content_bb(full)
        icv, imono = ifn()
        designs[name] = (full.crop(bb), mono_from(cv, mono).crop(bb), icv.image(), mono_from(icv, imono))
    l4, l4m, K = L4()
    i4, i4m = I4()
    designs["L4"] = (l4, l4m, i4, i4m)
    return designs


def up(im, k, nearest):
    return im.resize((im.width * k, im.height * k), Image.NEAREST) if nearest else im


def main():
    os.makedirs(OUT, exist_ok=True)
    designs = build()
    sheet_items = []
    for name in ("L1", "L2", "L3", "L4", "L5"):
        logo, mono_im, icon, imono = designs[name]
        px = name == "L4"
        if px:  # pikselowy – tylko skale całkowite
            k = 1440 // logo.width
            lg = up(logo, k, True)
            mono_big = up(mono_im, 10, True)
            icon256 = up(icon, 16, True)
            icon64 = up(icon, 4, True)
            imono256 = up(imono, 16, True)
        else:
            lg = fit(logo, 1440, 720)
            mono_big = mono_im
            icon256 = icon
            icon64 = icon.resize((64, 64), Image.LANCZOS)
            imono256 = imono
        compose(solo_bg(), lg, 800, 450).convert("RGB").save(os.path.join(OUT, f"{name}.png"))
        spec = MENU[name]
        if spec[0] == "top":
            _, k, top, dy = spec
            ml = shadowed(logo.resize((int(logo.width * k), int(logo.height * k)), Image.LANCZOS), 22, 0.7)
            men = menu_bg(dy)
            men.alpha_composite(ml, (int(960 - ml.width / 2), int(top - 66)))
        else:
            mw, mh, cx, cy, dy = spec
            ml = up(logo, min(mw // logo.width, mh // logo.height), True) if px else fit(logo, mw, mh)
            ml = shadowed(ml, 22, 0.7)
            men = compose(menu_bg(dy), ml, cx, cy)
        men.convert("RGB").save(os.path.join(OUT, f"{name}_menu.png"))
        tint(mono_big, "bone", "void").convert("RGB").save(os.path.join(OUT, f"{name}_mono.png"))
        icon_tile(icon256, 256).convert("RGB").save(os.path.join(OUT, f"{name}_ikona256.png"))
        icon_tile(icon64, 64).convert("RGB").save(os.path.join(OUT, f"{name}_ikona64.png"))
        sheet_items.append((name, lg, mono_big, icon256, icon64, imono256, men))
    rowh = 360
    sheet = Image.new("RGBA", (2400, 110 + rowh * 5), tuple(int(v) for v in _rgb8("void-deep")) + (255,))
    label(sheet, "UNDEVIL INC. - LOGO, 5 WERSJI (MAKIETA)   pełne | jednokolorowe | ikona 256 / 64 / 32 | menu", (40, 36), 24, "bone")
    desc = {"L1": "L1 GOTYK + STEMPEL UN", "L2": "L2 SZYLD NA ŁAŃCUCHACH", "L3": "L3 PIECZĘĆ LAKOWA",
            "L4": "L4 PIKSELOWY (UI)", "L5": "L5 ODPIŁOWANE ROGI + OGON"}
    for i, (name, lg, mono_big, icon256, icon64, imono256, men) in enumerate(sheet_items):
        y = 100 + i * rowh
        panel = compose(solo_bg(1000, rowh - 20, i + 5), fit(lg, 940, rowh - 80), 500, (rowh - 20) / 2 + 12)
        sheet.alpha_composite(panel, (40, y))
        label(sheet, desc[name], (56, y + 10), 16, "bone-shade")
        sheet.alpha_composite(fit(tint(mono_big, "bone", "void"), 440, 160), (1060, y))
        sheet.alpha_composite(fit(tint(mono_big, "void", "bone-shade"), 440, 160), (1060, y + 175))
        sheet.alpha_composite(icon_tile(icon256, 256), (1520, y + 10))
        sheet.alpha_composite(icon_tile(icon64, 64), (1790, y + 10))
        i32 = icon256.resize((32, 32), Image.NEAREST if name == "L4" else Image.LANCZOS)
        sheet.alpha_composite(icon_tile(i32, 32), (1790, y + 90))
        sheet.alpha_composite(tint(imono256.resize((64, 64), Image.LANCZOS), "bone", "void"), (1790, y + 140))
        sheet.alpha_composite(fit(men, 520, 292), (1866, y + 10))
    sheet.convert("RGB").save(os.path.join(OUT, "arkusz.png"))


if __name__ == "__main__":
    main()
