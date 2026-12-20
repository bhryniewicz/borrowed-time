#!/usr/bin/env python3
"""Komunikat po 3 czaszkach v2 – „OSTATECZNA PRÓBA / CIĄGNIJ WAJCHĘ” (EN „FINAL TRIAL / PULL THE LEVER”), 17.12.2026.

Pikselowy język UI gry zamiast malowanych filigranów (uwagi autora): litery z BTSilkscreenPL w rozdzielczości fontu,
skalowane całkowicie (napis ×4 lp, podtytuł ×3 lp; taśma ×3 NEAREST w grze → 12 / 9 px ekranu na piksel),
twarde krawędzie, alfa 0/255, cieniowanie pasami, obrys 1 piksel `void`. Pas = żelazna belka (ramka void + wewnętrzna
scab/scab-dark, nity), ornamenty = zakrwawione kolce na krawędziach belki, czaszka = ikona 14×12 px. Tylko 21 tokenów;
`alarm` wyłącznie w klatce 0 taśmy `uderzenie`.

Kontrakt bez zmian (tasmy.json: pliki, rozmiary klatek, siatki, liczby klatek, fps, hit_frame, zaczepy) – kod
`scripts/ui/j4/reel_bonus_banner.gd` działa bez zmian. Wynik: tasmy/, statyczne/, sheet_v2.png (arkusz kontrolny).
v3 (17.12.2026, uwagi autora): czaszki wróciły z v1 (gen.py Skull, przemalowane do tokenów, oczy bordo), napis
krojem v1 (text.py, pióro) na siatce 2 lp zamiast Silkscreen 4 lp, podtytuł 1 wiersz siatki niżej (odstęp od napisu).
Uruchom: python3 gen_v2.py [--sheet <plik.png>]   (gen.py = v1 malowana, historyczna)
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from text import letter_masks  # noqa: E402  krój v1 (pióro), tu tylko maski

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
FONT = os.path.join(REPO, "assets", "fonts", "BTSilkscreenPL.ttf")
META = json.load(open(os.path.join(HERE, "tasmy.json"), encoding="utf-8"))
TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))
       ["color"]["tokens"] if t["value"].startswith("#")}
NAMES = [None] + sorted(TOK)                    # indeks 0 = przezroczysty
IDX = {n: i for i, n in enumerate(NAMES)}
LUT = np.zeros((len(NAMES), 4), np.uint8)
for n, v in TOK.items():
    LUT[IDX[n]] = [int(v[1:3], 16), int(v[3:5], 16), int(v[5:7], 16), 255]

TEXT = {"pl": (["OSTATECZNA", "PRÓBA"], "CIĄGNIJ WAJCHĘ"), "en": (["FINAL", "TRIAL"], "PULL THE LEVER")}
# grupy liter (indeksy liter bez spacji) na 10 uderzeń z tasmy.json; ostatnia = kulminacja
GROUPS = {"pl": [[0, 1], [2, 3], [4, 5], [6, 7], [8, 9], [10], [11], [12], [13], [14]],
          "en": [[i] for i in range(10)]}
G_T, G_S, G_O = 2, 3, 4                         # piksel napisu, podtytułu, ornamentów/czaszki/pasa (w lp)


def C(n):
    return IDX[n]


# ------------------------------------------------------------------ narzędzia (siatka = tablica indeksów tokenów)
def up(g, k):
    return np.kron(g, np.ones((k, k), g.dtype))


def rgba(g):
    return LUT[g]


def dil(m):
    p = np.pad(m, 1)
    out = np.zeros_like(m)
    for dy in (0, 1, 2):
        for dx in (0, 1, 2):
            out |= p[dy:dy + m.shape[0], dx:dx + m.shape[1]]
    return out


def outline(g, col="void", shadow="ink"):
    """Obrys 1 piksel + cień 1 piksel w dół (pod obrysem)."""
    m = g > 0
    ring = dil(m) & ~m
    out = g.copy()
    if shadow:
        sh = np.zeros_like(m)
        sh[1:] = (m | ring)[:-1]
        out[sh & ~m & ~ring] = C(shadow)
    out[ring] = C(col)
    return out


def blit(dst, src, x, y):
    """Nakłada src (indeksy) na dst w (x, y) z przycięciem; 0 = przezroczyste."""
    h, w = src.shape
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(dst.shape[1], x + w), min(dst.shape[0], y + h)
    if x1 <= x0 or y1 <= y0:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    d[s > 0] = s[s > 0]


def font_rows(s):
    """Bitmapa napisu (10 wierszy: 0–2 akcent, 3–7 wersaliki, 8–9 ogonek) i x-y kolejnych liter."""
    f = ImageFont.truetype(FONT, 8)
    im = Image.new("1", (8 * len(s) + 8, 24))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text((1, 6), s, font=f, fill=1)
    a = np.array(im)[7:17]
    xs = np.nonzero(a.any(0))[0]
    a = a[:, xs.min():xs.max() + 1]
    # maski liter: kolejne kolumny od lewej krawędzi każdej litery
    letters = []
    x = 1
    for i, ch in enumerate(s):
        w0 = d.textlength(s[:i], font=f)
        w1 = d.textlength(s[:i + 1], font=f)
        if ch != " ":
            letters.append((int(round(w0)) + 1 - xs.min(), int(round(w1)) + 1 - xs.min()))
    return a.astype(bool), letters


# ------------------------------------------------------------------ napis
# v3 (17.12.2026, uwagi autora): krój z v1 (text.py – litery „łamane” szerokim piórem) na siatce 2 lp zamiast
# Silkscreen 4 lp; maska binarna (bez półprzezroczystości), cieniowanie pasami w 21 tokenach, obrys void.
NW, NH = META["tapes"]["napis_in_pl"]["frame"]   # 328×102
NG = (NW // G_T, NH // G_T + 1)                    # siatka 164×52
T_UNIT, T_NIB = 1.8, (1.2, 0.6)                    # jednostka kroju (px siatki) i stalówka
T_BASE = (14, 32)                                  # linia bazowa wierszy w siatce (wersaliki 13 wierszy nad nią)
CAP = 13


class Title:
    def __init__(self, lang):
        lines, _ = TEXT[lang]
        self.mask = np.zeros((NG[1], NG[0]), bool)
        self.letter = np.full((NG[1], NG[0]), -1, int)
        self.row = np.zeros((NG[1], NG[0]), int)      # wiersz litery (<0 akcent, 0 = góra wersalików)
        k = 0
        for li, s in enumerate(lines):
            ms, _, by = letter_masks(s, T_UNIT, gap=1.4, nib=T_NIB)
            un = np.any(ms, 0)
            xs = np.nonzero(un.any(0))[0]
            dx = (NG[0] - (xs.max() - xs.min() + 1)) // 2 - xs.min()
            dy = T_BASE[li] - by
            for m in ms:
                ys_, xs_ = np.nonzero(m)
                Y, X = ys_ + dy, xs_ + dx
                ok = (Y >= 0) & (Y < NG[1]) & (X >= 0) & (X < NG[0])
                Y, X = Y[ok], X[ok]
                self.mask[Y, X] = True
                self.letter[Y, X] = k
                self.row[Y, X] = Y - (T_BASE[li] - CAP)
                k += 1
        self.n = k
        bot = np.zeros_like(self.mask)
        bot[:-1] = self.mask[:-1] & ~self.mask[1:]
        self.bottom = bot
        self.base = T_BASE

    def shade(self, vis, mode=None, shine=None):
        g = np.zeros(self.mask.shape, np.uint8)
        r = self.row
        body = np.where(r <= 5, C("blood"), C("scab"))   # pasy: blood (góra) → scab (dół)
        g[vis] = body[vis]
        top = vis & ~np.pad(vis, ((1, 0), (0, 0)))[:-1]
        left = vis & ~np.pad(vis, ((0, 0), (1, 0)))[:, :-1]
        g[top] = C("flesh-dark")                          # górna krawędź kreski = przygaszone światło
        g[top & left & (r <= 4)] = C("bone-shade")        # światło z lewej-góry: narożniki w górnym pasie
        if shine is not None:
            cols = np.arange(g.shape[1])[None, :] - np.arange(g.shape[0])[:, None]
            band = vis & (cols >= shine) & (cols < shine + 5)
            g[band & (r <= 3)] = C("bone-shade")
            g[band & (r > 3)] = C("blood")
        if mode is not None:
            g[mode == 1] = C("bone")                     # błysk uderzenia
            g[mode == 2] = C("blood")
        return g


def frame_from_grid(gs, k=G_T, h=NH, w=NW, ox=0, oy=0):
    big = up(gs, k)
    out = np.zeros((h, w), np.uint8)
    blit(out, big, ox, oy)
    return out


def napis_frames(lang):
    T = Title(lang)
    hits = META["hits"][lang]
    groups = GROUPS[lang]
    hit_of = {}
    for gi, grp in enumerate(groups):
        for li in grp:
            hit_of[li] = hits[gi]
    climax = hits[-1]
    lh = np.vectorize(lambda v: hit_of.get(v, 999))(T.letter)
    rs = np.random.RandomState(11)
    debris = []                                      # [x, y, vx, vy, start, col] w g-pikselach
    for gi, grp in enumerate(groups):
        cols = np.nonzero(np.isin(T.letter, grp).any(0))[0]
        rows = np.nonzero(np.isin(T.letter, grp).any(1))[0]
        n = 6 if gi == len(groups) - 1 else 2
        for _ in range(n):
            x = rs.uniform(cols.min(), cols.max() + 1)
            debris.append([x, rows.max() + 1, rs.uniform(-2.8, 2.8), rs.uniform(-3.6, -1.2), hits[gi],
                           rs.choice([C("scab"), C("blood"), C("scab-dark")])])
    if len(groups) and True:                         # kulminacja: odłamki z całej szerokości
        cols = np.nonzero(T.mask.any(0))[0]
        for _ in range(8):
            debris.append([rs.uniform(cols.min(), cols.max()), T.base[1] - 6, rs.uniform(-4, 4), rs.uniform(-4.4, -1.6),
                           climax, rs.choice([C("scab"), C("blood"), C("bone-shade")])])
    # zacieki: kilka kolumn dolnej krawędzi drugiego wiersza
    bcols = [(y, x) for y, x in zip(*np.nonzero(T.bottom)) if y >= T.base[1] - 2 and T.row[y, x] >= 0]
    rs.shuffle(bcols)
    drips = bcols[:6]
    drip_t = [climax + 4 + 5 * i for i in range(len(drips))]

    def compose(f, mode_full=None, shine=None, drip_len=None, extra=None):
        vis = T.mask & (lh <= f + 1)
        mode = np.zeros(T.mask.shape, int)
        mode[T.mask & (lh == f)] = 1
        mode[T.mask & (lh == f - 1)] = 2
        if mode_full is not None:
            mode[vis] = mode_full
        pre = T.mask & (lh == f + 1)                  # litera nad miejscem, klatkę przed uderzeniem
        g = T.shade(vis & ~pre, mode, shine)
        if pre.any():
            gp = T.shade(pre)
            gp = np.vstack([gp[4:], np.zeros((4, gp.shape[1]), gp.dtype)])
            g[gp > 0] = gp[gp > 0]
        if drip_len is not None:
            for (y, x), L in zip(drips, drip_len):
                for i in range(L):
                    if y + 1 + i < g.shape[0]:
                        g[y + 1 + i, x] = C("blood") if i == L - 1 else C("scab")
        g = outline(g)
        if extra is not None:
            for x, y, c in extra:
                if 0 <= y < g.shape[0] and 0 <= x < g.shape[1] and g[y, x] == 0:
                    g[y, x] = c
        return frame_from_grid(g)

    def debris_at(f):
        pts = []
        for x, y, vx, vy, t0, c in debris:
            t = f - t0
            if 0 < t <= 6:
                pts.append((int(round(x + vx * t)), int(round(y + vy * t + 0.7 * t * t)), c))
        return pts

    def dlen(f):
        return [0 if f < t else min(4, 1 + (f - t) // 3) for t in drip_t]

    n_in = META["tapes"]["napis_in_pl"]["frames"]
    fin = []
    for f in range(n_in):
        fin.append(compose(f, 1 if f == climax else (2 if f == climax + 1 else None),
                           drip_len=dlen(f), extra=debris_at(f)))
    rest_len = dlen(n_in - 1)
    # pętla 30 kl. @15: kropla odrywa się z najdłuższego zacieku (kl. 6–12), połysk po literach (kl. 19–28)
    loop = []
    dy0, dx0 = drips[0]
    for f in range(30):
        shine = None
        if 19 <= f <= 28:
            shine = int((f - 19) / 9 * (NG[0] + 14)) - 14
        ex = []
        if 6 <= f <= 11:
            ex += [(dx0, dy0 + rest_len[0] + 1 + 2 * (f - 6) + q, C("blood")) for q in (0, 1)]
        if f == 12:
            ex += [(dx0 - 2, NG[1] - 3, C("scab")), (dx0 + 2, NG[1] - 3, C("scab")), (dx0 - 1, NG[1] - 2, C("scab-dark")), (dx0 + 1, NG[1] - 2, C("scab-dark"))]
        loop.append(compose(999, shine=shine, drip_len=rest_len, extra=ex))
    # wyjście 15 kl.: błysk, potem kolumny spływają w dół i znikają; ostatnia pusta
    out = []
    speeds = np.random.RandomState(5).uniform(0.6, 1.0, NG[0])
    base_vis = T.mask
    for e in range(15):
        if e == 14:
            out.append(np.zeros((NH, NW), np.uint8))
            continue
        if e <= 1:
            out.append(compose(999, 1 if e == 0 else 2, drip_len=rest_len))
            continue
        g0 = T.shade(base_vis, np.where(base_vis, 2, 0))
        g0[base_vis & (T.row >= 4)] = C("scab")
        g = np.zeros_like(g0)
        cut = int((e - 2) * 2.8)                      # od góry zjadane wiersze
        for x in range(g.shape[1]):
            off = int(2 * ((e - 1) ** 1.6) * speeds[x // 2])
            col = g0[:, x].copy()
            col[:cut] = 0
            if off < g.shape[0]:
                g[off:, x] = col[:g.shape[0] - off]
        out.append(frame_from_grid(outline(g)))
    return fin, loop, out


# ------------------------------------------------------------------ podtytuł
SW, SH = META["tapes"]["podtytul_in_pl"]["frame"]   # 288×36
SGW, SGH = SW // G_S, SH // G_S                       # 96×12


def podtytul_frames(lang):
    a, _ = font_rows(TEXT[lang][1])
    a = a[3:]                                          # bez strefy akcentu (brak akcentów u góry)
    chev = np.array([[1, 0, 0], [1, 1, 0], [0, 1, 1], [1, 1, 0], [1, 0, 0]], bool)
    gap, n_ch = 2, 3
    W = a.shape[1] + gap + n_ch * 4 - 1
    x0 = (SGW - W) // 2
    y0 = 3                                             # v3: niżej – odstęp od 2. wiersza napisu

    def make(f, pulse=False, chev_hot=None, reveal=None):
        g = np.zeros((SGH, SGW), np.uint8)
        for r in range(a.shape[0]):
            for c in range(a.shape[1]):
                if a[r, c]:
                    col = "flesh" if r < 3 else "flesh-dark"
                    if r == 0 or not a[r - 1, c]:
                        col = "bone" if pulse else "bone-shade"
                    if r >= 5:
                        col = "flesh-dark"
                    g[y0 + r, x0 + c] = C(col)
        cx = x0 + a.shape[1] + gap
        for j in range(n_ch):
            hot = chev_hot is not None and j == chev_hot
            for r in range(5):
                for c in range(3):
                    if chev[r, c]:
                        g[y0 + r, cx + j * 4 + c] = C("blood" if (hot or pulse) else "scab")
            if hot:
                g[y0 + 2, cx + j * 4 + 2] = C("bone-shade")
        g = outline(g, "scab" if pulse else "void", shadow="ink")
        if reveal is not None:
            mid = SGW / 2
            half = reveal * (W + 4) / 2
            cols = np.arange(SGW)
            g[:, np.abs(cols + 0.5 - mid) > half] = 0
            edge = (np.abs(cols + 0.5 - mid) <= half) & (np.abs(cols + 0.5 - mid) > half - 1)
            for x in np.nonzero(edge)[0]:
                g[:, x][g[:, x] > 0] = C("bone")
        return up(g, G_S)

    fin = [make(0, reveal=(k + 1) / 6) for k in range(5)] + [make(0)]
    loop = []
    for f in range(30):
        pulse = f in (4, 5, 19, 20)
        hot = None
        for s in (6, 21):
            if s <= f < s + 2 * n_ch:
                hot = (f - s) // 2
        loop.append(make(f, pulse, hot))
    return fin, loop


# ------------------------------------------------------------------ pas
PW, PH = META["tapes"]["pas_in"]["frame"]           # 480×102


def pas_frames():
    rows = 25
    gw = PW // G_O
    full = np.full((rows, gw), C("void-2"), np.uint8)
    spec = {0: "void", 1: "scab", 2: "scab-dark", 3: "iron-shadow", rows - 4: "wall-seam", rows - 3: "scab-dark",
            rows - 2: "scab", rows - 1: "void"}
    for r, n in spec.items():
        full[r] = C(n)
    full[12, :] = C("pause-stripe")                    # szew środkowy blachy
    for x in range(6, gw, 14):                          # nity
        for y in (4, rows - 6):
            full[y, x] = C("panel")
            full[y, x - 1] = C("ash-light")
    rs = np.random.RandomState(3)
    for _ in range(26):                                 # zaschnięte plamy (rzadki dither scab-deep)
        cx, cy = rs.randint(2, gw - 2), rs.randint(5, rows - 6)
        for dy in range(-1, 2):
            for dx in range(-2, 3):
                if (dx + dy) % 2 == 0 and rs.rand() < 0.6 and full[cy + dy, cx + dx] == C("void-2"):
                    full[cy + dy, cx + dx] = C("scab-deep")
    heights = [2, 5, 9, 13, 17, 21, 24, 25]
    frames = []
    for h in heights:
        g = np.zeros((rows, gw), np.uint8)
        if h < 7:
            top = (rows - h) // 2
            for i in range(h):
                edge = i == 0 or i == h - 1
                g[top + i] = C("void") if (edge and h > 2) else C("blood" if i == h // 2 else "scab")
        else:
            top = (rows - h) // 2
            half = h // 2
            g[top:top + half] = full[:half]
            g[top + half:top + h] = full[rows - (h - half):]
        frames.append(frame_from_grid(g, G_O, PH, PW, 0, 1))
    return frames


# ------------------------------------------------------------------ ornamenty (kolce)
OW, OH = META["tapes"]["ornament_l_in"]["frame"]    # 240×153
SPIKE = [".t.", ".u.", ".m.", "lmr", "lmr"]          # od czubka; t = czubek (krew), u = pod czubkiem


def spike_grid(h, tip_flash=False, lit=False):
    rows = SPIKE[-h:] if h > 0 else []
    g = np.zeros((len(rows), 3), np.uint8)
    cmap = {"t": "bone-shade" if tip_flash else "blood", "u": "scab", "m": "panel",
            "l": "bone-shade" if lit else "ash-light", "r": "wall-seam"}
    for r, s in enumerate(rows):
        for c, ch in enumerate(s):
            if ch != ".":
                g[r, c] = C(cmap[ch])
    return g


def ornament_frames(side):
    gw, gh = OW // G_O, OH // G_O + 1                  # 60×39
    top_base, bot_base = 25, 126                       # krawędzie belki w lp ramki
    xs = [240 - 20 - 32 * i for i in range(7)]         # środki kolców w lp (ramka L), od środka na bok
    if side == "r":
        xs = [240 - x for x in xs]

    def make(heights, flash=(), lit=()):
        out = np.zeros((OH, OW), np.uint8)
        for i, (x, h) in enumerate(zip(xs, heights)):
            if h <= 0:
                continue
            sg = spike_grid(h, i in flash, i in lit)
            sg = np.pad(sg, 1)
            m = sg > 0
            ring = dil(m) & ~m
            sg[ring] = C("void")
            sg = sg[:-1]                               # bez obrysu przy belce (kolec wyrasta z niej)
            big = up(sg, G_O)
            gx = x - big.shape[1] // 2
            blit(out, big, gx, top_base - big.shape[0])
            dg = np.flipud(np.pad(spike_grid(h, i in flash, i in lit), 1))
            dmask = dg > 0
            dring = dil(dmask) & ~dmask
            dg[dring] = C("void")
            dg = dg[1:]
            blit(out, up(dg, G_O), gx, bot_base)
        return out

    fin = []
    for f in range(30):
        hs, fl = [], []
        for i in range(7):
            s = 2 + 3 * i
            h = 0 if f < s else min(5, (f - s + 1) * 2 - 1 if f - s < 2 else 5)
            hs.append(h)
            if f == s + 2:
                fl.append(i)
        fin.append(make(hs, fl))
    loop = []
    for f in range(30):
        lit = [i for i in range(7) if f in (1 + 2 * i, 2 + 2 * i)]
        loop.append(make([5] * 7, (), lit))
    return fin, loop


# ------------------------------------------------------------------ czaszka i uderzenie
SKULL = ["...XXXXXXXX...",
         ".XXXXXXXXXXXX.",
         "XXXXXXXXXXXXXX",
         "XXEEEXXXXEEEXX",
         "XEEEEXXXXEEEEX",
         "XEEEEXXXXEEEEX",
         "XXEEXXNNXXEEXX",
         ".XXXXXNNXXXXX.",
         "..XXXXXXXXXX..",
         "..TxTxTxTxTx..",
         "..JJJJJJJJJJ..",
         "...JJJJJJJJ..."]


def skull_grid(eyes="off", jaw=0, sparks=()):
    gw, gh = 16, 20
    g = np.zeros((gh, gw), np.uint8)
    ox, oy = 1, 6
    for r, s in enumerate(SKULL):
        for c, ch in enumerate(s):
            if ch == ".":
                continue
            y = oy + r + (jaw if ch in "J" or (ch in "Tx" and False) else 0)
            x = ox + c
            if ch in "X":
                col = "flesh"
                if r <= 1 or c <= 1:
                    col = "bone-shade"
                if c >= 12 or r >= 8:
                    col = "flesh-dark"
            elif ch == "E":
                col = "void-deep"
            elif ch == "N":
                col = "scab-deep"
            elif ch == "T":
                col = "bone-shade"
            elif ch == "x":
                col = "void-deep"
            elif ch == "J":
                col = "flesh-dark" if r == 11 else "flesh"
            g[y, x] = C(col)
    if jaw:
        for c in range(2, 12):
            g[oy + 10, ox + c] = C("void-deep")       # szczelina otwartej szczęki
    # oczy: oczodoły (3,2)-(5,4) i (3,9)-(5,12) w SKULL
    for ex in (2, 10):
        cx, cy = ox + ex, oy + 4
        if eyes == "off":
            continue
        if eyes in ("ember1", "ember2"):
            g[cy, cx] = C("scab-deep" if eyes == "ember1" else "scab")
            continue
        g[cy, cx] = C("scab")
        g[cy, cx + 1] = C("scab")
        g[cy + 1, cx] = C("blood")
        g[cy + 1, cx + 1] = C("blood")
        if eyes in ("flash",):
            g[cy:cy + 2, cx:cx + 2] = C("bone")
        elif eyes == "lit":
            g[cy + 1, cx] = C("bone-shade")
        elif eyes == "lit2":
            g[cy - 1 if ex == 2 else cy - 1, cx + 1] = C("scab")
            g[cy, cx] = C("blood")
    g = outline(g, shadow=None)
    for x, y in sparks:
        if 0 <= y < gh and 0 <= x < gw and g[y, x] == 0:
            g[y, x] = C("blood")
    return up(g, G_O)


def czaszka_frames_v2():
    seq_in = [("off", 0), ("ember1", 0), ("ember2", 0), ("flash", 0), ("lit2", 0), ("lit", 1), ("lit", 1),
              ("lit", 0), ("lit", 0), ("lit", 1), ("lit", 0), ("lit", 0), ("lit", 0)]
    fin = [skull_grid(e, j) for e, j in seq_in]
    loop = []
    for f in range(30):
        eyes = "lit" if (f // 3) % 3 != 1 else "lit2"
        jaw = 1 if f in (16, 17, 19) else 0
        sp = []
        for x0, t0 in ((4, 3), (11, 12), (7, 22)):
            t = (f - t0) % 30
            if t < 5:
                sp.append((x0 + (t // 2) % 2, 5 - t))
        loop.append(skull_grid(eyes, jaw, sp))
    return fin, loop


# v3 (17.12.2026, uwaga autora „czaszki jak poprzednio”): czaszka z v1 (gen.py: Skull – ilustrowana, żar
# i płomyki w oczodołach, kłapnięcie), przemalowana do 21 tokenów: kość → bone…flesh-dark, ogień → bordo
# (scab-dark…blood, najjaśniejszy rdzeń bone-shade), alfa 0/255.
FIRE_MAP = {"#fff4c0": "bone-shade", "#fbd35a": "blood", "#f59a2a": "blood", "#e2571e": "scab", "#b8201f": "scab",
            "#6e1719": "scab", "#ffffff": "bone"}
SKULL_NAMES = ["void-deep", "ink", "void", "iron-shadow", "scab-deep", "scab-dark", "scab", "blood",
               "flesh-dark", "flesh", "bone-shade", "bone"]


def to_tokens(a):
    """RGBA (H,W,4) z v1 → siatka indeksów tokenów."""
    sys.path.insert(0, os.path.join(REPO, "art", "anim_v3"))
    from reels_bonus_paleta import nearest, hsv, RGB
    g = np.zeros(a.shape[:2], np.uint8)
    vis = a[..., 3] >= 128
    cols, inv = np.unique(a[vis][:, :3], axis=0, return_inverse=True)
    out = np.zeros(len(cols), np.uint8)
    h, sat, v = hsv(cols)
    for i, c in enumerate(cols):
        hx = "#%02x%02x%02x" % tuple(c)
        if hx in FIRE_MAP:
            out[i] = C(FIRE_MAP[hx])
            continue
        warm = sat[i] >= 0.45 and (h[i] < 75 or h[i] >= 330)
        names = ["scab-deep", "scab-dark", "scab", "blood", "bone-shade"] if warm else SKULL_NAMES
        n = nearest(cols[i:i + 1].astype(float), names)[0]
        out[i] = C(next(k for k in names if (RGB[k] == n).all()))
    g[vis] = out[inv.ravel()]
    return g


def czaszka_frames():
    import gen as V1
    V1.save_tape = lambda *a, **k: None
    V1.save_static = lambda *a, **k: None
    ig, loop, _ = V1.Skull().make()
    return [to_tokens(f) for f in ig], [to_tokens(f) for f in loop]


def uderzenie_frames():
    gs = 18
    c = 9
    rs = np.random.RandomState(9)
    parts = [(np.cos(a), np.sin(a), rs.uniform(0.9, 1.5), rs.choice(["blood", "scab", "bone-shade"]))
             for a in np.linspace(0, 2 * np.pi, 10, endpoint=False) + rs.uniform(-0.2, 0.2, 10)]
    fr = []
    for f in range(10):
        g = np.zeros((gs, gs), np.uint8)
        if f == 0:
            for d in range(-4, 5):
                g[c, c + d] = C("alarm")
                g[c + d, c] = C("alarm")
            for d in (-2, -1, 1, 2):
                g[c + d, c + d] = C("alarm")
                g[c + d, c - d] = C("alarm")
            g[c - 1:c + 1, c - 1:c + 1] = C("bone")
        elif f < 9:
            r = 2 + f * 0.9
            for dx, dy, sp, col in parts:
                x = int(round(c + dx * r * sp))
                y = int(round(c + dy * r * sp + 0.12 * f * f))
                if f > 5:
                    col = "scab-dark"
                elif f > 3 and col == "bone-shade":
                    col = "scab"
                if 0 <= x < gs and 0 <= y < gs:
                    g[y, x] = C(col)
            if f <= 2:
                for d in (-1, 1):
                    g[c + d * (f + 1), c] = C("bone-shade")
                    g[c, c + d * (f + 1)] = C("bone-shade")
        fr.append(up(g, G_O))
    return fr


# ------------------------------------------------------------------ zapis
def save_tape(key, frames):
    m = META["tapes"][key]
    fw, fh = m["frame"]
    cols, rows = m["grid"]
    assert len(frames) == m["frames"], (key, len(frames))
    at = np.zeros((rows * fh, cols * fw), np.uint8)
    for i, fr in enumerate(frames):
        assert fr.shape == (fh, fw), (key, fr.shape)
        x, y = (i % cols) * fw, (i // cols) * fh
        at[y:y + fh, x:x + fw] = fr
    p = os.path.join(HERE, m["file"])
    os.makedirs(os.path.dirname(p), exist_ok=True)
    Image.fromarray(rgba(at), "RGBA").save(p, optimize=True)


def save_static(key, fr):
    m = META["tapes"]["static:" + key]
    assert fr.shape == (m["frame"][1], m["frame"][0]), key
    p = os.path.join(HERE, m["file"])
    os.makedirs(os.path.dirname(p), exist_ok=True)
    Image.fromarray(rgba(fr), "RGBA").save(p, optimize=True)


def compose(parts, lang, bg=True):
    """Złożenie płótna 480×270 lp (do arkusza): parts = dict warstwa → klatka."""
    can = np.zeros((270, 480), np.uint8)
    A = {k: v["anchor_lp"] for k, v in META["tapes"].items() if v.get("anchor_lp") is not None}
    for k in ("pas", "ornament_l", "ornament_r"):
        if parts.get(k) is not None:
            blit(can, parts[k], *A[k + "_in" if k != "pas" else "pas_in"])
    sk = parts.get("czaszka")
    if sk is not None:
        cx, cy = META["skull_center_in_frame"]
        for side, (x, y) in META["skull_center_lp"].items():
            s = sk if side == "l" else sk[:, ::-1]
            blit(can, s, x - cx, y - cy)
    if parts.get("uderzenie") is not None:
        for side, (x, y) in META["skull_center_lp"].items():
            d = 18 if side == "l" else -18
            blit(can, parts["uderzenie"], x + d - 36, y + 4 - 36)
    for k in ("napis", "podtytul"):
        if parts.get(k) is not None:
            blit(can, parts[k], *A["%s_in_%s" % (k, lang)])
    return can


def main():
    pas = pas_frames()
    save_tape("pas_in", pas)
    save_static("pas", pas[-1])
    orn = {}
    for s in ("l", "r"):
        fi, lo = ornament_frames(s)
        save_tape("ornament_%s_in" % s, fi)
        save_tape("ornament_%s_loop" % s, lo)
        save_static("ornament_" + s, fi[-1])
        orn[s] = (fi, lo)
    ci, cl = czaszka_frames()
    save_tape("czaszka_in", ci)
    save_tape("czaszka_loop", cl)
    save_static("czaszka", cl[0])
    ud = uderzenie_frames()
    save_tape("uderzenie", ud)
    sheet_rows = []
    for lang in ("pl", "en"):
        ni, nl, no = napis_frames(lang)
        save_tape("napis_in_" + lang, ni)
        save_tape("napis_loop_" + lang, nl)
        save_tape("napis_out_" + lang, no)
        save_static("napis_" + lang, nl[0])
        pi, pl_ = podtytul_frames(lang)
        save_tape("podtytul_in_" + lang, pi)
        save_tape("podtytul_loop_" + lang, pl_)
        save_static("podtytul_" + lang, pl_[0])
        Oi = orn["l"][0], orn["r"][0]
        keys = [
            ("t=12 pas+kolce", dict(pas=pas[-1], ornament_l=Oi[0][7], ornament_r=Oi[1][7])),
            ("t=31 uderzenie", dict(pas=pas[-1], ornament_l=Oi[0][26], ornament_r=Oi[1][26], czaszka=ci[0],
                                    uderzenie=ud[0])),
            ("t=47 litery", dict(pas=pas[-1], ornament_l=Oi[0][-1], ornament_r=Oi[1][-1], czaszka=cl[0],
                                 napis=ni[11])),
            ("t=60 kulminacja", dict(pas=pas[-1], ornament_l=Oi[0][-1], ornament_r=Oi[1][-1], czaszka=cl[0],
                                     napis=ni[24], podtytul=pi[0])),
            ("spoczynek", dict(pas=pas[-1], ornament_l=Oi[0][-1], ornament_r=Oi[1][-1], czaszka=cl[0],
                               napis=nl[0], podtytul=pl_[0])),
            ("pętla: połysk+puls", dict(pas=pas[-1], ornament_l=orn["l"][1][5], ornament_r=orn["r"][1][5],
                                        czaszka=cl[16], napis=nl[23], podtytul=pl_[4])),
            ("wyjście e=5", dict(pas=pas[-1], ornament_l=Oi[0][12], ornament_r=Oi[1][12], napis=no[5])),
        ]
        sheet_rows.append([(lab, compose(p, lang)) for lab, p in keys])
    sheet = None
    if "--sheet" in sys.argv:
        sheet = sys.argv[sys.argv.index("--sheet") + 1]
    make_sheet(sheet_rows, sheet or os.path.join(HERE, "sheet_v2.png"))


def make_sheet(rows, path):
    sc = 2
    tw, th = 480 * sc, 270 * sc
    n = max(len(r) for r in rows)
    keep = [0, 1, 3, 4, 5, 6]
    W = tw * 2 + 30
    H = (th + 26) * len(keep) + 10
    im = Image.new("RGBA", (W, H), (40, 40, 44, 255))
    d = ImageDraw.Draw(im)
    for ci, r in enumerate(rows):
        for ri, k in enumerate(keep):
            lab, can = r[k]
            bg = np.zeros((270, 480, 4), np.uint8)
            bg[:] = (30, 28, 34, 255)
            bg[:, :467] = (16, 15, 19, 255)          # przyciemnione pole gry; od x 467 lp panel
            rgb = rgba(can)
            a = rgb[..., 3:4] > 0
            bg = np.where(a, rgb, bg)
            tile = Image.fromarray(bg.astype(np.uint8), "RGBA").resize((tw, th), Image.NEAREST)
            x, y = 10 + ci * (tw + 10), 10 + ri * (th + 26)
            d.text((x, y), "%s  %s" % (("PL", "EN")[ci], lab), fill=(220, 220, 220, 255))
            im.paste(tile, (x, y + 14))
    im.save(path)
    print("arkusz:", path)


if __name__ == "__main__":
    main()
