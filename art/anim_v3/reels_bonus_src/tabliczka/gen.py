#!/usr/bin/env python3
"""Tabliczka wygranej na maszynie bonusowej („Krwawy ołtarz”) – zamiast płaskiej plakietki ReelPlaque.
17.12.2026, Animator. Żelazno-kościana tabliczka przykuta łańcuchami do nadproża nad bębnami: opada i dzwoni,
kołysze się z kapiącą krwią i żarzącymi się nitami, na końcu zrywa się i rozpada. Tekst składa kod z arkusza glifów
(cyfry, + × :, ikony zasobów) i tytułów („TRÓJKA!/TRIPLE!”, „JACKPOT!”).

Wszystko rysowane kodem, tylko 21 tokenów, alfa 0/255, obrys void. 1 piksel taśmy = 1 lp = 2 px ekranu
(display_scale 2, NEAREST) – ta sama ziarnistość co rama bonusowa (assets/ui/side_panel/bonus/side-panel-top.png).

Wynik: assets/anim/reels_plaque/*.png + out/meta.json (dla reels_bonus_wnies.py --only-plaque) + arkusz (--sheet <png>).
Uruchom: python3 gen.py [--sheet <plik.png>]
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(HERE, "..", "okrzyki"))
from font import Word  # noqa: E402

OUT = os.path.join(REPO, "assets", "anim", "reels_plaque")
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
LINTEL = (259, 221)     # px panelu: spód nadproża nad bębnami (środek) = górna krawędź płótna tabliczki
PANEL_X = 1401          # x panelu na ekranie
META = {}


def C(n):
    return IDX[n]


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


def outline(g, col="void", shadow=True):
    """Obrys 1 lp void + twardy cień 1 lp w prawo-dół (też void)."""
    m = g > 0
    ring = dil4(m) & ~m
    out = g.copy()
    out[ring] = C(col)
    if shadow:
        s = np.zeros_like(m)
        s[1:, 1:] = (m | ring)[:-1, :-1]
        out[s & ~m & ~ring] = C("void")
    return out


def pad(g, n=2):
    return np.pad(g, n)


def put(dst, x, y, col):
    x, y = int(round(x)), int(round(y))
    if 0 <= y < dst.shape[0] and 0 <= x < dst.shape[1]:
        dst[y, x] = C(col)


def bitmap(rows, cmap):
    h, w = len(rows), max(len(r) for r in rows)
    g = np.zeros((h, w), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in cmap:
                g[y, x] = C(cmap[ch])
    return g


def save_tape(name, frames):
    fh, fw = frames[0].shape
    cols = max(1, min(len(frames), 4096 // fw))
    rows = (len(frames) + cols - 1) // cols
    sheet = np.zeros((rows * fh, cols * fw), np.uint8)
    for i, f in enumerate(frames):
        r, c = divmod(i, cols)
        sheet[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw] = f
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(LUT[sheet], "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)
    return [fw, fh], [cols, rows]


def tape(key, frames, fps, loop, hit, anchor, pos, layer, desc, lang=None, extra=None):
    size, grid = save_tape(key, frames)
    META[key] = dict(file=key + ".png", frame=size, grid=grid, frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     anchor=list(anchor), display_scale=SCALE, pos=pos, layer=layer, desc=desc,
                     durations=[1] * len(frames), lang=lang, **(extra or {}))


class R:
    """Deterministyczny generator (bez random modułu – powtarzalne taśmy)."""

    def __init__(self, seed):
        self.s = seed & 0xffffffff

    def f(self):
        self.s = (self.s * 1664525 + 1013904223) & 0xffffffff
        return self.s / 4294967296.0

    def u(self, a, b):
        return a + (b - a) * self.f()


# ------------------------------------------------------------------ czaszki, kolce
SKULL9 = ["..hhhhh..",
          ".hh####s.",
          "#h######s",
          "#ee##ee##",
          "#ee##ee#s",
          "s###e###s",
          ".s#####s.",
          "..#e#e#..",
          "..s#s#s.."]
SKULL13 = ["....hhhhh....",
           "..hh#####hs..",
           ".h#########s.",
           "h###########s",
           "#eeee###eeee#",
           "#eEee###eeEe#",
           "#eeee#e#eeee#",
           "s####eee####s",
           ".s#########s.",
           "..s#e#e#e#s..",
           "...#e#e#e#...",
           "...s#s#s#s..."]


def skull(rows, eye="void"):
    return outline(pad(bitmap(rows, {"#": "bone-shade", "h": "bone", "s": "flesh", "e": "void", "E": eye}), 1))


def thorn_band(w, ph=0):
    """Korona cierni: skręcona taśma 2 lp z kolcami w górę i w dół (szer. w, wys. 9, środek taśmy y=4)."""
    g = np.zeros((9, w), np.uint8)
    for x in range(w):
        y = 4 + (1 if ((x + ph) // 3) % 2 else 0)
        g[y - 1, x] = C("scab")
        g[y, x] = C("scab-dark")
    for x in range(2 + ph % 5, w - 2, 7):
        for k in range(3):       # kolec w górę
            g[3 - k, x + k // 2] = C("scab" if k < 2 else "bone-shade")
    for x in range(5 + ph % 3, w - 2, 9):
        for k in range(2):       # kolec w dół
            g[6 + k, x - k // 2] = C("scab-dark")
    return outline(pad(g, 1))


# ------------------------------------------------------------------ tabliczka
# rodzaj: (szer., wys., prostokąty tekstu {nazwa: (x, y, w, h)} we współrzędnych tabliczki, ozdoby)
KINDS = {
    "narrow": dict(w=84, h=25, rects={"line": (7, 6, 70, 13)}, deco=0),
    "wide": dict(w=136, h=41, rects={"title": (8, 5, 120, 14), "line": (8, 22, 120, 13)}, deco=0),
    "triple": dict(w=144, h=43, rects={"title": (12, 6, 120, 14), "line": (12, 23, 120, 13)}, deco=1),
    "jackpot": dict(w=152, h=45, rects={"title": (16, 7, 120, 14), "line": (16, 24, 120, 13)}, deco=2),
}
CHAIN_L = {"narrow": 8, "wide": 8, "triple": 9, "jackpot": 12}   # lp: spód nadproża → otwór ucha
MARGIN_X, MARGIN_B = 14, 44


def plate_layout(kind):
    k = KINDS[kind]
    w, h = k["w"], k["h"]
    lug = [round(w * 0.2), w - 1 - round(w * 0.2)]
    side = 5 if k["deco"] else 0          # czaszki boczne wystają poza krawędź
    cw = w + 2 * (side + MARGIN_X)
    px0 = (cw - w) // 2                   # lewa krawędź tabliczki w płótnie
    top = CHAIN_L[kind] + 3               # góra tabliczki w spoczynku (ucho 3 lp nad krawędzią)
    ch = top + h + MARGIN_B
    return dict(w=w, h=h, lug=lug, cw=cw, ch=ch, px0=px0, top=top, anchors=[px0 + lug[0], px0 + lug[1]])


def plate_body(kind):
    """Zwraca (indeksy, ox, oy, rivets, mask): sprite tabliczki z ozdobami; (ox, oy) = pozycja lewego-górnego rogu
    tabliczki w sprite'cie; rivets = lista (x, y) nitów w sprite'cie; mask = sylwetka samej płyty (do błysku)."""
    k = KINDS[kind]
    w, h, deco = k["w"], k["h"], k["deco"]
    cut = 4
    yy, xx = np.mgrid[0:h, 0:w]
    S = (xx + yy >= cut) & ((w - 1 - xx) + yy >= cut) & (xx + (h - 1 - yy) >= cut) & ((w - 1 - xx) + (h - 1 - yy) >= cut)
    # odległość od krawędzi (4-sąsiedztwo, kilka kroków)
    dist = np.full((h, w), 99)
    cur = S.copy()
    for d in range(6):
        inner = cur & ~dil4(~cur)
        dist[cur & ~inner] = d
        cur = inner
    g = np.zeros((h, w), np.uint8)
    g[S] = C("scab-dark")
    # pole: przetarty metal (rzadki dither scab-deep, rysy)
    noise = np.roll(np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w], 1, 1)
    fld = S & (dist >= 4)
    g[fld & (noise < 0.22)] = C("scab-deep")
    rr = R(len(kind) * 77 + w)
    for _ in range(w // 18):
        x, y = int(rr.u(6, w - 10)), int(rr.u(6, h - 6))
        for t in range(int(rr.u(3, 7))):
            if 0 <= y + t // 3 < h and fld[y + t // 3, x + t]:
                g[y + t // 3, x + t] = C("scab-deep")
    # obręcz: 3 lp; góra/lewo jaśniej, dół/prawo ciemniej
    rim = S & (dist <= 2)
    upper = (yy < h * 0.5) & (yy * w < (w - xx) * h * 1.2) | (yy < 3)
    g[rim] = C("scab")
    g[rim & (dist == 0) & upper] = C("blood")
    g[rim & (dist == 0) & ~upper] = C("scab-dark")
    g[rim & (dist >= 1) & ~upper & (yy > h - 4)] = C("scab-dark")
    g[S & (dist == 3)] = C("void")          # rowek między obręczą a polem
    # bliki na ściętych narożnikach (kość jako światło)
    for (x, y) in ((cut, 0), (cut + 1, 0), (0, cut), (0, cut + 1)):
        g[y, x] = C("bone-shade")
    g[0, w // 2 - 6:w // 2 - 2] = C("bone-shade")
    if deco == 2:                           # jackpot: kostna lamówka wewnątrz rowka
        g[S & (dist == 4)] = C("flesh-dark")
        g[S & (dist == 4) & upper] = C("bone-shade")
    # wnęki na tekst: wgłębione (cień góra-lewo, światło dół-prawo), wnętrze void-deep
    for (rx, ry, rw, rh) in k["rects"].values():
        x0, y0, x1, y1 = rx - 1, ry - 1, rx + rw + 1, ry + rh + 1
        g[y0:y1, x0:x1] = C("void-deep")
        g[y0, x0:x1] = C("void")
        g[y0:y1, x0] = C("void")
        g[y1 - 1, x0 + 1:x1] = C("scab")
        g[y0 + 1:y1, x1 - 1] = C("scab")
        g[y0 + 1, x0 + 1:x1 - 1] = C("iron-shadow")
    # zacieki krwi spod uszu po obręczy (statyczne; po nich w pętli zjeżdża błysk kropli)
    lug = plate_layout(kind)["lug"]
    streaks = []
    for i, lx in enumerate(lug):
        sx = lx + (2 if i == 0 else -2)
        ln = 4 + (i * 3 + w) % 5
        for t in range(ln):
            if g[t, sx] != C("void-deep") and S[t, sx]:
                g[t, sx] = C("blood" if t < ln - 1 else "scab")
        streaks.append((sx, ln))
    # krawędź dolna: zgrubienia skąd kapie krew
    drips = [round(w * 0.31), round(w * 0.73)]
    for dx in drips:
        g[h - 1, dx] = C("blood")
        g[h - 2, dx] = C("blood")
    # nity (3×3 romb) – kolor ustawia rivet()
    rv = [(4, 4), (w - 5, 4), (4, h - 5), (w - 5, h - 5)]
    if deco:
        rv += [(w // 2 - 22, 2), (w // 2 + 21, 2)]
    # ucha na łańcuchy (5×4 nad krawędzią, otwór void)
    out = np.zeros((h + 4, w), np.uint8)
    out[4:] = g
    for lx in lug:
        e = np.zeros((4, 5), np.uint8)
        e[:, :] = C("flesh-dark")
        e[0, 1:4] = C("bone-shade")
        e[1:, 0] = C("bone-shade")
        e[1:3, 2] = C("void")
        e[0, 0] = e[0, 4] = 0
        blit(out, e, lx - 2, 0)
    oy = 4
    body = out
    ox = 0
    rivets = [(x, y + oy) for x, y in rv]
    # ozdoby: korona cierni, czaszki boczne, czaszka-zwieńczenie
    if deco:
        bw = w - 2 * 14
        band = thorn_band(bw)
        nb = np.zeros((body.shape[0] + 6, body.shape[1]), np.uint8)
        nb[6:] = body
        blit(nb, band, 14 - 2 + 1, 6 + oy - 6)
        body, oy = nb, oy + 6
        rivets = [(x, y + 6) for x, y in rivets]
        sk = skull(SKULL9)
        nb = np.zeros((body.shape[0], body.shape[1] + 2 * 7), np.uint8)
        nb[:, 7:7 + body.shape[1]] = body
        body, ox = nb, 7
        sy = oy + h // 2 - sk.shape[0] // 2
        blit(body, sk, ox - 7, sy)
        blit(body, sk, ox + w - sk.shape[1] + 7, sy)
    if deco == 2:
        sk = skull(SKULL13, eye="blood")
        nb = np.zeros((body.shape[0] + 7, body.shape[1]), np.uint8)
        nb[7:] = body
        body, oy = nb, oy + 7
        rivets = [(x, y + 7) for x, y in rivets]
        blit(body, sk, ox + w // 2 - sk.shape[1] // 2, oy - 11)
    body = outline(pad(body, 1))
    ox, oy = ox + 1, oy + 1
    rivets = [(x + 1, y + 1) for x, y in rivets]
    mask = np.zeros(body.shape, bool)
    mask[oy:oy + h, ox:ox + w] = S
    eyes = []
    if deco == 2:
        ey0 = oy - 11 + 1 + 5
        ex = ox + w // 2 - len(SKULL13[0]) // 2 + 1
        eyes = [(ex + 2, ey0), (ex + 10, ey0)]
    info = dict(streaks=[(ox + sx, oy + 0, ln) for sx, ln in streaks], drips=[ox + d for d in drips],
                bottom=oy + h, eyes=eyes)
    return body, ox, oy, rivets, mask, info


RIVET = [("scab-dark", "flesh-dark"), ("scab", "scab"), ("scab", "blood"), ("blood", "bone-shade"), ("blood", "bone")]


def rivet(g, x, y, lvl):
    ring, core = RIVET[lvl]
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        g[y + dy, x + dx] = C(ring)
    g[y, x] = C(core)
    g[y + 1, x + 1] = C("void")
    if lvl >= 3:
        g[y - 1, x - 1] = C("scab")


# ------------------------------------------------------------------ łańcuch
def chain(g, x0, y0, x1, y1, phase=0):
    """Łańcuch od (x0, y0) do (x1, y1) (lp, w dół). Ogniwa co 3 lp: na płasko (3×4 z oczkiem) / bokiem (1×4)."""
    L = max(1.0, math.hypot(x1 - x0, y1 - y0))
    m = np.zeros(g.shape, np.uint8)
    n = int(L)
    for s in range(n + 1):
        t = s / L
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t
        xi, yi = int(round(x)), int(round(y))
        if not (0 <= yi < g.shape[0]):
            continue
        k = ((s + phase) // 3) % 2
        r = (s + phase) % 3
        if k == 0:
            for dx, col in ((-1, "bone-shade"), (0, "void" if r == 1 else "flesh-dark"), (1, "flesh-dark")):
                if 0 <= xi + dx < g.shape[1]:
                    m[yi, xi + dx] = C(col)
        else:
            if 0 <= xi < g.shape[1]:
                m[yi, xi] = C("bone-shade" if r == 0 else "flesh-dark")
    o = outline(m, shadow=False)
    blit(g, o, 0, 0)


# ------------------------------------------------------------------ cząstki
class P:
    def __init__(self, x, y, vx, vy, col, life, g=0.35, trail=False):
        self.x, self.y, self.vx, self.vy, self.col, self.life, self.g, self.trail = x, y, vx, vy, col, life, g, trail
        self.age = 0

    def draw(self, f):
        if self.age >= self.life:
            return
        put(f, self.x, self.y, self.col)
        if self.trail:
            put(f, self.x - self.vx * 0.5, self.y - self.vy * 0.5, "scab" if self.col != "void" else "void")

    def step(self):
        self.x += self.vx
        self.y += self.vy
        self.vy += self.g
        self.age += 1


def sparks(rr, x, y, n, cols=("bone", "bone-shade", "blood"), up=True, spd=2.2):
    out = []
    for _ in range(n):
        a = rr.u(math.pi * 1.05, math.pi * 1.95) if up else rr.u(0, 2 * math.pi)
        v = rr.u(0.8, spd)
        out.append(P(x, y, math.cos(a) * v, math.sin(a) * v, cols[int(rr.u(0, len(cols)))], int(rr.u(4, 9)), 0.3, True))
    return out


def drops(rr, x, y, n):
    return [P(x + rr.u(-3, 3), y, rr.u(-0.9, 0.9), rr.u(-1.6, 0.2), "blood" if rr.f() < 0.7 else "scab",
              int(rr.u(8, 14)), 0.45) for _ in range(n)]


# ------------------------------------------------------------------ taśmy tabliczek
def frame_canvas(L):
    return np.zeros((L["ch"], L["cw"]), np.uint8)


def body_pos(L, body, ox, oy, dx, dy):
    return L["px0"] + dx - ox, L["top"] + dy - oy


def draw_plate(f, kind, body, ox, oy, rivets, info, L, dx, dy, lvls, eye_on=False):
    b = body.copy()
    for (x, y), lv in zip(rivets, lvls):
        rivet(b, x, y, lv)
    for (x, y) in info["eyes"]:
        b[y, x] = C("bone" if eye_on else "blood")
    bx, by = body_pos(L, body, ox, oy, dx, dy)
    blit(f, b, bx, by)
    return bx, by


def draw_chains(f, L, dx, dy, upto=None):
    for i, lx in enumerate(L["lug"]):
        hx, hy = L["px0"] + dx + lx, L["top"] + dy - 2
        if hy > 0:
            chain(f, L["anchors"][i], 0, hx, hy)


def plate_tapes(kind):
    L = plate_layout(kind)
    body, ox, oy, rivets, mask, info = plate_body(kind)
    k = KINDS[kind]
    w, h = k["w"], k["h"]
    nr = len(rivets)
    deco = k["deco"]
    rest_rects = {n: [L["px0"] + r[0], L["top"] + r[1], r[2], r[3]] for n, r in k["rects"].items()}
    pos = {"space": "panel", "pos": list(LINTEL), "screen": [PANEL_X + LINTEL[0], LINTEL[1]]}
    anchor = [L["cw"] // 2, 0]
    common = dict(text_rects=rest_rects, chain_anchors=[[a, 0] for a in L["anchors"]], plate_rect=[L["px0"], L["top"], w, h])
    rr = R(sum(map(ord, kind)) * 131)

    # --- wejście: opada z nadproża, łańcuchy się napinają (kl. 6 = brzdęk), odbicie, iskry, krople
    hide = L["top"] + h + 16
    dys = [-hide, -round(hide * 0.95), -round(hide * 0.8), -round(hide * 0.56), -round(hide * 0.26), 0,
           4, 2, -2, -1, 1, 0, 0, 0, 0, 0, 0, 0]
    dxs = [0] * 6 + [0, 1, 0, -1, 0, 0] + [0] * 6
    parts = []
    frames, offs = [], []
    text_from = None
    for fi, (dx, dy) in enumerate(zip(dxs, dys)):
        if fi == 6:
            for lx in L["lug"]:
                parts += sparks(rr, L["px0"] + lx, L["top"] - 2 + 4, 7 if deco < 2 else 11)
            for x in info["drips"]:
                parts += drops(rr, L["px0"] + x - ox, L["top"] + h + 4, 3 if deco < 2 else 5)
            if deco:
                for sx in (L["px0"] - 4, L["px0"] + w + 3):
                    parts += sparks(rr, sx, L["top"] + h // 2 + 4, 4, cols=("bone", "blood"))
        f = frame_canvas(L)
        draw_chains(f, L, dx, dy)
        lv = [4 if 6 <= fi <= 7 else (2 if 8 <= fi <= 9 else (1 if fi > 9 else 0))] * nr
        draw_plate(f, kind, body, ox, oy, rivets, info, L, dx, dy, lv, eye_on=6 <= fi <= 9)
        if fi == 6:                                  # brzdęk: krawędź obręczy zapala się kością
            bx, by = body_pos(L, body, ox, oy, dx, dy)
            edge = mask & dil4(~mask)
            sub = f[max(0, by):by + mask.shape[0], max(0, bx):bx + mask.shape[1]]
            em = edge[max(0, -by):max(0, -by) + sub.shape[0], max(0, -bx):max(0, -bx) + sub.shape[1]]
            sub[em] = C("bone")
        for p in parts:
            p.draw(f)
            p.step()
        frames.append(f)
        offs.append([dx, dy])
        if text_from is None and L["top"] + dy + min(r[1] for r in k["rects"].values()) >= 0 and dy >= 0:
            text_from = fi
    tape("plate_%s_in" % kind, frames, 30, False, 6, anchor, pos, "plaque",
         "wejście: tabliczka opada spod nadproża (klatki 0–5), kl. 6 = brzdęk napiętych łańcuchów (hit: iskry przy "
         "uchach, krople, obręcz zapala się kością), odbicie kl. 7–11, spoczynek od kl. 11",
         extra=dict(common, plate_offset=offs, text_from=text_from, next="plate_%s_loop" % kind))

    # --- pętla: kołysanie 1 lp, krew kapie z dwóch zgrubień, błysk kropli po zaciekach, żarzące się nity
    N = 24
    sway = [0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, -1, -1, -1, -1, 0, 0, 0, 0, 0, 0, 0]
    glow = [0, 0, 1, 1, 2, 2, 3, 3, 2, 2, 1, 1]
    frames, offs = [], []
    for fi in range(N):
        dx = sway[fi]
        f = frame_canvas(L)
        draw_chains(f, L, dx, 0)
        lv = [glow[(fi + 3 * i) % 12] if (deco or i % 2 == 0) else glow[(fi + 6 + 3 * i) % 12] for i in range(nr)]
        if fi == 0:
            lv = [1] * nr                            # klatka 0 = spokojny stan („ogranicz ruch”)
        bx, by = draw_plate(f, kind, body, ox, oy, rivets, info, L, dx, 0, lv, eye_on=(fi // 3) % 4 == 2)
        # błysk kropli po zaciekach (co 12 kl.)
        for j, (sx, sy, ln) in enumerate(info["streaks"]):
            t = (fi + j * 6) % 12 - 2
            if 0 <= t < ln and fi:
                put(f, bx + sx, by + sy + 4 + t if not deco else by + sy + 4 + t, "bone-shade")
        # kapanie: dwa źródła, fazy przesunięte o 12 kl.
        bot = by + info["bottom"]
        for j, x in enumerate(info["drips"]):
            t = (fi + j * 12) % N
            X = bx + x
            if t < 10:
                ln = 0 if fi == 0 else (1 if t < 4 else (2 if t < 8 else 3))
                for q in range(ln):
                    put(f, X, bot + q, "blood" if q < ln - 1 else "scab")
            elif t < 16:
                yy = bot + 2 + [1, 3, 6, 10, 15, 21][t - 10]
                put(f, X, yy, "blood")
                put(f, X, yy - 1, "scab")
                if t - 10 >= 2:
                    put(f, X, yy - 2, "scab-dark")
        frames.append(f)
        offs.append([dx, 0])
    tape("plate_%s_loop" % kind, frames, 12, True, None, anchor, pos, "plaque",
         "pętla 2,0 s: kołysanie ±1 lp (tekst przesuwać o plate_offset), krew kapie z dwóch zgrubień dolnej krawędzi, "
         "błysk kropli po zaciekach spod uszu, nity żarzą się falą%s; klatka 0 = stan „ogranicz ruch”" %
         (", oczy czaszki-zwieńczenia rozbłyskują" if deco == 2 else ""),
         extra=dict(common, plate_offset=offs))

    # --- wyjście: łańcuchy pękają (kl. 0 = hit), tabliczka spada, pęka (kl. 5) i rozpada się na odłamki (kl. 7)
    rr = R(sum(map(ord, kind)) * 977)
    dys = [0, 0, 1, 3, 6, 10, 15]
    frames, offs = [], []
    parts = []
    stubs = [L["top"] - 2 - 3, L["top"] - 2 - 3]
    pieces = None
    text_hide = 7
    for fi in range(24):
        f = frame_canvas(L)
        # kikuty łańcuchów kołyszą się i chowają w nadprożu
        for i, a in enumerate(L["anchors"]):
            ln = stubs[i] - max(0, fi - 6) * 2
            if ln > 1:
                sw = [0, 2, 3, 1, -1, -2, -1, 0, 1, 0][min(fi, 9)] * (1 if i == 0 else -1)
                chain(f, a, 0, a + sw, ln)
        if fi == 0:
            for lx in L["lug"]:
                parts += sparks(rr, L["px0"] + lx, L["top"] - 4, 9 if deco < 2 else 14, spd=2.8)
        if fi < 7:
            dy = dys[fi]
            bx, by = draw_plate(f, kind, body, ox, oy, rivets, info, L, 0, dy, [4 if fi < 2 else 0] * nr)
            # dolne fragmenty łańcucha lecą z tabliczką
            for lx in L["lug"]:
                if fi < 5:
                    chain(f, L["px0"] + lx, L["top"] + dy - 5, L["px0"] + lx, L["top"] + dy - 2)
            if fi >= 4:                              # pęknięcia
                cr = R(fi * 31 + w)
                for cx in [w // 3, (2 * w) // 3] + ([w // 2] if fi >= 5 else []):
                    x = cx
                    for y in range(h):
                        if mask[oy + y, ox + min(w - 1, max(0, x))]:
                            put(f, bx + ox + x, by + oy + y, "void")
                            if fi >= 5:
                                put(f, bx + ox + x + 1, by + oy + y, "scab-deep")
                        x += int(round(cr.u(-1, 1)))
            offs.append([0, dy])
        else:
            if pieces is None:                       # rozpad: pionowe pasy płyty z ozdobami, każdy leci osobno
                cuts = [0, w // 5, (2 * w) // 5, w // 2, (3 * w) // 5, (4 * w) // 5, body.shape[1]]
                cuts = sorted(set([0] + [ox + c for c in cuts[1:-1]] + [body.shape[1]]))
                bx0, by0 = body_pos(L, body, ox, oy, 0, dys[-1])
                pieces = []
                b = body.copy()
                for (x, y) in rivets:
                    rivet(b, x, y, 0)
                for a, c in zip(cuts, cuts[1:]):
                    seg = b[:, a:c].copy()
                    mid = (a + c) / 2 - body.shape[1] / 2
                    pieces.append([seg, bx0 + a, by0, mid * 0.05 + rr.u(-0.4, 0.4), rr.u(-1.8, -0.4), 0.0])
                    for _ in range(4):
                        parts.append(P(bx0 + rr.u(a, c), by0 + oy + rr.u(0, h), rr.u(-1.5, 1.5), rr.u(-2.5, 0),
                                       "bone-shade" if rr.f() < 0.4 else "scab", int(rr.u(6, 12)), 0.4))
                parts += drops(rr, L["px0"] + w // 2, by0 + oy + h // 2, 8)
            t = fi - 7
            for pc in pieces:
                seg, x, y, vx, vy, _ = pc
                s = seg.copy()
                if t >= 6:                           # gaśnie: kolory ciemnieją
                    s[(s > 0) & (s != C("void"))] = C("scab-dark" if t < 9 else "scab-deep")
                if t >= 10:                          # rozsypuje się w pył
                    keep = np.tile(BAYER, (s.shape[0] // 4 + 1, s.shape[1] // 4 + 1))[:s.shape[0], :s.shape[1]]
                    s[keep < (t - 9) * 0.22] = 0
                blit(f, s, int(round(x)), int(round(y)))
                pc[1] += vx
                pc[2] += vy
                pc[4] += 0.55
            offs.append(None)
        for p in parts:
            p.draw(f)
            p.step()
        frames.append(f)
    frames[-1] = frame_canvas(L)
    tape("plate_%s_out" % kind, frames, 30, False, 0, anchor, pos, "plaque",
         "wyjście: kl. 0 = łańcuchy pękają (hit: iskry), tabliczka spada (kl. 2–6), pęka (kl. 4–6), od kl. 7 rozpada "
         "się na odłamki, które ciemnieją i rozsypują się w pył; kikuty łańcuchów chowają się w nadprożu; tekst "
         "chować od text_hide",
         extra=dict(common, plate_offset=offs, text_hide=text_hide))

    # --- błysk końca liczenia: obręcz zapala się kością, ukośny połysk przejeżdża przez płytę
    frames = []
    bx, by = body_pos(L, body, ox, oy, 0, 0)
    edge = mask & dil4(~mask)
    for fi in range(10):
        f = frame_canvas(L)
        m = np.zeros(f.shape, np.uint8)
        blit(m, mask.astype(np.uint8), bx, by)
        mm = m > 0
        em = np.zeros(f.shape, np.uint8)
        blit(em, edge.astype(np.uint8), bx, by)
        if fi <= 1:
            f[em > 0] = C("bone" if fi == 0 else "bone-shade")
            for (x, y) in rivets:
                for d in range(1, 4 - fi):
                    for ddx, ddy in ((d, 0), (-d, 0), (0, d), (0, -d)):
                        put(f, bx + x + ddx, by + y + ddy, "bone" if d == 1 else "bone-shade")
        else:
            yy, xx = np.mgrid[0:f.shape[0], 0:f.shape[1]]
            c = L["px0"] - 10 + (fi - 2) * (w + 20) / 7
            d = (xx - c) + (yy - L["top"]) * 0.5
            f[mm & (np.abs(d) < 1.5)] = C("bone")
            f[mm & (np.abs(d) >= 1.5) & (np.abs(d) < 3)] = C("bone-shade")
            f[(em > 0) & (np.abs(d) < 6)] = C("bone")
        frames.append(f)
    tape("flash_%s" % kind, frames, 30, False, 0, anchor, pos, "plaque_fx",
         "błysk końca liczenia (nakładka NAD tekstem): kl. 0–1 obręcz i nity zapalają się kością, kl. 2–9 ukośny "
         "połysk przejeżdża przez płytę; przesuwać razem z plate_offset bieżącej klatki pętli",
         extra=dict(common))
    return L


# ------------------------------------------------------------------ glify
DIG = {
    "0": [".####.", "##..##", "##..##", "##.###", "###.##", "##..##", "##..##", "##..##", ".####."],
    "1": ["..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "..##..", "######"],
    "2": [".####.", "##..##", "....##", "...##.", "..##..", ".##...", "##....", "##....", "######"],
    "3": [".####.", "##..##", "....##", "....##", "..###.", "....##", "....##", "##..##", ".####."],
    "4": ["...##.", "..###.", ".####.", "##.##.", "##.##.", "######", "...##.", "...##.", "...##."],
    "5": ["######", "##....", "##....", "#####.", "....##", "....##", "....##", "##..##", ".####."],
    "6": [".####.", "##..##", "##....", "#####.", "##..##", "##..##", "##..##", "##..##", ".####."],
    "7": ["######", "....##", "....##", "...##.", "...##.", "..##..", "..##..", "..##..", "..##.."],
    "8": [".####.", "##..##", "##..##", "##..##", ".####.", "##..##", "##..##", "##..##", ".####."],
    "9": [".####.", "##..##", "##..##", "##..##", ".#####", "....##", "....##", "##..##", ".####."],
    "+": ["......", "......", "..##..", "..##..", "######", "######", "..##..", "..##..", "......"],
    "x": ["......", "......", "##..##", ".####.", "..##..", ".####.", "##..##", "......", "......"],
    ":": ["..", "..", "##", "##", "..", "..", "##", "##", ".."],
}
GLYPH_NAME = {"x": "×"}
ICONS = {
    "blood": ["....#......", "....#......", "...###.....", "...###.....", "..#####....", ".#######...",
              ".##h####...", "###h#####..", "####h####..", ".#######...", "..#####...."],
    "souls": ["...#.......", "..##..#....", "..###.##...", ".#######...", ".#e##e##...", ".#e##e###..",
              "##########.", "##########.", ".########..", ".##.##.##..", ".#..#..#..."],
    "sand": ["#########..", ".#.....#...", ".##...##...", "..##.##....", "...###.....", "....#......",
             "...#.#.....", "..#.#.#....", ".#.###.#...", ".#######...", "#########.."],
    "schematic": ["....##.....", ".#.####.#..", ".########..", "..##..##...", "###....###.", "###....###.",
                  "..##..##...", ".########..", ".#.####.#..", "....##.....", "..........."],
}
ICON_COL = {   # (jasny, środek, ciemny)
    "blood": ("bone-shade", "blood", "scab"),
    "souls": ("bone-shade", "grace", "grace-dark"),
    "sand": ("bone", "flesh", "flesh-dark"),
    "schematic": ("bone", "bone-shade", "flesh-dark"),
}
STYLES = {   # (jasny, środek, ciemny, obrys)
    "bone": ("bone", "bone-shade", "flesh", "void"),
    "blood": ("bone-shade", "blood", "scab", "void"),
    "hot": ("bone", "bone", "bone-shade", "blood"),
}
CELL = 16
BASE = 12           # linia bazowa w komórce (pierwszy wiersz POD glifem)


def shade(core, light, mid, dark, keep=None):
    """core: bool; górna krawędź jasna, dolna ciemna, reszta środek. keep: indeksy już narysowane (np. oczy)."""
    h, w = core.shape
    g = np.zeros((h, w), np.uint8)
    up = np.zeros_like(core)
    up[1:] = core[:-1]
    dn = np.zeros_like(core)
    dn[:-1] = core[1:]
    lf = np.zeros_like(core)
    lf[:, 1:] = core[:, :-1]
    g[core] = C(mid)
    g[core & ~dn] = C(dark)
    g[core & (~up | ~lf) & dn] = C(light)
    return g


def glyph_cell(key, style):
    """Komórka 16×16 lp: rdzeń przy x=1, dół rdzenia na wierszu BASE-1; obrys 1 lp + cień w prawo-dół."""
    cell = np.zeros((CELL, CELL), np.uint8)
    if key in ICONS:
        rows = ICONS[key]
        core = np.array([[c in "#h" for c in r] for r in rows])
        l, m_, d = ICON_COL[key]
        if style == "hot":
            l, m_, d = STYLES["hot"][:3]
        g = shade(core, l, m_, d)
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch == "h":
                    g[y, x] = C("bone" if style != "hot" else "bone-shade")
                if ch == "e":
                    g[y, x] = C("void")
        cw = core.shape[1]
        col = STYLES[style][3]
        adv = cw + 1
    else:
        rows = DIG[key]
        core = np.array([[c == "#" for c in r] for r in rows])
        l, m_, d, col = STYLES[style]
        g = shade(core, l, m_, d)
        adv = core.shape[1] + 1
    h, w = core.shape
    blit(cell, g, 1, BASE - h)
    m = cell > 0
    ring = dil4(m) & ~m
    s = np.zeros_like(m)
    s[1:, 1:] = (m | ring)[:-1, :-1]
    cell[s & ~m & ~ring] = C("void")
    cell[ring] = C(col)
    if key in ICONS:   # oczka/otwory wewnątrz – obrys ich nie dotyka
        pass
    return cell, adv, w


def glyph_sheet():
    keys = list(DIG) + list(ICONS)
    rows = ["bone", "blood", "hot"]
    sheet = np.zeros((CELL * len(rows), CELL * len(keys)), np.uint8)
    gmap = {}
    for ri, st in enumerate(rows):
        for ki, key in enumerate(keys):
            cell, adv, w = glyph_cell(key, st)
            sheet[ri * CELL:(ri + 1) * CELL, ki * CELL:(ki + 1) * CELL] = cell
            name = GLYPH_NAME.get(key, key)
            gmap[name] = dict(col=ki, advance=adv, ink_w=w + 2)
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(LUT[sheet], "RGBA").save(os.path.join(OUT, "glyphs.png"), optimize=True)
    META["_glyphs"] = dict(file="glyphs.png", cell=[CELL, CELL], baseline=BASE, rows={r: i for i, r in enumerate(rows)},
                           glyphs=gmap, space_advance=4, height=12, display_scale=SCALE)
    return sheet, keys


def glyph_pop():
    """Iskry wokół glifu przy zmianie cyfry: 7 kl. @30, płótno 20×20, zaczep = środek rdzenia cyfry."""
    rr = R(4242)
    frames = []
    parts = []
    for fi in range(7):
        f = np.zeros((20, 20), np.uint8)
        if fi == 0:
            f[2, 4:16] = C("bone-shade")
            f[17, 4:16] = C("bone-shade")
            f[3:17, 3] = C("bone-shade")
            f[3:17, 16] = C("bone-shade")
            for x, y in ((3, 2), (16, 2), (3, 17), (16, 17)):
                f[y, x] = C("bone")
            parts = []
            for (x, y, vx, vy) in ((3, 2, -1.3, -1.3), (16, 2, 1.3, -1.3), (3, 17, -1.3, 1.0), (16, 17, 1.3, 1.0),
                                   (10, 1, 0, -1.6), (10, 18, 0, 1.4)):
                parts.append(P(x, y, vx, vy, "bone", 6, 0.15, True))
        elif fi == 1:
            for x, y in ((2, 1), (17, 1), (2, 18), (17, 18)):
                f[y, x] = C("bone-shade")
        for p in parts:
            if fi >= 3:
                p.col = "blood" if fi < 5 else "scab"
            p.draw(f)
            p.step()
        frames.append(f)
    tape("glyph_pop", frames, 30, False, 0, [10, 10], {"space": "glyph", "pos": "środek rdzenia zmienionej cyfry"},
         "plaque_fx", "iskry przy zmianie cyfry w trakcie liczenia (nakładka nad glifem; glif przez 2 tiki z wiersza hot)")


def titles():
    """TRÓJKA!/TRIPLE!/JACKPOT! – 2 klatki (zwykły / zapalony), mruganie 0,4 s; mieszczą się w prostokącie title."""
    out = {}
    for key, txt in (("triple_pl", "TRÓJKA!"), ("triple_en", "TRIPLE!"), ("jackpot_pl", "JACKPOT!"),
                     ("jackpot_en", "JACKPOT!")):
        cap = 9 if key.startswith("triple") else 10
        wd = Word(txt, cap, rise=0.0)
        fw = 120
        fh = 14
        cy = fh - 2 - cap / 2.0 - 0.5
        m = wd.render(fw, fh, fw / 2.0, cy)
        frames = []
        for lit in (False, True):
            l, mi, d, col = (("bone", "bone", "bone-shade", "blood") if lit else ("bone-shade", "blood", "scab", "void"))
            if key.startswith("jackpot") and not lit:
                l, mi, d = "bone", "blood", "scab-dark"
            g = shade(m, l, mi, d)
            ring = dil4(m) & ~m
            s = np.zeros_like(m)
            s[1:, 1:] = (m | ring)[:-1, :-1]
            g[s & ~m & ~ring] = C("void")
            g[ring] = C(col)
            frames.append(g)
        lang = key[-2:]
        tape("title_" + key, frames, 2.5, True, None, [fw // 2, 0],
             {"space": "plaque", "pos": "lewy-górny róg prostokąta title (+ plate_offset)"}, "plaque_text",
             "tytuł na tabliczce %s: kl. 0 zwykły, kl. 1 zapalony (mruganie co 0,4 s); 120×14 lp = prostokąt title; "
             "„ogranicz ruch”: kl. 0" % ("trójki" if key.startswith("triple") else "jackpotu"), lang=lang,
             extra=dict(ink_w=int(np.ptp(np.nonzero(m.any(0))[0])) + 3))
    return out


# ------------------------------------------------------------------ podgląd
def compose_text(f, L, kind, offs, text, row="bone", title=None, tframe=0):
    """Podgląd: składa tekst z arkusza glifów tak, jak ma to robić kod (wyśrodkowany w prostokącie line)."""
    sheet = np.asarray(Image.open(os.path.join(OUT, "glyphs.png")).convert("RGBA"))
    gm = META["_glyphs"]
    inv = {tuple(LUT[i, :3]): i for i in range(1, len(NAMES))}
    rects = KINDS[kind]["rects"]
    dx, dy = offs

    def cell(name, r):
        c = gm["glyphs"][name]["col"]
        a = sheet[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]
        o = np.zeros((CELL, CELL), np.uint8)
        for y, x in zip(*np.nonzero(a[..., 3] > 0)):
            o[y, x] = inv[tuple(a[y, x, :3])]
        return o
    toks = text.split(" ")
    seq = []
    for t in toks:
        if t in ICONS:
            seq.append(t)
        else:
            seq += list(t)
        seq.append(" ")
    seq = seq[:-1]
    width = sum(gm["space_advance"] if s == " " else gm["glyphs"][s]["advance"] for s in seq) + 1
    rx, ry, rw, rh = rects["line"]
    x = L["px0"] + rx + (rw - width) // 2 + dx
    base = L["top"] + ry + rh + dy - 1
    ri = gm["rows"][row]
    for s in seq:
        if s == " ":
            x += gm["space_advance"]
            continue
        blit(f, cell(s, ri), x - 1, base - BASE)
        x += gm["glyphs"][s]["advance"]
    if title:
        a = np.asarray(Image.open(os.path.join(OUT, "title_%s.png" % title)).convert("RGBA"))
        a = a[:, tframe * 120:(tframe + 1) * 120]
        o = np.zeros(a.shape[:2], np.uint8)
        for y, xx in zip(*np.nonzero(a[..., 3] > 0)):
            o[y, xx] = inv[tuple(a[y, xx, :3])]
        tx, ty, _, _ = rects["title"]
        blit(f, o, L["px0"] + tx + dx, L["top"] + ty + dy)


def sheet(path):
    """Arkusz kontrolny: na tle wycinka ramy bonusowej – po każdej tabliczce wybrane klatki we/pętla/wy + glify."""
    frame = Image.open(os.path.join(REPO, "assets", "ui", "side_panel", "bonus", "side-panel-top.png")).convert("RGBA")
    demo = {"narrow": ("+360 blood", None), "wide": ("+1:30 sand", None), "triple": ("×3 +1080 souls", "triple_pl"),
            "jackpot": ("×9 +12500 blood", "jackpot_pl")}
    blocks = []
    for kind in KINDS:
        L = plate_layout(kind)
        row = []
        for ph, idxs in (("in", [0, 3, 5, 6, 8, 12]), ("loop", [0, 6, 12, 18]), ("out", [0, 4, 7, 11, 16])):
            key = "plate_%s_%s" % (kind, ph)
            m = META[key]
            a = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
            fw, fh = m["frame"]
            cols = m["grid"][0]
            for i in idxs:
                r, c = divmod(i, cols)
                fr = a[r * fh:(r + 1) * fh, c * fw:(c + 1) * fw]
                ix = np.zeros((fh, fw), np.uint8)
                inv = {tuple(LUT[q, :3]): q for q in range(1, len(NAMES))}
                for y, x in zip(*np.nonzero(fr[..., 3] > 0)):
                    ix[y, x] = inv[tuple(fr[y, x, :3])]
                off = m["plate_offset"][i]
                show = off is not None and (ph != "in" or i >= m["text_from"]) and (ph != "out" or i < m["text_hide"])
                if show:
                    txt, tt = demo[kind]
                    compose_text(ix, L, kind, off, txt, row="blood" if kind in ("triple", "jackpot") else "bone",
                                 title=tt, tframe=(i // 3) % 2)
                img = Image.fromarray(LUT[ix], "RGBA").resize((fw * SCALE, fh * SCALE), Image.NEAREST)
                bg = frame.crop((LINTEL[0] - fw, LINTEL[1], LINTEL[0] + fw, LINTEL[1] + fh * SCALE)).copy()
                bg.alpha_composite(img)
                row.append(bg)
        blocks.append(row)
    pad_ = 6
    W = max(sum(im.width + pad_ for im in r) for r in blocks)
    gl = Image.open(os.path.join(OUT, "glyphs.png")).convert("RGBA")
    gl = gl.resize((gl.width * 4, gl.height * 4), Image.NEAREST)
    H = sum(max(im.height for im in r) + pad_ for r in blocks) + gl.height + pad_
    out = Image.new("RGBA", (max(W, gl.width), H), tuple(LUT[C("void-2")]))
    y = 0
    for r in blocks:
        x = 0
        for im in r:
            out.alpha_composite(im, (x, y))
            x += im.width + pad_
        y += max(im.height for im in r) + pad_
    bgg = Image.new("RGBA", gl.size, tuple(LUT[C("scab-dark")]))
    bgg.alpha_composite(gl)
    out.alpha_composite(bgg, (0, y))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.save(path)
    print("arkusz", path, out.size)


def main():
    lay = {}
    for kind in KINDS:
        L = plate_tapes(kind)
        lay[kind] = dict(canvas=[L["cw"], L["ch"]], plate_rect=[L["px0"], L["top"], KINDS[kind]["w"], KINDS[kind]["h"]],
                         chain_anchors=[[a, 0] for a in L["anchors"]],
                         text_rects={n: [L["px0"] + r[0], L["top"] + r[1], r[2], r[3]] for n, r in KINDS[kind]["rects"].items()})
    glyph_sheet()
    glyph_pop()
    titles()
    META["_layout"] = dict(lintel_panel=list(LINTEL), panel_x=PANEL_X, display_scale=SCALE, kinds=lay,
                           note="płótno tabliczki: zaczep (szer/2, 0) = spód nadproża w środku (px panelu LINTEL); "
                                "wszystkie prostokąty w lp płótna (×2 = px)")
    os.makedirs(os.path.dirname(META_F), exist_ok=True)
    with open(META_F, "w", encoding="utf-8") as fh:
        json.dump(META, fh, ensure_ascii=False, indent=1)
        fh.write("\n")
    print("%d taśm -> %s" % (len([k for k in META if not k.startswith("_")]), os.path.relpath(OUT, REPO)))
    if "--sheet" in sys.argv:
        sheet(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
