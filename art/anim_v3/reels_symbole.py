"""Animacje symboli automatu budowane z RYSUNKÓW STATYCZNYCH (22.12.2026, Animator).

Wejście: katalog z ośmioma plikami sym_<blood|soul|skull|key|crown|hourglass|seal|survivor>.png (rozmiar parzysty,
środek PNG = środek pola). Podmiana jednego pliku (np. nowy `survivor`) nie wymaga zmian w kodzie: aureola,
oczodoły, szczęka i oś klucza są wykrywane z rysunku, a gdy ich nie ma – symbol dostaje sam ruch i błysk.

Wyjście (jeden zestaw naraz):
  assets/ui/reels/sym_<s>.png                 statyczny symbol (= klatka 0 taśm, piksel w piksel)
  assets/anim/reels/reel_idle_<s>.png         pętla spoczynku (alfa 0/255, tylko tokeny palety)
  assets/anim/reels/reel_win_<s>[_big].png    wygrana na polu: płytka (reels_src, bez zmian) + nowy symbol
  assets/anim/reels/reels.tres, wpisy reel_idle_* / reel_win_* w data/assets.json (edycja na tekście)
  assets/anim/reels_winfx/icon_{blood,souls,sand,seal,survivor}.png   ikony przy kwocie
  assets/anim/reels_winfx/sym/skull_eyes.png  żar oczodołów pokazu wygranej – trafia w oczodoły rysunku
  assets/anim/reels_winfx/sym/hourglass_{dial,stream,heap}[_big].png   zegarek (24.12.2026): wskazówki i żetony czasu
  zaczep reel_winfx_sym_survivor_halo (data/assets.json)              rozbłysk trafia w aureolę rysunku
Taśmy reel_win_*_over (cząstki, promienie – bez rysunku symbolu) zostają bez zmian, tak jak czasy i hit_frame.

Użycie (z katalogu repo):
  python3 art/anim_v3/reels_symbole.py --src=art/v3/src/reel_symbols_proba          # wersja gładka (domyślna)
  python3 art/anim_v3/reels_symbole.py --src=art/v3/src/reel_symbols_proba_piksel   # wersja pikselowa
  python3 art/anim_v3/reels_symbole.py --src=art/v3/src/reel_symbols_stare          # poprzednie rysunki
  … --only=survivor        # tylko wskazane symbole (po podmianie jednego pliku)
potem: godot --headless --import
"""
import json
import math
import os
import re
import sys
import time

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import reels_win as R  # noqa: E402
import reels_bonus_paleta as P  # noqa: E402

REPO = R.REPO
UI = os.path.join(REPO, "assets", "ui", "reels")
WINFX = os.path.join(REPO, "assets", "anim", "reels_winfx")
W, H = R.CAN_W, R.CAN_H
AX, AY = int(R.ANCHOR[0]), int(R.ANCHOR[1])
GREEN = ("grace", "grace-dark")
PAD = 8                                              # margines rysunku na wychylenia spoczynku
PER = {"blood": 7.0, "soul": 3.7, "skull": 6.5, "key": 5.2, "crown": 21.2, "hourglass": 12.0, "seal": 3.4,
       "survivor": 4.2}
ICONS = {"blood": "blood", "souls": "soul", "sand": "hourglass", "seal": "seal", "survivor": "survivor"}


def tok(n):
    return P.RGB[n].astype(np.uint8)


def tok4(n):
    return np.append(tok(n), 255).astype(np.uint8)


def is_tok(a, *names):
    m = np.zeros(a.shape[:2], bool)
    for n in names:
        m |= (a[..., :3] == tok(n)).all(-1)
    return m & (a[..., 3] > 0)


# ------------------------------------------------------------------ rysunek i jego cechy
class Sym:
    """Rysunek statyczny + wykryte cechy. px = rozmiar piksela rysunku (2 dla wersji pikselowej)."""

    def __init__(self, sym, src):
        self.sym = sym
        a = np.asarray(Image.open(os.path.join(src, "sym_%s.png" % sym)).convert("RGBA")).copy()
        if a.shape[0] % 2 or a.shape[1] % 2:
            sys.exit("rozmiar symbolu musi być parzysty (środek PNG = środek pola): " + sym)
        a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
        a[a[..., 3] == 0] = 0
        vis = a[..., 3] > 0
        names = list(P.TOK)
        a[vis, :3] = P.nearest(a[vis][:, :3].astype(float), names).astype(np.uint8)
        self.a = a
        self.halo = np.zeros(vis.shape, bool)
        g = is_tok(a, *GREEN)
        if sym == "survivor":                       # aureola = największa zielona plama; drobne = resztki tła
            lab, n = ndimage.label(g, np.ones((3, 3)))
            if n:
                sz = ndimage.sum(g, lab, range(1, n + 1))
                if sz.max() >= 60:
                    self.halo = lab == (1 + int(np.argmax(sz)))
        if sym not in ("soul", "crown"):            # zielone resztki klucza tła poza duszą, aureolą i klejnotami
            bad = g & ~self.halo
            if bad.any():
                a[bad, :3] = P.nearest(a[bad][:, :3].astype(float), [k for k in names if k not in GREEN]
                                       ).astype(np.uint8)
        self.box = tuple(int(v) for v in R._bbox(a))
        self.px = 1
        for oy in (0, 1):
            for ox in (0, 1):
                c = a[oy:oy + (a.shape[0] - oy) // 2 * 2, ox:ox + (a.shape[1] - ox) // 2 * 2]
                b = np.repeat(np.repeat(c[::2, ::2], 2, 0), 2, 1)
                if (b == c).all(-1)[c[..., 3] > 0].mean() > 0.97:
                    self.px = 2
        self.eyes = self._eyes() if sym == "skull" else []
        self.jaw = self._jaw() if sym == "skull" else None
        self.axis = self._axis() if sym == "key" else (1.0, 0.0)

    def _dark(self):
        return is_tok(self.a, "ink", "void", "void-2", "void-deep", "iron-shadow", "pause-stripe", "wall-seam", "panel")

    def _eyes(self):
        """Oczodoły: dwie największe ciemne plamy wewnątrz czaszki: (x, y, szer., wys.)."""
        x0, y0, x1, y1 = self.box
        lab, n = ndimage.label(self._dark())
        c = []
        for i in range(1, n + 1):
            ys, xs = np.where(lab == i)
            if xs.min() <= x0 + 1 or xs.max() >= x1 - 2 or ys.min() <= y0 + 1 or not 25 < len(xs) < 400:
                continue
            c.append((len(xs), xs.mean() + 0.5, ys.mean() + 0.5, int(np.ptp(xs)) + 1, int(np.ptp(ys)) + 1))
        c = sorted(sorted(c, reverse=True)[:2], key=lambda e: e[1])
        return [e[1:] for e in c] if len(c) == 2 else []

    def _jaw(self):
        """Wiersz między zębami: najciemniejszy wiersz środka czaszki poniżej 68% wysokości."""
        x0, y0, x1, y1 = self.box
        cx = (x0 + x1) // 2
        lum = self.a[..., :3].astype(float).mean(-1)
        lo, hi = y0 + int((y1 - y0) * 0.68), y0 + int((y1 - y0) * 0.88)
        return lo + int(np.argmin(lum[lo:hi, cx - 7:cx + 8].mean(1)))

    def _axis(self):
        """Oś klucza (wektor jednostkowy od ucha do piórka): PCA pokrycia; ucho = szerszy koniec."""
        ys, xs = np.where(self.a[..., 3] > 0)
        q = np.stack([xs - xs.mean(), ys - ys.mean()], 1)
        v = np.linalg.eigh(q.T @ q)[1][:, 1]
        al, pe = q @ v, q @ np.array([-v[1], v[0]])
        lo, hi = al.min(), al.max()
        w = [np.ptp(pe[al < lo + (hi - lo) * 0.33]), np.ptp(pe[al > hi - (hi - lo) * 0.33])]
        v = v if w[0] >= w[1] else -v
        return float(v[0]), float(v[1])

    def ramp_up(self, a, m, steps=1):
        """Piksele maski o stopień jaśniej w rampie materiału (błysk bez obcych barw; obrys zostaje)."""
        out = a.copy()
        red = ["void", "scab-deep", "scab-dark", "scab", "blood", "alarm", "bone-shade"]
        bone = ["void", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone"]
        steel = ["void", "panel", "ash-light", "bone-shade", "bone"]      # korona stalowa (22.12.2026)
        green = ["void", "grace-dark", "grace", "bone-shade", "bone"]
        r = green if self.sym == "soul" else red if self.sym in ("blood", "seal") else steel \
            if self.sym == "crown" else bone
        for i in range(1, len(r)):
            out[m & is_tok(a, r[i]), :3] = tok(r[min(i + steps, len(r) - 1)])
        return out


# ------------------------------------------------------------------ zegarek (symbol `hourglass`, 24.12.2026)
def watch(minute=0.0, hour=120.0, smear=0.0, second=None):
    """Zegarek z gen_watches.sym_a (28×28 komórek po 3 px) ze wskazówkami pod dowolnym kątem (stopnie od koronki);
    `smear` = kąt smugi za wskazówką minutową. Spoczynek (0, 120) = rysunek statyczny piksel w piksel."""
    G = gen_watches()
    a = G.Art(28, 30)
    x, y = 13.5, 17.5
    q = G.dial(a, x, y, 9.5, 2.0, hands=())
    a.put(10, 3, G.RING)
    face = a.ell(x, y, q, q)
    if smear > 8:
        for k0, k1, c in ((1.0, 0.0, "b"), (0.5, 0.0, "F")):
            d = np.linspace(minute - min(smear, 300) * k0, minute - smear * k1, 24)
            a.fill(a.poly((x, y), *[G.polar(x, y, v, q * 0.8) for v in d]) & face, c)
    if second is not None:
        a.fill(a.line([G.polar(x, y, second + 180, 2.0), G.polar(x, y, second, q * 0.88)], 1.0) & face, "r")
    if minute % 360 == 0:
        a.fill(a.box(13, 12, 14, 18), "V")
    else:
        a.fill(a.line([(x, y), G.polar(x, y, minute, 5.2)], 1.25) & face, "V")
    if hour % 360 == 120:
        a.fill(a.line([(x, y), (17.5, 20)], 1.6), "V")
    else:
        a.fill(a.line([(x, y), G.polar(x, y, hour, 4.4)], 1.6) & face, "V")
    a.fill(a.box(13, 17, 14, 18), "V")
    return np.asarray(G.place(G.cells(a), 28, 28, 3)).copy()


def gen_watches():
    sys.path.insert(0, os.path.join(REPO, "art", "v3"))
    import gen_watches as G
    return G


COIN = ["..fff..", ".fBVBf.", "fBBVBBf", "fBBVVBa", "fBBBBBa", ".fBBBa.", "..aaa.."]   # żeton czasu, 2 px na komórkę


def coin(kind):
    """Żeton 18×18 px z obrysem: 0 pełny, 1 zwężony, 2 kant, 3 błysk lądowania."""
    from scipy import ndimage as nd
    G = gen_watches()
    c = np.array([list(r) for r in COIN])
    if kind == 1:
        c = c[:, [0, 2, 3, 6]]
    elif kind == 2:
        c = np.array([list(r) for r in ("..", "BF", "BF", "BF", "bf", "bf", "..")])
    elif kind == 3:
        c = np.where(c != ".", "B", ".")
    g = np.full((9, 9), ".")
    o = (9 - c.shape[1]) // 2
    g[1:8, o:o + c.shape[1]] = c
    out = np.zeros((9, 9, 4), np.uint8)
    out[nd.binary_dilation(g != ".", np.ones((3, 3)) if kind == 2 else None)] = tok4("void")
    for k, t in G.KEYS.items():
        out[g == k] = tok4(t)
    return np.repeat(np.repeat(out, 2, 0), 2, 1)


# pokaz wygranej (ReelWinFxSym, a = s od trafienia): wskazówki DIAL_T0…, żetony COIN_T0…; pas pionowych klatek
DIAL_T0, DIAL_FPS, DIAL_N = 0.10, 24.0, 36
COIN_T0, COIN_FPS, COIN_N = 0.46, 30.0, 38
COIN_W, COIN_H, HEAP_H, HEAP_Y = 80, 92, 44, 2            # HEAP_Y = góra kadru kupki od środka pola
PILE = [(0, 36), (-15, 36), (16, 36), (-30, 36), (31, 36), (-8, 26), (9, 26), (-23, 26), (24, 26)]
PILE_BIG = PILE + [(-32, 16), (33, 16)]


def hands_at(k):
    """Kąty (minutowa, godzinowa, smuga) w ułamku k 0..1 rozkręcenia: szybki start, długie hamowanie, spoczynek."""
    def e(v):
        v = min(1.0, max(0.0, v))
        v = v ** 0.8
        return v * v * (3 - 2 * v)
    m = 360 * 5 * e(k)
    return m, 120 + 360 * e(k), m - 360 * 5 * e(k - 1.0 / DIAL_N)


def write_watch_parts():
    out = os.path.join(WINFX, "sym")
    save = lambda im, n: Image.fromarray(im, "RGBA").save(os.path.join(out, "hourglass_%s.png" % n), optimize=True)  # noqa: E731
    G = gen_watches()
    a = G.Art(28, 28)
    face = np.repeat(np.repeat(a.ell(13.5, 16.5, 6.5, 6.5), 3, 0), 3, 1)     # sama tarcza (bez koperty)
    fr = []
    for i in range(DIAL_N):
        m, h, s = hands_at((i + 1) / DIAL_N)
        w = watch(m if i < DIAL_N - 1 else 0, h if i < DIAL_N - 1 else 120, s)
        w[~face] = 0
        fr.append(w[8 * 3:25 * 3, 5 * 3:22 * 3])                              # 51×51, środek pola w (27, 18)
    save(np.concatenate(fr), "dial")
    for name, pile, step in (("", PILE, 0.075), ("_big", PILE_BIG, 0.055)):
        rng = np.random.default_rng(5)
        T = rng.uniform(0.34, 0.42, len(pile))
        ph = rng.integers(0, 4, len(pile))
        up = rng.uniform(4, 9, len(pile))
        fly, heap = [], []
        for i in range(COIN_N):
            t = i / COIN_FPS
            f = np.zeros((COIN_H, COIN_W, 4), np.uint8)
            hp = np.zeros((HEAP_H, COIN_W, 4), np.uint8)

            def put(im, c, x, y):
                x, y = int(round(x)) - 9, int(round(y)) - 9
                h, w = im.shape[:2]
                x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + 18, w), min(y + 18, h)
                if x1 > x0 and y1 > y0:
                    s = c[y0 - y:y1 - y, x0 - x:x1 - x]
                    im[y0:y1, x0:x1][s[..., 3] > 0] = s[s[..., 3] > 0]
            for j in sorted(range(len(pile)), key=lambda j: pile[j][1]):
                px, py = pile[j]
                u = (t - j * step) / T[j]
                if u < 0:
                    continue
                if u >= 1:
                    put(hp, coin(3 if (u - 1) * T[j] < 1.4 / COIN_FPS else 0), px + COIN_W / 2, py - HEAP_Y)
                    continue
                y0 = -34.0                                   # z koronki: krótko w górę, potem spada po bokach koperty
                g = 2 * (py - y0 + up[j] + 2 * math.sqrt(up[j] * (py - y0 + up[j])) + up[j])
                v = math.sqrt(2 * g * up[j])
                side = 1 if px > 0 or (px == 0 and j % 2) else -1
                x = -1.5 + (px + 1.5) * (1 - (1 - u) ** 1.7) + side * 1.2 * (31 - abs(px)) * math.sin(math.pi * u) ** 0.8
                y = y0 - v * u + 0.5 * g * u * u
                y = min(y, py) if u > 0.5 else y
                put(f, coin((0, 1, 2, 1)[(int(u * T[j] * 24) + ph[j]) % 4]), x + COIN_W / 2, y + COIN_H / 2)
            fly.append(f)
            heap.append(hp)
        assert (np.array(heap[-1]) == np.array(heap[-3])).all(), "kupka nie zdążyła się ułożyć"
        save(np.concatenate(fly), "stream" + name)
        save(np.concatenate(heap), "heap" + name)
    patch_watch_parts()


def patch_watch_parts():
    """Wpisy części zegarka w data/assets.json (edycja na tekście; nowe wpisy za `heap`)."""
    raw = open(R.ASSETS, encoding="utf-8").read()
    fps = "klatka = okno src o wysokości `size[1]` (ReelWinFxSym._strip)"
    parts = [
        ("stream", [COIN_W, COIN_H], [COIN_W / 2, COIN_H / 2], COIN_N, COIN_FPS,
         "żetony czasu (małe tarcze) wylatują z koronki i spadają po bokach koperty; zaczep = środek pola; "),
        ("heap", [COIN_W, HEAP_H], [COIN_W / 2, float(-HEAP_Y)], COIN_N, COIN_FPS,
         "kupka żetonów czasu rosnąca u dołu pola, zgrana ze `stream`; ostatnia klatka = pełna kupka („Ogranicz ruch”); "),
        ("dial", [51, 51], [27.0, 18.0], DIAL_N, DIAL_FPS,
         "tarcza z rozkręconymi wskazówkami na statycznym zegarku; ostatnia klatka = wskazówki rysunku statycznego; "),
        ("stream_big", [COIN_W, COIN_H], [COIN_W / 2, COIN_H / 2], COIN_N, COIN_FPS, "jak `stream`, mocna wygrana: 11 żetonów; "),
        ("heap_big", [COIN_W, HEAP_H], [COIN_W / 2, float(-HEAP_Y)], COIN_N, COIN_FPS, "jak `heap`, mocna wygrana: 11 żetonów; "),
    ]
    ents = {e["id"]: e for e in json.loads(raw)["assets"]}
    base = ents["reel_winfx_sym_hourglass_heap"]
    last = "reel_winfx_sym_hourglass_heap"
    for name, size, anchor, n, f, note in parts:
        i_ = "reel_winfx_sym_hourglass_" + name
        e = dict(base, id=i_, file="assets/anim/reels_winfx/sym/hourglass_%s.png" % name, size=size, anchor=anchor, frames=n,
                 fps=f, loop=False, blend="mix", tint=None,
                 source="generator art/anim_v3/reels_symbole.py --only=hourglass (24.12.2026 – zegarek zamiast klepsydry)",
                 note=note + "pas klatek pionowo, " + fps + ". Piksel 3 px (żetony 2 px), tylko tokeny palety.")
        body = "\n".join("    " + ln for ln in json.dumps(e, ensure_ascii=False, indent=2).split("\n"))
        if i_ in ents:
            i = raw.rindex("    {", 0, raw.index('"id": "%s"' % i_))
            j = raw.index("\n    }", i) + 6
            raw = raw[:i] + body + raw[j:]
        else:
            j = raw.index("\n    }", raw.index('"id": "%s"' % last)) + 6
            raw = raw[:j] + ",\n" + body + raw[j:]
        last = i_
    json.loads(raw)
    with open(R.ASSETS, "w", encoding="utf-8") as fh:
        fh.write(raw)


def star(a, cx, cy, r, px, col="bone", tip="bone-shade"):
    """Iskra: krzyż o ramieniu r (w pikselach rysunku)."""
    if r <= 0:
        return
    pts = [(0, 0, col)]
    for i in range(1, r + 1):
        c = col if i <= r // 2 else tip
        pts += [(i, 0, c), (-i, 0, c), (0, i, c), (0, -i, c)]
    if r >= 4:
        pts += [(1, 1, tip), (-1, 1, tip), (1, -1, tip), (-1, -1, tip)]
    for dx, dy, c in pts:
        x, y = int(cx) + dx * px, int(cy) + dy * px
        if 0 <= x <= a.shape[1] - px and 0 <= y <= a.shape[0] - px:
            a[y:y + px, x:x + px] = tok4(c)


def shift_rows(a, f, px):
    """Przesunięcie każdego wiersza o całkowitą liczbę pikseli rysunku."""
    out = np.zeros_like(a)
    for y in range(a.shape[0]):
        out[y] = np.roll(a[y], int(round(f(y // px * px))) * px, 0)
    return out


def stretch(a, box, dh, dw):
    """Rysunek o dh wyższy i dw szerszy (najbliższy sąsiad), stopy i środek w miejscu."""
    x0, y0, x1, y1 = box
    s = a[y0:y1, x0:x1]
    h, w = y1 - y0, x1 - x0
    nh, nw = h + dh, w + dw
    s = s[(np.arange(nh) * h / nh).astype(int)][:, (np.arange(nw) * w / nw).astype(int)]
    out = np.zeros_like(a)
    ny, nx = y1 - nh, x0 - dw // 2
    out[ny:ny + nh, nx:nx + nw] = s
    return out


# ------------------------------------------------------------------ spoczynek
STAR_SEQ = [1, 2, 4, 5, 3, 1]


def idle_seq(S):
    """[(rysunek z marginesem PAD, tiki 0,01 s)] – suma = PER; pierwsza klatka = rysunek statyczny."""
    sym, px = S.sym, S.px
    a = np.pad(S.a, ((PAD, PAD), (PAD, PAD), (0, 0)))
    x0, y0, x1, y1 = box = tuple(v + PAD for v in S.box)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    total = int(round(PER[sym] * R.IDLE_HZ))

    def sweep(b, u, w=7, steps=1, ax=(1.0, 0.6)):
        """Pas błysku biegnący wzdłuż ax; u 0..1."""
        d = xx // px * px * ax[0] + yy // px * px * ax[1]
        v = d[a[..., 3] > 0]
        p = v.min() - w + u * (np.ptp(v) + 2 * w)
        return S.ramp_up(b, np.abs(d - p) < w, steps)

    if sym == "blood":                               # drgnięcie jak kropla przed skapnięciem + błysk
        ev = [(1, 0, 9), (2, -2, 14), (1, 0, 7), (-1, 2, 9), (-2, 2, 11), (0, 0, 8), (1, 0, 10)]
        seq = [(a, 300)] + [(stretch(a, box, dh * px, dw * px), t) for dh, dw, t in ev]
        seq += [(a, 150)] + [(sweep(a, (i + 1) / 9, 6), 6) for i in range(8)]
    elif sym == "soul":                              # ogon faluje, duch unosi się i opada
        n = 24
        seq = []
        for i in range(n):
            ph = 2 * math.pi * i / n

            def f(y, ph=ph):
                v = max(0.0, (y - y0) / float(y1 - y0) - 0.25)
                return 3.6 / px * v ** 1.2 * (math.sin(ph - 4.0 * v) + math.sin(4.0 * v))
            b = np.roll(shift_rows(a, f, px), -int(round(1.5 / px * (1 - math.cos(ph)))) * px, 0)
            seq.append((b, (i + 1) * total // n - i * total // n))
    elif sym == "skull":                             # w oczodołach zapala się żar, przygasa, szczęka stuka
        dark = np.pad(S._dark(), PAD)

        def glow(k):
            b = a.copy()
            for ex, ey, w, h in S.eyes:
                d = (((xx // px + 0.5) * px - ex - PAD) / (w * 0.5)) ** 2 + (((yy // px + 0.5) * px - ey - PAD) / (h * 0.5)) ** 2
                for lim, c in [((0.12, "scab"),), ((0.35, "scab"), (0.12, "blood")),
                               ((0.6, "scab"), (0.3, "blood"), (0.09, "alarm"))][k - 1]:
                    b[dark & (d < lim), :3] = tok(c)
            return b
        gl = [glow(k) for k in (1, 2, 3)]

        def jaw(b, d):
            y, d = S.jaw + PAD, d * px
            out = b.copy()
            out[y + d:] = b[y:b.shape[0] - d]
            line = b[y - 1].copy()
            line[line[..., 3] > 0] = tok4("void-deep")
            out[y:y + d] = line
            return out
        seq = [(a, 250), (gl[0], 10), (gl[1], 10), (gl[2], 70), (gl[1], 5), (gl[0], 5), (gl[1], 5), (gl[2], 60)]
        for _ in range(2):
            seq += [(jaw(gl[2], 1), 7), (jaw(gl[2], 2), 9), (jaw(gl[2], 1), 6), (gl[2], 8)]
        seq += [(gl[2], 30), (gl[1], 14), (gl[0], 14)]
    elif sym == "key":                               # połysk biegnie wzdłuż klucza (od piórka), iskra na uchu
        ax = S.axis
        n = 14
        seq = [(a, 330)] + [(sweep(a, (i + 1) / (n + 1), 6, 2, (-ax[0], -ax[1])), 4) for i in range(n)]
        lit = is_tok(a, "bone", "bone-shade")
        d = np.where(lit, -(xx * ax[0] + yy * ax[1]) - 0.7 * yy, -1e9)
        sy, sx = np.unravel_index(np.argmax(d), d.shape)
        for r in STAR_SEQ:
            b = a.copy()
            star(b, sx // px * px, sy // px * px, r, px)
            seq.append((b, 6))
    elif sym == "crown":                             # iskra wędruje po czubkach (4 zdarzenia na pętlę)
        al = a[..., 3] > 0
        prof = np.array([np.argmax(al[:, x]) if al[:, x].any() else 999 for x in range(a.shape[1])])
        tips = []
        for x in range(x0 + 1, x1 - 1):
            if prof[x] == prof[max(0, x - 5):x + 6].min() and prof[x] < y0 + (y1 - y0) * 0.6 \
                    and (not tips or x - tips[-1] > 6):
                tips.append(x)
        tips = tips or [(x0 + x1) // 2]
        seq = []
        for k in range(4):
            x = tips[(k * 2 + len(tips) // 2) % len(tips)]
            seq.append((a, 440))
            for i in range(8):
                b = a.copy()                         # bez skośnego błysku (22.12.2026: prosta, czytelna korona)
                if i >= 2:
                    star(b, x, prof[x] + 2, STAR_SEQ[i - 2], px)
                seq.append((b, 7))
    elif sym == "hourglass":                         # sekundnik tyka co 1 s (12 kroków), raz na obieg błysk po szkle
        def tick(k):
            return np.pad(watch(second=k * 30.0 if k else None), ((PAD, PAD), (PAD, PAD), (0, 0)))
        assert (tick(0) == a).all(), "gen_watches.sym_a rozjechał się z plikiem symbolu"
        seq = [(tick(k), 100) for k in range(12)]
        n = 8
        face = np.hypot(xx - PAD - 40.5, yy - PAD - 49.5) < 31
        lit = [sweep(tick(9), (i + 1) / (n + 1), 7) for i in range(n)]
        seq[9:10] = [(tick(9), 30)] + [(np.where(face[..., None], b, tick(9)), 5) for b in lit] + [(tick(9), 30)]
    elif sym == "seal":                              # błysk laku po skosie, iskra na krawędzi
        n = 12
        seq = [(a, 250)]
        for i in range(n):
            b = sweep(a, (i + 1) / (n + 1), 7)
            if i >= n - 6:
                star(b, x1 - (x1 - x0) * 0.2, y0 + (y1 - y0) * 0.2, STAR_SEQ[i - n + 6] - 1, px)
            seq.append((b, 6))
    else:                                            # ocalony: aureola pulsuje (bez aureoli – błysk po postaci)
        halo = np.pad(S.halo, PAD)

        def pulse(k):
            if not halo.any():
                return sweep(a, k / 5.0, 6) if k else a
            b = a.copy()
            ys, xs = np.where(halo)
            cy, cx, r = (ys.min() + ys.max()) / 2, (xs.min() + xs.max()) / 2, (np.ptp(xs) + 1) / 2
            rr = np.hypot(xx // px * px - cx, yy // px * px - cy)
            free = (a[..., 3] == 0) | (is_tok(a, *P.DARK) & (rr > r - 1.5))
            up = yy < cy + r * 0.55
            b[halo & is_tok(a, "grace-dark"), :3] = tok("grace")
            if k >= 2:
                b[free & up & (rr >= r - 1) & (rr < r + 1.5)] = tok4("grace")
            if k >= 3:
                b[free & up & (rr >= r + 1.5) & (rr < r + 3)] = tok4("grace-dark")
            if k >= 4:                               # krótkie promienie
                ang = np.degrees(np.arctan2(yy // px * px - cy, xx // px * px - cx))
                ray = (np.abs((ang + 90 + 18) % 36 - 18) < 4.5) & (rr >= r + 4) & (rr < r + 7.5)
                b[ray & free & (yy < cy + 1)] = tok4("grace")
            return b
        seq = [(a, 90)] + [(pulse(k), t) for k, t in ((1, 16), (2, 16), (3, 18), (4, 34), (3, 18), (2, 16), (1, 16))]
        seq += [(a, 60)] + [(pulse(k), t) for k, t in ((1, 16), (2, 16), (3, 18), (2, 16), (1, 16))]
    s = sum(t for _, t in seq)
    assert s <= total, "%s: %d > %d" % (sym, s, total)
    return [(seq[0][0], seq[0][1] + total - s)] + seq[1:]


def place(b):
    """Rysunek (z marginesem lub bez) wyśrodkowany na płótnie taśmy."""
    out = np.zeros((H, W, 4), np.uint8)
    h, w = b.shape[:2]
    out[AY - h // 2:AY - h // 2 + h, AX - w // 2:AX - w // 2 + w] = b
    return out


# ------------------------------------------------------------------ wygrana
def ease(u, a, b):
    t = min(1.0, max(0.0, (u - a) / (b - a)))
    return t * t * (3 - 2 * t)


def warp(pm, sx=1.0, sy=1.0, rot=0.0, dx=0.0, dy=0.0, pivot=(0.0, 0.0), axis=(1.0, 0.0)):
    """Płótno premultiplied: skala (sx wzdłuż axis, sy w poprzek) i obrót (stopnie) wokół środka pola + pivot,
    potem przesunięcie."""
    if max(abs(sx - 1), abs(sy - 1), abs(rot), abs(dx), abs(dy)) < 1e-3:
        return pm
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    q = np.array([[axis[0], -axis[1]], [axis[1], axis[0]]])
    m = np.array([[c, -s], [s, c]]) @ q @ np.diag([sx, sy]) @ q.T
    p = np.array([AX - 0.5 + pivot[0], AY - 0.5 + pivot[1]])
    t = p + np.array([dx, dy]) - m @ p
    return np.clip(cv2.warpAffine(pm, np.float32(np.hstack([m, t[:, None]])), (W, H), flags=cv2.INTER_LINEAR), 0, 1)


def flash(pm, k, name="bone"):
    """Rozjaśnienie sylwetki do tokenu (k 0..1)."""
    if k <= 0:
        return pm
    out = pm.copy()
    out[..., :3] = out[..., :3] * (1 - k) + (tok(name) / 255.0).astype(np.float32) * pm[..., 3:4] * k
    return out


def punch(t, tau):
    return (1 + t / tau) * math.exp(-t / tau) if t >= 0 else 0.0


def win_symbol(S, base, f, hu, big):
    """Symbol w klatce f (premultiplied, płótno taśmy); t = s od uderzenia."""
    sym = S.sym
    u = f / float(R.NFR)
    t = (u - hu) * R.DUR
    pre = (u / hu) ** 2 if u < hu else 0.0
    A = 1.45 if big else 1.0
    end = 1.0 - ease(u, 0.84, 0.965)
    p = punch(t, 0.085)
    fl = 0.95 if 0 <= t < 0.034 else 0.6 if 0 <= t < 0.067 else 0.25 if 0 <= t < 0.1 else 0.0
    ox, oy = AX - S.a.shape[1] / 2, AY - S.a.shape[0] / 2          # rysunek → płótno
    foot = (0.0, oy + S.box[3] - AY)
    if sym == "blood":                               # pęcznieje, pęka; u góry pola zbiera się nowa kropla i spada
        if t < 0:
            return warp(base, 1 + 0.16 * A * pre, 1 + 0.08 * pre, pivot=foot)
        if t < 0.15:
            k = t / 0.15
            return warp(flash(base, fl), 1.2 + 0.7 * k, 1.1 - 0.45 * k, dy=10 * k) * (1 - k) ** 0.7
        if t < 0.42:
            return np.zeros_like(base)
        if t < 0.72:
            k = (t - 0.42) / 0.30
            g = min(1.0, k * 1.8)
            fall = max(0.0, (k - 0.45) / 0.55) ** 2
            return warp(base, 0.25 + 0.72 * g, 0.25 + 0.89 * g, dy=-34 * (1 - fall))
        d = t - 0.72
        w = math.exp(-d / 0.16) * math.cos(d * 19)
        return warp(base, 1 + 0.2 * A * w, 1 - 0.22 * A * w, pivot=foot)
    if sym == "soul":                                # kuli się, wyrywa w górę, szamocze i wraca
        if t < 0:
            return warp(base, 1 + 0.10 * pre, 1 - 0.14 * pre, pivot=foot)
        lift = (1 - math.exp(-t / 0.05)) * end
        sway = math.sin(t * 7.5) * lift
        ys = np.arange(H, dtype=np.float32)
        v = np.clip((ys - oy - S.box[1]) / (S.box[3] - S.box[1]), 0, 1)
        off = (5.0 * A * v ** 1.4 * np.sin(t * 11.0 - 4.5 * v) * lift).astype(np.float32)
        gx, gy = np.meshgrid(np.arange(W, dtype=np.float32), ys)
        b = cv2.remap(base, gx - off[:, None], gy, cv2.INTER_LINEAR) if lift > 1e-3 else base
        return warp(flash(b, fl), 1 + 0.10 * A * p, 1 + 0.24 * A * p, 6 * sway, 3 * sway,
                    (-8 * A - 3 * math.sin(t * 5)) * lift)
    if sym == "skull":                               # cios, potem śmiech: szczęka kłapie, żar w oczodołach
        if t < 0:
            return warp(base, 1 + 0.05 * pre, 1 - 0.07 * pre, pivot=foot)
        laugh = ease(t, 0.12, 0.2) * (1 - ease(t, 1.15, 1.35))
        ph = abs(math.sin((t - 0.12) * math.pi * 5.2)) * laugh
        gap = int(round(7.0 * A * max(ph, 0.9 * p)))
        b = base.copy()
        if gap > 0:
            j = int(oy) + S.jaw
            b[j + gap:] = base[j:H - gap]
            al = base[j - 1, :, 3:4]
            b[j:j + gap] = np.concatenate([al * (tok("void-deep") / 255.0), al], 1)[None]
        ey = min(1.0, t / 0.1) * (1 - ease(t, 1.2, 1.5)) * (0.8 + 0.2 * math.sin(t * 22))
        if ey > 0.02:
            for ex, eyy, w, h in S.eyes:
                R._over_pm(b, R._radial(ox + ex, oy + eyy, w * 0.55, tok("blood") / 255.0, 0.95 * ey, h / w))
                R._over_pm(b, R._radial(ox + ex, oy + eyy, w * 0.28, tok("alarm") / 255.0, ey, h / w))
        s = 1 + 0.24 * A * p
        return warp(flash(b, fl), s, s, 4 * math.sin(t * 16) * laugh, 0, -3 * ph)
    if sym == "key":                                 # cofa się wzdłuż osi, wbija, obraca wokół trzonu, trzask
        ax, ay = S.axis
        if t < 0:
            d = -9 * ease(u, 0, hu * 0.8) + 9 * ease(u, hu * 0.8, hu)
            return warp(base, dx=d * ax, dy=d * ay)
        t2 = t - 0.27                                # klik obrotu (jak dotąd: klatka 18)
        k = min(1.0, max(0.0, (t - 0.07) / 0.2))
        turn = max(0.12, abs(math.cos(math.pi * k * k * (3 - 2 * k)))) if t2 < 0 else 1.0
        jolt = 6 * A * punch(t, 0.05)
        s = 1 + 0.22 * A * punch(t2, 0.09)
        k2 = max(fl, 0.9 if 0 <= t2 < 0.034 else 0.5 if 0 <= t2 < 0.067 else 0.0)
        rot = 5 * math.sin(t2 * 34) * math.exp(-t2 / 0.18) if t2 > 0 else 0.0
        return warp(flash(base, k2), s, s * turn, rot, jolt * ax, jolt * ay, axis=S.axis)
    if sym == "crown":                               # unosi się, kołysze i powoli opada
        if t < 0:
            return warp(base, 1 + 0.06 * pre, 1 - 0.09 * pre, pivot=foot)
        lift = (1 - math.exp(-t / 0.09)) * (1 - ease(u, 0.74, 0.94))
        s = 1 + 0.10 * lift + 0.2 * A * p
        return warp(flash(base, fl), s, s, 9 * math.sin(t * 6.2) * math.exp(-t / 0.9) * end, 0,
                    (-10 * A + 2 * math.sin(t * 5)) * lift)
    if sym == "hourglass":                           # drży, podskakuje, wskazówki wirują i hamują na swoich miejscach
        a0 = 0.08
        if u < a0:
            return warp(base, dx=1.6 * math.sin(f * 2.6) * (u / a0))
        k = min(1.0, (u - a0) / (0.86 - a0))
        turns = 9 if big else 5

        def ang(v):
            v = min(1.0, max(0.0, v)) ** 0.8
            return 360 * turns * v * v * (3 - 2 * v)
        m = ang(k)
        if k < 1:
            base = R._u8_to_pm(place(watch(m, 120 + 360 * m / (360 * turns), m - ang(k - 1 / 44.0))))
        hop = math.sin(math.pi * min(1.0, (u - a0) / (hu - a0))) if t < 0 else 0.0
        if t < 0:
            return warp(base, 1.04, 1.04, 4 * math.sin(f * 1.9) * hop, 0, -(11 if big else 7) * hop)
        w = math.exp(-t / 0.13) * math.cos(t * 20)
        ring = 2.5 * A * math.sin(t * 40) * math.exp(-t / 0.5)               # dzwoni jak budzik
        return warp(flash(base, fl), 1 + 0.14 * A * w, 1 - 0.16 * A * w, ring, pivot=foot)
    if sym == "seal":                                # stempel: dociśnięcie, błysk laku, dwa ciężkie tętna
        if t < 0:
            return warp(base, 1 - 0.10 * pre, 1 - 0.10 * pre)
        b1, b2 = punch(t - 0.5, 0.09), punch(t - 0.95, 0.09)
        s = 1 + (0.26 * A * p + 0.09 * A * b1 + 0.07 * A * b2) * end
        return warp(flash(flash(base, 0.28 * b1 + 0.24 * b2, "alarm"), fl), s, s,
                    6 * math.sin(t * 24) * math.exp(-t / 0.13))
    # ocalony: przygięty, uniesiony w świetle łaski, aureola rozbłyska, opada
    if t < 0:
        return warp(base, 1 + 0.06 * pre, 1 - 0.10 * pre, pivot=foot)
    lift = (1 - math.exp(-t / 0.12)) * (1 - ease(u, 0.76, 0.95))
    dy = (-10 * A - 2 * math.sin(t * 4)) * lift
    out = np.zeros_like(base)
    if S.halo.any():
        ys, xs = np.where(S.halo)
        g = lift * (0.6 + 0.2 * math.sin(t * 8)) + 0.3 * p
        R._over_pm(out, R._radial(ox + xs.mean(), oy + (ys.min() + ys.max()) / 2 + dy, 27 * (1 + 0.3 * p) *
                                  (1.15 if big else 1), tok("grace") / 255.0, min(0.9, g)))
    s = 1 + 0.16 * A * p + 0.05 * lift
    R._over_pm(out, warp(flash(base, fl), s, s, dy=dy))
    return out


def tile_watch(f, hu, big):
    """Płytka zegarka (dawna sypała piasek): przyciemnienie, błysk trafienia, czerwone kreski minut zapalane po kole."""
    x, y, w, h = R.rect()
    cx, cy = R.center()
    x0, x1 = (int(round(AX + (v - cx) * R.S)) for v in (x, x + w))
    y0, y1 = (int(round(AY + (v - cy) * R.S)) for v in (y, y + h))
    u = f / float(R.NFR)
    t = (u - hu) * R.DUR
    out = np.zeros((H, W, 4), np.float32)
    end = 1 - ease(u, 0.8, 0.96)
    yy, xx = (np.mgrid[0:H, 0:W] // 3 * 3 + 1.5).astype(np.float32)
    m = (np.minimum(xx - x0, x1 - 1 - xx) >= 0) & (np.minimum(yy - y0, y1 - 1 - yy) >= 0) & \
        (np.minimum(xx - x0, x1 - 1 - xx) + np.minimum(yy - y0, y1 - 1 - yy) >= 7)

    def lay(name, al):
        al = (al * m)[..., None].astype(np.float32)
        R._over_pm(out, np.concatenate([al * (tok(name) / 255.0).astype(np.float32), al], -1))
    lay("void-deep", 0.5 * ease(u, 0.0, 0.1) * end * np.ones((H, W)))
    if t >= 0:
        dx, dy = xx - AX + 1.5, yy - AY - 7.5
        ang = np.degrees(np.arctan2(dx, -dy)) % 360
        r = np.hypot(dx, dy)
        on = min(1.0, t / 0.9) * 360
        ray = (np.abs((ang + 15) % 30 - 15) * np.pi / 180 * r < (3.2 if big else 2.4)) & (r > 34) & (ang <= on + 1)
        lay("blood", ray * 0.9 * end)
        if t < 0.1:
            lay("bone", (0.9 if big else 0.6) * (1 - t / 0.1) * np.ones((H, W)))
    return out


def tile_key(f, hu):
    """Płytka klucza (dawny zamek stał na dole pola pod kluczem w pionie – nie pasuje do osi nowego rysunku):
    przyciemnienie, błysk wbicia i klik, snop zimnego światła zgodny z nakładką `_over`."""
    x, y, w, h = R.rect()
    cx, cy = R.center()
    x0, x1 = (int(round(AX + (v - cx) * R.S)) for v in (x, x + w))
    y0, y1 = (int(round(AY + (v - cy) * R.S)) for v in (y, y + h))
    u = f / float(R.NFR)
    t = (u - hu) * R.DUR
    out = np.zeros((H, W, 4), np.float32)
    end = 1 - ease(u, 0.8, 0.96)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    m = ((xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1) &
         (np.minimum(xx - x0, x1 - 1 - xx) + np.minimum(yy - y0, y1 - 1 - yy) >= 7)).astype(np.float32)

    def lay(name, al):
        al = (al * m)[..., None].astype(np.float32)
        R._over_pm(out, np.concatenate([al * (tok(name) / 255.0).astype(np.float32), al], -1))
    lay("void-deep", 0.55 * ease(u, 0.0, 0.1) * end)
    t2 = t - 0.27
    if t2 >= 0:
        half = 9 + 9 * (y1 - yy) / (y1 - y0)
        beam = np.clip((half - np.abs(xx - AX)) / 5 + 0.5, 0, 1)
        lay("bone-shade", beam * (0.28 + 0.4 * math.exp(-t2 / 0.15)) * end)
    for d, k in ((t, 0.45), (t2, 0.9)):
        if 0 <= d < 0.1:
            lay("bone", k * (1 - d / 0.1))
    return out


def win_frames(S, big):
    sym = S.sym
    k = R.kit(sym)
    ref = R.ref_color()
    hu = R.hit_u(sym, big)
    glow_c = R._tok(R.MODERN[sym][0])
    base = R._u8_to_pm(place(S.a))
    out = [place(S.a)]                               # klatka 0 = symbol w spoczynku
    for f in range(1, R.NFR):
        tau = f / float(R.FPS)
        u = tau / R.DUR
        if sym == "key":
            pm = tile_key(f, hu)
        elif sym == "hourglass":
            pm = tile_watch(f, hu, big)
        else:
            b = []
            for bg in (0, 255):
                img = np.full((R.C.H, R.C.W, 3), bg, np.uint8)
                k.win_under(img, [R.rect()], tau, R.DUR, big)
                b.append(img)
            pm = R._u8_to_pm(R.to_game(R.matte(b[0], b[1], ref)))
            pm *= 1 - ease(u, 0.86, 0.98)            # domknięcie do spoczynku
        if u > hu * 0.6:                             # poświata za symbolem (jak reels_win._frames_win)
            t = (u - hu) * R.DUR
            ga = 0.7 * ((u - hu * 0.6) / (hu * 0.4)) ** 2 if u < hu else 0.32 + 0.5 * math.exp(-t / 0.2)
            if u > 0.78:
                ga *= max(0.0, 1 - (u - 0.78) / 0.18)
            if ga > 0.01:
                R._over_pm(pm, R._radial(AX, AY, 58 if big else 50, glow_c, ga * (1.15 if big else 1.0)))
        R._over_pm(pm, win_symbol(S, base, f, hu, big).astype(np.float32))
        out.append(P.quantize_image(R._pm_to_u8(pm), alarm=sym in ("blood", "crown", "seal", "skull"),
                                    grace=sym in ("soul", "survivor", "crown")))
    out[-1] = place(S.a)
    return out


# ------------------------------------------------------------------ ikony i części pokazu
def write_icon(S, name):
    x0, y0, x1, y1 = S.box
    c = S.a[y0:y1, x0:x1].astype(np.float32) / 255.0
    c[..., :3] *= c[..., 3:4]
    k = 38.0 / max(c.shape[:2])
    w, h = max(1, round(c.shape[1] * k)), max(1, round(c.shape[0] * k))
    c = cv2.resize(c, (w, h), interpolation=cv2.INTER_AREA)
    o = np.zeros((40, 40, 4), np.float32)
    o[(40 - h) // 2:(40 - h) // 2 + h, (40 - w) // 2:(40 - w) // 2 + w] = c
    o = P.quantize_image(R._pm_to_u8(o), alarm=S.sym in ("blood", "seal"), grace=S.sym in ("soul", "survivor"))
    Image.fromarray(o, "RGBA").save(os.path.join(WINFX, "icon_%s.png" % name), optimize=True)


def write_skull_eyes(S):
    """Maska 80×60, zaczep (40, 30) = środek pola (kontrakt wygrane_v2) – plamy w oczodołach rysunku."""
    if not S.eyes:
        return
    yy, xx = np.mgrid[0:240, 0:320] / 4.0
    m = np.zeros((240, 320), np.float32)
    for ex, ey, w, h in S.eyes:
        cx, cy = 40 + ex - S.a.shape[1] / 2, 30 + ey - S.a.shape[0] / 2
        m[((xx - cx) / (w * 0.42)) ** 2 + ((yy - cy) / (h * 0.42)) ** 2 < 1] = 1
    m = cv2.resize(m, (80, 60), interpolation=cv2.INTER_AREA)
    m = np.maximum(m, np.clip(cv2.GaussianBlur(m, (0, 0), 3) * 1.2, 0, 1) * 0.7)
    a = (np.clip(m, 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(np.dstack([np.full_like(a, 255), a]), "LA").save(
        os.path.join(WINFX, "sym", "skull_eyes.png"), optimize=True)


# ------------------------------------------------------------------ zapis
def read_tres():
    """Układ wszystkich animacji z istniejącego reels.tres (nakładki _over i symbole spoza --only zostają)."""
    t = open(R.TRES, encoding="utf-8").read()

    def nums(s):
        return [int(float(v)) for v in s.split(",")]
    sub = {i: (nums(r), nums(m)) for i, r, m in re.findall(
        r'id="(AtlasTexture_\d+)"\]\natlas = ExtResource\("\d+"\)\nregion = Rect2\(([^)]*)\)\nmargin = Rect2\(([^)]*)\)', t)}
    out = {}
    for fr, loop, name, sp in re.findall(
            r'"frames": \[(.*?)\],\n"loop": (\w+),\n"name": &"(\w+)",\n"speed": ([\d.]+)', t, re.S):
        f = re.findall(r'"duration": ([\d.]+),\n"texture": SubResource\("(\w+)"\)', fr)
        out[name] = dict(file="reel_%s.png" % name, regions=[sub[s] for _, s in f], durations=[int(float(d)) for d, _ in f],
                         loop=loop == "true", fps=int(float(sp)), big="_big" in name,
                         layer="idle" if name.startswith("idle") else "over" if name.endswith("_over") else "body")
    assert len(out) == 5 * len(R.SYMS), "reels.tres: %d animacji" % len(out)
    return out


def job(args):
    sym, src = args
    t0 = time.time()
    S = Sym(sym, src)
    Image.fromarray(S.a, "RGBA").save(os.path.join(UI, "sym_%s.png" % sym), optimize=True)
    for icon, s in ICONS.items():
        if s == sym:
            write_icon(S, icon)
    if sym == "skull":
        write_skull_eyes(S)
    if sym == "hourglass":
        write_watch_parts()
    runs = {"idle_%s" % sym: [(place(b), d) for b, d in idle_seq(S)]}
    for big in (False, True):
        runs["win_%s%s" % (sym, "_big" if big else "")] = R._merge_runs(win_frames(S, big))
    out = {}
    for name, r in runs.items():
        atlas, regs = R.pack([f for f, _ in r])
        Image.fromarray(atlas, "RGBA").save(os.path.join(R.OUT_DIR, "reel_%s.png" % name), optimize=True)
        idle = name.startswith("idle")
        out[name] = dict(file="reel_%s.png" % name, regions=regs, durations=[int(d) for _, d in r], loop=idle,
                         fps=R.IDLE_HZ if idle else R.FPS, big=name.endswith("_big"), layer="idle" if idle else "body")
    print("%-10s %dx%d px=%d oczodoły=%s szczęka=%s aureola=%d px oś=(%.2f, %.2f)  %.0f s" % (
        sym, S.a.shape[1], S.a.shape[0], S.px, [tuple(round(float(v), 1) for v in e) for e in S.eyes], S.jaw,
        int(S.halo.sum()), *S.axis, time.time() - t0), flush=True)
    halo = None
    if S.halo.any():                                 # środek aureoli względem środka pola
        ys, xs = np.where(S.halo)
        halo = ((xs.min() + xs.max() + 1 - S.a.shape[1]) / 2, (ys.min() + ys.max() + 1 - S.a.shape[0]) / 2)
    return out, sym, S.a.shape[1::-1], halo


SRC_TXT = "generator art/anim_v3/reels_symbole.py (22.12.2026) z rysunków %s"


def patch_static(sizes, rel):
    """Wpisy reel_sym_<s>: rozmiar i źródło – podmiana w tekście tylko tych pól."""
    raw = open(R.ASSETS, encoding="utf-8").read()
    for sym, (w, h) in sizes.items():
        i = raw.index('"id": "reel_sym_%s"' % sym)
        j = raw.index("\n    }", i)
        e = raw[i:j]
        e = re.sub(r'("size": \[\s*)\d+(,\s*)\d+', lambda m: "%s%d%s%d" % (m[1], w, m[2], h), e, count=1)
        e = re.sub(r'"source": "(?:[^"\\]|\\.)*"',
                   lambda m: '"source": ' + json.dumps(SRC_TXT % rel, ensure_ascii=False), e, count=1)
        raw = raw[:i] + e + raw[j:]
    json.loads(raw)
    with open(R.ASSETS, "w", encoding="utf-8") as fh:
        fh.write(raw)


def patch_halo(halo):
    """Zaczep rozbłysku aureoli (maska 70×70, pierścień w jej środku): ReelWinFxSym przesuwa go o −6 px i rośnie
    0,6 → 1,3 wokół zaczepu, więc trafia w aureolę rysunku przy skali ok. 1,2."""
    raw = open(R.ASSETS, encoding="utf-8").read()
    i = raw.index('"id": "reel_winfx_sym_survivor_halo"')
    j = raw.index("\n    }", i)
    ax, ay = round(35 - halo[0] / 1.2, 1), round(35 - (halo[1] + 6) / 1.2, 1)
    e = re.sub(r'("anchor": \[\s*)[\d.]+(,\s*)[\d.]+', lambda m: "%s%s%s%s" % (m[1], ax, m[2], ay), raw[i:j], count=1)
    raw = raw[:i] + e + raw[j:]
    json.loads(raw)
    with open(R.ASSETS, "w", encoding="utf-8") as fh:
        fh.write(raw)


def main():
    opt = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    src = os.path.abspath(opt.get("src", os.path.join(REPO, "art/v3/src/reel_symbols_proba")))
    only = opt["only"].split(",") if "only" in opt else R.SYMS
    miss = [s for s in only if not os.path.exists(os.path.join(src, "sym_%s.png" % s))]
    if miss:
        sys.exit("brak rysunków w %s: %s" % (src, ", ".join(miss)))
    from multiprocessing import Pool
    anims = read_tres()
    sizes = {}
    aureola = None
    with Pool(4) as p:
        for out, sym, size, halo in p.imap_unordered(job, [(s, src) for s in only]):
            anims.update(out)
            sizes[sym] = size
            aureola = halo or aureola
    R.write_tres(anims)
    rel = os.path.relpath(src, REPO)
    ents = R.entries(anims)
    cur = {e["id"]: e for e in json.load(open(R.ASSETS, encoding="utf-8"))["assets"]}
    for e in ents:
        sym = e["id"].split("_")[2]
        e["source"] = "v3: " + SRC_TXT % rel if sym in only and not e["id"].endswith("_over") else cur[e["id"]]["source"]
    make = R.entries
    R.entries = lambda _a: ents
    R.write_assets(anims)
    R.entries = make
    patch_static(sizes, rel)
    if aureola:
        patch_halo(aureola)
    print("gotowe:", rel, "→ teraz: godot --headless --import")


if __name__ == "__main__":
    main()
