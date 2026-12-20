#!/usr/bin/env python3
"""Wygrana z bonusu na środku ekranu – „KREW! / DUSZE! / PIASEK! / ZDOBYTO SCHEMAT! / JACKPOT!” (+ „TRÓJKA!”).
17.12.2026, Animator. Ta sama zasada co Wielki Strzał v2: klatki uderzeniowe → wbicie ze skokiem → pętla → topnienie.

Wszystko rysowane kodem, tylko 21 tokenów (assets/palette/tokens.json), alfa 0/255, twarde krawędzie, obrys void.
* Taśmy „g” (napisy, promienie, pergamin, pierścień, uderzenie): 1 piksel taśmy = 2 lp = 6 px ekranu → display_scale 6.
* Taśmy ikon też ×6: 1 piksel symbolu bębna (assets/anim/reels_bonus) = 6 px ekranu – ta sama ziarnistość co litery.
Krój liter: okrzyki/font.py (pochylony, ścięte narożniki, polskie znaki), rasteryzowany wprost na siatce g.

Wynik: assets/anim/reels_prize/*.png + out/meta.json (dla reels_bonus_wnies.py) + arkusz (--sheet <png>).
Uruchom: python3 gen.py [--sheet <plik.png>]
"""
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "okrzyki"))
from font import Word  # noqa: E402

OUT = os.path.join(REPO, "assets", "anim", "reels_prize")
META_F = os.path.join(HERE, "out", "meta.json")
TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))
       ["color"]["tokens"] if t["value"].startswith("#")}
NAMES = [None] + sorted(TOK)
IDX = {n: i for i, n in enumerate(NAMES)}
LUT = np.zeros((len(NAMES), 4), np.uint8)
for _n, _v in TOK.items():
    LUT[IDX[_n]] = [int(_v[1:3], 16), int(_v[3:5], 16), int(_v[5:7], 16), 255]
RGB2I = {tuple(LUT[i, :3]): i for i in range(1, len(NAMES))}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], float) / 16 + 1 / 32


def C(n):
    return IDX[n]


KINDS = ["blood", "souls", "sand", "schematic", "jackpot"]
SYM = {"blood": "big_blood", "souls": "big_souls", "sand": "big_sand", "schematic": "schematic", "jackpot": "jackpot"}
# napisy: linie (tekst, wersalik w g); ostatnia z najdłuższych = „duże słowo”
TITLES = {
    "blood": {"pl": [("KREW!", 24)], "en": [("BLOOD!", 24)]},
    "souls": {"pl": [("DUSZE!", 24)], "en": [("SOULS!", 24)]},
    "sand": {"pl": [("PIASEK!", 24)], "en": [("SAND!", 24)]},
    "schematic": {"pl": [("ZDOBYTO", 12), ("SCHEMAT!", 24)], "en": [("SCHEMATIC", 22), ("UNLOCKED!", 12)]},
    "jackpot": {"pl": [("JACKPOT!", 30)], "en": [("JACKPOT!", 30)]},
}
TAG = {"pl": "TRÓJKA!", "en": "TRIPLE!"}
# rampa liter: góra, środek, dół, spód, światło krawędzi, narożnik, ciemna krawędź, kolor zacieku, poświata
RAMP = {
    "blood": ("blood", "blood", "scab", "scab-dark", "flesh-dark", "bone", "scab-deep", "scab", "scab-deep"),
    "souls": ("grace", "grace-dark", "grace-dark", "void-2", "bone-shade", "bone", "iron-shadow", "grace-dark", "void-2"),
    "sand": ("flesh", "flesh-dark", "flesh-dark", "scab-dark", "bone-shade", "bone", "scab-deep", "flesh-dark", "scab-deep"),
    "schematic": ("bone", "bone-shade", "flesh", "flesh-dark", "bone", "bone", "scab", "scab", "scab-deep"),
    "jackpot": ("blood", "blood", "scab", "scab-dark", "bone-shade", "bone", "scab-deep", "scab", "scab-deep"),
}
# cząstki ikon: kolory, liczba, grawitacja (lp/kl²), kierunek pętli
PART = {
    "blood": (["blood", "scab", "scab-dark"], 26, 0.55),
    "souls": (["grace", "grace-dark", "bone-shade"], 22, -0.25),
    "sand": (["flesh", "bone-shade", "flesh-dark"], 30, 0.6),
    "schematic": (["bone-shade", "scab", "flesh"], 22, 0.45),
    "jackpot": (["blood", "bone", "scab", "scab-dark"], 44, 0.5),
}

# ------------------------------------------------------------------ układ na ekranie (px 1920×1080)
ICON = (699, 318)       # środek ikony (= środek promieni, pergaminu, pierścienia)
TITLE = (699, 694)      # środek bloku napisu
TAG_POS = (968, 118)    # środek stempla „TRÓJKA!” (prawy-górny róg ikony)
META = {}


# ------------------------------------------------------------------ narzędzia
def dil(m, k=1):
    for _ in range(k):
        p = np.pad(m, 1)
        o = np.zeros_like(m)
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                o |= p[dy:dy + m.shape[0], dx:dx + m.shape[1]]
        m = o
    return m


def dil4(m):
    p = np.pad(m, 1)
    return m | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def blit(dst, src, x, y):
    h, w = src.shape
    x0, y0, x1, y1 = max(0, x), max(0, y), min(dst.shape[1], x + w), min(dst.shape[0], y + h)
    if x1 <= x0 or y1 <= y0:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    d[s > 0] = s[s > 0]


def under(dst, src, x=0, y=0):
    """src pod dst (tylko w pustych miejscach)."""
    tmp = np.zeros_like(dst)
    blit(tmp, src, x, y)
    m = (dst == 0) & (tmp > 0)
    dst[m] = tmp[m]


def outline(g, col="void", shadow="ink", sh=1):
    m = g > 0
    ring = dil(m) & ~m
    out = g.copy()
    if shadow:
        s = np.zeros_like(m)
        s[sh:, sh:] = (m | ring)[:-sh, :-sh]
        out[s & ~m & ~ring] = C(shadow)
    out[ring] = C(col)
    return out


def bayer(h, w, ph=0):
    return np.roll(np.tile(BAYER, (h // 4 + 2, w // 4 + 2)), ph, 1)[:h, :w]


def save_tape(name, frames, cols, scale_note=None):
    fh, fw = frames[0].shape
    rows = (len(frames) + cols - 1) // cols
    sheet = np.zeros((rows * fh, cols * fw), np.uint8)
    for i, f in enumerate(frames):
        r, c = divmod(i, cols)
        sheet[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] = f
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(LUT[sheet], "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    return [fw, fh], [cols, rows]


def tape(key, frames, cols, fps, loop, hit, anchor, scale, pos, layer, desc, durations=None, lang=None, extra=None):
    size, grid = save_tape(key, frames, cols)
    META[key] = dict(file=key + ".png", frame=size, grid=grid, frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     anchor=list(anchor), display_scale=scale, pos=list(pos), layer=layer, desc=desc,
                     durations=durations or [1] * len(frames), lang=lang, **(extra or {}))


def grid_cols(n, fw, maxw=4096):
    return max(1, min(n, maxw // fw))


# ------------------------------------------------------------------ ikony z symboli bębnów
def load_icon(sym):
    """Klatki pętli idle_<sym> (płótno 420×480, wyrównane marginesem atlasu) → lista (indeksy, ticki), przycięte wspólnie."""
    tres = open(os.path.join(REPO, "assets", "anim", "reels_bonus", "reels_bonus_idle.tres"), encoding="utf-8").read()
    ext = {i: p for p, i in re.findall(r'path="res://([^"]+)" id="(\d+)"', tres)}
    subs = {}
    for m in re.finditer(r'id="(AtlasTexture_\d+)"\]\natlas = ExtResource\("(\d+)"\)\nregion = Rect2\(([^)]*)\)\n(?:margin = Rect2\(([^)]*)\)\n)?', tres):
        subs[m.group(1)] = (m.group(2), [int(float(v)) for v in m.group(3).split(",")],
                            [int(float(v)) for v in m.group(4).split(",")] if m.group(4) else [0, 0, 0, 0])
    blk = tres[tres.index('&"idle_%s"' % sym) - 6000:tres.index('&"idle_%s"' % sym)]
    blk = blk[blk.rindex('"frames": ['):]
    fr = re.findall(r'"duration": ([\d.]+),\n"texture": SubResource\("(AtlasTexture_\d+)"\)', blk)
    imgs = {}
    canv = []
    for dur, sid in fr:
        eid, reg, mar = subs[sid]
        p = os.path.join(REPO, ext[eid])
        if p not in imgs:
            imgs[p] = np.asarray(Image.open(p).convert("RGBA"))
        a = imgs[p][reg[1]:reg[1] + reg[3], reg[0]:reg[0] + reg[2]]
        c = np.zeros((480, 420), np.uint8)
        ix = np.zeros(a.shape[:2], np.uint8)
        op = a[..., 3] > 127
        for (y, x) in zip(*np.nonzero(op)):
            ix[y, x] = RGB2I.get(tuple(a[y, x, :3]), 0) or nearest_tok(a[y, x, :3])
        blit(c, ix, mar[0], mar[1])
        canv.append((c, int(float(dur))))
    allm = np.any([c > 0 for c, _ in canv], 0)
    ys, xs = np.nonzero(allm)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    # bez oderwanych iskier (małe składowe daleko od ikony zostają – to część pętli symbolu)
    return [(c[y0:y1, x0:x1], d) for c, d in canv]


def nearest_tok(rgb):
    best, bi = 1e9, 0
    for i in range(1, len(NAMES)):
        if NAMES[i] in ("alarm",):
            continue
        d = float(((LUT[i, :3].astype(float) - rgb) ** 2).sum())
        if d < best:
            best, bi = d, i
    return bi


def main_body(ic):
    """Największa spójna część ikony (bez iskier) – do sylwetek."""
    from scipy import ndimage
    lab, n = ndimage.label(ic > 0, np.ones((3, 3)))
    if n <= 1:
        return ic > 0
    sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
    keep = [i + 1 for i, s in enumerate(sz) if s > 0.05 * sz.max()]
    return np.isin(lab, keep)


def resize_nn(ic, sx, sy):
    h, w = ic.shape
    nh, nw = max(1, int(round(h * sy))), max(1, int(round(w * sx)))
    yi = np.minimum((np.arange(nh) + 0.5) / sy, h - 1).astype(int)
    xi = np.minimum((np.arange(nw) + 0.5) / sx, w - 1).astype(int)
    return ic[yi][:, xi]


class Parts:
    """Odłamki: start w (x, y), prędkość, grawitacja; kwadraty na siatce `cell`."""

    def __init__(s, seed, n, cols, grav, cx, cy, spread, speed, size=(2, 4), cell=2, t0=0, up=0.0):
        r = np.random.RandomState(seed)
        s.p = []
        for _ in range(n):
            a = r.uniform(0, 2 * math.pi)
            v = r.uniform(0.4, 1.0) * speed
            s.p.append(dict(x=cx + r.uniform(-spread, spread), y=cy + r.uniform(-spread, spread) * 0.6,
                            vx=math.cos(a) * v, vy=math.sin(a) * v * 0.8 - up * r.uniform(0.5, 1.0),
                            c=C(cols[r.randint(len(cols))]), sz=int(r.choice(size)), t0=t0 + r.randint(0, 2),
                            life=r.randint(8, 16)))
        s.g, s.cell = grav, cell

    def draw(s, f, t):
        for p in s.p:
            k = t - p["t0"]
            if k < 0 or k > p["life"]:
                continue
            x = p["x"] + p["vx"] * k
            y = p["y"] + p["vy"] * k + 0.5 * s.g * k * k
            sz = p["sz"] if k < p["life"] - 3 else max(s.cell, p["sz"] - s.cell)
            x, y = int(x // s.cell * s.cell), int(y // s.cell * s.cell)
            sq = np.full((sz + 2, sz + 2), C("void"), np.uint8)
            sq[1:-1, 1:-1] = p["c"]
            blit(f, sq, x - 1, y - 1)


def icon_tapes(kind):
    frames = load_icon(SYM[kind])
    base = frames[0][0]
    ih, iw = base.shape
    FW, FH = 128, 128
    bx, by = (FW - iw) // 2, FH - 14 - ih           # spód ikony stały: y = 114
    anchor = (FW // 2, by + ih // 2)                # środek ikony w klatce → ICON
    cols, n, grav = PART[kind]
    body = main_body(base)

    def place(f, ic, sx=1.0, sy=1.0, dy=0):
        if sx != 1.0 or sy != 1.0:
            ic = resize_nn(ic, sx, sy)
        h, w = ic.shape
        blit(f, ic, FW // 2 - w // 2, by + ih - h + dy)

    def sil(col):
        s = np.where(body, C(col), 0).astype(np.uint8)
        return outline(s, "void", None)

    def ring(f, r, col, th=2):
        Y, X = np.mgrid[0:FH, 0:FW]
        d = np.hypot(X - anchor[0], (Y - anchor[1]) * 1.15)
        m = (d >= r) & (d < r + th) & (bayer(FH, FW) < 0.85)
        f[m & (f == 0)] = C(col)

    # IN: 18 kl. 30 fps; kl. 0 = sylwetka kości (uderzenie)
    burst = Parts(7 + KINDS.index(kind), n, cols, grav * 0.5, anchor[0], anchor[1], 14, 3.2, size=(1, 1, 2), cell=1, t0=1, up=1.2)
    ins = []
    sq = [(1, 1), (1.16, 0.84), (0.9, 1.1), (1.05, 0.96), (0.98, 1.02)]
    for t in range(18):
        f = np.zeros((FH, FW), np.uint8)
        if t == 0:
            place(f, outline(np.where(body, C("bone"), 0).astype(np.uint8), "void", None))
            ring(f, 30, "bone", 3)
        else:
            sx, sy = sq[t] if t < len(sq) else (1, 1)
            place(f, outline_icon(base), sx, sy)
            if t < 7:
                ring(f, 30 + t * 7, ["bone-shade", "scab", "scab", "scab-dark", "scab-dark", "scab-deep", "scab-deep"][t], 2)
        burst.draw(f, t)
        ins.append(f)
    tape("icon_%s_in" % kind, ins, grid_cols(18, FW), 30, False, 0, anchor, 6, ICON, "prize_icon",
         "wbicie ikony: kl. 0 sylwetka w kości + pierścień, kl. 1–4 zgniecenie/rozciągnięcie (spód stały), fala uderzeniowa, "
         "odłamki; po końcu icon_%s_loop od kl. 0" % kind, extra={"next": "icon_loop"})

    # LOOP: klatki idle symbolu rozpisane na tiki (10 fps) + cząstki okresowe + oddech poświaty
    seq = []
    for ic, d in frames:
        seq += [ic] * d
    N = len(seq)
    r = np.random.RandomState(40 + KINDS.index(kind))
    loopp = [dict(x=anchor[0] + r.randint(-iw // 2 + 4, iw // 2 - 4), ph=r.randint(N), c=C(cols[r.randint(len(cols))]),
                  sz=int(r.choice([1, 1, 2]))) for _ in range(8 if kind != "jackpot" else 12)]
    loops = []
    for t in range(N):
        f = np.zeros((FH, FW), np.uint8)
        # poświata za ikoną: dither, promień oddycha (okres = pętla)
        rr = 0.5 + 0.5 * math.sin(2 * math.pi * t / N)
        Y, X = np.mgrid[0:FH, 0:FW]
        d = np.hypot(X - anchor[0], (Y - anchor[1]) * 0.9) / (iw * 0.62 + 6 * rr)
        glow = (d < 1.0) & (bayer(FH, FW) < np.clip(1.15 - d, 0, 1) * 0.7)
        f[glow] = C(RAMP[kind][8])
        place(f, outline_icon(seq[t]))
        for p in loopp:
            k = (t + p["ph"]) % N / N
            if kind == "souls":
                y = by + ih - 6 - k * (ih + 18)
                x = p["x"] + int(3 * math.sin(k * 6.28 * 2))
            elif kind == "schematic":
                a = k * 2 * math.pi + p["ph"]
                x, y = anchor[0] + math.cos(a) * (iw * 0.62), anchor[1] + math.sin(a) * (ih * 0.55)
            else:
                y = by + ih - 4 + k * k * 12 if kind != "jackpot" else by + 8 + k * k * (ih + 10)
                x = p["x"]
            if (kind in ("blood", "sand", "jackpot")) and k > 0.9:
                continue
            x, y = int(x), int(y)
            sqr = np.full((p["sz"] + 2, p["sz"] + 2), C("void"), np.uint8)
            sqr[1:-1, 1:-1] = p["c"]
            blit(f, sqr, x - 1, y - 1)
        loops.append(f)
    tape("icon_%s_loop" % kind, loops, grid_cols(N, FW), 10, True, None, anchor, 6, ICON, "prize_icon",
         "pętla: klatki idle symbolu (po 1 tiku), oddech poświaty, cząstki (%s); kl. 0 = stan „ogranicz ruch”" % kind)

    # OUT: 14 kl. 30 fps; kl. 0 błysk kości, potem rozpad w dół (kolumny), ostatnia pusta
    outs = []
    ic0 = outline_icon(base)
    h, w = ic0.shape
    rc = np.random.RandomState(3).uniform(0, 1, w)
    for t in range(14):
        f = np.zeros((FH, FW), np.uint8)
        if t == 0:
            place(f, outline(np.where(body, C("bone"), 0).astype(np.uint8), "void", None))
        elif t < 13:
            k = t / 12.0
            g = np.zeros((h + 60, w), np.uint8)
            for x in range(w):
                col = ic0[:, x]
                sh = int((k ** 1.5) * (10 + rc[x] * 50))
                g[sh:sh + h, x] = col
            Y = np.arange(g.shape[0])[:, None]
            er = bayer(*g.shape) < (k * 1.4 - (1 - Y / g.shape[0]) * 0.3)
            g[er] = 0
            # rozpad na siatce 2 lp w dolnej części
            blit(f, g, FW // 2 - w // 2, by)
        outs.append(f)
    tape("icon_%s_out" % kind, outs, grid_cols(14, FW), 30, False, 0, anchor, 6, ICON, "prize_icon",
         "wyjście: kl. 0 błysk (sylwetka w kości), kolumny ikony spływają i kruszą się w dół; ostatnia pusta")


def outline_icon(ic):
    m = ic > 0
    out = ic.copy()
    ring = dil(m) & ~m
    out[ring] = C("void")
    return out


# ------------------------------------------------------------------ uderzenie (cały ekran, siatka g)
def impact(kind):
    W, H = 320, 180
    ic = load_icon(SYM[kind])[0][0]
    body = main_body(ic)
    cx, cy = ICON[0] / 6, ICON[1] / 6
    frs = []
    for t in range(2):
        f = np.full((H, W), C("bone") if t == 0 else C("void-deep"), np.uint8)
        Y, X = np.mgrid[0:H, 0:W]
        ang = np.arctan2(Y - cy, X - cx)
        d = np.hypot(X - cx, Y - cy)
        lines = (np.mod(ang * 24 / (2 * math.pi) + 0.25, 1.0) < 0.18) & (d > 22)
        if t == 0:
            f[lines & (d > 60)] = C("bone-shade")
            s = resize_nn(np.where(body, 1, 0).astype(np.uint8), 2, 2) > 0
            col = "void"
        else:
            f[lines & (d > 30)] = C("bone-shade")
            f[lines & (d > 30) & (d < 48)] = C("alarm")
            s = body
            col = "bone"
        sh, sw = s.shape
        g = np.zeros((sh + 2, sw + 2), np.uint8)
        g[1:-1, 1:-1][s] = C(col)
        g = outline(g, "void" if t else "bone-shade", None)
        blit(f, g, int(cx - sw / 2), int(cy - sh / 2))
        frs.append(f)
    tape("impact_%s" % kind, frs, 2, 30, False, 0, (0, 0), 6, (0, 0), "prize_impact",
         "2 klatki uderzeniowe na cały ekran (róg 0,0; pod spód ColorRect w kolorze tła klatki: bone, potem void-deep): "
         "kl. 0 tło kość + czarna sylwetka ikony ×2, kl. 1 tło czerń + ikona w kości, linie pędu, pierścień alarm",
         durations=[1, 1])


# ------------------------------------------------------------------ promienie, pierścień, pergamin (siatka g)
def rays(var):
    W = H = 120
    c = W / 2
    N, K = 12, 16
    core, edge = ("scab-dark", "scab-deep") if var == "red" else ("grace-dark", "void-2")
    Y, X = np.mgrid[0:H, 0:W] + 0.5
    d = np.hypot(X - c, Y - c)
    ang = np.arctan2(Y - c, X - c)
    frs = []
    for t in range(K):
        f = np.zeros((H, W), np.uint8)
        off = t / K * (2 * math.pi / N)
        u = np.mod((ang - off) * N / (2 * math.pi), 1.0)
        ri = np.floor(np.mod((ang - off) * N / (2 * math.pi), N)).astype(int)
        L = np.where(ri % 2 == 0, 58, 44)
        w = 0.16 * (1 - d / L * 0.55)
        m = (np.abs(u - 0.5) < w) & (d > 12) & (d < L)
        f[m] = C(edge)
        f[m & (np.abs(u - 0.5) < w * 0.45) & (d < L - 4)] = C(core)
        glow = (d < 30) & (bayer(H, W, t % 2) < np.clip(1.0 - d / 30, 0, 1) * 0.55)
        f[glow & (f == 0)] = C(edge)
        frs.append(f)
    tape("rays_%s_loop" % var, frs, 8, 12, True, None, (60, 60), 6, ICON, "prize_rays",
         "promienie za ikoną (12 snopów, obrót podmianą klatek: 1 odstęp snopów na pętlę), poświata w środku; "
         "kod: alfa węzła 0 → 0,8 w 0,2 s przy wejściu, → 0 w 0,3 s przy wyjściu")


def jackpot_ring():
    W = H = 128
    c = W / 2
    Y, X = np.mgrid[0:H, 0:W] + 0.5
    d = np.hypot(X - c, Y - c)
    ang = np.arctan2(Y - c, X - c)
    NT, K = 16, 16

    def ring_frame(R, t, hot=False):
        f = np.zeros((H, W), np.uint8)
        off = -t / K * (2 * math.pi / NT)
        u = np.mod((ang - off) * NT / (2 * math.pi), 1.0)
        band = (d >= R - 2) & (d < R + 1)
        thorn = (d >= R + 1) & (d < R + 9) & (np.abs(u - 0.5) < 0.22 * (1 - (d - R - 1) / 9))
        f[band] = C("scab-dark")
        f[band & (d < R - 1)] = C("scab")
        f[thorn] = C("scab")
        f[thorn & (d > R + 5)] = C("bone-shade" if not hot else "bone")
        # krople na co 4. kolcu
        ri = np.floor(np.mod((ang - off) * NT / (2 * math.pi), NT)).astype(int)
        drop = (ri % 4 == 1) & (np.abs(u - 0.5) < 0.12) & (d >= R - 6) & (d < R - 2)
        f[drop] = C("blood")
        return outline(f, "void", None)

    frs = [ring_frame(50, t) for t in range(K)]
    tape("ring_jackpot_loop", frs, 8, 12, True, None, (64, 64), 6, ICON, "prize_ring",
         "korona cierni wokół ikony jackpota, obraca się przeciwnie do promieni (1 odstęp kolców na pętlę)")
    rin = []
    for t, R in enumerate([16, 28, 40, 56, 53, 50, 50, 50]):
        rin.append(ring_frame(R, 0, hot=t < 3))
    tape("ring_jackpot_in", rin, 8, 30, False, 3, (64, 64), 6, ICON, "prize_ring",
         "korona cierni rozrasta się z nadmiarem (kl. 3 = największa); wyjście = ta sama taśma od tyłu",
         extra={"next": "ring_jackpot_loop"})


def plate():
    """Pergamin planu Maszyny (kość) z rysunkiem w bordo; za ikoną schematu."""
    W, H = 120, 108
    PW, PH = 104, 90
    cx, cy = W // 2, H // 2
    r = np.random.RandomState(5)
    full = np.zeros((H, W), np.uint8)
    x0, y0 = cx - PW // 2, cy - PH // 2
    sheet = np.full((PH, PW), C("bone-shade"), np.uint8)
    sheet[bayer(PH, PW) < 0.12] = C("flesh")
    sheet[:, :2] = C("flesh"); sheet[:, -2:] = C("flesh-dark"); sheet[-2:, :] = C("flesh-dark")
    # przypalone rogi
    for (ax, ay) in ((0, 0), (PW - 1, 0), (0, PH - 1), (PW - 1, PH - 1)):
        Y, X = np.mgrid[0:PH, 0:PW]
        dd = np.hypot(X - ax, Y - ay)
        sheet[(dd < 7) & (bayer(PH, PW) < 0.7)] = C("flesh-dark")
        sheet[dd < 3.5] = 0
    full[y0:y0 + PH, x0:x0 + PW] = sheet
    # wałki
    for yy in (y0 - 3, y0 + PH - 2):
        rod = np.zeros((5, PW + 8), np.uint8)
        rod[0] = C("bone"); rod[1:3] = C("bone-shade"); rod[3:] = C("flesh-dark")
        rod[:, :3] = C("scab"); rod[:, -3:] = C("scab")
        blit(full, rod, x0 - 4, yy)
    base = outline(full, "void", "ink")
    # rysunek: koło zębate, osie, wymiary (lista odcinków; kolejność = kolejność „rysowania”)
    segs = []
    gx, gy, R = cx, cy, 30
    for i in range(64):
        a0, a1 = i / 64 * 2 * math.pi, (i + 1) / 64 * 2 * math.pi
        rr = R + (4 if (i // 2) % 2 == 0 else 0)
        segs.append(((gx + rr * math.cos(a0), gy + rr * math.sin(a0)), (gx + rr * math.cos(a1), gy + rr * math.sin(a1))))
    for i in range(24):
        a0, a1 = i / 24 * 2 * math.pi, (i + 1) / 24 * 2 * math.pi
        segs.append(((gx + 10 * math.cos(a0), gy + 10 * math.sin(a0)), (gx + 10 * math.cos(a1), gy + 10 * math.sin(a1))))
    segs += [((x0 + 4, gy), (x0 + PW - 4, gy)), ((gx, y0 + 3), (gx, y0 + PH - 3)),
             ((x0 + 5, y0 + PH - 6), (x0 + 22, y0 + PH - 6)), ((x0 + PW - 22, y0 + 6), (x0 + PW - 5, y0 + 6))]

    def pts(seg):
        (ax, ay), (bx, by_) = seg
        n = int(max(abs(bx - ax), abs(by_ - ay))) + 1
        return [(int(round(ax + (bx - ax) * k / max(1, n - 1))), int(round(ay + (by_ - ay) * k / max(1, n - 1)))) for k in range(n)]

    allp = [p for s in segs for p in pts(s)]

    def drawing(f, upto, hot=None):
        for i, (x, y) in enumerate(allp[:upto]):
            if 0 <= x < W and 0 <= y < H and f[y, x] > 0:
                f[y, x] = C("scab-dark")
        if hot is not None:
            for j in range(hot, min(len(allp), hot + 6)):
                x, y = allp[j]
                if f[y, x] > 0:
                    f[y, x] = C("blood")
        # plama krwi w rogu
        f[y0 + 6:y0 + 9, x0 + 6:x0 + 10][f[y0 + 6:y0 + 9, x0 + 6:x0 + 10] > 0] = C("scab")
        f[y0 + 7, x0 + 7] = C("blood")

    ins = []
    for t in range(12):
        k = min(1.0, (t + 1) / 8)
        f = np.zeros((H, W), np.uint8)
        hh = max(4, int(PH * k) // 2 * 2)
        g = base.copy()
        drawing(g, int(len(allp) * max(0, (t - 5) / 6)))
        top = cy - hh // 2 - 4
        f[top:top + hh + 8] = g[cy - hh // 2 - 4:cy + hh // 2 + 4] if hh < PH else g[top:top + hh + 8]
        if hh < PH:
            # wałki przy krawędziach odsłonięcia
            f[top:top + 5] = g[y0 - 3:y0 + 2]
            f[top + hh + 3:top + hh + 8] = g[y0 + PH - 2:y0 + PH + 3]
        ins.append(f)
    tape("plate_schematic_in", ins, 12, 30, False, 7, (cx, cy), 6, ICON, "prize_plate",
         "pergamin planu rozwija się od środka (kl. 7 = pełny), rysunek koła zębatego wyrysowuje się w bordo; "
         "wyjście = od tyłu", extra={"next": "plate_schematic_loop"})
    loops = []
    for t in range(16):
        g = base.copy()
        drawing(g, len(allp), hot=int(t / 16 * len(allp)))
        loops.append(g)
    tape("plate_schematic_loop", loops, 8, 12, True, None, (cx, cy), 6, ICON, "prize_plate",
         "pętla: rozżarzony odcinek (blood) biegnie po rysunku planu; kl. 0 = stan „ogranicz ruch”")


# ------------------------------------------------------------------ napisy (siatka g)
class Text:
    def __init__(s, lines, rot=-3.0, gap=4):
        s.words = [Word(t, cap, rise=0) for t, cap in lines]
        s.rot = rot
        hs = [w.h_px for w in s.words]
        tot = sum(hs) + gap * (len(hs) - 1)
        y = -tot / 2
        s.cy = []
        for h in hs:
            s.cy.append(y + h / 2)
            y += h + gap
        s.w = max(w.w_px for w in s.words)
        s.h = tot

    def masks(s, W, H, cx, cy, scale=1.0, jit=None, bob=None):
        """→ maska liter (int: numer litery+1) na płótnie W×H g."""
        out = np.zeros((H, W), np.int16)
        k = 0
        for wd, ly in zip(s.words, s.cy):
            for li, (_, _, _, polys) in enumerate(wd.letters):
                if not polys:
                    continue
                jx, jy = (jit or {}).get(k, (0, 0))
                jy += (bob or {}).get(k, 0)
                a = math.radians(s.rot)
                ox, oy = -ly * math.sin(a) * scale, ly * math.cos(a) * scale
                m = wd.render_polys(W, H, cx + ox + jx, cy + oy + jy, polys, scale=scale, rot=s.rot)
                out[m & (out == 0)] = k + 1
                k += 1
        s.n = k
        return out


def shade(M, kind, mode=None, shine=None, halo=0, drips=None):
    """M: numery liter → indeksy tokenów. mode: None | 'bone' | 'hot'."""
    H, W = M.shape
    top_, mid, low, bot, lit, corner, dark, dripc, haloc = RAMP[kind]
    m = M > 0
    g = np.zeros((H, W), np.uint8)
    if mode == "bone":
        g[m] = C("bone")
    else:
        V = np.zeros((H, W), float)
        for i in range(1, M.max() + 1):
            mi = M == i
            if not mi.any():
                continue
            ys = np.nonzero(mi.any(1))[0]
            y0, y1 = ys.min(), ys.max()
            V[mi] = ((np.arange(H)[:, None] - y0) / max(1, y1 - y0) * np.ones((1, W)))[mi]
        g[m] = C(bot)
        g[m & (V < 0.82)] = C(low)
        g[m & (V < 0.55)] = C(mid)
        g[m & (V < 0.22)] = C(top_)
        upm = np.zeros_like(m); upm[1:] = m[:-1]
        lfm = np.zeros_like(m); lfm[:, 1:] = m[:, :-1]
        dnm = np.zeros_like(m); dnm[:-1] = m[1:]
        rtm = np.zeros_like(m); rtm[:, :-1] = m[:, 1:]
        t_ = m & ~upm
        g[m & (~dnm | ~rtm) & ~t_] = C(dark)
        g[t_] = C(lit)
        g[t_ & ~lfm] = C(corner)
        if mode == "hot":
            g[m & (V < 0.6)] = C("bone-shade")
            g[t_] = C("bone")
        if shine is not None:
            Y, X = np.mgrid[0:H, 0:W]
            dd = X + Y * 0.5 - shine
            g[m & (dd >= 0) & (dd < 3)] = C("bone-shade")
            g[m & (dd >= 0) & (dd < 3) & t_] = C("bone")
    if drips:
        for (x, y, L, drop) in drips:
            for k in range(L):
                if 0 <= y + k < H and g[y + k, x] == 0:
                    g[y + k, x] = C(dripc)
            if L > 2 and 0 <= y + L - 1 < H:
                g[y + L - 1, x] = C(dripc)
                if x + 1 < W and g[y + L - 1, x + 1] == 0:
                    g[y + L - 1, x + 1] = C(dripc)
            if drop is not None and 0 <= drop < H:
                g[drop, x] = C(dripc)
                if drop + 1 < H:
                    g[drop + 1, x] = C(dripc)
    out = outline(g, "void", "ink")
    if kind in ("jackpot", "schematic") and mode is None:
        ring2 = dil(out > 0) & (out == 0)
        out[ring2] = C("scab-deep" if kind == "jackpot" else "scab-dark")
        out[dil(out > 0) & (out == 0)] = C("void")
    if halo:
        hm = dil(out > 0, halo) & (out == 0)
        b = bayer(H, W, halo)
        out[hm & (b < 0.38)] = C(haloc)
    return out


def bottom_cols(M, n, seed):
    m = M > 0
    b = m & ~np.vstack([m[1:], np.zeros((1, m.shape[1]), bool)])
    ys, xs = np.nonzero(b)
    lower = ys >= np.percentile(ys, 55)
    cand = list(zip(xs[lower], ys[lower]))
    r = np.random.RandomState(seed)
    r.shuffle(cand)
    used, out = set(), []
    for x, y in cand:
        if any(abs(x - u) < 4 for u in used):
            continue
        used.add(x)
        out.append((int(x), int(y) + 2))
        if len(out) == n:
            break
    return out


def title_tapes(kind, lang, lines, prefix, frame_pad=(1.6, 1.5), dripn=7, loopN=24, bump=False, rot=-3.0,
                pos=TITLE, layer="prize_title"):
    T = Text(lines, rot=rot)
    W = int(T.w * frame_pad[0] + 16) // 2 * 2
    H = int(T.h * frame_pad[1] + 22) // 2 * 2
    cx, cy = W / 2, H / 2 - 5
    base = T.masks(W, H, cx, cy)
    nl = T.n
    dcols = bottom_cols(base, dripn, 11 + KINDS.index(kind))
    r = np.random.RandomState(21)
    dph = [r.randint(loopN) for _ in dcols]
    dmax = [r.randint(4, 9) for _ in dcols]

    def drips_at(t, grow=1.0):
        out = []
        for (x, y), ph, mx in zip(dcols, dph, dmax):
            k = ((t + ph) % loopN) / loopN
            L = int(round(1 + (mx - 1) * min(1, k / 0.7) * grow))
            drop = None
            if k >= 0.7:
                L = int(round(1 + (mx - 1) * (1 - (k - 0.7) / 0.3) * grow))
                drop = y + mx + int((k - 0.7) / 0.3 * 14)
            out.append((x, y, max(1, L), drop if grow >= 1 else None))
        return out

    # IN: 16 kl. 30 fps; kl. 2 = wbicie
    sc = [1.55, 1.22, 0.92, 1.07, 1.02, 0.98]
    deb = Parts(31, 14 if kind != "jackpot" else 24, ["scab", "blood", "scab-dark", "bone-shade"], 0.35, cx, cy + T.h * 0.3,
                T.w * 0.4, 3.0, size=(1, 2), cell=1, t0=2, up=1.4)
    ins = []
    rj = np.random.RandomState(5)
    jl = rj.choice(nl, 2, replace=False)
    for t in range(16):
        s = sc[t] if t < len(sc) else 1.0
        jit = {}
        if 6 <= t <= 11:
            a = 1 if t < 10 else 0
            jit = {int(jl[0]): (a * (1 if t % 2 else -1), 0), int(jl[1]): (0, a * (1 if t % 2 == 0 else -1))}
        M = T.masks(W, H, cx, cy, scale=s, jit=jit)
        mode = "bone" if t == 0 else ("hot" if t == 1 else None)
        grow = max(0.0, (t - 8) / 7) if t >= 8 else 0.0
        f = shade(M, kind, mode=mode, drips=drips_at(0, grow) if t >= 9 else None, halo=0 if t < 3 else 1)
        deb.draw(f, t)
        ins.append(f)
    k_in = "%s_in_%s" % (prefix, lang)
    nk = "%s_loop_%s" % (prefix, lang)
    tape(k_in, ins, grid_cols(16, W), 30, False, 2, (int(cx), int(cy)), 6, pos, layer,
         "wbicie napisu: kl. 0 sylwetka w kości ×1,55, kl. 1 rozżarzony ×1,22, kl. 2 uderzenie ×0,92 (hit), skok 1,07 → 1,0, "
         "drganie 2 liter kl. 6–11, odłamki, zacieki rosną od kl. 9; po końcu pętla od kl. 0", lang=lang,
         extra={"next": prefix.split("_")[0] + "_loop"})
    loops = []
    for t in range(loopN):
        ph = 2 * math.pi * t / loopN
        bob = {i: int(round(math.sin(ph + i * 0.8))) for i in range(nl)}
        M = T.masks(W, H, cx, cy, bob=bob)
        shine = (t / 10.0) * (W + H) - 10 if t < 10 else None
        loops.append(shade(M, kind, shine=shine, drips=drips_at(t), halo=1 if (t // 3) % 4 else 2))
    tape(nk, loops, grid_cols(loopN, W), 12, True, None, (int(cx), int(cy)), 6, pos, layer,
         "pętla: litery falują o 1 piksel (fala od lewej), połysk przebiega kl. 0–9, poświata pulsuje, zacieki rosną i "
         "odrywają się krople; kl. 0 = stan „ogranicz ruch”", lang=lang)
    if bump:
        bs = []
        for t, s in enumerate([1.12, 1.07, 1.03, 1.0]):
            M = T.masks(W, H, cx, cy, scale=s)
            bs.append(shade(M, kind, mode="hot" if t == 0 else None, halo=2, drips=drips_at(0)))
        tape("%s_bump_%s" % (prefix, lang), bs, 4, 30, False, 0, (int(cx), int(cy)), 6, pos, layer,
             "uderzenie napisu (zamiast pętli na 4 klatki, potem pętla od kl. 0): rozżarzony ×1,12 → 1,0", lang=lang)
    # OUT: 14 kl. 30 fps
    outs = []
    M0 = T.masks(W, H, cx, cy)
    f0 = shade(M0, kind, drips=drips_at(0))
    rc = np.random.RandomState(9).uniform(0, 1, W)
    for t in range(14):
        if t == 0:
            outs.append(shade(M0, kind, mode="bone"))
            continue
        if t == 13:
            outs.append(np.zeros((H, W), np.uint8))
            continue
        k = t / 12.0
        g = np.zeros_like(f0)
        for x in range(W):
            sh = int((k ** 1.6) * (4 + rc[x] * 26))
            if sh < H:
                g[sh:, x] = f0[:H - sh, x]
        Y = np.arange(H)[:, None] / H
        g[bayer(H, W) < (k * 1.5 - (1 - Y) * 0.4)] = 0
        outs.append(g)
    tape("%s_out_%s" % (prefix, lang), outs, grid_cols(14, W), 30, False, 0, (int(cx), int(cy)), 6, pos, layer,
         "wyjście: kl. 0 błysk (sylwetka w kości), potem kolumny liter spływają w dół i kruszą się; ostatnia pusta", lang=lang)
    # zaczep liczby „+N”: pod napisem
    bb = np.nonzero((base > 0).any(1))[0]
    return dict(text_bottom_frame=int(bb.max()), frame_center=[int(cx), int(cy)], frame=[W, H])


def main():
    if os.path.isdir(OUT):
        for f in os.listdir(OUT):
            if f.endswith(".png"):
                os.remove(os.path.join(OUT, f))
    num = {}
    for kind in KINDS:
        impact(kind)
        icon_tapes(kind)
        for lang in ("pl", "en"):
            info = title_tapes(kind, lang, TITLES[kind][lang], "title_%s" % kind, bump=(kind == "jackpot"))
            # liczba „+N”: środek 12 px pod dolną krawędzią liter (px ekranu)
            yb = TITLE[1] + (info["text_bottom_frame"] - info["frame_center"][1]) * 6
            num["%s_%s" % (kind, lang)] = [TITLE[0], yb + 12 + 36]
    rays("red")
    rays("souls")
    jackpot_ring()
    plate()
    for lang in ("pl", "en"):
        title_tapes("jackpot", lang, [(TAG[lang], 14)], "tag_triple", frame_pad=(1.6, 1.7), dripn=3, loopN=12,
                    rot=-8.0, pos=TAG_POS, layer="prize_tag")
    META["_anchors"] = {"icon": list(ICON), "title": list(TITLE), "tag": list(TAG_POS), "number_center": num,
                        "number_note": "środek liczby „+N” (px ekranu; Label w BTSilkscreenPL, wys. wersalika ok. 48 px, "
                                       "kolor jak napis); dla schematu – nazwa Maszyny"}
    os.makedirs(os.path.dirname(META_F), exist_ok=True)
    json.dump(META, open(META_F, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    mb = sum(m["frame"][0] * m["frame"][1] * m["frames"] * 4 for k, m in META.items() if not k.startswith("_")) / 1048576
    print("%d taśm, ok. %.1f MB klatek (bez pustych pól atlasu)" % (len(META) - 1, mb))
    if "--sheet" in sys.argv:
        sheet(sys.argv[sys.argv.index("--sheet") + 1])


def sheet(path):
    """Arkusz kluczowych klatek: złożenie kl. pętli na tle + taśmy uderzeniowe (1:2 ekranu)."""
    def frame(key, i):
        m = META[key]
        im = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
        fw, fh = m["frame"]
        c, r = i % m["grid"][0], i // m["grid"][0]
        return im[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw]

    def comp(canvas, key, i):
        m = META[key]
        a = frame(key, i)
        s = m["display_scale"] // 1
        a = a.repeat(s, 0).repeat(s, 1)
        x = int(m["pos"][0] - m["anchor"][0] * s)
        y = int(m["pos"][1] - m["anchor"][1] * s)
        if m["layer"] == "prize_impact":
            x, y = 0, 0
        im = Image.fromarray(a, "RGBA")
        canvas.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))

    shots = []
    bg = tuple(LUT[C("void-2")])
    for kind in KINDS:
        for lang, li in (("pl", 6), ("en", 0)):
            if kind != "jackpot" and lang == "en" and kind not in ("schematic",):
                continue
            seq = [("in", 0), ("in", 2), ("in", 6), ("loop", li), ("out", 5)]
            for ph, i in seq:
                c = Image.new("RGBA", (1400, 1080), bg)
                if ph == "loop":
                    comp(c, "rays_%s_loop" % ("souls" if kind == "souls" else "red"), i % 16)
                    if kind == "jackpot":
                        comp(c, "ring_jackpot_loop", i % 16)
                    if kind == "schematic":
                        comp(c, "plate_schematic_loop", i % 16)
                    comp(c, "icon_%s_loop" % kind, 0)
                    comp(c, "title_%s_loop_%s" % (kind, lang), i)
                    if kind == "jackpot":
                        comp(c, "tag_triple_loop_%s" % lang, 0)
                elif ph == "in" and i == 0:
                    comp(c, "impact_%s" % kind, 1)
                    comp(c, "title_%s_in_%s" % (kind, lang), 0)
                else:
                    if kind == "schematic":
                        comp(c, "plate_schematic_in", min(11, i + 3))
                    comp(c, "icon_%s_%s" % (kind, ph), min(i, 13))
                    comp(c, "title_%s_%s_%s" % (kind, ph, lang), i)
                shots.append(c.resize((700, 540), Image.NEAREST))
    cols = 5
    rows = (len(shots) + cols - 1) // cols
    out = Image.new("RGBA", (cols * 704, rows * 544), (0, 0, 0, 255))
    for i, s in enumerate(shots):
        out.paste(s, ((i % cols) * 704, (i // cols) * 544))
    out.save(path)
    print("arkusz:", path)


if __name__ == "__main__":
    main()
