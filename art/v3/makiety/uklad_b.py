#!/usr/bin/env python3
"""Makieta układu B (Grafik, 20.12.2026) – „scena na całe pole, bez ramy”.

Duże wydarzenia automatu: wejście w bonus OSTATECZNA PRÓBA (czerwone) i nagroda ZDOBYTO SCHEMAT! (białe).
Autor: animacje wejścia/wyjścia dobre, przechylenie kadru średnie; napis może iść inną krzywą niż obraz,
obraz nie musi być obrócony. Wariant B: ilustracja jako winieta na całe pole gry (1401×1080), brzegi w ciemność
pikselowym ditherem, tytuł duży w dolnej połowie na ciemnej „półce”, napis łukiem (obraz prosto).

To MAKIETA (statyczny obraz) – nic z assets/ nie jest zmieniane; litery renderowane w pamięci tym samym
algorytmem co art/v3/gen_big_event.py (większy rozmiar).
Uruchom: python3 art/v3/makiety/uklad_b.py <katalog_wyników> [--nearest]
Wejście: <katalog>/tlo_bonus_czyste.png, teraz_proba.png, teraz_schemat.png.
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "art", "v3"))
import gen_big_event as G  # noqa: E402  (tokeny P, glyph_layers, STYLES)

P = G.P
FIELD_W = 1401
W, H = 1920, 1080
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16 + 1 / 32


def A(path):
    return os.path.join(REPO, path)


def smooth(e0, e1, x):
    return G.smooth(e0, e1, x)


def dither(alpha, levels=6, cell=3):
    """Alfa → schodki z pikselowym ditherem Bayera (blok cell×cell) – zamiast gładkiego gradientu."""
    h, w = alpha.shape
    hs, ws = (h + cell - 1) // cell, (w + cell - 1) // cell
    small = cv2.resize(alpha, (ws, hs), interpolation=cv2.INTER_AREA)
    th = np.tile(BAYER, (hs // 4 + 1, ws // 4 + 1))[:hs, :ws]
    q = np.floor(small * (levels - 1) + th) / (levels - 1)
    q = np.clip(q, 0, 1)
    return cv2.resize(q, (ws * cell, hs * cell), interpolation=cv2.INTER_NEAREST)[:h, :w]


def over(dst, rgb, a):
    """dst float RGB (h,w,3); rgb (h,w,3) albo kolor; a (h,w)."""
    a = np.clip(a, 0, 1)[..., None]
    return dst * (1 - a) + rgb * a


def add(dst, rgb, a):
    return np.clip(dst + rgb * np.clip(a, 0, 1)[..., None], 0, 1)


def paste_layer(size_hw, img_rgba, x, y):
    """Wkleja RGBA (float 0..1) w pustą warstwę (h,w) w (x,y) z przycięciem; zwraca (rgb, a)."""
    h, w = size_hw
    rgb = np.zeros((h, w, 3), np.float32)
    al = np.zeros((h, w), np.float32)
    ih, iw = img_rgba.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(w, x + iw), min(h, y + ih)
    if x1 <= x0 or y1 <= y0:
        return rgb, al
    sub = img_rgba[y0 - y:y1 - y, x0 - x:x1 - x]
    rgb[y0:y1, x0:x1] = sub[..., :3]
    al[y0:y1, x0:x1] = sub[..., 3]
    return rgb, al


def light(path, size, tint, alpha):
    """Maska światła (biała alfa) przeskalowana i zabarwiona – (rgba float)."""
    m = np.asarray(Image.open(A(path)).convert("RGBA").resize(size, Image.BICUBIC), np.float32) / 255
    out = np.zeros(m.shape, np.float32)
    out[..., :3] = tint
    out[..., 3] = m[..., 3] * alpha
    return out


# ---------- napisy ----------

def glyph_layers(ch, st, font, cap, asc, d_max=4.5):
    """Kopia gen_big_event.glyph_layers; cień wewnętrzny ≤ d_max px (przy dużym rozmiarze size·0.035 dawał „echo” litery). 3 warstwy glifu (back, inner, face) jako RGBA uint8 w jednym pudełku + przesunięcie względem pióra (linia bazowa)."""
    ir, orr, er = st["inner"][1], st["outer"][1], st["extrude"][1]
    pad = ir + orr + er + st.get("edge", ("", 0))[1] + 10
    size = st["size"]
    W = int(font.getlength(ch) + size * 0.6) + 2 * pad
    H = int(size * 1.6) + 2 * pad
    base = pad + int(asc)
    im = Image.new("L", (W, H), 0)
    ImageDraw.Draw(im).text((pad, base), ch, font=font, fill=255, anchor="ls")
    m = np.asarray(im, np.float32) / 255
    o2 = G.grow(m, ir + orr)
    o1 = G.grow(m, ir)
    back = G.Layer(H, W)
    if "edge" in st:  # obrys poza rantem (rant jasny – inaczej ginie na białym świetle)
        o2 = G.grow(m, ir + orr + st["edge"][1])
        back.over(o2, G.P[st["edge"][0]])
        o2r = G.grow(m, ir + orr)
    else:
        o2r = o2
    if er > 0:
        ex = o2.copy()
        for k in range(1, er + 1):
            ex = np.maximum(ex, G.shift(o2, k * 0.35, k))
        back.over(ex, G.P["ink"])
        back.over(np.clip(ex - o2, 0, 1) * G.shrink(ex, 2), G.P[st["extrude"][0]])
    back.over(o2r, G.P[st["outer"][0]])
    y0, y1 = base - cap, base
    inner = G.Layer(H, W)
    inner.over(o1, G.ramp_y(H, W, y0, y1, [(0.0, st["inner"][0]), (1.0, st["inner"][2] if len(st["inner"]) > 2 else "scab")]))
    face = G.Layer(H, W)
    yy = (np.arange(H, dtype=np.float32) - y0) / (y1 - y0)
    u1 = G.smooth(0.44, 0.52, yy)[:, None, None]
    u2 = G.smooth(0.66, 1.0, yy)[:, None, None]
    f0, f1, f2 = (G.P[n] for n in st["face"])
    col = f0 * (1 - u1) + f1 * u1
    col = np.broadcast_to(col * (1 - u2) + f2 * u2, (H, W, 3)).copy()
    face.over(m, col)
    d = min(d_max, max(2, size * 0.035))  # cień wewnętrzny z prawej-dołu (światło z lewej-góry)
    face.over(np.clip(m - G.shift(m, -d, -d), 0, 1) * 0.9, f2)
    layers = [back.straight(), inner.straight(), face.straight()]
    al = layers[0][..., 3]
    ys, xs = np.nonzero(al > 0)
    if len(xs) == 0:
        return None, (0, 0)
    x0, x1, y0b, y1b = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    return [l[y0b:y1b, x0:x1] for l in layers], (int(x0 - pad), int(y0b - base))


def render_word(text, style, size, track=None):
    """Słowo w stylu atlasu gen_big_event, ale w dowolnym rozmiarze (promienie obwódek skalowane)."""
    st0 = G.STYLES[style]
    k = size / st0["size"]
    st = dict(st0)
    st["size"] = size
    st["inner"] = (st0["inner"][0], max(1, round(st0["inner"][1] * k))) + tuple(st0["inner"][2:])
    st["outer"] = (st0["outer"][0], max(1, round(st0["outer"][1] * k)))
    st["extrude"] = (st0["extrude"][0], max(1, round(st0["extrude"][1] * k)))
    if "edge" in st0:
        st["edge"] = (st0["edge"][0], max(1, round(st0["edge"][1] * k)))
    tr = (st0.get("track", 0) * k) if track is None else track
    font = ImageFont.truetype(G.F_TITLE, size)
    asc, _ = font.getmetrics()
    cap = float(-font.getbbox("H", anchor="ls")[1])
    gl = {}
    for ch in set(text):
        if ch != " ":
            gl[ch] = glyph_layers(ch, st, font, cap, asc)
    wtot = int(font.getlength(text) + tr * len(text) + size * 1.2)
    htot = int(size * 2.0)
    base = int(size * 1.35)
    cv = np.zeros((htot, wtot, 4), np.float32)
    for layer in range(3):
        pen = size * 0.3
        for i, ch in enumerate(text):
            if i > 0:
                pen += font.getlength(text[i - 1] + ch) - font.getlength(text[i - 1]) - font.getlength(ch)
            if ch in gl and gl[ch][0] is not None:
                ls, off = gl[ch]
                g = ls[layer].astype(np.float32) / 255
                x, y = int(round(pen + off[0])), base + off[1]
                gh, gw = g.shape[:2]
                a = g[..., 3:4]
                reg = cv[y:y + gh, x:x + gw]
                reg[..., :3] = g[..., :3] * a + reg[..., :3] * (1 - a)
                reg[..., 3:4] = a + reg[..., 3:4] * (1 - a)
            pen += font.getlength(ch) + tr
    ys, xs = np.nonzero(cv[..., 3] > 0.004)
    return cv[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def arch(img, k):
    """Łuk w górę: środek wyżej o k px niż końce (obraz prosto, tylko napis idzie krzywą)."""
    h, w = img.shape[:2]
    out_h = h + abs(int(k)) + 2
    xs = np.arange(w, dtype=np.float32)
    u = (xs - w / 2) / (w / 2)
    off = k * (1 - u * u)  # 0 na końcach, k na środku
    map_x = np.broadcast_to(xs[None, :], (out_h, w)).astype(np.float32)
    ys = np.arange(out_h, dtype=np.float32)[:, None]
    map_y = (ys - (abs(k) - off)[None, :]).astype(np.float32)
    return cv2.remap(img, map_x, map_y, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def place_center(canvas, img, cx, cy):
    h, w = img.shape[:2]
    rgb, a = paste_layer(canvas.shape[:2], img, int(cx - w / 2), int(cy - h / 2))
    return over(canvas, rgb, a)


# ---------- tło gry ----------

def base_frame(nearest=False):
    bg = np.asarray(Image.open(os.path.join(OUTDIR, "tlo_bonus_czyste.png")).convert("RGB"), np.float32) / 255
    bg = bg.copy()
    # dymek demona i napis PAUZA – zamalowane posadzką z wiersza wyżej (w grze: ukryty na czas planszy)
    bg[862:950, 340:1060] = bg[772:860, 340:1060]
    bg[425:490, 680:860] = bg[505:570, 680:860]
    return bg


def dim_field(img, amount, tint, tint_a):
    f = img[:, :FIELD_W] * (1 - amount)
    f = f * (1 - tint_a) + tint * tint_a * (1 - amount)
    img[:, :FIELD_W] = f
    return img


# ---------- OSTATECZNA PRÓBA ----------

def make_proba(nearest=False):
    img = base_frame()
    img = dim_field(img, 0.78, P["scab-deep"], 0.5)
    fh, fw = H, FIELD_W
    field = img[:, :fw].copy()
    yy, xx = np.mgrid[0:fh, 0:fw].astype(np.float32)

    # podkład winiety: ciemna czerwień w środku pola, czerń na brzegach
    r = np.hypot((xx - 700) / 900, (yy - 420) / 700)
    field = over(field, P["scab-dark"], (1 - smooth(0.2, 1.0, r)) * 0.85)

    # scena: panel_trial bez paska tekstu u dołu, powiększona do pola
    src = Image.open(A("assets/sprites/reels_bonus/panel_trial.png")).convert("RGB").crop((0, 0, 590, 326))
    if nearest:
        s = 3
        sc = src.resize((590 * s, 326 * s), Image.NEAREST)
    else:
        s = 2.55
        sc = src.resize((int(590 * s), int(326 * s)), Image.LANCZOS)
        sc = Image.fromarray(cv2.addWeighted(np.asarray(sc), 1.35,
                                             cv2.GaussianBlur(np.asarray(sc), (0, 0), 2.0), -0.35, 0))
    sc = np.asarray(sc, np.float32) / 255
    sh, sw = sc.shape[:2]
    throne_x = 295 * s
    ox, oy = int(700 - throne_x), -12
    rgb, a = paste_layer((fh, fw), np.dstack([sc, np.ones(sc.shape[:2], np.float32)]), ox, oy)
    # maska winiety: elipsa wokół tronu + zanik ku dołowi (półka tytułu) – schodki ditheru
    rv = np.hypot((xx - 700) / 760, (yy - 330) / 520)
    m = (1 - smooth(0.62, 1.04, rv)) * (1 - smooth(oy + sh * 0.70, oy + sh * 0.99, yy)) * smooth(-10, 110, yy)
    m = dither(m * a, levels=6, cell=3)
    # brzegi sceny wtapiane przez scab-deep (ciepła czerwień zamiast szarości)
    edge = np.clip(1 - m, 0, 1) * (m > 0)
    rgb = rgb * (1 - 0.55 * edge[..., None]) + P["scab-deep"] * 0.55 * edge[..., None]
    field = over(field, rgb, m)

    # promienie zza tronu (czerwone, dodawane – w grze obracają się powoli)
    ray = light("assets/ui/big_event/rays_dense.png", (1700, 1700), P["alarm"], 0.42)
    lr, la = paste_layer((fh, fw), ray, 700 - 850, int(oy + 95 * s) - 850)
    keep = 1 - 0.75 * dither(1 - smooth(0.0, 0.42, np.hypot((xx - 700) / 700, (yy - 330) / 420)), 4, 3)
    field = add(field, lr, la * keep)
    gl = light("assets/ui/big_event/glow.png", (520, 420), P["alarm"], 0.35)
    lr, la = paste_layer((fh, fw), gl, 700 - 260, int(oy + 95 * s) - 210)
    field = add(field, lr, la)

    # półka pod tytułem – pas zaciemnienia z ditherem
    band = smooth(560, 700, yy) * (1 - smooth(1010, 1080, yy)) * 0.9
    band = band * (1 - 0.35 * smooth(0.55, 1.0, np.abs(xx - 700) / 700))
    field = over(field, P["void-deep"], dither(band, 6, 3))
    # poświata za napisem (krew) + promienie zza tytułu
    gl = light("assets/ui/big_event/glow.png", (1300, 520), P["blood"], 0.55)
    lr, la = paste_layer((fh, fw), gl, 700 - 650, 835 - 260)
    field = add(field, lr, la)
    ray = light("assets/ui/big_event/rays.png", (1500, 900), P["alarm"], 0.30)
    lr, la = paste_layer((fh, fw), ray, 700 - 750, 830 - 450)
    field = add(field, lr, la * smooth(560, 760, yy))

    # tytuł: OSTATECZNA (mały) + PRÓBA (duży), oba łukiem w górę, obraz prosto
    w_small = arch(render_word("OSTATECZNA", "small", 100, track=6), 20)
    w_big = arch(render_word("PRÓBA", "big", 236, track=4), 28)
    field = place_center(field, w_big, 700, 872)
    field = place_center(field, w_small, 700, 706)
    print("PRÓBA %dx%d, OSTATECZNA %dx%d" % (w_big.shape[1], w_big.shape[0], w_small.shape[1], w_small.shape[0]))

    # iskry (kwadraty 3 px, alarm/bone)
    rng = np.random.default_rng(5)
    for _ in range(70):
        x, y = int(rng.uniform(60, 1340)), int(rng.uniform(40, 1040))
        if 560 < y < 1000 and 300 < x < 1100:
            continue
        sz = 3 * int(rng.integers(1, 3))
        col = P["alarm"] if rng.random() < 0.8 else P["bone"]
        field[y:y + sz, x:x + sz] = col
    img[:, :fw] = field
    return img


# ---------- ZDOBYTO SCHEMAT ----------

def make_schemat():
    img = base_frame()
    img = dim_field(img, 0.82, P["void"], 0.4)
    fh, fw = H, FIELD_W
    field = img[:, :fw].copy()
    yy, xx = np.mgrid[0:fh, 0:fw].astype(np.float32)
    cx, cy = 700, 455

    # białe światło: skupione promienie + poświata za zwojem
    ray = light("assets/ui/big_event/rays_focus.png", (2000, 2000), P["bone"], 0.9)
    lr, la = paste_layer((fh, fw), ray, cx - 950, cy - 950)
    field = add(field, lr, la)
    gl = light("assets/ui/big_event/glow.png", (1700, 1150), P["bone"], 0.75)
    lr, la = paste_layer((fh, fw), gl, cx - 850, cy - 575)
    field = add(field, lr, la)

    # zwój: papier z pergaminu Stołu kreślarskiego, wałki ze statycznego zwoju (×3, piksel)
    S = 3
    pw, ph = 1020, 183 * S
    parch = Image.open(A("assets/sprites/v3/workshop/schematics/schem_parchment.png")).convert("RGBA")
    parch = parch.crop((40, 60, 1295, 60 + int(1255 * ph / pw))).resize((pw, ph), Image.LANCZOS)
    p = np.asarray(parch, np.float32) / 255
    # ocieplenie do kości (jak papier zwoju w grze) i lekkie rozjaśnienie środka
    lum = p[..., :3].mean(-1, keepdims=True)
    paper = np.clip(P["bone"] * (0.62 + 0.45 * lum) , 0, 1)
    pyy, pxx = np.mgrid[0:ph, 0:pw].astype(np.float32)
    vig = np.hypot((pxx - pw / 2) / (pw / 2), (pyy - ph / 2) / (ph / 2))
    paper = paper * (1 - 0.22 * smooth(0.5, 1.4, vig)[..., None])
    # cień zwoju na tle i papier
    px0, py0 = cx - pw // 2, cy - ph // 2
    sh = np.zeros((fh, fw), np.float32)
    sh[py0 + 18:py0 + ph + 18, px0 + 12:px0 + pw + 12] = 0.6
    field = over(field, P["ink"], cv2.GaussianBlur(sh, (0, 0), 6))
    field[py0:py0 + ph, px0:px0 + pw] = paper
    # obrys papieru 3 px ink + czerwona linia kreślarska (jak ramka schematu)
    field[py0:py0 + 3, px0:px0 + pw] = P["ink"]
    field[py0 + ph - 3:py0 + ph, px0:px0 + pw] = P["ink"]
    for (x0, y0, x1, y1) in ((px0 + 30, py0 + 27, px0 + pw - 30, py0 + 30), (px0 + 30, py0 + ph - 30, px0 + pw - 30, py0 + ph - 27),
                             (px0 + 30, py0 + 27, px0 + 33, py0 + ph - 27), (px0 + pw - 33, py0 + 27, px0 + pw - 30, py0 + ph - 27)):
        field[y0:y1, x0:x1] = field[y0:y1, x0:x1] * 0.5 + P["blood"] * 0.5

    # rysunek Maszyny tuszem (×3 piksel), mnożony w papier
    ink = Image.open(A("assets/sprites/v3/workshop/schematics/schem_ink_clock_collar.png")).convert("RGBA")
    ink = np.asarray(ink.resize((144 * 4, 144 * 4), Image.NEAREST), np.float32) / 255
    ys_, xs_ = np.nonzero(ink[..., 3] > 0.05)
    ink = ink[ys_.min():ys_.max() + 1, xs_.min():xs_.max() + 1]
    ih, iw = ink.shape[:2]
    ix, iy = cx - iw // 2, py0 + (ph - ih) // 2 - 12
    reg = field[iy:iy + ih, ix:ix + iw]
    a = ink[..., 3:4]
    field[iy:iy + ih, ix:ix + iw] = reg * (1 - a) + reg * ink[..., :3] * a

    # wałki i pieczęć ze statycznego zwoju gry (×3 Nearest)
    st = Image.open(A("assets/anim/reels_prize_v2/static_schematic.png")).convert("RGBA")
    stn = np.asarray(st, np.float32) / 255
    rows = np.nonzero(stn[:, 47, 3] > 0)[0]
    r0, r1 = rows.min(), rows.max() + 1
    for (c0, c1, side) in ((37, 59, -1), (301, 324, 1)):
        roll = Image.fromarray((stn[r0:r1, c0:c1] * 255).astype(np.uint8)).resize(((c1 - c0) * S, (r1 - r0) * S), Image.NEAREST)
        roll = np.asarray(roll, np.float32) / 255
        rh, rw = roll.shape[:2]
        x = px0 - rw + 12 if side < 0 else px0 + pw - 12
        rgb, al = paste_layer((fh, fw), roll, x, cy - rh // 2)
        field = over(field, rgb, al)
    seal = Image.fromarray((stn[188:236, 252:298] * 255).astype(np.uint8)).resize((46 * S, 48 * S), Image.NEAREST)
    seal = np.asarray(seal, np.float32) / 255
    # tylko wosk (czerwień/ciemne piksele) – bez tła papieru z wycinka
    sat = seal[..., 0] - seal[..., 1]
    seal[..., 3] *= ((sat > 0.18) | (seal[..., :3].max(-1) < 0.35)).astype(np.float32)
    rgb, al = paste_layer((fh, fw), seal, px0 + pw - 200, py0 + ph - 200)
    field = over(field, rgb, al)

    # półka pod napisem + napis na dolnej krawędzi zwoju
    ty = py0 + ph + 22
    # krótki cień pod napisem (tylko poniżej zwoju – papier zostaje czysty)
    band = smooth(py0 + ph, py0 + ph + 30, yy) * (1 - smooth(ty + 70, ty + 150, yy)) * 0.7
    band = band * (1 - smooth(0.55, 0.9, np.abs(xx - cx) / 700))
    field = over(field, P["void-deep"], dither(band, 6, 3))
    word = arch(render_word("ZDOBYTO SCHEMAT!", "white", 86), 22)
    field = place_center(field, word, cx, ty)
    print("ZDOBYTO SCHEMAT! %dx%d, zwój papier %dx%d w (%d,%d)" % (word.shape[1], word.shape[0], pw, ph, px0, py0))

    # pył światła (kwadraty bone)
    rng = np.random.default_rng(9)
    for _ in range(60):
        x, y = int(rng.uniform(40, 1360)), int(rng.uniform(30, 1050))
        if px0 - 80 < x < px0 + pw + 80 and py0 - 40 < y < ty + 90:
            continue
        sz = 3 * int(rng.integers(1, 3))
        field[y:y + sz, x:x + sz] = P["bone"]
    img[:, :fw] = field
    return img


def save(img, name):
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUTDIR, name))


def compare():
    font = ImageFont.truetype(A("assets/fonts/BTSilkscreenPL.ttf"), 32)
    out = Image.new("RGB", (W, H), tuple(int(v * 255) for v in P["void-deep"]))
    pairs = (("teraz_proba.png", "TERAZ"), ("B_proba.png", "B"), ("teraz_schemat.png", "TERAZ"), ("B_schemat.png", "B"))
    for i, (fn, lab) in enumerate(pairs):
        im = Image.open(os.path.join(OUTDIR, fn)).convert("RGB").resize((W // 2 - 6, H // 2 - 6), Image.LANCZOS)
        x, y = (i % 2) * (W // 2) + 3, (i // 2) * (H // 2) + 3
        out.paste(im, (x, y))
        d = ImageDraw.Draw(out)
        d.rectangle((x + 8, y + 8, x + 24 + 24 * len(lab), y + 52), fill=(27, 26, 29), outline=(243, 216, 216), width=3)
        d.text((x + 18, y + 12), lab, font=font, fill=(243, 216, 216))
    out.save(os.path.join(OUTDIR, "B_porownanie.png"))


if __name__ == "__main__":
    OUTDIR = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else os.getcwd()
    nn = "--nearest" in sys.argv
    save(make_proba(nn), "B_proba%s.png" % ("_nearest" if nn else ""))
    if not nn:
        save(make_schemat(), "B_schemat.png")
        compare()
