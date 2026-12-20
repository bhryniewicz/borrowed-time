#!/usr/bin/env python3
"""Wygrana z bonusu na środku ekranu – v2: przedmioty nagrody jako ILUSTRACJE (17.12.2026, Animator).

Uwaga autora: „ekran zdobycia schematu czy jak piasek dostajemy – niech obrazki będą bardziej dokładne, nie aż tak
pikselowe, i ładniejsze animacje”. v1 (gen.py, piksel ×6, 21 tokenów) zostaje bez zmian – napisy KREW!/SCHEMAT!…
dalej z v1 (typografia UI). v2 podmienia warstwy obrazu: uderzenie, ikona (wejście z głębi z obrotem i
rozbłyskiem, pętla, wyjście w żeton), zwój schematu (rozwinięcie, rysowanie się maszyny – nakładka per Maszyna),
promienie, lot żetonu do panelu i rozbłysk przybycia.

Styl: ilustracja tuszem jak v3 – gruby obrys tuszem, miękkie cieniowanie (światło z lewej-góry), kreskowanie
w cieniu, ziarno papieru; kolory w gamie tokenów (void, bone, flesh, blood/scab, grace tylko dusze), przezroczystość
i antyaliasing; filter "linear", display_scale z meta (2,0 przedmioty; 1,5 lot; 3 promienie i uderzenie).

v3 (18.12.2026, uwaga autora „wszystko w kolorach palety”): wynik ŚCIŚLE w 21 tokenach, alfa 0/255. Rysunek
liczony jak dotąd w ×SS (kształty z twardą krawędzią), potem `tokenize()`: każdy subpiksel złożony na `void-deep`
(tło przyciemnienia) → najbliższy token z zestawu rodzaju (Lab; grace tylko dusze, alarm tylko uderzenie kl. 1),
słaba poświata, która wpada w czerń tła, znika – reszta poświaty to schodkowe pierścienie z tokenów; na koniec
2×2 → 1 piksel dominantą (czyste krawędzie bez mieszanych kolorów). Cieniowanie walców = rampy tokenów (płaskie
pasy, cel-shading), ziarno farby usunięte, kreskowanie twardą kreską, pergamin rozmyty w plamy.
Rysowane kodem (placeholder do ComfyUI); jedyne źródła z repo: rysunki tuszem Maszyn (schem_ink_*.png, 1:1)
i faktura pergaminu (schem_parchment.png).

Taśmy bez tekstu (napisy i liczby rysuje kod / zostają z v1) – jeden zestaw dla PL i EN.

Wynik: assets/anim/reels_prize_v2/*.png (klatki przycięte w atlas, regiony z margin) + out_v2/meta.json
(dla reels_bonus_wnies.py --only-prize). Podgląd: --sheet <png>, --gif <katalog> (schemat, piasek), --only <klucz,..>.
Uruchom: python3 gen_v2.py [--sheet <png>] [--gif <katalog>]
"""
import json
import math
import os
import sys
from collections import deque
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
OUT = os.path.join(REPO, "assets", "anim", "reels_prize_v2")
META_F = os.path.join(HERE, "out_v2", "meta.json")
SCHEM = os.path.join(REPO, "assets", "sprites", "v3", "workshop", "schematics")
V1 = os.path.join(REPO, "assets", "anim", "reels_prize")
V1_META = os.path.join(HERE, "out", "meta.json")

TOK = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))
       ["color"]["tokens"] if t["value"].startswith("#")}
C = {k: np.array([int(v[1:3], 16), int(v[3:5], 16), int(v[5:7], 16)], np.float32) / 255 for k, v in TOK.items()}
INK = np.array([0.045, 0.038, 0.045], np.float32)      # tusz (między ink a void)

SS = 2                  # nadpróbkowanie rysunku
DS = 2.0                # display_scale przedmiotów (icon_*, icon_schematic_open, static_*, ink_*) – Grafik 17.12
DS_FLY = 1.5            # żeton w locie i przybycie
KINDS = ["blood", "souls", "sand", "schematic", "jackpot"]
MACHINES = ["acid_vat", "blood_jar", "breath_chamber", "cage_of_shame", "clock_collar", "coil_of_fate", "glass_walk",
            "great_wheel", "iron_maiden", "key_chest", "needle_chair", "sand_cage"]

# układ na ekranie (px 1920×1080, panel w x = 1401 jak v1; kod przesuwa o połowę zmiany szerokości panelu)
ICON = (699, 318)
FRAME = {"blood": (320, 320), "souls": (320, 320), "sand": (320, 320), "jackpot": (320, 320), "schematic": (360, 300)}
# cel lotu żetonu: slot ramy panelu (assets/ui/side_panel/v6/side-panel-slots.json) – środek prostokąta
FLY_TO = {"blood": "cur_blood", "souls": "cur_souls", "sand": "hourglass", "schematic": "tab_machines"}
GLOW = {"blood": C["blood"], "souls": C["grace"], "sand": C["bone-shade"], "schematic": C["bone"], "jackpot": C["blood"]}
SPIN = {"sand": 540, "schematic": 720, "blood": 140, "souls": 220, "jackpot": 360}
N_IN, HIT_IN, N_LOOP, N_OUT, N_OPEN = 20, 7, 24, 16, 24
META = {}


# ------------------------------------------------------------------ paleta: 21 tokenów, alfa 0/255 (v3)
TOKLIST = list(TOK.keys())
_DARK = ["ink", "void-deep", "iron-shadow", "void"]
_RED = ["scab-deep", "scab-dark", "scab", "blood"]
_WARM = ["flesh-dark", "flesh", "bone-shade", "bone"]
_COOL = ["void-2", "panel", "ash-light"]
_GRACE = ["grace-dark", "grace"]
PAL_SETS = {
    "blood": _DARK + _RED + _WARM, "jackpot": _DARK + _RED + _WARM, "schematic": _DARK + _RED + _WARM,
    "sand": _DARK + _RED + _WARM + _COOL, "souls": _DARK + _RED + _WARM + _COOL + _GRACE,
    "red": _DARK + _RED + _WARM, "warm": _DARK + _RED + _WARM,
}
BG = C["void-deep"]                 # tło pod pokazem (przyciemnienie void-deep) – poświata składana na nim
BG_IDX = {TOKLIST.index(n) + 1 for n in ("ink", "void-deep", "iron-shadow", "void")}
A_MIN, A_SOLID = 0.06, 0.5          # a ≥ A_SOLID – pełny token; A_MIN..A_SOLID – raster Bayera; niżej – nic
_PAL = {"set": "blood", "alarm": False}
_LUT = {}


def pal_use(kind, alarm=False):
    """Zestaw tokenów bieżącej klatki (rodzaj; maszyny schematu → schematic; alarm tylko uderzenie kl. 1)."""
    _PAL["set"] = kind if kind in PAL_SETS else "schematic"
    _PAL["alarm"] = alarm


def _lab(c):
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def _lut():
    key = (_PAL["set"], _PAL["alarm"])
    if key not in _LUT:
        names = PAL_SETS[key[0]] + (["alarm"] if key[1] else [])
        g = (np.arange(64) + 0.5) / 64
        cube = np.stack(np.meshgrid(g, g, g, indexing="ij"), -1).reshape(-1, 3)
        pl = _lab(np.stack([C[n] for n in names]).astype(np.float64))
        d = ((_lab(cube)[:, None, :] - pl[None]) ** 2).sum(-1)
        ids = np.array([TOKLIST.index(n) + 1 for n in names], np.int16)
        _LUT[key] = ids[d.argmin(1)].reshape(64, 64, 64)
    return _LUT[key]


def tokenize_idx(prem):
    """prem (H,W,4) premultiplied 0..1 → indeksy (H,W): 0 = przezroczysty, i+1 = TOKLIST[i]."""
    a = np.clip(prem[..., 3], 0, 1)
    comp = np.clip(prem[..., :3] + BG * (1 - a[..., None]), 0, 1)
    q = np.minimum((comp * 64).astype(np.int32), 63)
    idx = _lut()[q[..., 0], q[..., 1], q[..., 2]]
    clear = (a < A_SOLID) | np.isin(idx, list(BG_IDX)) & (a < 0.95)     # słabsze → raster (fade_raster)
    return np.where(clear, 0, idx).astype(np.int16)


_BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) + 0.5) / 16


def fade_raster(prem, idx):
    """Słaba poświata (A_MIN ≤ a < A_SOLID), którą tokenize wyczyścił: raster Bayera 4×4 w kolorze pierwszego
    pierścienia (złożenie przy a = A_SOLID) – gęstość ∝ alfa. prem i idx w rozdzielczości klatki."""
    h, w = idx.shape
    a = np.clip(prem[..., 3], 0, 1)
    thr = np.tile(_BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    cand = (idx == 0) & (a >= A_MIN) & (a < A_SOLID) & (thr < (a - A_MIN) / (A_SOLID - A_MIN))
    if not cand.any():
        return idx
    st = prem[..., :3] / np.maximum(a, 1e-4)[..., None]
    comp = np.clip(st * A_SOLID + BG * (1 - A_SOLID), 0, 1)
    q = np.minimum((comp * 64).astype(np.int32), 63)
    col = _lut()[q[..., 0], q[..., 1], q[..., 2]]
    cand &= ~np.isin(col, list(BG_IDX))
    return np.where(cand, col, idx).astype(np.int16)


def downsample_mode(idx, h, w, prem=None):
    """Indeksy ×SS → klatka (h,w) RGBA: dominanta bloku SS×SS (remis → kolor nieprzezroczysty)."""
    b = idx[:h * SS, :w * SS].reshape(h, SS, w, SS).transpose(0, 2, 1, 3).reshape(h, w, SS * SS)
    cnt = (b[..., :, None] == b[..., None, :]).sum(-1) * 2 + (b > 0)
    pick = np.take_along_axis(b, cnt.argmax(-1)[..., None], -1)[..., 0]
    if prem is not None:
        pick = fade_raster(prem[:h * SS, :w * SS].reshape(h, SS, w, SS, 4).mean((1, 3)), pick)
    return idx_rgba(pick)


_RGBA = np.zeros((len(TOKLIST) + 1, 4), np.uint8)
for _i, _n in enumerate(TOKLIST):
    _RGBA[_i + 1, :3] = np.round(C[_n] * 255).astype(np.uint8)
    _RGBA[_i + 1, 3] = 255


def idx_rgba(idx):
    return _RGBA[idx]


# ------------------------------------------------------------------ rysowanie (premultiplied float, nadpróbkowane)
def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(v, cols):
    """v (H,W) w 0..1 → kolory (H,W,3) liniowo po liście kolorów."""
    v = np.clip(v, 0, 1) * (len(cols) - 1)
    i = np.minimum(v.astype(int), len(cols) - 2)
    f = (v - i)[..., None]
    arr = np.stack(cols)
    return arr[i] * (1 - f) + arr[i + 1] * f


_DISK = {}


def disk(r):
    r = max(1, int(round(r)))
    if r not in _DISK:
        y, x = np.mgrid[-r:r + 1, -r:r + 1]
        _DISK[r] = (x * x + y * y) <= r * r + 0.5
    return _DISK[r]


class Pen:
    """Płótno w px klatki (w, h); wewnątrz SS× większe. Maski kształtów z 2× dodatkowym wygładzeniem."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.W, self.H = int(round(w * SS)), int(round(h * SS))
        yy, xx = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        self.X = (xx + 0.5) / SS
        self.Y = (yy + 0.5) / SS
        self.img = np.zeros((self.H, self.W, 4), np.float32)

    def _m(self, fn):
        k = SS * 2
        im = Image.new("L", (self.W * 2, self.H * 2), 0)
        fn(ImageDraw.Draw(im), k)
        m = np.asarray(im.resize((self.W, self.H), Image.BOX), np.float32) / 255
        return (m >= 0.5).astype(np.float32)        # v3: twarda krawędź (paleta bez półtonów)

    def poly(self, pts):
        return self._m(lambda d, k: d.polygon([(x * k, y * k) for x, y in pts], fill=255))

    def ell(self, cx, cy, rx, ry):
        return self._m(lambda d, k: d.ellipse([(cx - rx) * k, (cy - ry) * k, (cx + rx) * k, (cy + ry) * k], fill=255))

    def rect(self, x0, y0, x1, y1, r=0):
        return self._m(lambda d, k: d.rounded_rectangle([x0 * k, y0 * k, x1 * k, y1 * k], radius=r * k, fill=255))

    def line(self, pts, w):
        def f(d, k):
            q = [(x * k, y * k) for x, y in pts]
            d.line(q, fill=255, width=max(1, int(round(w * k))), joint="curve")
            for x, y in (q[0], q[-1]):
                rr = w * k / 2
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=255)
        return self._m(f)

    def paint(self, m, col, a=1.0):
        al = np.clip(m * a, 0, 1)[..., None]
        col = np.broadcast_to(np.asarray(col, np.float32), self.img.shape[:2] + (3,))
        self.img = np.concatenate([col * al, al], -1) + self.img * (1 - al)

    def light(self, m, col, a=1.0):
        """Światło addytywne (blask) – nie zmienia krycia ponad m*a."""
        al = np.clip(m * a, 0, 1) * self.edge()
        col = np.asarray(col, np.float32)
        rgb = np.minimum(1, self.img[..., :3] + col * al[..., None])
        alpha = np.maximum(self.img[..., 3], np.minimum(1, self.img[..., 3] + al * 0.85))
        self.img = np.concatenate([np.minimum(rgb, alpha[..., None]), alpha[..., None]], -1)

    def edge(self):
        """Okno: światło gaśnie kołowo ku brzegom klatki (bez prostokątnych cięć poświaty)."""
        if not hasattr(self, "_edge"):
            R = min(self.w, self.h) / 2
            d = np.hypot(self.X - self.w / 2, self.Y - self.h / 2)
            e = np.minimum(np.minimum(self.X, self.w - self.X), np.minimum(self.Y, self.h - self.Y))
            self._edge = (1 - smooth(0.62 * R, 0.98 * R, d)) * smooth(0, 10, e)
        return self._edge

    def ink(self, m, r=2.0, col=INK, a=1.0):
        self.paint(ndimage.grey_dilation(m, footprint=disk(r * SS)), col, a)

    def shape(self, m, fill, r=2.0, a=1.0):
        if r > 0:
            self.ink(m, r, a=a)
        self.paint(m, fill, a)

    def hatch(self, m, spacing=5.0, width=1.1, ang=0.8, a=0.45):
        d = self.X * math.cos(ang) + self.Y * math.sin(ang)
        ph = np.mod(d, spacing)
        st = (np.abs(ph - spacing / 2) < width * 0.5).astype(np.float32)      # v3: twarda kreska
        self.paint((m >= 0.5) * st, INK, min(1.0, a * 2.2))

    def noise(self, seed, sigma=0.8):
        rs = np.random.RandomState(seed)
        n = ndimage.gaussian_filter(rs.rand(self.H, self.W).astype(np.float32), sigma * SS)
        return (n - n.mean()) / (n.std() + 1e-6)

    def grain(self, m, seed, a=0.10):
        """Ziarno farby: przyciemnienie plamkami (jak faktura ilustracji v3)."""
        return      # v3: bez ziarna – w 21 tokenach daje brud (pojedyncze piksele)

    def glow(self, cx, cy, r, col, a=1.0):
        d2 = (self.X - cx) ** 2 + (self.Y - cy) ** 2
        self.light(np.exp(-d2 / (2 * r * r)), col, a)

    def ring(self, cx, cy, r, w, col, a=1.0):
        d = np.sqrt((self.X - cx) ** 2 + (self.Y - cy) ** 2)
        self.light(np.exp(-((d - r) / max(w, 0.3)) ** 2), col, a)

    def dot(self, x, y, r, col, a=1.0, soft=0.6):
        d = np.sqrt((self.X - x) ** 2 + (self.Y - y) ** 2)
        self.light(1 - smooth(r - soft, r + soft, d), col, a)

    def blit(self, item, cx, cy, sc=1.0, ang=0.0, sx=1.0, sy=1.0, alpha=1.0, flash=0.0, fcol=None, tint=None):
        """Wkleja przedmiot (Pen) środkiem w (cx, cy): skala, obrót (stopnie), zgniecenie, błysk w kolor fcol."""
        src = item.img if isinstance(item, Pen) else item
        h, w = src.shape[:2]
        kx, ky = sc * sx, sc * sy
        nw, nh = max(1, int(round(w * kx))), max(1, int(round(h * ky)))
        if (nw, nh) != (w, h):
            ch = [np.asarray(Image.fromarray(src[..., i]).resize((nw, nh), Image.BOX if kx < 1 else Image.BILINEAR))
                  for i in range(4)]
            src = np.stack(ch, -1)
        if ang:
            pad = int(math.hypot(nw, nh) / 2 - min(nw, nh) / 2) + 2
            src = np.pad(src, ((pad, pad), (pad, pad), (0, 0)))
            ch = [np.asarray(Image.fromarray(src[..., i]).rotate(-ang, Image.BILINEAR)) for i in range(4)]
            src = np.stack(ch, -1)
        src = np.clip(src, 0, 1)
        if tint is not None:
            src = src.copy()
            src[..., :3] = src[..., :3] * (1 - tint[1]) + np.asarray(tint[0]) * src[..., 3:4] * tint[1]
        if flash > 0:
            fc = np.asarray(C["bone"] if fcol is None else fcol)
            src = src.copy()
            src[..., :3] = src[..., :3] * (1 - flash) + fc * src[..., 3:4] * flash
        src = src * alpha
        h, w = src.shape[:2]
        x0 = int(round(cx * SS - w / 2))
        y0 = int(round(cy * SS - h / 2))
        X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(self.W, x0 + w), min(self.H, y0 + h)
        if X1 <= X0 or Y1 <= Y0:
            return
        s = src[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]
        d = self.img[Y0:Y1, X0:X1]
        self.img[Y0:Y1, X0:X1] = s + d * (1 - s[..., 3:4])

    def out(self):
        """→ uint8 RGBA w rozdzielczości klatki: 21 tokenów, alfa 0/255 (tokenize w ×SS, potem dominanta 2×2)."""
        return downsample_mode(tokenize_idx(self.img), self.h, self.w, self.img)


def cyl(X, x0, x1, hi=0.3):
    """Cieniowanie walca – światło z lewej: 1 przy hi, 0 na prawej krawędzi (0..1)."""
    u = (X - x0) / max(1e-3, x1 - x0)
    return np.clip(np.where(u < hi, 0.75 + 0.25 * u / hi, 1 - (u - hi) / (1 - hi) * 0.95), 0, 1)


def rng(seed):
    return np.random.RandomState(seed)


# ------------------------------------------------------------------ przedmioty
def hourglass(ph=0.0, glint=-1.0):
    """Klepsydra 150×230 – żelazo i drewno, szkło, piasek (ph 0..1 = faza strugi, glint 0..1 = połysk szkła)."""
    p = Pen(150, 230)
    cx, ny = 75, 115

    def g(y):
        d = abs(y - ny) / 83
        if d < 0.55:
            s = math.sin(d / 0.55 * math.pi / 2)
        else:
            s = 1 - 0.2 * ((d - 0.55) / 0.45) ** 2
        return 4 + 42 * s

    ys = np.linspace(30, 200, 90)
    glass_pts = [(cx - g(y), y) for y in ys] + [(cx + g(y), y) for y in ys[::-1]]
    glass = p.poly(glass_pts)
    p.ink(glass, 2.2)
    p.paint(glass, ramp(cyl(p.X, 29, 121, 0.25), [C["void-deep"], C["void-2"], C["panel"]]), 0.92)
    # piasek górny: poziom y 62, wklęsła powierzchnia
    top_lv = 62
    surf = top_lv + 7 * (1 - np.clip(((p.X - cx) / 40) ** 2, 0, 1))
    sand_top = glass * (p.Y > surf) * (p.Y < ny)
    # piasek dolny: kopiec
    hb = 34
    mound = 198 - hb * (1 - np.clip(np.abs(p.X - cx) / 44, 0, 1) ** 1.6)
    sand_bot = glass * (p.Y > mound)
    sand_col = ramp(cyl(p.X, 30, 120, 0.3) * 0.85 + 0.15 * (1 - (p.Y - 30) / 170), [C["scab-dark"], C["flesh-dark"],
                                                                                         C["flesh"], C["bone-shade"]])
    for m in (sand_top, sand_bot):
        p.paint(m, sand_col)
        p.grain(m, 11, 0.16)
    # krater i ziarna na powierzchni (ruch w pętli)
    p.paint(sand_top * (1 - smooth(0, 5, np.abs(p.Y - surf - 1))) * 0.5, C["bone"], 0.35)
    # struga
    top_mound = 198 - hb
    stream = p.line([(cx, ny - 2), (cx, top_mound + 2)], 1.6)
    p.paint(stream, C["bone-shade"])
    r = rng(5)
    for i in range(9):
        y = ny + ((i / 9 + ph) % 1.0) * (top_mound - ny)
        p.dot(cx + r.uniform(-1.2, 1.2), y, 1.3, C["bone"], 0.9)
    for i in range(5):    # odbijające się ziarna na kopcu
        t = (i / 5 + ph * 2) % 1.0
        x = cx + (i - 2) * 5 * t
        y = top_mound + 2 - 6 * math.sin(t * math.pi)
        p.dot(x, y, 0.9, C["bone-shade"], 0.8 * (1 - t))
    # połysk szkła
    for sgn, yc in ((-1, 72), (-1, 158)):
        pts = [(cx + sgn * (g(y) - 7), y) for y in np.linspace(yc - 26, yc + 22, 12)]
        p.paint(p.line(pts, 3.2), C["bone"], 0.55)
    p.dot(cx - 24, 52, 2.4, C["bone"], 0.9)
    p.paint(p.line([(cx + g(y) - 5, y) for y in np.linspace(50, 90, 8)], 1.4), C["bone-shade"], 0.25)
    if 0 <= glint <= 1:
        band = np.exp(-(((p.X - cx) * 0.7 + (p.Y - 115) * 0.7 - (glint - 0.5) * 220) / 9) ** 2)
        p.light(glass * band, C["bone"], 0.35)
    # słupki (z przodu)
    for x0 in (14, 124):
        xc = x0 + 6
        pts_l, pts_r = [], []
        for y in np.linspace(28, 202, 60):
            b = 4.2 + 2.6 * max(math.exp(-((y - 50) / 5) ** 2), math.exp(-((y - 115) / 6) ** 2),
                                math.exp(-((y - 180) / 5) ** 2))
            pts_l.append((xc - b, y))
            pts_r.append((xc + b, y))
        post = p.poly(pts_l + pts_r[::-1])
        p.shape(post, ramp(cyl(p.X, xc - 7, xc + 7, 0.3), [C["scab-deep"], C["scab-dark"], C["flesh-dark"], C["flesh"]]),
                1.8)
        p.grain(post, 3 + x0, 0.12)
    # płyty
    for y0 in (6, 200):
        pl = p.rect(6, y0, 144, y0 + 24, 5)
        v = 1 - (p.Y - y0) / 24
        p.shape(pl, ramp(v * 0.8 + 0.2 * cyl(p.X, 6, 144, 0.3), [C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab"]]),
                2.4)
        p.paint(p.line([(12, y0 + 4), (138, y0 + 4)], 1.6) * pl, C["flesh"], 0.55)
        p.grain(pl, 7 + y0, 0.14)
        for xr in (22, 58, 92, 128):
            p.shape(p.ell(xr, y0 + 13, 3.6, 3.6), C["bone-shade"], 1.2)
            p.dot(xr - 1, y0 + 12, 1.1, C["bone"], 1)
    p.hatch(glass * smooth(0.35, 0.8, (p.X - cx) / 46) * (p.Y > 40) * (p.Y < 190), 5, 1.0, 0.9, 0.18)
    return p


def chalice(ph=0.0):
    """Kielich krwi 190×220 – kość-cyna, granaty, krew po brzegach (ph 0..1 faza kapania)."""
    p = Pen(190, 222)
    cx, ry = 95, 42
    metal = [C["scab-deep"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]
    # stopa i nóżka
    foot = p.poly([(cx - 10, 150), (cx + 10, 150), (cx + 46, 192), (cx - 46, 192)])
    footb = p.ell(cx, 192, 54, 15)
    fm = np.maximum(foot, footb)
    p.shape(fm, ramp(cyl(p.X, cx - 54, cx + 54, 0.32) * 0.9, metal), 2.4)
    p.grain(fm, 21, 0.12)
    p.paint(p.line([(cx - 48, 190), (cx - 20, 197), (cx + 20, 197), (cx + 48, 190)], 1.4) * footb, C["bone"], 0.4)
    stem = p.rect(cx - 8, 112, cx + 8, 160, 3)
    p.shape(stem, ramp(cyl(p.X, cx - 8, cx + 8, 0.3), metal), 2.0)
    knob = p.ell(cx, 140, 15, 9)
    p.shape(knob, ramp(cyl(p.X, cx - 15, cx + 15, 0.3), metal), 2.0)
    p.shape(p.ell(cx, 140, 4, 4), C["blood"], 1.2)
    p.dot(cx - 1.3, 138.6, 1.2, C["bone"], 1)
    # czasza
    ys = np.linspace(ry, ry + 78, 40)
    pts = [(cx - 70 * math.sqrt(max(0, 1 - ((y - ry) / 78) ** 2)) ** 0.9, y) for y in ys]
    bowl = np.maximum(p.poly(pts + [(2 * cx - x, y) for x, y in pts[::-1]]), p.ell(cx, ry, 70, 14))
    p.shape(bowl, ramp(cyl(p.X, cx - 70, cx + 70, 0.3) * (0.75 + 0.25 * (1 - (p.Y - ry) / 80)), metal), 2.6)
    p.grain(bowl, 23, 0.12)
    p.hatch(bowl * smooth(0.25, 0.75, (p.X - cx) / 70), 5, 1.0, -0.9, 0.22)
    band = bowl * (np.abs(p.Y - 74) < 7)
    p.paint(band, C["scab-dark"], 0.85)
    for dx in (-40, 0, 40):
        d = p.poly([(cx + dx, 64), (cx + dx + 8, 74), (cx + dx, 84), (cx + dx - 8, 74)]) * bowl
        p.shape(d, ramp(cyl(p.X, cx + dx - 8, cx + dx + 8, 0.3), [C["scab"], C["blood"], C["blood"]]), 1.2)
        p.dot(cx + dx - 2, 70, 1.4, C["bone"], 0.9)
    # brzeg i krew
    rim = p.ell(cx, ry, 70, 14)
    p.paint(rim, ramp(cyl(p.X, cx - 70, cx + 70, 0.3), metal))
    surf = p.ell(cx, ry + 1, 63, 10.5)
    p.ink(surf, 1.0, a=0.8)
    p.paint(surf, ramp(np.clip(1 - (p.Y - ry + 10) / 21, 0, 1) * 0.6 + 0.4 * cyl(p.X, cx - 63, cx + 63, 0.35),
                       [C["scab-deep"], C["scab"], C["blood"]]))
    # zmarszczki powierzchni (pętla)
    for k in range(2):
        t = (ph + k * 0.5) % 1.0
        e = np.sqrt(((p.X - cx - 10) / (6 + 44 * t)) ** 2 + ((p.Y - ry - 1) / (1 + 7.5 * t)) ** 2)
        p.paint(surf * np.exp(-((e - 1) / 0.08) ** 2), C["flesh"], 0.5 * (1 - t))
    p.paint(p.line([(cx - 44, ry - 3), (cx - 20, ry - 7)], 2.2) * surf, C["bone"], 0.7)
    # zacieki po zewnętrznej stronie czaszy
    r = rng(9)
    for i, (dx, L0) in enumerate(((-52, 26), (-18, 44), (22, 18), (50, 34))):
        L = L0 * (0.85 + 0.15 * math.sin((ph + i * 0.3) * 2 * math.pi))
        x = cx + dx
        y0 = ry + 8 + abs(dx) * 0.06
        pts = [(x + math.sin(j * 0.5 + i) * 0.8, y0 + j) for j in range(int(L))]
        if len(pts) > 1:
            dr = p.line(pts, 4.2 - 0.5 * (i % 2))
            p.shape(dr, C["blood"], 1.0)
            p.shape(p.ell(x, y0 + L, 3.6, 4.4), C["blood"], 1.0)
            p.paint(p.line(pts[:max(2, len(pts) // 2)], 1.2), C["flesh"], 0.55)
    # kropla odrywa się (ph 0.55–1.0) i spada spod stopy
    t = (ph - 0.55) / 0.45
    if 0 <= t <= 1:
        x, y = cx + 50, ry + 8 + 3 + 34 + t * t * 140
        p.shape(p.poly([(x, y - 9), (x + 4, y), (x, y + 5), (x - 4, y)]), C["blood"], 1.0, a=1 - 0.6 * t)
    return p


def ampoule(ph=0.0):
    """Ampułka dusz 130×232 – żelazny kapsel, szkło, zielone dusze krążą (ph 0..1)."""
    p = Pen(130, 232)
    cx = 65
    glass = np.maximum(p.rect(28, 40, 102, 186, 30), p.poly([(34, 170), (96, 170), (cx, 220)]))
    p.ink(glass, 2.2)
    p.paint(glass, ramp(cyl(p.X, 28, 102, 0.3), [C["void-deep"], C["void-2"], C["panel"]]), 0.9)
    p.paint(glass, C["grace-dark"], 0.18)
    # dusze: trzy smugi po helisie
    inner = ndimage.grey_erosion(glass, footprint=disk(5 * SS))
    core = Pen(130, 232)
    for k in range(3):
        base = 2 * math.pi * (ph + k / 3)
        for j in range(22):
            a = base - j * 0.16
            x = cx + 22 * math.sin(a)
            y = 150 - 70 * ((j / 22 + k * 0.17 + ph * 0.5) % 1.0) * 0 - 5 * math.cos(a) - k * 30 + 8 * math.sin(ph * 2 * math.pi + k)
            depth = 0.55 + 0.45 * math.cos(a)
            rr = (5.0 - j * 0.2) * (0.7 + 0.3 * depth)       # v3: węższa smuga, twardy brzeg (bez zlewania w plamę)
            if rr > 0.5:
                core.dot(x, y, rr, C["grace"] if j < 9 else C["grace-dark"], 0.95 * depth * (1 - j / 26) + 0.05, soft=0.5)
        hx, hy = cx + 22 * math.sin(base), 150 - 5 * math.cos(base) - k * 30 + 8 * math.sin(ph * 2 * math.pi + k)
        if math.cos(base) > -0.3:
            core.dot(hx, hy, 6.0, C["bone"], 0.95 * (0.5 + 0.5 * math.cos(base)), soft=2.5)
            core.dot(hx - 2, hy - 1, 1.1, C["void-deep"], 0.8 * (0.5 + 0.5 * math.cos(base)), soft=0.4)
            core.dot(hx + 2, hy - 1, 1.1, C["void-deep"], 0.8 * (0.5 + 0.5 * math.cos(base)), soft=0.4)
    p.glow(cx, 120, 20, C["grace"], 0.14 + 0.05 * math.sin(ph * 2 * math.pi))     # v3: słabsza – w tokenach zlewała się w plamę
    p.img = core.img * inner[..., None] + p.img * (1 - core.img[..., 3:4] * inner[..., None])
    # dusza ucieka przez kapsel (ph 0.4–1)
    t = (ph - 0.4) / 0.6
    if 0 <= t <= 1:
        for j in range(8):
            yy = 30 - t * 30 + j * 3
            p.dot(cx + 4 * math.sin(t * 9 + j * 0.6), yy, 4.5 - j * 0.45, C["grace"], (1 - t) * (0.5 - j * 0.05), 2.5)
    # połysk szkła
    p.paint(p.line([(40, 70), (38, 120), (42, 165)], 4.0), C["bone"], 0.45)
    p.dot(44, 58, 2.6, C["bone"], 0.9)
    p.paint(p.line([(95, 80), (96, 140)], 1.5), C["bone-shade"], 0.25)
    # kapsel
    cap = p.rect(36, 22, 94, 46, 4)
    iron = [C["void-deep"], C["iron-shadow"], C["panel"], C["ash-light"], C["bone-shade"]]
    p.shape(cap, ramp(cyl(p.X, 36, 94, 0.3), iron), 2.2)
    p.grain(cap, 31, 0.15)
    for xr in (44, 65, 86):
        p.shape(p.ell(xr, 34, 2.6, 2.6), C["scab"], 1.0)
    p.paint(p.line([(40, 26), (90, 26)], 1.4) * cap, C["bone-shade"], 0.5)
    loop = np.clip(p.ell(cx, 13, 11, 10) - p.ell(cx, 13, 6.5, 6), 0, 1)
    p.shape(loop, ramp(cyl(p.X, cx - 11, cx + 11, 0.3), iron), 1.8)
    return p


def skull(ph=0.0, jaw=0.0):
    """Czaszka jackpotu 210×232 – korona cierni, żarzące się oczodoły, krwawe łzy (ph 0..1, jaw = opad szczęki px)."""
    p = Pen(210, 232)
    cx = 105
    bone = [C["scab-deep"], C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]

    def thorns(front):
        for k in range(3):
            pts = []
            for a in np.linspace(0, 2 * math.pi, 90):
                if (math.sin(a) > 0) != front:
                    continue
                pts.append((cx + 88 * math.cos(a), 54 + 24 * math.sin(a) + 4 * math.sin(a * 5 + k * 2.1)))
            if len(pts) > 2:
                pts.sort()
                v = p.line(pts, 4.4 - k * 0.8)
                p.shape(v, ramp(cyl(p.Y, 30, 80, 0.3), [C["void-deep"], C["scab-deep"], C["scab-dark"]]), 1.4)
        r = rng(4 if front else 5)
        for a in np.linspace(0.2, 2 * math.pi, 16):
            if (math.sin(a) > 0) != front:
                continue
            x, y = cx + 88 * math.cos(a), 54 + 24 * math.sin(a)
            nx, ny = math.cos(a), math.sin(a) * 0.6 - 0.55
            L = r.uniform(9, 15)
            tx, ty = -ny, nx
            t = p.poly([(x + tx * 3, y + ty * 3), (x + nx * L, y + ny * L), (x - tx * 3, y - ty * 3)])
            p.shape(t, C["scab-dark"], 1.2)
            p.paint(p.line([(x, y), (x + nx * L * 0.7, y + ny * L * 0.7)], 0.8), C["flesh-dark"], 0.6)

    thorns(False)
    # żuchwa (pod czaszką)
    jy = jaw
    mand = p.poly([(58, 160 + jy), (152, 160 + jy), (146, 190 + jy), (124, 208 + jy), (86, 208 + jy), (64, 190 + jy)])
    p.shape(mand, ramp(cyl(p.X, 56, 154, 0.32) * 0.85, bone), 2.6)
    p.grain(mand, 41, 0.12)
    for i in range(7):
        x = 78 + i * 9
        tooth = p.rect(x, 160 + jy, x + 8, 174 + jy, 2)
        p.shape(tooth, ramp(cyl(p.X, x, x + 8, 0.3), bone), 1.2)
    # czerep
    cran = np.maximum(p.ell(cx, 88, 76, 70), p.poly([(40, 110), (170, 110), (160, 140), (140, 166), (70, 166), (50, 140)]))
    sh = cyl(p.X, 29, 181, 0.32) * (0.6 + 0.4 * np.clip(1 - (p.Y - 20) / 160, 0, 1))
    p.shape(cran, ramp(sh, bone), 2.8)
    p.grain(cran, 43, 0.12)
    p.hatch(cran * smooth(0.3, 0.85, (p.X - cx) / 76) * (p.Y > 40), 5, 1.0, -0.8, 0.22)
    # pęknięcia
    p.paint(p.line([(84, 28), (90, 44), (82, 58), (88, 72)], 1.6), INK, 0.85)
    p.paint(p.line([(140, 40), (132, 52), (138, 62)], 1.3), INK, 0.75)
    # zęby górne
    for i in range(7):
        x = 78 + i * 9
        tooth = p.rect(x, 150, x + 8, 166, 2)
        p.shape(tooth, ramp(cyl(p.X, x, x + 8, 0.3), bone), 1.2)
    # oczodoły
    glow = 0.65 + 0.35 * math.sin(ph * 2 * math.pi)
    for ex, tilt in ((76, 1), (134, -1)):
        sock = p.poly([(ex - 22, 106 - 6 * tilt), (ex - 6, 98), (ex + 20, 104 + 6 * tilt), (ex + 16, 126), (ex, 134), (ex - 18, 126)])
        p.shape(sock, C["void-deep"], 1.6)
        p.paint(sock * np.exp(-(((p.X - ex) ** 2 + (p.Y - 116) ** 2) / (2 * 9.0 ** 2))), C["blood"], 0.9 * glow)
        p.dot(ex, 116, 3.2 * glow + 1.4, C["bone"], 0.95)
        p.glow(ex, 116, 11, C["blood"], 0.35 * glow)
    nose = p.poly([(cx, 132), (cx + 9, 146), (cx + 3, 150), (cx, 146), (cx - 3, 150), (cx - 9, 146)])
    p.shape(nose, C["void-deep"], 1.4)
    p.paint(p.line([(36, 70), (44, 48), (60, 32)], 3.2), C["bone"], 0.6)   # światło na czerepie
    # krwawe łzy
    for i, (ex, L0) in enumerate(((70, 30), (138, 40))):
        L = L0 * (0.8 + 0.2 * math.sin((ph + i * 0.4) * 2 * math.pi))
        pts = [(ex + math.sin(j * 0.35 + i) * 1.4, 132 + j) for j in range(int(L))]
        p.shape(p.line(pts, 4.0), C["blood"], 1.0)
        p.shape(p.ell(pts[-1][0], pts[-1][1] + 1, 3.4, 4.2), C["blood"], 1.0)
        p.paint(p.line(pts[:len(pts) // 2], 1.1), C["flesh"], 0.5)
    thorns(True)
    return p


def rolled(seal=True, ribbon=True, crack=0.0):
    """Zwinięty zwój 60×212 (pionowo) – pergamin, gałki, wstęga z pieczęcią (crack 0..1 – pęka)."""
    p = Pen(60, 212)
    cx = 30
    knob = [C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab"], C["flesh"]]
    for y in (8, 204):
        k = p.ell(cx, y, 11, 7)
        p.shape(k, ramp(cyl(p.X, cx - 11, cx + 11, 0.3), knob), 1.8)
    body = p.rect(cx - 21, 12, cx + 21, 200, 5)
    p.shape(body, ramp(cyl(p.X, cx - 21, cx + 21, 0.3), [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]), 2.4)
    p.grain(body, 51, 0.14)
    for y in (16, 196):     # spirala na końcach
        p.paint(np.clip(p.ell(cx, y, 20, 4.5) - p.ell(cx, y, 17, 3.2), 0, 1), C["flesh-dark"], 0.9)
        p.paint(np.clip(p.ell(cx, y, 12, 2.6) - p.ell(cx, y, 10, 1.8), 0, 1), C["flesh-dark"], 0.8)
    p.hatch(body * smooth(0.3, 0.9, (p.X - cx) / 21), 4.5, 0.9, 1.2, 0.2)
    if ribbon:
        rb = p.rect(cx - 22, 98, cx + 22, 114, 0) * body
        p.paint(ndimage.grey_dilation(rb, footprint=disk(1.6 * SS)), INK)
        p.paint(rb, ramp(cyl(p.X, cx - 22, cx + 22, 0.3), [C["scab-deep"], C["scab"], C["blood"]]))
    if seal:
        s = p.poly([(cx - 15 + 2 * math.cos(a * 7), 106 + (15 + 2 * math.sin(a * 5)) * math.sin(a)) if False else
                    (cx + (15 + 1.6 * math.sin(a * 7)) * math.cos(a), 106 + (15 + 1.6 * math.sin(a * 7)) * math.sin(a))
                    for a in np.linspace(0, 2 * math.pi, 40)])
        if crack > 0:
            s = s * (np.abs(p.X - cx) > crack * 3)
        p.shape(s, ramp(cyl(p.X, cx - 15, cx + 15, 0.3), [C["scab-deep"], C["scab"], C["blood"], C["flesh"]]), 1.8)
        # godło: klepsydra wytłoczona
        p.paint(p.poly([(cx - 6, 98), (cx + 6, 98), (cx, 106), (cx + 6, 114), (cx - 6, 114), (cx, 106)]) * s, C["scab-deep"], 0.9)
        p.dot(cx - 6, 100, 1.6, C["bone"], 0.6 * (1 - crack))
    return p


def seal_img(r=15):
    p = Pen(r * 2 + 8, r * 2 + 8)
    c = r + 4
    s = p.poly([(c + (r + 1.6 * math.sin(a * 7)) * math.cos(a), c + (r + 1.6 * math.sin(a * 7)) * math.sin(a))
                for a in np.linspace(0, 2 * math.pi, 40)])
    p.shape(s, ramp(cyl(p.X, c - r, c + r, 0.3), [C["scab-deep"], C["scab"], C["blood"], C["flesh"]]), 1.8)
    p.paint(np.clip(p.ell(c, c, r * 0.62, r * 0.62) - p.ell(c, c, r * 0.5, r * 0.5), 0, 1), C["scab-deep"], 0.8)
    p.paint(p.poly([(c - 5, c - 7), (c + 5, c - 7), (c, c), (c + 5, c + 7), (c - 5, c + 7), (c, c)]), C["scab-deep"], 0.9)
    p.dot(c - r * 0.45, c - r * 0.45, 2.0, C["bone"], 0.7)
    return p


# --- otwarty zwój: geometria wspólna dla pergaminu i nakładek tuszu (ta sama klatka = ta sama szerokość)
PW, PH = 250, 178
SCX, SCY = 180, 150         # środek pergaminu w klatce schematu (360×300)
_PARCH = None


def parchment_tex():
    global _PARCH
    if _PARCH is None:
        im = Image.open(os.path.join(SCHEM, "schem_parchment.png")).convert("RGB")
        im = im.crop((380, 330, 380 + PW * SS, 330 + PH * SS))
        _PARCH = ndimage.gaussian_filter(np.asarray(im, np.float32) / 255, (5 * SS, 5 * SS, 0))   # v3: plamy, nie szum
    return _PARCH


def open_w(f):
    """Szerokość widocznego pergaminu w klatce rozwinięcia f (0..N_OPEN-1)."""
    if f < 3:
        return 0.0
    t = min(1.0, (f - 3) / 8)
    w = 1 - (1 - t) ** 3
    if f == 11:
        w = 1.025
    if f == 12:
        w = 0.995
    return PW * w


def close_w(f):
    """Szerokość pergaminu w klatce zwijania f (0..N_OUT-1)."""
    if f >= 8:
        return 0.0
    t = f / 8
    return PW * (1 - t * t)


def roller_r(w):
    return 9 + 10 * (1 - w / PW)


def draw_open(p, w, seal_k=None, gloss=-1.0, seal_alpha=1.0):
    """Rozwinięty pergamin szerokości w (środek SCX,SCY) + wałki; seal_k = skala pieczęci (None – brak)."""
    x0, x1 = SCX - w / 2, SCX + w / 2
    y0, y1 = SCY - PH / 2, SCY + PH / 2
    if w > 1:
        paper = p.rect(x0, y0, x1, y1, 0)
        tex = np.zeros_like(p.img[..., :3])
        T = parchment_tex()
        ty0, tx0 = int((y0) * SS), int((SCX - PW / 2) * SS)
        tex[ty0:ty0 + T.shape[0], tx0:tx0 + T.shape[1]] = T[:min(T.shape[0], p.H - ty0), :min(T.shape[1], p.W - tx0)]
        p.ink(paper, 2.0)
        p.paint(paper, tex)
        # ciemnienie przy wałkach (papier zawija się)
        edge = np.minimum(p.X - x0, x1 - p.X)
        p.paint(paper * (1 - smooth(0, 14, edge)), C["flesh-dark"], 0.55)
        p.paint(paper * (1 - smooth(0, 4, edge)), C["scab-deep"], 0.35)
        # v3: siatka planu (pergamin rozmyty w plamy gubi kratkę z faktury) – cienkie linie bone-shade co 14 px
        grid = np.zeros((p.H, p.W), np.float32)
        gx = (np.abs(np.mod(p.X - (SCX - PW / 2), 14) - 7) > 6.4)
        gy = (np.abs(np.mod(p.Y - y0, 14) - 7) > 6.4)
        grid[(gx | gy)] = 1
        p.paint(grid * paper, C["flesh"], 0.45)
        # ramka planu (tusz) i znaczniki
        ins = 9
        fr = np.clip(p.rect(SCX - PW / 2 + ins, y0 + ins, SCX + PW / 2 - ins, y1 - ins) -
                     p.rect(SCX - PW / 2 + ins + 1.4, y0 + ins + 1.4, SCX + PW / 2 - ins - 1.4, y1 - ins - 1.4), 0, 1)
        p.paint(fr * paper, INK, 0.55)
        for sx in (-1, 1):
            for sy in (-1, 1):
                xx, yy = SCX + sx * (PW / 2 - ins), SCY + sy * (PH / 2 - ins)
                p.paint(p.line([(xx, yy), (xx - sx * 10, yy)], 1.6) * paper, C["scab"], 0.8)
                p.paint(p.line([(xx, yy), (xx, yy - sy * 10)], 1.6) * paper, C["scab"], 0.8)
        if 0 <= gloss <= 1:
            band = np.exp(-(((p.X - SCX) * 0.8 + (p.Y - SCY) * 0.6 - (gloss - 0.5) * 360) / 16) ** 2)
            p.light(paper * band, C["bone"], 0.16)
        if seal_k is not None and seal_k > 0:
            si = seal_img()
            p.blit(si, SCX + PW / 2 - 30, SCY + PH / 2 - 28, sc=seal_k, alpha=seal_alpha * (paper[int((SCY + PH / 2 - 28) * SS), min(p.W - 1, int((SCX + PW / 2 - 30) * SS))] > 0.5))
    rr = roller_r(w)
    for sx in (-1, 1):
        xc = SCX + sx * (w / 2 + rr - 2)
        knob = [C["void-deep"], C["scab-deep"], C["scab-dark"], C["scab"], C["flesh"]]
        for yk in (y0 - 10, y1 + 10):
            k = p.ell(xc, yk, rr * 0.55 + 4, 6)
            p.shape(k, ramp(cyl(p.X, xc - rr, xc + rr, 0.3), knob), 1.8)
            p.dot(xc - rr * 0.25, yk - 2, 1.4, C["bone"], 0.6)
        body = p.rect(xc - rr, y0 - 6, xc + rr, y1 + 6, 4)
        p.shape(body, ramp(cyl(p.X, xc - rr, xc + rr, 0.3), [C["flesh-dark"], C["flesh"], C["bone-shade"], C["bone"]]), 2.2)
        p.hatch(body * smooth(0.2, 0.9, (p.X - xc) / rr), 4.2, 0.9, 1.2, 0.2)
        for yy in (y0 - 2, y1 + 2):
            p.paint(np.clip(p.ell(xc, yy, rr - 1, 3.2) - p.ell(xc, yy, rr - 4, 2.0), 0, 1), C["flesh-dark"], 0.9)


# ------------------------------------------------------------------ efekty
def sparks(p, cx, cy, f, seed, n, col, grav, speed=7.0, life=10, f0=0):
    r = rng(seed)
    for i in range(n):
        a = r.uniform(0, 2 * math.pi)
        v = r.uniform(0.45, 1.0) * speed
        L = life * r.uniform(0.6, 1.0)
        t = f - f0
        if t < 0 or t > L:
            continue
        def pos(tt):
            return cx + math.cos(a) * v * tt * (1 - 0.03 * tt) * 1.0, cy + math.sin(a) * v * tt + grav * tt * tt
        x1, y1 = pos(t)
        x0, y0 = pos(max(0, t - 1.4))
        k = 1 - t / L
        p.light(p.line([(x0, y0), (x1, y1)], 1.6 + 1.2 * k), col, 0.9 * k)
        p.dot(x1, y1, 1.3 + 1.0 * k, C["bone"], 0.8 * k)


def motes(p, cx, cy, f, n_frames, seed, col, n=12, spread=120, rise=150, up=True):
    r = rng(seed)
    for i in range(n):
        ph = r.uniform(0, 1)
        x0 = cx + r.uniform(-spread, spread)
        t = (f / n_frames + ph) % 1.0
        y = cy + rise * 0.5 - t * rise if up else cy - rise * 0.5 + t * rise
        x = x0 + 6 * math.sin(2 * math.pi * (t * 2 + ph))
        a = math.sin(t * math.pi) * r.uniform(0.35, 0.8)
        p.dot(x, y, r.uniform(1.0, 2.0), col, a, soft=1.2)
        p.glow(x, y, 4, col, a * 0.25)


TOKEN_R = 22


def token(kind, ph):
    """Żeton lecący do panelu (64×64, środek 32,32); ph 0..1 faza pętli."""
    p = Pen(64, 64)
    c = 32
    if kind == "sand":
        p.glow(c, c, 12, C["flesh"], 0.7)
        p.dot(c, c, 8, C["bone-shade"], 1.0, soft=2.5)
        p.dot(c, c, 4, C["bone"], 1.0, soft=1.5)
        for i in range(7):
            a = 2 * math.pi * (i / 7 + ph)
            p.dot(c + 15 * math.cos(a), c + 7 * math.sin(a) - 2, 1.4, C["bone-shade"], 0.9)
    elif kind == "blood":
        p.glow(c, c + 4, 13, C["blood"], 0.6)
        s = 1 + 0.06 * math.sin(ph * 2 * math.pi)
        d = p.poly([(c, c - 17 * s)] + [(c + 11 * s * math.sin(a), c + 5 + 11 * s * math.cos(a) * 0.95)
                                         for a in np.linspace(math.pi * 0.72, -math.pi * 0.72, 30)])
        p.shape(d, ramp(cyl(p.X, c - 11, c + 11, 0.3), [C["scab-deep"], C["scab"], C["blood"]]), 2.0)
        p.paint(p.line([(c - 5, c + 1), (c - 4, c + 9)], 2.4), C["bone"], 0.7)
    elif kind == "souls":
        p.glow(c, c, 13, C["grace"], 0.7)
        for j in range(10):
            t = j / 10
            p.dot(c + 4 * math.sin(ph * 2 * math.pi + t * 5) * t, c + 8 - t * 26, 8 * (1 - t) + 1, C["grace"], 0.35, soft=3)
        p.dot(c, c + 6, 5, C["bone"], 0.9, soft=2.5)
    elif kind == "schematic":
        p.glow(c, c, 14, C["bone"], 0.45)
        sc = 0.30
        p.blit(rolled(seal=True, ribbon=True), c, c, sc=sc, ang=45 + ph * 360)
    return p


def item_for(kind, ph, extra=0.0):
    if kind == "sand":
        return hourglass(ph, glint=extra)
    if kind == "blood":
        return chalice(ph)
    if kind == "souls":
        return ampoule(ph)
    if kind == "jackpot":
        return skull(ph, jaw=extra)
    return rolled()


GRAV = {"blood": 0.45, "souls": -0.25, "sand": 0.5, "schematic": 0.35, "jackpot": 0.45}
SPARK = {"blood": C["blood"], "souls": C["grace"], "sand": C["flesh"], "schematic": C["bone-shade"], "jackpot": C["blood"]}


def ease_out(t):
    return 1 - (1 - t) ** 3


# ------------------------------------------------------------------ fazy
def in_frame(kind, f):
    fw, fh = FRAME[kind]
    p = Pen(fw, fh)
    cx, cy = fw / 2, fh / 2
    if kind == "schematic":
        cx, cy = SCX, SCY
    it = item_for(kind, 0.0) if kind != "schematic" else rolled()
    if f < HIT_IN:
        t = f / HIT_IN
        sc = 0.09 * (1.18 / 0.09) ** (t ** 1.25)
        ang = -SPIN[kind] * (1 - t) ** 2
        for g, (k, a) in enumerate(((0.62, 0.22), (0.4, 0.1))):
            p.blit(it, cx, cy, sc=sc * k, ang=ang * (1 + 0.3 * (g + 1)), alpha=a * t, tint=(GLOW[kind], 0.8))
        p.glow(cx, cy, 30 + 60 * t, GLOW[kind], 0.15 + 0.35 * t)
        p.blit(it, cx, cy, sc=sc, ang=ang, flash=0.35 * (1 - t), fcol=C["void"])
    else:
        q = f - HIT_IN
        SC = [1.18, 0.93, 1.06, 0.98, 1.02, 1.0]
        SX = [1.14, 0.95, 1.03, 0.99, 1.0, 1.0]
        sc = SC[q] if q < len(SC) else 1.0
        sx = SX[q] if q < len(SX) else 1.0
        fl = [0.6, 0.3, 0.12, 0.04]
        glow_a = max(0.0, 0.7 - q * 0.1)
        p.glow(cx, cy, 70 + q * 4, GLOW[kind], max(0.32, glow_a))
        p.blit(it, cx, cy, sc=sc, sx=sx, sy=1 / sx, flash=fl[q] if q < len(fl) else 0.0)
        if q <= 7:
            k = q / 7
            R = 0.45 * min(fw, fh) * (0.45 + 0.7 * ease_out(k))
            p.ring(cx, cy, R, 7 - 5 * k, C["bone"], 0.9 * (1 - k))
            p.ring(cx, cy, R * 0.82, 3, GLOW[kind], 0.7 * (1 - k))
        sparks(p, cx, cy, q, 100 + KINDS.index(kind), 20, SPARK[kind], GRAV[kind], 8.5, 11)
        if q == 0:
            p.glow(cx, cy, 34, C["bone"], 0.45)
    return p.out()


def loop_frame(kind, f, n=N_LOOP):
    fw, fh = FRAME[kind]
    p = Pen(fw, fh)
    cx, cy = fw / 2, fh / 2
    ph = f / n
    pulse = 0.5 + 0.5 * math.sin(ph * 2 * math.pi)
    if kind == "schematic":
        p.glow(SCX, SCY, 110, C["bone"], 0.16 + 0.08 * pulse)
        g = (ph - 0.15) / 0.45
        draw_open(p, PW, seal_k=1.0, gloss=g if 0 <= g <= 1 else -1)
        si = 0.5 + 0.5 * math.sin(ph * 4 * math.pi)
        p.glow(SCX + PW / 2 - 30, SCY + PH / 2 - 28, 10, C["blood"], 0.25 * si)
        motes(p, SCX, SCY, f, n, 77, C["bone-shade"], 14, 160, 220)
        return p.out()
    p.glow(cx, cy, 72, GLOW[kind], 0.30 + 0.14 * pulse)
    if kind == "sand":
        g = (ph - 0.1) / 0.4
        it = hourglass(ph * 3 % 1.0, glint=g if 0 <= g <= 1 else -1)
    elif kind == "jackpot":
        jaw = [0, 3, 6, 3, 0][f % 12] if (f % 12) < 5 else 0
        it = skull(ph, jaw)
    elif kind == "blood":
        it = chalice(ph)
    else:
        it = ampoule(ph)
    p.blit(it, cx, cy + 1.5 * math.sin(ph * 2 * math.pi))
    up = kind != "blood"
    motes(p, cx, cy, f, n, 70 + KINDS.index(kind), SPARK[kind] if kind != "sand" else C["bone-shade"], 12, 120, 230, up)
    if kind == "jackpot":
        for i in range(4):     # błyski
            t = (ph * 2 + i / 4) % 1.0
            r = rng(300 + i)
            x, y = cx + r.uniform(-90, 90), cy + r.uniform(-100, 60)
            a = max(0.0, 1 - abs(t - 0.15) / 0.15)
            if a > 0:
                p.light(p.line([(x - 9 * a, y), (x + 9 * a, y)], 1.4), C["bone"], a)
                p.light(p.line([(x, y - 9 * a), (x, y + 9 * a)], 1.4), C["bone"], a)
    return p.out()


def out_frame(kind, f):
    fw, fh = FRAME[kind]
    p = Pen(fw, fh)
    cx, cy = fw / 2, fh / 2
    if kind == "jackpot":
        return burst_frame(f)
    if kind == "schematic":
        cx, cy = SCX, SCY
        w = close_w(f)
        if f < 8:
            p.glow(SCX, SCY, 110, C["bone"], 0.2 + 0.05 * f)
            draw_open(p, w, seal_k=None)
            if f == 0:
                p.glow(SCX, SCY, 60, C["bone"], 0.6)
            return p.out()
        t = (f - 8) / 7
        sc = 1 - 0.7 * ease_out(t)
        p.glow(cx, cy, 30 + 30 * (1 - t), C["bone"], 0.35 + 0.3 * t)
        p.blit(rolled(), cx, cy, sc=sc, ang=45 * ease_out(t), flash=0.25 * t)
        return p.out()
    it = item_for(kind, 0.0)
    tk = token(kind, 0.0)
    fl = [0.75, 0.35, 0.12]
    if f <= 10:
        t = f / 10
        sc = 1 - 0.78 * t * t
        p.glow(cx, cy, 70 * (1 - t) + 20, GLOW[kind], 0.4 + 0.3 * t)
        p.blit(it, cx, cy, sc=sc, ang=180 * t * t, alpha=1 - smooth(0.55, 1.0, t), flash=fl[f] if f < 3 else 0.5 * t,
               fcol=C["bone"] if f < 3 else GLOW[kind])
    a_tok = smooth(5, 10, f)
    if a_tok > 0:
        p.blit(tk, cx, cy, alpha=float(a_tok))
    # wsysane cząstki
    r = rng(500 + KINDS.index(kind))
    for i in range(16):
        a0 = r.uniform(0, 2 * math.pi)
        R0 = r.uniform(70, 130)
        t = (f - r.uniform(0, 4)) / 10
        if 0 <= t <= 1:
            R = R0 * (1 - ease_out(t))
            a = a0 + 2.2 * t
            p.dot(cx + R * math.cos(a), cy + R * math.sin(a), 1.8, SPARK[kind], 0.9 * (1 - t * 0.5))
    return p.out()


def burst_frame(f):
    """Jackpot – wyjście: czaszka pęcznieje, pęka i rozpryskuje się odłamkami kości i krwią (ostatnia pusta)."""
    fw, fh = FRAME["jackpot"]
    p = Pen(fw, fh)
    cx, cy = fw / 2, fh / 2
    it = skull(0.0)
    if f <= 3:
        sc = [1.0, 1.05, 1.09, 1.12][f]
        p.glow(cx, cy, 80, C["blood"], 0.5 + 0.1 * f)
        p.blit(it, cx, cy, sc=sc, flash=[0.8, 0.2, 0.3, 0.55][f], fcol=C["bone"] if f == 0 else C["blood"])
        return p.out()
    q = f - 4
    if q > 10:
        return p.out()
    # odłamki: komórki Voronoi obrazu czaszki
    src = it.img
    H, W = src.shape[:2]
    r = rng(808)
    n = 18
    sx, sy = r.uniform(0.2, 0.8, n) * W, r.uniform(0.15, 0.9, n) * H
    yy, xx = np.mgrid[0:H, 0:W]
    lab = np.argmin([(xx - a) ** 2 + (yy - b) ** 2 for a, b in zip(sx, sy)], 0)
    k = q / 10
    for i in range(n):
        m = (lab == i)[..., None]
        piece = src * m
        dx, dy = (sx[i] - W / 2) / SS, (sy[i] - H / 2) / SS
        L = math.hypot(dx, dy) + 1e-3
        v = 9 * r.uniform(0.7, 1.3)
        ox = dx / L * v * q * 1.4
        oy = dy / L * v * q * 1.2 + 0.6 * q * q
        p.blit(piece, cx + ox, cy + oy, sc=1.12 * (1 - 0.3 * k), ang=r.uniform(-40, 40) * k,
               alpha=1 - smooth(0.45, 1.0, k))
    p.glow(cx, cy, 60 + 60 * k, C["blood"], 0.7 * (1 - k))
    p.ring(cx, cy, 60 + 120 * ease_out(k), 8 - 6 * k, C["bone"], 0.8 * (1 - k))
    sparks(p, cx, cy, q, 909, 34, C["blood"], 0.5, 10, 11)
    return p.out()


def open_frame(f):
    """Schemat – rozwinięcie (24 kl. @30): kl. 0 zwinięty, 1–2 pieczęć pęka i odpada, 3–12 rozwijanie (odbicie 11–12),
    14–18 pieczęć wbija się w róg, tusz (nakładka) 10–21."""
    fw, fh = FRAME["schematic"]
    p = Pen(fw, fh)
    p.glow(SCX, SCY, 110, C["bone"], 0.24 if f > 2 else 0.4)
    if f < 3:
        p.blit(rolled(crack=[0.0, 0.6, 1.0][f], ribbon=f < 2), SCX, SCY)
        if f >= 1:
            si = seal_img()
            for sgn in (-1, 1):   # połówki pieczęci spadają
                t = f
                p.blit(si.img * ((si.X - si.w / 2) * sgn > 0)[..., None], SCX + sgn * (4 + 6 * t), SCY - 44 + 9 * t * t,
                       ang=sgn * 25 * t, alpha=1 - 0.2 * t)
            p.glow(SCX, SCY - 44, 16, C["blood"], 0.6 / f)
            sparks(p, SCX, SCY - 44, f, 61, 10, C["blood"], 0.4, 5, 6, f0=1)
        return p.out()
    w = open_w(f)
    sk = None
    if f >= 14:
        sk = {14: 1.7, 15: 1.25, 16: 0.92, 17: 1.04}.get(f, 1.0)
    draw_open(p, w, seal_k=sk)
    if f == 16:
        p.glow(SCX + PW / 2 - 30, SCY + PH / 2 - 28, 18, C["blood"], 0.6)
        p.ring(SCX + PW / 2 - 30, SCY + PH / 2 - 28, 22, 3, C["bone"], 0.6)
    if 3 <= f <= 6:
        t = (f - 3) / 3     # spadające połówki pieczęci znikają u dołu
        si = seal_img()
        for sgn in (-1, 1):
            p.blit(si.img * ((si.X - si.w / 2) * sgn > 0)[..., None], SCX + sgn * (22 + 6 * f), SCY - 44 + 9 * f * f,
                   ang=sgn * 25 * f, alpha=max(0.0, 1 - t))
    if 3 <= f <= 12:
        for sgn in (-1, 1):     # pył spod wałków
            xr = SCX + sgn * (w / 2 + roller_r(w))
            sparks(p, xr, SCY, f - 3, 70 + sgn, 6, C["bone-shade"], 0.3, 3.5, 7)
    return p.out()


# --- nakładki tuszu per Maszyna (rysunek tuszem 144×144 z repo, 1:1 w px klatki; ta sama oś co pergamin)
INK_Y = SCY - 6
_INK = {}


def ink_order(m):
    """Kolejność rysowania: BFS od podstawy (linia podłogi) w górę po pociągnięciach – maszyna „rośnie” z ziemi."""
    if m in _INK:
        return _INK[m]
    im = np.asarray(Image.open(os.path.join(SCHEM, "schem_ink_%s.png" % m)).convert("RGBA"), np.float32) / 255
    a = im[..., 3] > 0.05
    H, W = a.shape
    dist = np.full((H, W), -1, np.int32)
    lab, n = ndimage.label(a, structure=np.ones((3, 3)))
    q = deque()
    offs = np.zeros(n + 1)
    for i in range(1, n + 1):
        ys, xs = np.where(lab == i)
        j = np.argmax(ys + xs * 0.001)
        dist[ys[j], xs[j]] = 0
        q.append((ys[j], xs[j]))
        offs[i] = (1 - ys[j] / H)
    while q:
        y, x = q.popleft()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                yy, xx = y + dy, x + dx
                if 0 <= yy < H and 0 <= xx < W and a[yy, xx] and dist[yy, xx] < 0:
                    dist[yy, xx] = dist[y, x] + 1
                    q.append((yy, xx))
    d = dist.astype(np.float32)
    d[~a] = 0
    t = d / max(1.0, d.max()) * 0.8 + offs[lab] * 0.2
    t = t / max(1e-3, t[a].max())
    _INK[m] = (im, t, a)
    return _INK[m]


def ink_frame(m, w, reveal=1.0, fw=None, fh=None):
    """Klatka nakładki: rysunek odsłonięty do progu reveal (0..1, z żarem pióra na czole), przycięty do pergaminu w."""
    fw, fh = FRAME["schematic"]
    im, t, a = ink_order(m)
    H, W = a.shape
    out = np.zeros((fh, fw, 4), np.float32)
    if w <= 2 or reveal <= 0:
        return (out * 255).astype(np.uint8)
    x0 = int(round(SCX - W / 2))
    y0 = int(round(INK_Y - H / 2))
    vis = np.clip((reveal - t) / 0.035, 0, 1) * a
    rgb = im[..., :3]
    alpha = im[..., 3] * vis
    front = a * np.clip(1 - np.abs(reveal - 0.02 - t) / 0.03, 0, 1) * (reveal < 1)
    glowm = ndimage.gaussian_filter(front.astype(np.float32), 1.6) * 3
    glowm = np.clip(glowm, 0, 1)
    col = rgb * (1 - front[..., None]) + C["blood"] * front[..., None]
    col = col * (1 - glowm[..., None] * 0.3) + C["bone"] * glowm[..., None] * 0.3
    al = np.maximum(alpha, glowm * 0.8)
    out[y0:y0 + H, x0:x0 + W, :3] = col
    out[y0:y0 + H, x0:x0 + W, 3] = al
    # przycięcie do widocznej części pergaminu (w)
    xs = np.arange(fw) + 0.5
    clip = np.clip(np.minimum(xs - (SCX - w / 2), (SCX + w / 2) - xs) + 0.5, 0, 1)
    out[..., 3] *= clip[None, :]
    # papier przy wałkach ciemnieje – tusz też
    edge = np.minimum(xs - (SCX - w / 2), (SCX + w / 2) - xs)
    out[..., :3] *= (0.75 + 0.25 * np.clip(edge / 14, 0, 1))[None, :, None]
    out = np.clip(out, 0, 1)
    out[..., :3] *= out[..., 3:4]
    return idx_rgba(fade_raster(out, tokenize_idx(out)))


INK_REVEAL = {f: min(1.0, (f - 9) / 12) for f in range(10, N_OPEN)}


def ink_open(m):
    return [ink_frame(m, open_w(f), INK_REVEAL.get(f, 0.0)) for f in range(N_OPEN)]


def ink_out(m):
    return [ink_frame(m, close_w(f), 1.0) for f in range(N_OUT)]


# --- promienie, uderzenie, lot, przybycie
RAYS = {"red": (C["blood"], C["scab"]), "warm": (C["bone-shade"], C["flesh-dark"]), "souls": (C["grace"], C["grace-dark"])}
RAY_N = 16


def rays_frame(tone, f, size=200):
    """Promienie 200×200 (×3 = 600 px): 12 snopów długi/krótki, obrót o odstęp snopów na pętlę, poświata środka."""
    hi, lo = RAYS[tone]
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) + 0.5
    dx, dy = xx - size / 2, yy - size / 2
    r = np.sqrt(dx * dx + dy * dy) / (size / 2)
    th = np.arctan2(dy, dx)
    rot = 2 * math.pi / 12 * f / RAY_N
    acc = np.zeros_like(r)
    for i in range(12):
        a = i * 2 * math.pi / 12 + rot
        d = np.angle(np.exp(1j * (th - a)))
        L = 0.98 if i % 2 == 0 else 0.68
        fl = 0.8 + 0.2 * math.sin(2 * math.pi * (f / RAY_N * (1 + i % 3) + i * 0.37))
        wdt = 0.07 + 0.05 * (i % 2 == 0)
        acc += np.exp(-(d / (wdt * (0.6 + 0.6 * r))) ** 2) * (1 - smooth(L * 0.55, L, r)) * fl
    # drugi rząd – cienkie, przeciwnie
    for i in range(24):
        a = i * 2 * math.pi / 24 - rot * 0.5 + 0.13
        d = np.angle(np.exp(1j * (th - a)))
        acc += 0.35 * np.exp(-(d / 0.022) ** 2) * (1 - smooth(0.3, 0.85, r))
    acc *= smooth(0.08, 0.2, r)
    core = np.exp(-(r / 0.28) ** 2)
    alpha = np.clip(acc * 0.75 + core * 0.8, 0, 1)
    col = (lo[None, None] * (1 - core[..., None]) + hi[None, None] * core[..., None]) * (1 - acc[..., None] * 0.3) + \
        hi[None, None] * np.clip(acc, 0, 1)[..., None] * 0.3
    col = np.clip(col + C["bone"] * core[..., None] ** 3 * 0.5, 0, 1)
    o = np.concatenate([col * alpha[..., None], alpha[..., None]], -1)
    return idx_rgba(fade_raster(o, tokenize_idx(o)))


def impact_frame(kind, f):
    """640×360 (×3 = 1920×1080): kl. 0 kość + czarna sylwetka ×2,4 i linie pędu; kl. 1 void-deep + jasna sylwetka."""
    w, h = 640, 360
    cx, cy = ICON[0] / 3, ICON[1] / 3
    p = Pen(w, h)
    bg = C["bone"] if f == 0 else C["void-deep"]
    p.paint(np.ones((p.H, p.W), np.float32), bg)
    th = np.arctan2(p.Y - cy, p.X - cx)
    r = np.hypot(p.X - cx, p.Y - cy)
    lines = np.zeros_like(r)
    rs = rng(17 + f)
    for i in range(46):
        a = rs.uniform(-math.pi, math.pi)
        wd = rs.uniform(0.004, 0.014)
        st = rs.uniform(50, 120)
        lines = np.maximum(lines, np.exp(-(np.angle(np.exp(1j * (th - a))) / wd) ** 2) * smooth(st, st + 40, r))
    if f == 0:
        p.paint(lines, C["void"], 0.85)
    else:
        p.paint(lines, C["bone-shade"], 0.7)
        p.glow(cx, cy, 90, GLOW[kind], 0.6)
        d = np.abs(r - 118)
        p.paint(np.exp(-(d / 3.0) ** 2), C["alarm"], 0.9)
    it = item_for(kind, 0.0) if kind != "schematic" else rolled()
    pal_use(kind, alarm=f == 1)
    sil = it.img.copy()
    if f == 0:
        sil[..., :3] = C["void"] * sil[..., 3:4]
    else:
        sil[..., :3] = (C["bone"] * 0.8 + GLOW[kind] * 0.2) * sil[..., 3:4]
    p.blit(sil, cx, cy, sc=0.8)
    o = p.out()
    o[..., 3] = 255
    return o


def fly_frame(kind, f, n=8):
    p = Pen(96, 96)
    for i in range(3):
        t = ((f / n) + i / 3) % 1.0
        a = 2 * math.pi * (t + i / 3)
        p.dot(48 + 26 * math.cos(a), 48 + 26 * math.sin(a), 1.6, SPARK[kind], 0.7)
    p.glow(48, 48, 22, GLOW[kind], 0.35 + 0.1 * math.sin(f / n * 2 * math.pi))
    p.blit(token(kind, f / n), 48, 48)
    return p.out()


def arrive_frame(kind, f):
    p = Pen(160, 160)
    c = 80
    k = f / 11
    if f < 4:
        p.blit(token(kind, 0.0), c, c, sc=1 - f * 0.24, flash=0.25 * f)
    p.glow(c, c, 18 + 30 * k, GLOW[kind], 0.9 * (1 - k))
    p.ring(c, c, 8 + 62 * ease_out(k), 5 - 3.5 * k, C["bone"], 0.9 * (1 - k))
    if f <= 6:
        p.glow(c, c, 10, C["bone"], 0.9 * (1 - f / 6))
    sparks(p, c, c, f, 400 + KINDS.index(kind), 14, SPARK[kind], GRAV[kind] * 0.5, 5.5, 10)
    return p.out()


# ------------------------------------------------------------------ zapis (atlas przyciętych klatek)
def pack(frames, max_w=2048, pad=1):
    h, w = frames[0].shape[:2]
    uniq, order, idx = {}, [], []
    for f in frames:
        key = hash(f.tobytes())
        if key not in uniq:
            uniq[key] = len(order)
            order.append(f)
        idx.append(uniq[key])
    boxes = []
    for f in order:
        ys, xs = np.where(f[..., 3] > 0)
        boxes.append(None if not len(xs) else (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    pos = [None] * len(order)
    x, y, row_h, Wa = pad, pad, 0, 2
    for i in sorted(range(len(order)), key=lambda i: -(boxes[i][3] - boxes[i][1]) if boxes[i] else 0):
        if boxes[i] is None:
            continue
        bw, bh = boxes[i][2] - boxes[i][0], boxes[i][3] - boxes[i][1]
        if x + bw + pad > max_w:
            x, y, row_h = pad, y + row_h + pad, 0
        pos[i] = (x, y)
        x += bw + pad
        row_h = max(row_h, bh)
        Wa = max(Wa, x)
    Ha = max(2, y + row_h + pad)
    atlas = np.zeros((Ha, Wa, 4), np.uint8)
    regs = []
    for i, f in enumerate(order):
        if boxes[i] is None:
            regs.append(((0, 0, 1, 1), (0, 0, w - 1, h - 1)))
            continue
        x0, y0, x1, y1 = boxes[i]
        px, py = pos[i]
        atlas[py:py + y1 - y0, px:px + x1 - x0] = f[y0:y1, x0:x1]
        regs.append(((int(px), int(py), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(w - (x1 - x0)), int(h - (y1 - y0)))))
    return atlas, [regs[i] for i in idx]


def tape(key, frames, fps, loop, hit, anchor, pos, ds, layer, desc, extra=None, trim=True):
    os.makedirs(OUT, exist_ok=True)
    h, w = frames[0].shape[:2]
    if trim:
        atlas, regs = pack(frames)
    else:
        cols = min(len(frames), max(1, 2048 // w))
        rows = (len(frames) + cols - 1) // cols
        atlas = np.zeros((rows * h, cols * w, 4), np.uint8)
        regs = []
        for i, f in enumerate(frames):
            x, y = (i % cols) * w, (i // cols) * h
            atlas[y:y + h, x:x + w] = f
            regs.append(((x, y, w, h), None))
    Image.fromarray(atlas, "RGBA").save(os.path.join(OUT, key + ".png"), optimize=True)
    META[key] = dict(file=key + ".png", frame=[w, h], frames=len(frames), fps=fps, loop=loop, hit_frame=hit,
                     anchor=list(anchor), pos=pos, display_scale=ds, filter="linear", layer=layer, desc=desc,
                     durations=[1] * len(frames), regions=[[list(r), list(m) if m else None] for r, m in regs],
                     **(extra or {}))
    return frames


def still(key, img, anchor, pos, ds, layer, desc):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, key + ".png"), optimize=True)
    META[key] = dict(file=key + ".png", frame=[img.shape[1], img.shape[0]], frames=1, still=True, anchor=list(anchor),
                     pos=pos, display_scale=ds, filter="linear", layer=layer, desc=desc)


# ------------------------------------------------------------------ zadania (równolegle)
def job(spec):
    kind, phase = spec
    pal_use(kind)
    if phase == "in":
        return spec, [in_frame(kind, f) for f in range(N_IN)]
    if phase == "loop":
        return spec, [loop_frame(kind, f) for f in range(N_LOOP)]
    if phase == "out":
        return spec, [out_frame(kind, f) for f in range(N_OUT)]
    if phase == "open":
        return spec, [open_frame(f) for f in range(N_OPEN)]
    if phase == "impact":
        return spec, [impact_frame(kind, f) for f in range(2)]
    if phase == "fly":
        return spec, [fly_frame(kind, f) for f in range(8)]
    if phase == "arrive":
        return spec, [arrive_frame(kind, f) for f in range(12)]
    if phase == "rays":
        return spec, [rays_frame(kind, f) for f in range(RAY_N)]
    if phase == "ink":
        return spec, (ink_open(kind), ink_out(kind))
    raise ValueError(spec)


def specs(only=None):
    out = []
    for k in KINDS:
        for ph in ("impact", "in", "loop", "out"):
            out.append((k, ph))
        if k in FLY_TO:
            out += [(k, "fly"), (k, "arrive")]
    out.append(("schematic", "open"))
    out += [(t, "rays") for t in RAYS]
    out += [(m, "ink") for m in MACHINES]
    if only:
        out = [s for s in out if s[0] in only or "%s_%s" % (s[1], s[0]) in only]
    return out


ANCH = {k: [FRAME[k][0] / 2, FRAME[k][1] / 2] if k != "schematic" else [SCX, SCY] for k in KINDS}


def write(results):
    tl = timeline()
    for (k, ph), fr in results:
        a = ANCH.get(k)
        if ph == "impact":
            tape("impact_%s" % k, fr, 30, False, 0, [0, 0], [0, 0], 3, "prize_impact",
                 "uderzenie na cały ekran (2 kl. po 1 tiku): kl. 0 tło bone, czarna sylwetka przedmiotu i linie pędu; "
                 "kl. 1 tło void-deep, jasna sylwetka, pierścień alarm. Pod spód kolor piksela (0,0) na cały viewport",
                 trim=False)
        elif ph == "in":
            desc = {"schematic": "zwinięty zwój z pieczęcią wlatuje z głębi, kręcąc się (2 obroty)"}.get(
                k, "przedmiot wlatuje z głębi z obrotem i smugą")
            tape("icon_%s_in" % k, fr, 30, False, HIT_IN, a, list(ICON), DS, "prize_icon",
                 desc + "; kl. %d uderzenie: rozbłysk (bone), skok 1,18 → 0,93 → 1,0 ze zgnieceniem, fala uderzeniowa, "
                 "iskry" % HIT_IN, {"next": "icon_%s_open" % k if k == "schematic" else "icon_%s_loop" % k})
        elif ph == "loop":
            d = {"sand": "klepsydra: struga piasku sypie się, ziarna odbijają na kopcu, połysk szkła raz na pętlę",
                 "blood": "kielich: zacieki rosną, kropla odrywa się spod stopy, zmarszczki na krwi",
                 "souls": "ampułka: trzy dusze krążą po helisie, jedna uchodzi przez kapsel, poświata",
                 "jackpot": "czaszka: oczodoły pulsują, szczęka kłapie 2× na pętlę, krwawe łzy, błyski",
                 "schematic": "rozwinięty plan: połysk przesuwa się po pergaminie, pieczęć się żarzy, pyłki "
                              "(rysunek Maszyny = nakładka ink_<m>_loop)"}[k]
            tape("icon_%s_loop" % k, fr, 12, True, None, a, list(ICON), DS, "prize_icon",
                 d + "; poświata oddycha, pyłki. Kl. 0 = „ogranicz ruch”")
        elif ph == "out":
            d = {"schematic": "zwój zwija się (kl. 0–7, wałki schodzą się), zwinięty maleje i świeci (8–15) → żeton; "
                              "dalej fly_schematic do zakładki MASZYNY",
                 "jackpot": "czaszka pęcznieje (0–3), pęka na odłamki z krwią i falą (4–14); ostatnia pusta – bez lotu"}.get(
                k, "rozbłysk, przedmiot maleje z obrotem, cząstki wsysane do środka → żeton (kl. 10–15); dalej fly_%s" % k)
            tape("icon_%s_out" % k, fr, 30, False, 0, a, list(ICON), DS, "prize_icon", d)
        elif ph == "open":
            tape("icon_schematic_open", fr, 30, False, 2, ANCH["schematic"], list(ICON), DS, "prize_icon",
                 "rozwinięcie: kl. 0 zwinięty, 1–2 pieczęć pęka i spada (hit kl. 2), 3–12 wałki rozjeżdżają się, "
                 "odbicie 11–12, 14–17 pieczęć wbija się w róg (stempel kl. 16); tusz Maszyny – nakładka ink_<m>_open",
                 {"next": "icon_schematic_loop", "events": {"seal_break": 2, "unrolled": 11, "stamp": 16,
                                                             "ink_start": 10, "ink_done": 21}})
        elif ph == "fly":
            tape("fly_%s" % k, fr, 15, True, None, [48, 48], "lot: z ICON do środka slotu %s panelu" % FLY_TO[k], DS_FLY,
                 "prize_fly", "żeton w locie (pętla): kod przesuwa go po krzywej z ICON do celu (README v2 „Lot”)",
                 {"fly_to": {"slot": FLY_TO[k]}})
        elif ph == "arrive":
            tape("arrive_%s" % k, fr, 30, False, 1, [80, 80], "środek slotu %s panelu" % FLY_TO[k], DS_FLY, "prize_fly",
                 "przybycie żetonu: żeton zapada się (0–3), rozbłysk i pierścień, iskry; hit kl. 1 = licznik w panelu "
                 "drga; ostatnia prawie pusta", {"fly_to": {"slot": FLY_TO[k]}})
        elif ph == "rays":
            tape("rays_%s_loop" % k, fr, 12, True, None, [100, 100], list(ICON), 3, "prize_rays",
                 "promienie za przedmiotem (12 snopów długi/krótki + 24 cienkie przeciwnie), obrót o odstęp snopów na "
                 "pętlę, poświata środka; alfa warstwy z kodu", trim=False)
        elif ph == "ink":
            op, ou = fr
            tape("ink_%s_open" % k, op, 30, False, None, ANCH["schematic"], list(ICON), DS, "prize_icon_ink",
                 "rysunek Maszyny %s rysuje się od podstawy w górę (kl. 10–21, żar pióra na czole), przycięty do "
                 "rozwijanego pergaminu; rysować NAD icon_schematic_open tą samą klatką" % k,
                 {"next": "ink_%s_loop" % k, "schematic": k, "sync": "icon_schematic_open"})
            tape("ink_%s_loop" % k, [op[-1]], 12, True, None, ANCH["schematic"], list(ICON), DS, "prize_icon_ink",
                 "rysunek Maszyny %s gotowy (1 kl.) – nad icon_schematic_loop" % k, {"schematic": k})
            tape("ink_%s_out" % k, ou, 30, False, None, ANCH["schematic"], list(ICON), DS, "prize_icon_ink",
                 "rysunek %s znika ze zwijanym pergaminem (kl. 0–7) – nad icon_schematic_out tą samą klatką" % k,
                 {"schematic": k, "sync": "icon_schematic_out"})
    for (k, ph), fr in results:
        if ph == "loop":
            still("static_%s" % k, fr[0], ANCH[k], list(ICON), DS, "prize_icon",
                  "„ogranicz ruch”: przedmiot w spoczynku (= kl. 0 icon_%s_loop) – z promieniami kl. 0 alfa 0,55%s"
                  % (k, "; nakładka ink_<m>_loop nad nim" if k == "schematic" else ""))
    META["_timeline"] = tl
    META["_anchors"] = {"icon": list(ICON), "fly_to": FLY_TO, "panel_sketch_x": 1401}
    os.makedirs(os.path.dirname(META_F), exist_ok=True)
    old = {}
    if os.path.exists(META_F):
        old = json.load(open(META_F, encoding="utf-8"))
    old.update(META)
    json.dump(old, open(META_F, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def timeline():
    """Oś czasu v2 (s czasu animacji; hit-stopy wydłużają jak w v1). Tytuły/liczby/stempel jak v1."""
    hit = HIT_IN / 30
    n = {"dim": 0.60, "dim_in": 0.15, "icon": 0.0, "icon_hit": round(hit, 3), "impacts": [round(hit - 2 / 30, 3), round(hit - 1 / 30, 3)],
         "holds": [[round(hit, 3), 0.08]], "shakes": [[round(hit, 3), 8.0, 0.25], [0.62, 5.0, 0.2]],
         "rays": 0.85, "rays_in_at": round(hit, 3), "rays_in": 0.2, "rays_out": 0.3,
         "title": 0.55, "num": 0.87, "count": 0.40, "tag": 1.05, "out": 2.55,
         "fly": round(2.55 + N_OUT / 30, 3), "fly_s": 0.45, "arrive": round(2.55 + N_OUT / 30 + 0.45, 3),
         "end": round(2.55 + N_OUT / 30 + 0.45 + 12 / 30, 3), "dim_out_at": round(2.55 + N_OUT / 30, 3)}
    s = dict(n)
    s.update({"open": round(N_IN / 30, 3), "loop": round(N_IN / 30 + N_OPEN / 30, 3), "out": 2.95,
              "shakes": [[round(hit, 3), 8.0, 0.25], [0.62, 5.0, 0.2], [round(N_IN / 30 + 2 / 30, 3), 3.0, 0.12],
                         [round(N_IN / 30 + 16 / 30, 3), 2.0, 0.1]]})
    s.update({"fly": round(2.95 + N_OUT / 30, 3), "fly_s": 0.5, "arrive": round(2.95 + N_OUT / 30 + 0.5, 3),
              "end": round(2.95 + N_OUT / 30 + 0.5 + 12 / 30, 3), "dim_out_at": round(2.95 + N_OUT / 30, 3)})
    j = {"dim": 0.70, "dim_in": 0.15, "icon": 0.05, "icon_hit": round(0.05 + hit, 3),
         "impacts": [round(0.05 + hit - 2 / 30, 3), round(0.05 + hit - 1 / 30, 3), 0.90],
         "holds": [[round(0.05 + hit, 3), 0.06], [1.04, 0.10]], "shakes": [[round(0.05 + hit, 3), 12.0, 0.4], [1.04, 10.0, 0.3]],
         "rays": 1.0, "rays_in_at": round(0.05 + hit, 3), "rays_in": 0.2, "rays_out": 0.4,
         "title": 0.97, "num": 1.30, "count": 0.60, "tag": 1.45, "bumps": [1.90, 2.50, 3.10], "out": 3.95,
         "end": round(3.95 + N_OUT / 30 + 0.1, 3), "dim_out_at": round(3.95 + N_OUT / 30 - 0.1, 3)}
    return {"normal": n, "schematic": s, "jackpot": j}


# ------------------------------------------------------------------ podgląd
PANEL_X = 1401
SLOTS = os.path.join(REPO, "assets", "ui", "side_panel", "v6", "side-panel-slots.json")


def frames_of(key):
    m = META[key]
    im = np.asarray(Image.open(os.path.join(OUT, m["file"])).convert("RGBA"))
    w, h = m["frame"]
    out = []
    for r, mg in m["regions"]:
        f = np.zeros((h, w, 4), np.uint8)
        x, y, rw, rh = r
        ox, oy = (mg[0], mg[1]) if mg else (0, 0)
        if not (mg and rw == 1 and rh == 1 and mg[2] == w - 1):
            f[oy:oy + rh, ox:ox + rw] = im[y:y + rh, x:x + rw]
        out.append(f)
    return out


def comp(bg, fr, key, at, alpha=1.0, ds=None):
    """Wkleja klatkę (uint8 RGBA) na tło PIL: kotwica wpisu w punkcie at (px ekranu), skala ds."""
    m = META[key]
    ds = ds or m["display_scale"]
    im = Image.fromarray(fr, "RGBA")
    im = im.resize((int(round(im.width * ds)), int(round(im.height * ds))), Image.BILINEAR)
    if alpha < 1:
        a = np.asarray(im).copy()
        a[..., 3] = (a[..., 3] * alpha).astype(np.uint8)
        im = Image.fromarray(a, "RGBA")
    ax, ay = m["anchor"]
    bg.alpha_composite(im, (int(round(at[0] - ax * ds)), int(round(at[1] - ay * ds))))


def backdrop():
    bg = Image.new("RGBA", (1920, 1080), tuple(int(v * 255) for v in C["void-2"]) + (255,))
    d = ImageDraw.Draw(bg)
    for y in range(0, 1080, 90):
        d.line([(0, y), (PANEL_X, y)], fill=tuple(int(v * 255) for v in C["wall-seam"]) + (255,), width=2)
    d.rectangle([PANEL_X, 0, 1920, 1080], fill=tuple(int(v * 255) for v in C["scab-deep"]) + (255,))
    sl = json.load(open(SLOTS))
    for k in ("hourglass", "cur_blood", "cur_souls", "tab_machines", "tab_shop", "tab_soon"):
        x, y, w, h = sl[k]
        d.rectangle([PANEL_X + x, y, PANEL_X + x + w, y + h], outline=tuple(int(v * 255) for v in C["flesh-dark"]) + (255,), width=2)
    return bg, sl


def preview(kind, path, machine="blood_jar", fps=30):
    """GIF pokazu (½ rozdzielczości): przyciemnienie, promienie, wejście, [rozwinięcie], pętla, tytuł v1, wyjście, lot."""
    tl = timeline()["schematic" if kind == "schematic" else ("jackpot" if kind == "jackpot" else "normal")]
    base, sl = backdrop()
    F = {k: frames_of(k) for k in META if not k.startswith("_") and not META[k].get("still")
         and (k.endswith("_" + kind) or ("_%s_" % kind) in k or k.startswith("rays_") or (machine in k))}
    tone = "red" if kind in ("blood", "jackpot") else ("souls" if kind == "souls" else "warm")
    title = None
    v1 = json.load(open(V1_META, encoding="utf-8"))
    tk = "title_%s_loop_pl" % kind
    if tk in v1:
        m = v1[tk]
        im = np.asarray(Image.open(os.path.join(V1, m["file"])).convert("RGBA"))
        w, h = m["frame"]
        title = (im[0:h, 0:w], m)
    out = []
    end = tl["end"]
    T = 0.0
    while T < end:
        bg = base.copy()
        dim = tl["dim"] * min(1.0, T / tl["dim_in"]) * (1 - np.clip((T - tl["dim_out_at"]) / 0.15, 0, 1))
        ov = Image.new("RGBA", bg.size, tuple(int(v * 255) for v in C["void-deep"]) + (int(255 * dim),))
        ov2 = Image.new("RGBA", bg.size, (0, 0, 0, 0))
        ov2.paste(ov.crop((0, 0, PANEL_X, 1080)), (0, 0))
        bg.alpha_composite(ov2)
        # promienie
        if T >= tl["rays_in_at"]:
            ra = tl["rays"] * min(1.0, (T - tl["rays_in_at"]) / tl["rays_in"]) * np.clip(1 - (T - tl["out"]) / tl["rays_out"], 0, 1)
            if ra > 0:
                fr = F["rays_%s_loop" % tone]
                comp(bg, fr[int((T - tl["rays_in_at"]) * 12) % len(fr)], "rays_%s_loop" % tone, ICON, ra)
        # przedmiot
        t = T - tl["icon"]
        seq = []
        if kind == "schematic":
            seq = [("icon_schematic_in", tl["icon"]), ("icon_schematic_open", tl["open"]), ("icon_schematic_loop", tl["loop"])]
        else:
            seq = [("icon_%s_in" % kind, tl["icon"]), ("icon_%s_loop" % kind, tl["icon"] + N_IN / 30)]
        if T >= tl["out"]:
            k = "icon_%s_out" % kind
            i = int((T - tl["out"]) * 30)
            if i < N_OUT:
                comp(bg, F[k][i], k, ICON)
                if kind == "schematic":
                    comp(bg, F["ink_%s_out" % machine][i], "ink_%s_out" % machine, ICON)
        elif t >= 0:
            cur = None
            for k, t0 in seq:
                if T >= t0:
                    cur = (k, t0)
            k, t0 = cur
            fps_k = META[k]["fps"]
            i = int((T - t0) * fps_k)
            fr = F[k]
            i = i % len(fr) if META[k]["loop"] else min(i, len(fr) - 1)
            comp(bg, fr[i], k, ICON)
            if kind == "schematic" and k != "icon_schematic_in":
                ik = "ink_%s_%s" % (machine, "open" if k.endswith("open") else "loop")
                comp(bg, F[ik][min(i, len(F[ik]) - 1)], ik, ICON)
        # tytuł v1 (statycznie, kl. 0 pętli) – tylko dla kompozycji
        if title is not None and tl["title"] + 0.07 <= T < tl["out"]:
            im, m = title
            big = Image.fromarray(im, "RGBA").resize((im.shape[1] * 6, im.shape[0] * 6), Image.NEAREST)
            ax, ay = m["anchor"]
            bg.alpha_composite(big, (int(m["pos"][0] - ax * 6), int(m["pos"][1] - ay * 6)))
        # lot i przybycie
        if kind in FLY_TO and T >= tl["fly"]:
            x, y, w, h = sl[FLY_TO[kind]]
            tgt = (PANEL_X + x + w / 2, y + h / 2)
            if T < tl["arrive"]:
                u = (T - tl["fly"]) / tl["fly_s"]
                u = u * u * (3 - 2 * u) * 0.4 + u * u * 0.6
                ctrl = (ICON[0] + (tgt[0] - ICON[0]) * 0.35, min(ICON[1], tgt[1]) - 220)
                px = (1 - u) ** 2 * ICON[0] + 2 * (1 - u) * u * ctrl[0] + u * u * tgt[0]
                py = (1 - u) ** 2 * ICON[1] + 2 * (1 - u) * u * ctrl[1] + u * u * tgt[1]
                k = "fly_%s" % kind
                comp(bg, F[k][int((T - tl["fly"]) * 15) % 8], k, (px, py))
            else:
                k = "arrive_%s" % kind
                i = int((T - tl["arrive"]) * 30)
                if i < 12:
                    comp(bg, F[k][i], k, tgt)
        # uderzenie
        for imp in tl["impacts"][:2]:
            i = int((T - imp) * 30 + 1e-6)
            if 0 <= i <= 1 and T >= imp:
                fr = F["impact_%s" % kind][i]
                bg = Image.fromarray(fr, "RGBA").resize((1920, 1080), Image.BILINEAR)
        out.append(bg.convert("RGB").resize((960, 540), Image.LANCZOS))
        T += 1 / fps
    out[0].save(path, save_all=True, append_images=out[1:], duration=int(1000 / fps), loop=0, optimize=False)
    return out


def sheet(path):
    """Arkusz kontrolny: rzędy rodzajów; kolumny: wejście (kl. 2, 5, hit, 9), pętla 0/8/16, wyjście 0/5/10/15."""
    cell = 200
    rows = []
    for k in KINDS:
        cols = []
        for key, idxs in (("icon_%s_in" % k, [2, 5, 7, 9, 13]), ("icon_%s_loop" % k, [0, 8, 16]),
                          ("icon_%s_out" % k, [0, 5, 10, 15])):
            fr = frames_of(key)
            cols += [(key, fr[i]) for i in idxs]
        if k == "schematic":
            fr = frames_of("icon_schematic_open")
            ink = frames_of("ink_blood_jar_open")
            for n, i in enumerate((1, 5, 9, 13, 17, 23)):
                b = Image.fromarray(fr[i], "RGBA")
                b.alpha_composite(Image.fromarray(ink[i], "RGBA"))
                cols.insert(5 + n, ("icon_schematic_open", np.asarray(b)))
        rows.append(cols)
    W = max(len(r) for r in rows) * cell
    sh = Image.new("RGBA", (W, cell * len(rows) + cell), tuple(int(v * 255) for v in C["void-2"]) + (255,))
    for j, r in enumerate(rows):
        for i, (key, f) in enumerate(r):
            im = Image.fromarray(f, "RGBA")
            im.thumbnail((cell - 6, cell - 6), Image.LANCZOS)
            sh.alpha_composite(im, (i * cell + 3, j * cell + 3))
    # ostatni rząd: promienie, żetony, przybycie, uderzenie
    x = 0
    for key, i in (("rays_red_loop", 0), ("rays_warm_loop", 4), ("rays_souls_loop", 8), ("fly_sand", 0), ("fly_blood", 2),
                   ("fly_souls", 4), ("fly_schematic", 6), ("arrive_sand", 3), ("impact_schematic", 0), ("impact_schematic", 1)):
        im = Image.fromarray(frames_of(key)[i], "RGBA")
        im.thumbnail((cell - 6, cell - 6), Image.LANCZOS)
        sh.alpha_composite(im, (x + 3, len(rows) * cell + 3))
        x += cell
    sh.convert("RGB").save(path)


def main():
    only = None
    for a in sys.argv:
        if a.startswith("--only="):
            only = a.split("=", 1)[1].split(",")
    if "--preview-only" not in sys.argv:
        sp = specs(only)
        with Pool(4) as pool:
            res = pool.map(job, sp, chunksize=1)
        write(res)
        print("v2: %d taśm/obrazów -> %s" % (len([k for k in META if not k.startswith("_")]), os.path.relpath(OUT, REPO)))
    else:
        META.update(json.load(open(META_F, encoding="utf-8")))
    if not any(k for k in META if not k.startswith("_")):
        META.update(json.load(open(META_F, encoding="utf-8")))
    for i, a in enumerate(sys.argv):
        if a == "--sheet":
            full = json.load(open(META_F, encoding="utf-8"))
            META.update({k: v for k, v in full.items() if k not in META})
            sheet(sys.argv[i + 1])
        if a == "--gif":
            full = json.load(open(META_F, encoding="utf-8"))
            META.update({k: v for k, v in full.items() if k not in META})
            d = sys.argv[i + 1]
            os.makedirs(d, exist_ok=True)
            for k in ("schematic", "sand"):
                preview(k, os.path.join(d, "nagroda_v2_%s.gif" % k), fps=20)


if __name__ == "__main__":
    main()
