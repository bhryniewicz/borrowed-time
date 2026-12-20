#!/usr/bin/env python3
"""Papirusy wyboru roli Ocalonego (Kat / Spowiednik / Alembik) – 17.12.2026, Animator.

Po linii Ocalonych (symbol `survivor`) gra pokazuje trzy papirusy: pergamin w kości i ciele, nawinięty na dwa
wałki z kościanymi gałkami-czaszkami, z bordowymi zaciekami i pieczęcią z lakiem u dołu. Kod wstawia na papirus
ilustrację roli (z data/assets.json) i tekst tr() w prostokątach z README. Jeden zestaw taśm dla wszystkich trzech.

Wszystko rysowane kodem: tylko 21 tokenów, alfa 0/255, obrys 1 lp void. 1 lp = 2 px ekranu (display_scale 2,
NEAREST) – ziarno jak tabliczka wygranej i okrzyki.

Wynik: assets/anim/reels_scrolls/*.png + out/meta.json (dla reels_bonus_wnies.py --only-scrolls).
Uruchom: python3 gen.py [--sheet <png>]    (arkusz z wstawioną ilustracją i tekstem próbnym)
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "assets", "anim", "reels_scrolls")
META_F = os.path.join(HERE, "out", "meta.json")
TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))
       ["color"]["tokens"] if t["value"].startswith("#")}
NAMES = [None] + sorted(TOK)
IDX = {n: i for i, n in enumerate(NAMES)}
LUT = np.zeros((len(NAMES), 4), np.uint8)
for _n, _v in TOK.items():
    LUT[IDX[_n]] = [int(_v[1:3], 16), int(_v[3:5], 16), int(_v[5:7], 16), 255]
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], float) / 16 + 1 / 32
SCALE = 2
META = {}

# ------------------------------------------------------------------ układ (lp płótna)
W, H = 148, 256
TOP_Y = 11                 # oś górnego wałka
PAR_X0, PAR_X1 = 16, 132   # pergamin (szerokość 116)
PAR_Y0 = 12                # górna krawędź pergaminu (pod wałkiem)
L_FULL = 220               # długość rozwiniętego pergaminu -> dolny wałek w y = 232
ILL = (26, 26, 96, 104)    # prostokąt ilustracji roli
TITLE = (22, 136, 104, 14) # tytuł (nazwa roli)
DESC = (22, 156, 104, 40)  # opis (2–4 wiersze)
SEAL = (74, 212)           # środek pieczęci
SEAL_R = 11
WIND_Y = 198               # od tego wiersza w dół pergamin faluje (poniżej tekstu)
ANCHOR = (W // 2, 0)       # zaczep = środek górnej krawędzi płótna
SCREEN = {"centers_x": [600, 960, 1320], "top_y": 250}
# wydłużenie w grze (ReelScroll.set_extra_lp): wiersze od STRETCH_Y w dół zjeżdżają o „szczelinę”, którą wypełnia
# powtarzany pas [STRETCH_Y − STRETCH_BAND, STRETCH_Y) bieżącej klatki. Szczelina rośnie z długością pergaminu
# (`roll_len` klatki), więc w pasie nie rysujemy niczego poza pergaminem (pęknięcia, bryzgi, iskry) – inaczej by się
# powtórzyło.
STRETCH_Y, STRETCH_BAND = 180, 16
BAND = (STRETCH_Y - STRETCH_BAND, STRETCH_Y)


# warstwa NAD treścią (scroll_pick_over) przy wydłużeniu: szczelina zostaje pusta (bez powtarzania pasa), a w kl. 0–6
# dzieli się wyżej (OVER_SPLIT_Y), żeby sygnet w zamachu zjechał razem z pieczęcią, a nie rozdarł się na dwie części
OVER_SPLIT_Y = 130


def in_band(y):
    return BAND[0] <= int(round(y)) < BAND[1]


def C(n):
    return IDX[n]


# ------------------------------------------------------------------ narzędzia
def dil4(m):
    p = np.pad(m, 1)
    return m | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def dil8(m, k=1):
    for _ in range(k):
        p = np.pad(m, 1)
        o = np.zeros_like(m)
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                o |= p[dy:dy + m.shape[0], dx:dx + m.shape[1]]
        m = o
    return m


def outline(g, shadow=True):
    m = g > 0
    ring = dil4(m) & ~m
    out = g.copy()
    out[ring] = C("void")
    if shadow:
        s = np.zeros_like(m)
        s[1:, 1:] = (m | ring)[:-1, :-1]
        out[s & ~m & ~ring] = C("void")
    return out


def put(g, x, y, col):
    x, y = int(round(x)), int(round(y))
    if 0 <= y < g.shape[0] and 0 <= x < g.shape[1]:
        g[y, x] = C(col) if isinstance(col, str) else col


def bitmap(rows, cmap):
    h, w = len(rows), max(len(r) for r in rows)
    g = np.zeros((h, w), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in cmap:
                g[y, x] = C(cmap[ch])
    return g


def blit(dst, src, x, y):
    h, w = src.shape
    x, y = int(x), int(y)
    x0, y0, x1, y1 = max(0, x), max(0, y), min(dst.shape[1], x + w), min(dst.shape[0], y + h)
    if x1 <= x0 or y1 <= y0:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x]
    d = dst[y0:y1, x0:x1]
    d[s > 0] = s[s > 0]


def shift(g, dx, dy):
    o = np.zeros_like(g)
    h, w = g.shape
    ys0, ys1 = max(0, dy), min(h, h + dy)
    xs0, xs1 = max(0, dx), min(w, w + dx)
    if ys1 > ys0 and xs1 > xs0:
        o[ys0:ys1, xs0:xs1] = g[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
    return o


class R:
    def __init__(self, seed):
        self.s = seed & 0xffffffff

    def f(self):
        self.s = (self.s * 1664525 + 1013904223) & 0xffffffff
        return self.s / 4294967296.0

    def u(self, a, b):
        return a + (b - a) * self.f()


def smooth_noise(h, w, cell, seed):
    rs = np.random.RandomState(seed)
    gh, gw = h // cell + 2, w // cell + 2
    g = rs.rand(gh, gw)
    im = Image.fromarray((g * 255).astype(np.uint8)).resize((gw * cell, gh * cell), Image.BICUBIC)
    return np.asarray(im, float)[:h, :w] / 255.0


# ------------------------------------------------------------------ pergamin (pełny, nieruchomy)
def _edge_profile(n, seed, amp=1.0):
    rr = R(seed)
    out, v = [], 0.0
    for _ in range(n):
        v = max(-1.0, min(1.0, v + rr.u(-0.6, 0.6)))
        out.append(int(round(v * amp)))
    return out


def parchment_full():
    """Pergamin w pozycji spoczynku (wiersze PAR_Y0 .. PAR_Y0+L_FULL), bez wałków i pieczęci. -> indeksy (H, W)."""
    g = np.zeros((H, W), np.uint8)
    y0, y1 = PAR_Y0, PAR_Y0 + L_FULL
    lft = _edge_profile(H, 11)
    rgt = _edge_profile(H, 23)
    yy, xx = np.mgrid[0:H, 0:W]
    xl = np.array([PAR_X0 + lft[y] for y in range(H)])[:, None]
    xr = np.array([PAR_X1 + rgt[y] for y in range(H)])[:, None]
    S = (yy >= y0) & (yy < y1) & (xx >= xl) & (xx < xr)
    # postrzępione wycięcia na brzegach
    rr = R(5)
    for _ in range(9):
        side = rr.f() < 0.5
        cy = int(rr.u(y0 + 30, y1 - 20))
        d = int(rr.u(2, 4))
        for k in range(d + 2):
            for j in range(d - abs(k - d // 2)):
                x = (PAR_X0 + lft[cy] + j) if side else (PAR_X1 + rgt[cy] - 1 - j)
                if 0 <= cy + k < H:
                    S[cy + k, x] = False
    dist = np.full((H, W), 99)
    cur = S.copy()
    for d in range(5):
        inner = cur & ~dil4(~cur)
        dist[cur & ~inner] = d
        cur = inner
    n = 0.5 + (smooth_noise(H, W, 14, 3) - 0.5) * 0.8 + (smooth_noise(H, W, 5, 4) - 0.5) * 0.35
    by = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
    # światło z góry-lewa: jaśniej u góry i z lewej
    lit = 0.18 * (1 - (yy - y0) / L_FULL) + 0.10 * (1 - (xx - PAR_X0) / (PAR_X1 - PAR_X0))
    v = n + lit + (by - 0.5) * 0.22
    g[S] = C("bone-shade")
    g[S & (v > 0.74)] = C("bone")
    g[S & (v < 0.36)] = C("flesh")
    g[S & (v < 0.20)] = C("flesh-dark")
    # przypalony, ciemny brzeg
    g[S & (dist <= 1)] = C("flesh-dark")
    g[S & (dist == 0) & (by < 0.5)] = C("scab-dark")
    g[S & (dist == 2) & (by < 0.3)] = C("flesh")
    # plamy: wypalone kropki i stare zacieki
    rr = R(77)
    for _ in range(26):
        x, y = int(rr.u(PAR_X0 + 3, PAR_X1 - 3)), int(rr.u(y0 + 4, y1 - 4))
        if S[y, x] and not _in_rect(x, y, ILL, 1):
            g[y, x] = C("flesh-dark")
            if rr.f() < 0.4 and S[y, x + 1]:
                g[y, x + 1] = C("scab-dark")
    # bryzgi krwi przy rogach i wokół pieczęci
    for (cx, cy, n_, sp) in ((PAR_X0 + 6, y1 - 14, 10, 7), (PAR_X1 - 8, y0 + 120, 7, 5), (SEAL[0] + 16, SEAL[1] - 6, 9, 6),
                             (SEAL[0] - 18, SEAL[1] + 2, 6, 5)):
        for k in range(n_):
            a = rr.u(0, 6.283)
            r = rr.u(0, sp)
            x, y = int(round(cx + math.cos(a) * r)), int(round(cy + math.sin(a) * r * 0.8))
            if 0 <= y < H and 0 <= x < W and S[y, x]:
                g[y, x] = C("blood" if k % 3 else "scab")
                if k % 4 == 0 and S[y, x + 1]:
                    g[y, x + 1] = C("scab")
    # zacieki krwi spod górnego wałka (statyczne; w pętli po nich zjeżdża kropla)
    for (x, ln) in DRIPS:
        for y in range(y0, y0 + ln):
            g[y, x] = C("scab")
            if y < y0 + ln * 0.5:
                g[y, x + 1] = C("scab-dark")
        g[y0 + ln, x] = C("blood")
        g[y0 + ln, x + 1] = C("scab")
        g[y0 + ln + 1, x] = C("scab")
        g[y0, x - 1:x + 3] = C("scab")
    # ramka ilustracji: narożniki i kropkowana linia w ciele
    x, y, w, h = ILL
    fx0, fy0, fx1, fy1 = x - 3, y - 3, x + w + 2, y + h + 2
    for xx_ in range(fx0, fx1 + 1, 2):
        g[fy0, xx_] = C("flesh-dark")
        g[fy1, xx_] = C("flesh-dark")
    for yy_ in range(fy0, fy1 + 1, 2):
        g[yy_, fx0] = C("flesh-dark")
        g[yy_, fx1] = C("flesh-dark")
    for (cx, cy, sx, sy) in ((fx0, fy0, 1, 1), (fx1, fy0, -1, 1), (fx0, fy1, 1, -1), (fx1, fy1, -1, -1)):
        for k in range(8):
            g[cy, cx + sx * k] = C("scab-dark")
            g[cy + sy * k, cx] = C("scab-dark")
        g[cy + sy, cx + sx] = C("scab")
        g[cy + sy * 2, cx + sx * 2] = C("blood")
    # ozdobnik pod tytułem
    oy = TITLE[1] + TITLE[3] + 2
    for xx_ in range(TITLE[0] + 8, TITLE[0] + TITLE[2] - 8):
        if abs(xx_ - SEAL[0]) > 4:
            g[oy, xx_] = C("flesh-dark")
    for k in range(-3, 4):
        g[oy - (3 - abs(k)) // 2, SEAL[0] + k] = C("scab")
        g[oy + (3 - abs(k)) // 2, SEAL[0] + k] = C("scab")
    g[oy, SEAL[0]] = C("blood")
    return g, S


DRIPS = [(19, 46), (22, 18), (127, 64), (129, 26)]


def _in_rect(x, y, r, m=0):
    return r[0] - m <= x < r[0] + r[2] + m and r[1] - m <= y < r[1] + r[3] + m


PARCH, PARCH_M = parchment_full()


# ------------------------------------------------------------------ wałki, pieczęć, wstążki
SKULL_KNOB = ["..hhhh..",
              ".hh###s.",
              "h######s",
              "#ee##ee#",
              "#ee##ee#",
              "s##e###s",
              ".s####s.",
              "..#s#s.."]


def roller(g, y, x0, x1, thick, small=False):
    """Wałek: pręt (ciemne drewno/kość w krwi) owinięty pergaminem + gałki-czaszki. y = oś."""
    rows = (["flesh", "bone-shade", "bone-shade", "flesh", "flesh-dark", "scab-dark"] if thick
            else ["flesh-dark", "scab", "scab-dark", "scab-dark", "scab-deep"])
    h = len(rows)
    top = y - h // 2
    for i, c in enumerate(rows):
        for x in range(x0, x1):
            put(g, x, top + i, c)
    if thick:                                     # zwoje pergaminu: pionowe kreski cienia
        for x in range(x0 + 3, x1 - 3, 11):
            put(g, x, top + 3, "flesh-dark")
            put(g, x, top + 4, "scab-dark")
    for bx in (x0 + 2, x1 - 4):                   # żelazne obręcze przy gałkach
        for i in range(h):
            put(g, bx, top + i, "ash-light" if i < 2 else "panel")
            put(g, bx + 1, top + i, "panel" if i < 2 else "iron-shadow")
    k = bitmap(SKULL_KNOB, {"#": "bone-shade", "h": "bone", "s": "flesh", "e": "void"})
    if small:
        k = k[1:-1, 1:-1]
    kh, kw = k.shape
    blit(g, k, x0 - kw + 1, y - kh // 2)
    blit(g, k[:, ::-1], x1 - 1, y - kh // 2)


def seal(state=0, glow=0, press=0):
    """Pieczęć z laku: state 0 spoczynek, 1 wbita (szersza, spłaszczona). glow 0..2 (oczy/rant), -> indeksy 32x32."""
    n = 32
    g = np.zeros((n, n), np.uint8)
    c = n // 2
    yy, xx = np.mgrid[0:n, 0:n]
    a = np.arctan2(yy - c, xx - c)
    r = np.hypot(xx - c, (yy - c) * (1.0 + 0.12 * press))
    R0 = SEAL_R + press * 2
    edge = R0 + 1.1 * np.sin(8 * a + 0.7) + 0.6 * np.sin(13 * a)
    m = r <= edge
    g[m] = C("scab")
    upper = (xx - c) + (yy - c) < -3
    g[m & upper & (r > R0 - 4)] = C("blood")
    g[m & ~upper & (r > R0 - 3)] = C("scab-dark")
    ring = m & (r > R0 - 5.5) & (r <= R0 - 4.3)
    g[ring] = C("scab-dark")
    if glow >= 1:
        g[ring & upper] = C("blood")
    if glow >= 2:
        g[ring] = C("blood")
    # znak: czaszka demona z rogami
    sk = ["#.......#",
          "##.....##",
          ".#######.",
          "#########",
          "##ee#ee##",
          "##ee#ee##",
          ".###e###.",
          "..#####..",
          "..#.#.#.."]
    eye = "bone-shade" if glow >= 2 else "blood" if glow >= 1 else "scab"
    em = bitmap(sk, {"#": "scab-deep", "e": eye})
    blit(g, em, c - 4, c - 4 + (1 if press else 0))
    # blik laku (kość) u góry-lewo
    g[c - R0 + 2, c - 4:c - 1] = C("bone-shade") if press == 0 else C("blood")
    g[c - R0 + 3, c - 6] = C("bone-shade") if press == 0 else C("blood")
    return g


def ribbons(g, phase=0, sx=0):
    """Dwie wstążki spod pieczęci (wiszą poniżej dolnego wałka). phase: trzepot końców."""
    for side, x_top in ((-1, SEAL[0] - 5), (1, SEAL[0] + 3)):
        n = 26
        for i in range(n):
            y = SEAL[1] + 6 + i
            f = i / (n - 1.0)
            x = x_top + side * int(round(f * 2)) + int(round(sx * f)) + (side * (1 if (phase + i // 5) % 4 == 0 and i > 16 else 0))
            for k in range(5):
                put(g, x + k - 1, y, "blood" if k == 1 else "scab" if k < 3 else "scab-dark" if k < 4 else "scab-deep")
        y = SEAL[1] + 6 + n - 1                       # wycięcie V na końcu
        x = x_top + side * 2 + sx + int(round(sx))
        for k in range(1, 3):
            put(g, x + k - 1, y, 0)
        put(g, x + 1, y - 1, 0)


# ------------------------------------------------------------------ złożenie klatki
def compose(L=L_FULL, wind=0.0, rib_phase=0, seal_glow=0, seal_on=True, drip_t=None, rolled_thick=False,
            seal_press=0):
    """Papirus rozwinięty na długość L (0 = zwinięty). wind: przesunięcie dolnego wałka w lp (−2..2).
    -> (indeksy przed obrysem, pozycja dolnego wałka)."""
    g = np.zeros((H, W), np.uint8)
    yb = PAR_Y0 + L
    if L > 0:
        part = PARCH.copy()
        part[yb:] = 0
        if wind:
            for y in range(WIND_Y, min(yb, H)):
                d = int(round(wind * (y - WIND_Y) / max(1, L_FULL - (WIND_Y - PAR_Y0))))
                if d:
                    part[y] = np.roll(part[y], d)
        g = part
        if drip_t is not None:                     # kropla zjeżdża po zacieku i odrywa się
            x, ln = DRIPS[2]
            y = PAR_Y0 + 4 + int(drip_t * (ln + 18))
            if y < PAR_Y0 + ln:
                put(g, x, y, "blood")
                put(g, x + 1, y, "blood")
                put(g, x, y + 1, "bone-shade")
            elif y < yb:
                put(g, x, y, "blood")
                put(g, x, y + 1, "scab")
    sxb = int(round(wind))
    # pieczęć i wstążki wjeżdżają pod dolny wałek stopniowo (przycięcie do yb), bez skoku w jednej klatce
    if seal_on and L >= SEAL[1] - PAR_Y0 - SEAL_R - 4:
        tmp = np.zeros((H, W), np.uint8)
        sl = seal(glow=seal_glow, press=seal_press)
        blit(tmp, sl, SEAL[0] - 16 + (1 if wind > 1.2 else -1 if wind < -1.2 else 0), SEAL[1] - 16)
        tmp[min(H, yb + 1):] = 0
        g[tmp > 0] = tmp[tmp > 0]
        d = max(0, L_FULL - L)
        hang = 99 if d == 0 else max(0, 12 - d // 6)
        if hang:
            tmp = np.zeros((H, W), np.uint8)
            ribbons(tmp, rib_phase, sxb)
            if d:                                 # na pergaminie zostaje część nad wałkiem, pod wałkiem wisi koniec
                rb_end = SEAL[1] + 6 + 26
                tail = tmp[rb_end - hang:rb_end].copy()
                tmp[yb + 1:] = 0
                y0 = yb + 3
                if y0 < H:
                    tail = tail[:H - y0]
                    tmp[y0:y0 + len(tail)] = np.where(tail > 0, tail, tmp[y0:y0 + len(tail)])
            g[tmp > 0] = tmp[tmp > 0]
    # wałki (górny zawsze, dolny w yb)
    roller(g, TOP_Y, 8, 140, thick=False)
    if L <= 6:
        roller(g, TOP_Y + 6, 10, 138, thick=True, small=True)
    else:
        roller(g, yb + 1 + 0, 10 + sxb, 138 + sxb, thick=rolled_thick, small=True)
    return g, yb


def finish(g, aura=0, flash=False, ox=0, oy=0):
    g = shift(g, ox, oy)
    o = outline(g)
    if flash:
        m = o > 0
        r1 = dil8(m, 2) & ~m
        o[r1] = C("bone")
    if aura:
        m = o > 0
        r1 = dil4(m) & ~m
        r2 = dil8(m, 3) & ~dil4(m)
        yy, xx = np.mgrid[0:H, 0:W]
        o[r1] = C("blood")
        o[r2 & (((xx + yy + aura) % 2) == 0)] = C("scab")
    return o


# ------------------------------------------------------------------ cząstki
def embers(g, rr, items):
    for (x, y, col) in items:
        put(g, x, y, col)


def wind_at(i, n, amp=1.4):
    return amp * math.sin(2 * math.pi * i / n)


# ------------------------------------------------------------------ taśmy
FULL_CLIP = [PAR_Y0, PAR_Y0 + L_FULL]


def t_in():
    """Wejście: zwinięty papirus spada (0–3), kl. 4 ląduje (hit), rozwija się 5–14, odbicie wałka 15–19."""
    fr, off, clip, lens = [], [], [], []
    drop = [-40, -27, -14, -4, 1]
    Ls = [0, 0, 0, 0, 0, 22, 52, 88, 122, 152, 176, 196, 210, 218, 222, 225, 223, 220, 221, 220]
    rr = R(4)
    for i, L in enumerate(Ls):
        dy = drop[i] if i < 5 else 0
        # pieczęć i wstążki dopiero, gdy wałek odsłonił cały lak (bez skrawka laku na wałku)
        g, yb = compose(L=L, rolled_thick=True, rib_phase=i, seal_glow=1 if i >= 16 else 0,
                        seal_on=PAR_Y0 + L > SEAL[1] + SEAL_R + 1)
        if i == 4:                                  # łoskot: kurz spod gałek
            for side in (6, 142):
                for k in range(9):
                    put(g, side + rr.u(-7, 7), TOP_Y + 8 + rr.u(-2, 5), "flesh-dark" if k % 2 else "flesh")
        if i in (5, 6):                             # pył przy rozwijaniu
            for k in range(6):
                put(g, rr.u(12, 136), yb + 4 + rr.u(0, 4), "flesh")
        fr.append(finish(g, oy=dy))
        off.append([0, dy])
        clip.append([PAR_Y0 + dy, PAR_Y0 + min(L, L_FULL) + dy] if L > 8 else None)
        lens.append(L)
    return fr, off, clip, lens


def t_loop(n=16, lifted=0, aura=False):
    fr, off, clip, lens = [], [], [], []
    for i in range(n):
        w = wind_at(i, n)
        glow = (0, 0, 1, 1, 2, 2, 1, 1)[(i * 8 // n) % 8] if not aura else (1, 2, 2, 2, 2, 1)[(i * 6 // n) % 6]
        g, _ = compose(wind=w, rib_phase=i // 2, seal_glow=glow, drip_t=(i / n) if not aura else None)
        fr.append(finish(g, aura=(i % 2 + 1) if aura else 0, oy=-lifted))
        off.append([0, -lifted])
        clip.append([FULL_CLIP[0] - lifted, FULL_CLIP[1] - lifted])
        lens.append(L_FULL)
    return fr, off, clip, lens


# Najechanie BEZ uniesienia (uwaga autora 18.12.2026: „tekst przeskakuje, a powinien stać w miejscu”): papirus i treść
# stoją, najechanie widać po obwódce i rozpalonej pieczęci. Wcześniej uniesienie o 1–3 lp przesuwało treść o 2 px na
# klatkę, a klik w najechany papirus zrzucał ją o 6 px (scroll_pick bez uniesienia).
def t_hover_in():
    fr, off, clip, lens = [], [], [], []
    for i, lift in enumerate([0, 0, 0, 0, 0]):
        g, _ = compose(seal_glow=1 if i < 2 else 2)
        fr.append(finish(g, aura=1 if i >= 2 else 0, oy=-lift))
        off.append([0, -lift])
        clip.append([FULL_CLIP[0] - lift, FULL_CLIP[1] - lift])
        lens.append(L_FULL)
    return fr, off, clip, lens


def burn_line(y_b, x):
    """Postrzępiona linia ognia: wiersz, poniżej którego pergamin już spłonął."""
    return y_b + int(round(2.2 * math.sin(x * 0.37 + y_b * 0.21) + 1.6 * math.sin(x * 0.91 + 1.3)))


SHARDS = 8   # pieczęć pęka na tyle klinów


def _rib(i):
    g = np.zeros((H, W), np.uint8)
    ribbons(g, i)
    return g


def seal_shards(k):
    """Pieczęć (wbita) rozpada się na kliny: k = 1, 2 (odlot), 3+ – nic. -> indeksy (H, W) albo None."""
    if k <= 0 or k >= 3:
        return None
    sl = seal(glow=2, press=1)
    n = sl.shape[0]
    c = n // 2
    yy, xx = np.mgrid[0:n, 0:n]
    ang = (np.arctan2(yy - c, xx - c) + math.pi) / (2 * math.pi)       # 0..1
    wedge = np.minimum((ang * SHARDS).astype(int), SHARDS - 1)
    out = np.zeros((H, W), np.uint8)
    by = BAYER
    for w in range(SHARDS):
        a = (w + 0.5) / SHARDS * 2 * math.pi - math.pi
        d = (3, 9)[k - 1]
        dx = int(round(math.cos(a) * d))
        dy = int(round(math.sin(a) * d * 0.8 + (0, 3)[k - 1]))          # odłamki lecą na boki i opadają
        piece = np.where((wedge == w) & (sl > 0), sl, 0).astype(np.uint8)
        if k == 2:                                                   # drugi krok: odłamki kurczą się (bez szumu)
            m = piece > 0
            piece[~(m & ~dil4(~m))] = 0
        tmp = np.zeros((H, W), np.uint8)
        blit(tmp, piece, SEAL[0] - 16 + dx, SEAL[1] - 16 + dy)
        out[tmp > 0] = tmp[tmp > 0]
    out[BAND[0]:BAND[1]] = 0
    return out


def t_pick():
    """Wybór (uwaga autora 18.12.2026: „pieczęć jest za długo i przez moment sama”). Sygnet z zamachem (0–2) wbija
    pieczęć (kl. 3 = hit, biała obwódka), kl. 4 odbicie sygnetu i pęknięcia po pergaminie, kl. 5–6 pieczęć PĘKA na
    kliny i odłamki gasną (wstążki opadają razem z nią), od kl. 7 pieczęci nie ma – pergamin płonie od dołu (7–25),
    pęknięcia zostają na pergaminie do spalenia, górny wałek w popiół (22–25), popiół opada (26–28), kl. 29 pusta.
    Pieczęć widać tylko na nienaruszonym pergaminie (przed ogniem). Dwie warstwy: body (pod treścią) i over (NAD)."""
    body, over, off, clip, lens = [], [], [], [], []
    rr = R(99)
    n = 30
    B0 = 7                                                   # pierwsza klatka ognia
    yb_burn = {i: int(PAR_Y0 + L_FULL + 6 - (i - B0) * (L_FULL + 14) / float(25 - B0)) for i in range(B0, 26)}
    stamp = bitmap(["..vvvv..", ".vaaaav.", "vaapppav", "vappppav", ".vaaaav.", "..vppv..", "..vppv..", "..vppv..",
                    ".vaaaav.", "vaaaaaav", "vvvvvvvv"], {"v": "void", "a": "ash-light", "p": "panel"})
    stamp = np.kron(stamp, np.ones((2, 2), np.uint8))       # sygnet 16x22 lp
    seal_cx, seal_cy = SEAL
    g_top, _ = compose(seal_on=False)
    ash_src = [(x, y) for y in range(H) for x in range(W) if g_top[y, x] and y < PAR_Y0 + 8 and (x * 5 + y * 3) % 7 == 0]
    # pęknięcia: liczone raz (rosną 3–5, potem zostają na pergaminie); nie wchodzą w pas rozciągania ani nad niego
    cracks = []
    for k in range(7):
        a = -math.pi + k * math.pi / 6 + 0.2
        for t in range(SEAL_R + 1, SEAL_R + 3 * 9):
            x = seal_cx + math.cos(a) * t + math.sin(t * 0.7 + k) * 1.2
            y = seal_cy + math.sin(a) * t * 0.8
            if y >= STRETCH_Y and 0 <= int(y) < H and 0 <= int(x) < W:
                cracks.append((t, x, y))
    for i in range(n):
        g, _ = compose(seal_on=False, rib_phase=i)
        if i >= 26:                                      # wszystko spłonęło
            g[:] = 0
        ov = np.zeros((H, W), np.uint8)
        # ---- pieczęć, wstążki i sygnet (warstwa over) – tylko do kl. 6
        if i < 5:
            sl = seal(glow=2 if i >= 3 else 1, press=1 if i >= 3 else 0)
            blit(ov, sl, seal_cx - 16, seal_cy - 16)
            ribbons(ov, i)
        elif i < 7:
            sh = seal_shards(i - 4)
            ov[sh > 0] = sh[sh > 0]
            if i == 5:                                   # wstążki odpadają z pieczęcią (kl. 5), w kl. 6 już ich nie ma
                tmp = shift(_rib(i), 0, 4)
                ov[tmp > 0] = tmp[tmp > 0]
        if i < 3:                                        # zamach: wysoko, niżej, tuż nad lakiem
            blit(ov, stamp, seal_cx - 8, seal_cy + (-60, -46, -28)[i])
        elif i < 5:                                      # odbicie i koniec sygnetu (bez wiszenia nad pieczęcią)
            blit(ov, stamp, seal_cx - 8, seal_cy + (-18, -36)[i - 3])
        if i >= 3 and i < 26:                            # pęknięcia rosną 3–5 i zostają do spalenia
            reach = SEAL_R + min(3, i - 2) * 9
            for (t, x, y) in cracks:
                if t < reach and g[int(y), int(x)]:
                    put(g, x, y, "scab-dark" if t % 5 else "scab")
        if 3 <= i < 6:                                   # bryzg laku
            for k in range(14 if i == 3 else 6):
                a = rr.u(-math.pi, 0)
                d = rr.u(SEAL_R + 2, SEAL_R + 8 + (i - 3) * 6)
                y = seal_cy + math.sin(a) * d * 0.8 + (i - 3) * 2
                if not in_band(y) and y >= BAND[0]:
                    put(ov, seal_cx + math.cos(a) * d, y, "blood" if k % 2 else "scab")
        # ---- bordowa poświata przed spaleniem: rant pergaminu w krwi
        if 4 <= i < 12:
            m = g > 0
            rim = m & dil4(~m)
            g[rim & (g != C("void"))] = C("blood" if i % 2 else "scab")
        # ---- spalanie od dołu
        if B0 <= i < 26:
            y_b = yb_burn[i]
            for x in range(W):
                yl = burn_line(y_b, x)
                g[max(0, yl):, x] = 0                           # spalone
                ov[max(0, yl):, x] = 0
                for d, col in ((0, "blood"), (1, "scab"), (2, "scab-deep"), (3, "void")):
                    yy_ = yl - 1 - d
                    if 0 <= yy_ < H and (g[yy_, x] or ov[yy_, x] or d == 0):
                        if g[yy_, x] or ov[yy_, x] or (d == 0 and x >= 6 and x < W - 6 and yy_ < PAR_Y0 + L_FULL + 2):
                            ov[yy_, x] = C(col)
                if (x + i) % 5 == 0 and 0 <= yl - 1 < H and ov[yl - 1, x]:
                    ov[yl - 1, x] = C("bone-shade")             # rozżarzone punkty
                if (x * 7 + i * 3) % 11 == 0 and 0 <= yl - 2 < H and ov[yl - 2, x]:
                    put(ov, x, yl - 2 - ((x + i) % 3), "blood")  # języki ognia
                    put(ov, x, yl - 3 - ((x + i) % 3), "scab")
            for k in range(18):                                   # iskry i popiół w górę (poza pasem rozciągania)
                x = rr.u(10, 138)
                yy_ = y_b - rr.u(2, 28)
                if not (in_band(yy_) and y_b > STRETCH_Y):
                    put(ov, x, yy_, ("blood", "bone-shade", "scab", "ash-light")[k % 4])
        if i >= 22:                                              # górny wałek kruszy się w popiół
            k = i - 22
            for y in range(H):
                for x in range(W):
                    if g[y, x] and y < PAR_Y0 + 8 and ((x * 13 + y * 7) % 9) < (k + 1) * 2:
                        g[y, x] = 0
                        if (x + y + k) % 3 == 0:
                            put(ov, x, y + k * 2, "ash-light" if (x + k) % 2 else "flesh-dark")
        if 26 <= i < 29:                                         # popiół z wałka opada i rzednie, kl. 29 pusta
            k = i - 26
            for (x, y) in ash_src:
                if ((x * 3 + y) % 4) < 3 - k:
                    put(ov, x + ((x + k) % 3) - 1, y + 8 + k * 4 + (x % 5), "ash-light" if (x + y + k) % 3 else "flesh-dark")
        b = finish(g, flash=(i == 3))
        if i == 3:                                               # biała klatka pieczęci
            sl = seal(glow=2, press=1)
            m = dil8(sl > 0, 2)
            ov_m = np.zeros((H, W), bool)
            ov_m[seal_cy - 16:seal_cy + 16, seal_cx - 16:seal_cx + 16] = m
            ov[ov_m & (ov == 0)] = C("bone")             # biała obwódka wokół laku (lak i sygnet zostają)
        o = outline(ov, shadow=False) if ov.any() else ov
        body.append(b)
        over.append(o)
        off.append([0, 0])
        if i < B0:
            clip.append(FULL_CLIP)
            lens.append(L_FULL)
        elif i < 26:
            clip.append([PAR_Y0, max(PAR_Y0, yb_burn[i] - 4)] if yb_burn[i] - 4 > PAR_Y0 else None)
            lens.append(max(0, min(L_FULL, yb_burn[i] - PAR_Y0)))
        else:
            clip.append(None)
            lens.append(0)
    return body, over, off, clip, lens


def t_reject():
    """Odrzucenie: zwija się do góry (0–9; treść znika pod dolnym wałkiem, pieczęć i wstążki – w klatce, w której wałek
    dochodzi do laku, kl. 2), zwój spada (10–21) i rozsypuje się w ditherze (16–21)."""
    fr, off, clip, lens = [], [], [], []
    Ls = [220, 214, 200, 178, 148, 112, 76, 44, 18, 0]
    fall = [0, 2, 6, 12, 20, 30, 42, 56, 72, 90, 110, 132]
    for i in range(22):
        if i < 10:
            L = Ls[i]
            # pieczęć i wstążki znikają w klatce, w której wałek dochodzi do laku – bez przyciętego skrawka laku
            # na wałku (uwaga autora 18.12.2026 „pieczęć przez moment sama”)
            g, _ = compose(L=L, rolled_thick=True, rib_phase=i, seal_on=PAR_Y0 + L > SEAL[1] + SEAL_R + 1)
            dy = 0
        else:
            g, _ = compose(L=0, rolled_thick=True)
            dy = fall[i - 10]
        o = finish(g, oy=dy)
        if i >= 16:
            k = (i - 15) / 6.0
            by = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
            o[by < k] = 0
        fr.append(o)
        off.append([0, dy])
        clip.append([PAR_Y0, PAR_Y0 + Ls[i]] if i < 10 and Ls[i] > 8 else None)
        lens.append(Ls[i] if i < 10 else 0)
    return fr, off, clip, lens


# ------------------------------------------------------------------ zapis
def pack(frames, max_w=4096):
    """Przycięte klatki w atlas półkowy (z deduplikacją). -> (atlas indeksów, [(region, margin)] na klatkę)."""
    uniq, order = {}, []
    for f in frames:
        h = hash(f.tobytes())
        if h not in uniq:
            uniq[h] = len(order)
            order.append(f)
    boxes = []
    for f in order:
        ys, xs = np.where(f > 0)
        boxes.append(None if not len(xs) else (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    pos = [None] * len(order)
    x, y, row_h, Wa = 2, 0, 2, 2
    for i in sorted(range(len(order)), key=lambda i: -(boxes[i][3] - boxes[i][1]) if boxes[i] else 0):
        if boxes[i] is None:
            continue
        w = boxes[i][2] - boxes[i][0]
        h = boxes[i][3] - boxes[i][1]
        if x + w > max_w:
            x, y, row_h = 0, y + row_h, 0
        pos[i] = (x, y)
        x += w
        row_h = max(row_h, h)
        Wa = max(Wa, x)
    Ha = y + row_h
    atlas = np.zeros((Ha, Wa), np.uint8)
    regs = []
    for i, f in enumerate(order):
        if boxes[i] is None:
            regs.append(((0, 0, 2, 2), (0, 0, W - 2, H - 2)))
            continue
        x0, y0, x1, y1 = boxes[i]
        px, py = pos[i]
        atlas[py:py + y1 - y0, px:px + x1 - x0] = f[y0:y1, x0:x1]
        regs.append(((int(px), int(py), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(W - (x1 - x0)), int(H - (y1 - y0)))))
    return atlas, [regs[uniq[hash(f.tobytes())]] for f in frames]


def tape(key, frames, fps, loop, hit, layer, desc, offsets, clips, lens, extra=None):
    atlas, regs = pack(frames)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(LUT[atlas], "RGBA").save(os.path.join(OUT, key + ".png"), optimize=True)
    META[key] = dict(file=key + ".png", frame=[W, H], frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     anchor=list(ANCHOR), display_scale=SCALE, layer=layer, desc=desc, durations=[1] * len(frames),
                     regions=[[list(r), list(m)] for r, m in regs], content_offset=offsets, content_clip=clips,
                     roll_len=[int(v) for v in lens], **(extra or {}))


def build():
    fr, off, clip, lens = t_in()
    tape("scroll_in", fr, 30, False, 4, "scroll",
         "rozwinięcie: zwinięty papirus spada (0–3), kl. 4 ląduje (hit: łoskot, kurz spod gałek), dolny wałek zjeżdża i "
         "rozwija pergamin (5–14), odbicie (15–19); treść odsłaniać wg content_clip",
         off, clip, lens, {"next": "scroll_loop"})
    fr, off, clip, lens = t_loop()
    tape("scroll_loop", fr, 12, True, None, "scroll",
         "pętla: lekki wiatr – dół pergaminu i dolny wałek kołyszą się ±1 lp (treść stoi), wstążki trzepoczą, pieczęć "
         "żarzy się (rant i oczy znaku), kropla krwi zjeżdża po zacieku; kl. 0 = „ogranicz ruch”",
         off, clip, lens)
    fr, off, clip, lens = t_hover_in()
    tape("scroll_hover_in", fr, 30, False, None, "scroll",
         "najechanie: papirus stoi (bez uniesienia – treść się nie rusza), bordowa obwódka (blood + dither scab), pieczęć "
         "rozpala się; next = scroll_hover; zjechanie = ta sama taśma od tyłu (scroll_hover_out)",
         off, clip, lens, {"next": "scroll_hover"})
    fr, off, clip, lens = t_loop(n=12, lifted=0, aura=True)
    tape("scroll_hover", fr, 12, True, None, "scroll",
         "najechany: w miejscu, obwódka pulsuje, pieczęć rozżarzona, wiatr jak w pętli", off, clip, lens)
    body, over, off, clip, lens = t_pick()
    tape("scroll_pick", body, 30, False, 3, "scroll",
         "wybór (pod treścią): stempel z zamachem (0–2) wbija pieczęć (kl. 3 = hit, biała obwódka), kl. 4 pęknięcia, "
         "rant w krwi (4–11), od kl. 7 pergamin spala się od dołu (pęknięcia zostają do spalenia), kl. 22–25 górny "
         "wałek w popiół, 26–28 popiół opada, kl. 29 pusta; content_clip = treść nad linią ognia",
         off, clip, lens, {"over": "scroll_pick_over"})
    tape("scroll_pick_over", over, 30, False, 3, "scroll_over",
         "wybór (NAD treścią, start razem z scroll_pick): sygnet (0–4) i pieczęć, bryzg laku (3–5); kl. 5–6 pieczęć "
         "pęka na kliny i gaśnie, wstążki opadają z nią – od kl. 7 bez pieczęci; linia żaru i zwęglona krawędź, iskry "
         "(7–25), 26–28 popiół z wałka opada i rzednie, kl. 29 pusta", off, clip, lens,
         {"split_y": [OVER_SPLIT_Y if i < 7 else STRETCH_Y for i in range(len(over))]})
    fr, off, clip, lens = t_reject()
    tape("scroll_reject", fr, 30, False, None, "scroll",
         "odrzucenie: zwija się do góry (0–9, treść wjeżdża pod dolny wałek stopniowo, pieczęć i wstążki znikają w kl. 2, gdy "
         "wałek dochodzi do laku), zwój spada (10–21) i "
         "rozsypuje się w ditherze (16–21); start 0, 0,1 s po hit scroll_pick",
         off, clip, lens)
    META["_layout"] = dict(canvas=[W, H], anchor=list(ANCHOR), display_scale=SCALE,
                           rects={"illustration": list(ILL), "title": list(TITLE), "desc": list(DESC)},
                           seal_center=list(SEAL), screen=SCREEN, stretch_y=STRETCH_Y, stretch_band=STRETCH_BAND,
                           full_len=L_FULL, par_y0=PAR_Y0,
                           illustration_ids={"executioner": "helper_executioner_hd", "confessor": "helper_confessor_hd",
                                             "alembic": "alembic_idle"},
                           text_colors={"title": "void", "desc": "scab-deep"})
    os.makedirs(os.path.dirname(META_F), exist_ok=True)
    with open(META_F, "w", encoding="utf-8") as fh:
        json.dump(META, fh, ensure_ascii=False, indent=1)
    return META


# ------------------------------------------------------------------ arkusz (z ilustracjami i tekstem próbnym)
def unpack(key):
    m = META[key]
    atlas = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
    out = []
    for (r, mg) in m["regions"]:
        f = np.zeros((H, W, 4), np.uint8)
        x, y, w, h = r
        f[mg[1]:mg[1] + h, mg[0]:mg[0] + w] = atlas[y:y + h, x:x + w]
        out.append(f)
    return out


def content_layer(role, off, clip):
    """Treść jak w grze (px ekranu): ilustracja (contain, dół do środka) + tytuł/opis – tylko do arkusza."""
    from PIL import ImageDraw, ImageFont
    S = SCALE
    lay = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    if clip is None:
        return lay
    ids = {"executioner": "assets/sprites/v3/helpers/hd/helper-executioner-hd.png",
           "confessor": "assets/sprites/v3/helpers/hd/helper-confessor-hd.png",
           "alembic": "assets/sprites/v3/backroom/alembic-idle.png"}
    names = {"executioner": ("KAT", "Ścina ofiary za ciebie.", "Krew bez czekania."),
             "confessor": ("SPOWIEDNIK", "Słucha grzechów.", "Dusze płyną same."),
             "alembic": ("ALEMBIK", "Destyluje ocalonego", "w czysty piasek.")}
    im = Image.open(os.path.join(REPO, ids[role])).convert("RGBA")
    x, y, w, h = ILL
    bw, bh = w * S, h * S
    k = min(bw / im.width, bh / im.height)
    im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
    lay.alpha_composite(im, ((x + off[0]) * S + (bw - im.width) // 2, (y + off[1]) * S + bh - im.height))
    d = ImageDraw.Draw(lay)
    try:
        ft = ImageFont.truetype(os.path.join(REPO, "assets/fonts/BTSilkscreenPL.ttf"), 16)
        fb = ImageFont.truetype(os.path.join(REPO, "assets/fonts/PixelifySans-Variable.ttf"), 16)
    except OSError:
        ft = fb = ImageFont.load_default()
    t, l1, l2 = names[role]
    tx, ty, tw, th = TITLE
    d.text(((tx + off[0] + tw / 2) * S, (ty + off[1] + th / 2) * S), t, font=ft, fill=tuple(LUT[C("void")]), anchor="mm")
    dx_, dy_, dw, dh = DESC
    for j, ln in enumerate((l1, l2)):
        d.text(((dx_ + off[0] + dw / 2) * S, (dy_ + off[1] + 6 + j * 10) * S), ln, font=fb, fill=tuple(LUT[C("scab-deep")]), anchor="mm")
    a = np.asarray(lay).copy()
    y0, y1 = clip[0] * S, clip[1] * S
    a[:max(0, y0)] = 0
    a[max(0, y1):] = 0
    return Image.fromarray(a)


def sheet(path):
    S = SCALE
    bg = tuple(LUT[C("void-2")][:3]) + (255,)
    rows = []
    plan = [("scroll_in", [0, 3, 4, 6, 9, 12, 15, 19], "executioner"), ("scroll_loop", [0, 4, 8, 12], "confessor"),
            ("scroll_hover", [0, 3, 6, 9], "alembic"), ("scroll_pick", [0, 2, 3, 6, 10, 14, 18, 22, 26, 29], "executioner"),
            ("scroll_reject", [0, 3, 6, 9, 12, 15, 18, 21], "confessor")]
    for key, idxs, role in plan:
        fr = unpack(key)
        ov = unpack(key + "_over") if key + "_over" in META else None
        m = META[key]
        row = Image.new("RGBA", (len(idxs) * (W * S + 8), H * S), bg)
        for j, i in enumerate(idxs):
            cell = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
            cell.alpha_composite(Image.fromarray(fr[i]).resize((W * S, H * S), Image.NEAREST))
            cell.alpha_composite(content_layer(role, m["content_offset"][i], m["content_clip"][i]))
            if ov is not None:
                cell.alpha_composite(Image.fromarray(ov[i]).resize((W * S, H * S), Image.NEAREST))
            row.alpha_composite(cell, (j * (W * S + 8), 0))
        rows.append(row)
    Wt = max(r.width for r in rows)
    out = Image.new("RGBA", (Wt, sum(r.height + 8 for r in rows)), bg)
    y = 0
    for r in rows:
        out.alpha_composite(r, (0, y))
        y += r.height + 8
    out.save(path)
    return path


def main():
    build()
    print("taśmy:", ", ".join("%s (%d kl.)" % (k, v["frames"]) for k, v in META.items() if not k.startswith("_")))
    if "--sheet" in sys.argv:
        print("arkusz:", sheet(sys.argv[sys.argv.index("--sheet") + 1]))


if __name__ == "__main__":
    main()
