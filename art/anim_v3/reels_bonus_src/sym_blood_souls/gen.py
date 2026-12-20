"""Animacje wygranej „na jedno pole” maszyny bonusowej: big_blood (kielich krwi) i big_souls (latarnia dusz).
Szkic poza Godotem – wszystko rysowane kodem, klatka po klatce, na siatce piksela panelu (1 lp = 3 px źródła).

Format taśm identyczny z art/anim_v3/reels_win.py (ta sama maszyneria pakowania): płótno 420x480 px gry,
środek pola w (210, 210), 30 fps, 60 klatek; warstwy win_<id> (płytka + symbol), win_<id>_over (efekty poza polem),
idle_<id> (pętla spoczynku).

Użycie:  python3 gen.py            # taśmy + meta + .tres + podglądy + arkusze
         python3 gen.py tapes      # same taśmy
         python3 gen.py preview    # podglądy z gotowych taśm
"""
import os, sys, math, json, subprocess
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
ART = os.path.normpath(os.path.join(HERE, "..", "_wejscie", "bonus_art"))
os.environ.setdefault("BT_REELS_CACHE", os.path.join(HERE, "tmp", "cache"))
sys.path.insert(0, os.path.join(REPO, "art", "anim_v3"))
sys.path.insert(0, os.path.join(REPO, "art", "anim_v3", "reels_src", "symbols"))
import reels_win as RW                      # maszyneria taśm z repo (pack, _merge_runs, write_tres, _unpack)
from kit import Sym, ramp, hexc, VOID

OUT = os.path.join(HERE, "tapes")
TMP = os.path.join(HERE, "tmp")
FPS, NFR = 30, 60
CAN_W, CAN_H = RW.CAN_W, RW.CAN_H           # 420 x 480
S = RW.S
HIT_F = 9                                   # klatka kulminacji (u = 0,15 jak w zwykłych zestawach)

# ---- układ: płótno logiczne (lp), 1 lp = 3 px źródła; okno pola 4 w panelu = lp x 96..139, y 93..142
LW, LH = 236, 270
OX, OY = 81, 328                            # px źródła panelu = lp * 3 + (OX, OY)
CX, CY = 118, 118                           # środek pola (granica kolumn 117|118)
WX0, WX1, WY0, WY1 = 96, 140, 93, 143       # okno pola (lp, prawy/dolny brzeg wyłączny)
SYM_X, SYM_Y = 98, 95                       # lewy górny róg symbolu 40x46 lp
BOX = (433.5 - 210 / S - OX, 680.5 - 210 / S - OY, 433.5 + (CAN_W - 210) / S - OX, 680.5 + (CAN_H - 210) / S - OY)

# ---- palety (jak w bonus_art/base.py i zestawach blood/soul)
BLOOD = ramp('#2e0f13', '#5e1418', '#8c181b', '#b01d1d', '#d6453c')
R6 = ramp('#2a0a10', '#560d15', '#84121a', '#b01820', '#d22a2a', '#ee5646')
CLOT, DARK, MID, RED, LIT, HOT = R6
SPEC = hexc('#ffd6cc'); WHITE = hexc('#fff3ec'); DEEPR = hexc('#170609')
STEEL = ramp('#2c2b37', '#4b4a5a', '#77758a', '#a7a5b8', '#d6d4e0')
SOUL = ramp('#56615c', '#8fa594', '#c2d4bf', '#e6efdd', '#f8fbf0')
GREEN = ramp('#2f5a34', '#4f8a4c', '#74b563', '#9ad37f', '#c9f0a8')
GLASSR = ramp('#0e1a14', '#16281c', '#1e3a26', '#2c5234')
GDEEP = hexc('#0b1712'); GDARK = hexc('#143024'); GMID = hexc('#1f4a34')
DEEP = hexc('#0d0c0f')
GOLD = hexc('#e4c877')


def clamp(x, a=0.0, b=1.0): return max(a, min(b, x))
def lin(a, b, x): return clamp((x - a) / float(b - a)) if b != a else float(x >= b)
def eo(x): x = clamp(x); return 1 - (1 - x) ** 3
def ei(x): x = clamp(x); return x ** 3
def eio(x): x = clamp(x); return x * x * (3 - 2 * x)
def eback(x, s=1.70158): x = clamp(x); return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2
def mix(c0, c1, t): return tuple(int(round(a + (b - a) * t)) for a, b in zip(c0, c1))
def hsh(*k):
    """Deterministyczny pseudolos 0..1 z krotki liczb."""
    v = 0.0
    for i, x in enumerate(k): v += (x + 1.0) * (12.9898 + 78.233 * i)
    v = math.sin(v) * 43758.5453
    return v - math.floor(v)


# ================================================================== warstwa rysunkowa (lp)
class Lay:
    """Bufor RGBA w pikselach logicznych. `sol` = piksele brył (dostaną ciemny obrys)."""
    def __init__(s):
        s.c = np.zeros((LH, LW, 3), np.float32); s.a = np.zeros((LH, LW), np.float32); s.sol = np.zeros((LH, LW), bool)

    def mask(s, m, col, a=1.0, sol=False):
        if a >= 1.0:
            s.c[m] = col; s.a[m] = 1.0
        else:
            aa = s.a[m]; na = a + aa * (1 - a)
            s.c[m] = (np.array(col, np.float32) * a + s.c[m] * (aa * (1 - a))[:, None]) / np.maximum(na, 1e-5)[:, None]
            s.a[m] = na
        if sol: s.sol |= m

    def blk(s, x, y, w, h, col, a=1.0, sol=True):
        x = int(round(x)); y = int(round(y)); x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, LW), min(y + h, LH)
        if x1 <= x0 or y1 <= y0: return
        m = np.zeros((LH, LW), bool); m[y0:y1, x0:x1] = True; s.mask(m, col, a, sol)

    def px(s, x, y, col, a=1.0, sol=True):
        x = int(round(x)); y = int(round(y))
        if 0 <= x < LW and 0 <= y < LH:
            if a >= 1.0: s.c[y, x] = col; s.a[y, x] = 1.0
            else:
                aa = s.a[y, x]; na = a + aa * (1 - a)
                s.c[y, x] = (np.array(col, np.float32) * a + s.c[y, x] * aa * (1 - a)) / max(na, 1e-5); s.a[y, x] = na
            if sol: s.sol[y, x] = True

    def disc(s, x, y, r, col, a=1.0, sol=True):
        if r <= 0.6: return s.px(x, y, col, a, sol)
        x0, y0, x1, y1 = int(x - r - 1), int(y - r - 1), int(x + r + 2), int(y + r + 2)
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, LW), min(y1, LH)
        if x1 <= x0 or y1 <= y0: return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        m = np.zeros((LH, LW), bool); m[y0:y1, x0:x1] = (xx - x) ** 2 + (yy - y) ** 2 <= r * r
        s.mask(m, col, a, sol)

    def line(s, x0, y0, x1, y1, col, w=1, a=1.0, sol=True):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / float(n); s.blk(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, w, w, col, a, sol)

    def poly(s, pts, col, a=1.0, sol=True):
        m = np.zeros((LH, LW), np.uint8); cv2.fillPoly(m, [np.array(pts, np.int32)], 1); s.mask(m > 0, col, a, sol)

    def sprite(s, spr, x, y, sol=True, alpha=1.0):
        """spr: uint8 HxWx4 (lp), (x, y) = lewy górny róg."""
        h, w = spr.shape[:2]; x = int(round(x)); y = int(round(y))
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, LW), min(y + h, LH)
        if x1 <= x0 or y1 <= y0: return
        sp = spr[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32)
        a = sp[..., 3] / 255.0 * alpha
        aa = s.a[y0:y1, x0:x1]; na = a + aa * (1 - a)
        s.c[y0:y1, x0:x1] = (sp[..., :3] * a[..., None] + s.c[y0:y1, x0:x1] * (aa * (1 - a))[..., None]) / np.maximum(na, 1e-5)[..., None]
        s.a[y0:y1, x0:x1] = na
        if sol: s.sol[y0:y1, x0:x1] |= a > 0.99

    def outline(s, col=DEEP, a=1.0):
        """Ciemny obrys 1 lp wokół brył (pod bryłami, nad poświatami)."""
        k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
        ring = (cv2.dilate(s.sol.astype(np.uint8), k4) > 0) & ~s.sol
        s.mask(ring, col, a, False)

    def clip(s, m):
        s.a[~m] = 0; s.sol &= m

    def over(s, o):
        a = o.a; na = a + s.a * (1 - a)
        s.c = (o.c * a[..., None] + s.c * (s.a * (1 - a))[..., None]) / np.maximum(na, 1e-5)[..., None]
        s.a = na; s.sol |= o.sol

    def rgba(s):
        return np.dstack([np.clip(s.c, 0, 255), np.clip(s.a, 0, 1) * 255.0])


def _oct_src():
    """Maska wnętrza płytki (ośmiokąt) w px źródła płótna."""
    m = np.zeros((LH * 3, LW * 3), np.uint8)
    x0, y0, x1, y1 = 369 - OX, 607 - OY, 499 - OX, 755 - OY; c = 12
    cv2.fillPoly(m, [np.array([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)], np.int32)], 1)
    return m > 0
OCT = _oct_src()
WIN_LP = np.zeros((LH, LW), bool); WIN_LP[WY0:WY1, WX0:WX1] = True
_yy, _xx = np.mgrid[0:LH, 0:LW]


def up3(a): return np.repeat(np.repeat(a, 3, 0), 3, 1)


def compose(parts):
    """parts: [(Lay, clip_do_okna)] od spodu. -> RGBA float (px źródła, straight)."""
    c = np.zeros((LH * 3, LW * 3, 3), np.float32); al = np.zeros((LH * 3, LW * 3), np.float32)
    for lay, clip in parts:
        oc = up3(lay.c); oa = up3(lay.a)
        if clip: oa = oa * OCT
        na = oa + al * (1 - oa)
        c = (oc * oa[..., None] + c * (al * (1 - oa))[..., None]) / np.maximum(na, 1e-5)[..., None]; al = na
    return np.dstack([c, al * 255.0])


def to_game(src_rgba, sat=0.94, tint=(0.98, 0.95, 0.98), soften=0.6):
    """Dopasowanie do panelu (jak grade() symboli: lekkie przygaszenie + zmiękczenie) i skala gry (BOX)."""
    a = src_rgba.astype(np.float32).copy()
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    ch = []
    for i in range(4):
        im = Image.fromarray(np.ascontiguousarray(pm[..., i]), "F")
        ch.append(np.asarray(im.resize((CAN_W, CAN_H), Image.BOX, box=BOX)))
    p = np.dstack(ch); al = np.clip(p[..., 3], 0, 255)
    rgb = np.where(al[..., None] > 0.05, p[..., :3] / np.maximum(al[..., None] / 255.0, 1e-4), 0)
    out = np.clip(np.dstack([rgb, al]) + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] < 3] = 0
    return out


def fin(s, shadow=True):
    """Sym -> RGBA lp (obrys void + cień), bez przycinania."""
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    out = cv2.dilate(a, k4) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    if shadow:
        sh = np.zeros_like(out); sh[1:, 1:] = out[:-1, :-1]; res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[a > 0, :3] = s.rgb[a > 0]; res[a > 0, 3] = 255
    return res


def brighten(spr, t, col=WHITE):
    o = spr.astype(np.float32); m = o[..., 3] > 200
    o[m, :3] = o[m, :3] * (1 - t) + np.array(col, np.float32) * t
    return o.astype(np.uint8)


def _noise_tex(seed, n=64):
    rs = np.random.RandomState(seed)
    a = rs.rand(n // 4, n // 4).astype(np.float32)
    a = cv2.resize(np.tile(a, (3, 3)), (n * 3, n * 3), interpolation=cv2.INTER_CUBIC)[n:2 * n, n:2 * n]
    return (a - a.min()) / (a.max() - a.min())
NZ1 = _noise_tex(5); NZ2 = _noise_tex(9)
def nz(tex, x, y):
    return tex[np.mod(np.round(y).astype(int), 64), np.mod(np.round(x).astype(int), 64)]


def ring(L, cx, cy, r, cols, squash=1.0, dash=1.0, seed=0, w=1):
    """Pierścień fali uderzeniowej z klocków; dash < 1 = przerywany (gaśnie)."""
    n = max(int(2 * math.pi * r / 1.0), 8)
    for i in range(n):
        if hsh(i, seed) > dash: continue
        an = 2 * math.pi * i / n
        L.blk(cx + math.cos(an) * r, cy + math.sin(an) * r * squash, w, w, cols[i % len(cols)], sol=False)


# ================================================================== KIELICH KRWI
SX, SY = 10, 18                              # przesunięcie rysunku w płótnie Sym (zapas na pęcznienie i krople)
_CH = {}
def chalice(heap=0.0, dr=(1.0, 1.0, 1.0, 1.0), drop=0.0, flow=0.0, glint=0, bead=None):
    """Kielich (rysunek jak sym_big_blood). heap: pęcznienie krwi 0..1, dr: mnożniki długości zacieków,
    drop: przesunięcie kropli nad kielichem w górę (None = brak), flow: 0..1 strugi przelewające się przez brzeg,
    bead: (x, y) kropla odrywająca się (idle)."""
    key = (round(heap, 2), tuple(round(v, 2) for v in dr), None if drop is None else round(drop, 1), round(flow, 2), glint, bead)
    if key in _CH: return _CH[key]
    s = Sym(60, 76, seed=2); X, Y = SX, SY
    bowl = (s.ellipse(20 + X, 15 + Y, 13.5, 16) & s.rect(X, 15 + Y, 40 + X, 34 + Y)) | s.ellipse(20 + X, 15 + Y, 13.8, 3.4)
    stem = s.rect(18 + X, 29 + Y, 22 + X, 40 + Y) | s.ellipse(20 + X, 34.5 + Y, 4.4, 2.4)
    foot = s.poly([(10 + X, 44 + Y), (30 + X, 44 + Y), (24 + X, 38.5 + Y), (16 + X, 38.5 + Y)]) | s.rect(9.5 + X, 42.5 + Y, 30.5 + X, 45 + Y)
    s.part(stem | foot, STEEL, R=3.5, bulge=0.9, noise=0.05)
    s.part(bowl, STEEL, R=9, bulge=0.9, noise=0.06)
    s.shift(s.rect(X, 20.5 + Y, 40 + X, 22 + Y) & bowl, -1)
    hh = 5.5 + 6.5 * heap
    hp = (s.ellipse(20 + X, 14 + Y, 12 + 1.2 * heap, hh) & s.rect(0, 0, 60, 15 + Y)) | s.ellipse(20 + X, 14.6 + Y, 12 + 0.8 * heap, 2.6)
    s.part(hp, BLOOD, R=6 + 2.5 * heap, bulge=0.9, seam=VOID, bias=0.12)
    def drip(x, y0, ln, r=1.6):
        if ln < 1.5: return
        m = s.chain([(x, y0, r * 0.7), (x, y0 + ln - r, r * 0.75), (x, y0 + ln, r)])
        s.part(m, BLOOD, R=r, bulge=1.0, bias=0.1); s.px([(int(x - 0.6), int(y0 + ln - 0.5))], BLOOD[4])
    for (x, l), k in zip(((8.6, 15), (12.5, 8), (30.6, 20), (26, 6)), dr):
        drip(x + X, 15 + Y, min(l * k, 29.5))
    if flow > 0:                                 # strugi przez brzeg: grube, po obu bokach i przodem
        for x, l, r in ((6.4, 30, 2.2), (33.6, 30, 2.2), (16.5, 22, 1.9), (22.5, 26, 2.0), (19.5, 12, 1.5)):
            drip(x + X, 14.5 + Y, l * flow, r)
    if drop is not None:
        d = s.chain([(21 + X, 5.5 + Y - drop, 2.6), (21 + X, 1.5 + Y - drop, 0.6)]); s.part(d, BLOOD, R=2.6, bias=0.1)
    if bead is not None:
        d = s.chain([(bead[0] + X, bead[1] + Y, 1.5), (bead[0] + X, bead[1] + Y - 2.5, 0.5)]); s.part(d, BLOOD, R=1.5, bias=0.1)
    gx = (15, 18, 22, 25)[glint % 4]
    s.px([(gx + X, int(11 + Y - 5 * heap)), (gx + 1 + X, int(10 + Y - 5 * heap)), (gx + 2 + X, int(10 + Y - 5 * heap))], hexc('#f6c9c0'))
    s.part(s.ellipse(20 + X, 26 + Y, 2.2), BLOOD, R=2.2, seam=STEEL[0], bias=0.15)
    _CH[key] = fin(s)
    return _CH[key]


sys.path.insert(0, os.path.join(REPO, "art", "anim_v3", "reels_src"))
import restyle as _RS                        # 18.12.2026: farba w stylu ikon zakładek (reels_src/restyle.py)
chalice = _RS.wrap(chalice, "big_blood")


def put_chalice(L, spr, dx=0, dy=0):
    L.sprite(spr, SYM_X - SX + dx, SYM_Y - SY + dy, sol=False)


BOWL_Y = SYM_Y + 12                           # poziom krwi w czaszy (lp) – stąd bije gejzer
# --- cząstki krwi: (start_f, x0, y0, vx, vy, rozmiar)
G = 0.42                                      # grawitacja lp/klatkę^2
def _blood_particles():
    P = []
    rs = np.random.RandomState(31)
    for i in range(22):                       # korona uderzenia: duże krople lecą wysoko
        an = math.radians(-90 + (i - 10.5) * 7.5 + rs.uniform(-4, 4)); sp = rs.uniform(5.5, 9.6)
        P.append((HIT_F, CX + rs.uniform(-5, 5), BOWL_Y - 2, math.cos(an) * sp * 0.42, math.sin(an) * sp * 0.9, int(rs.choice([2, 3, 3, 4]))))
    for i in range(30):                       # mgiełka
        an = math.radians(rs.uniform(-170, -10)); sp = rs.uniform(2.5, 7.5)
        P.append((HIT_F + int(rs.randint(0, 3)), CX + rs.uniform(-7, 7), BOWL_Y - 2, math.cos(an) * sp * 0.5, math.sin(an) * sp, 1))
    for f in range(HIT_F + 2, 42):            # krople odrywające się od szczytu gejzeru
        for j in range(3):
            an = math.radians(rs.uniform(-150, -30)); sp = rs.uniform(1.5, 4.6)
            P.append((f, CX + rs.uniform(-6, 6), None, math.cos(an) * sp * 0.8, math.sin(an) * sp, int(rs.choice([1, 1, 2, 2, 3]))))
    for i in range(14):                       # fala uderza w ścianę pola – chlust za ramę (prawa strona, potem lewa)
        P.append((16 + int(rs.randint(0, 2)), WX1 - 2, WY1 - 26 + rs.uniform(-4, 6), rs.uniform(0.5, 2.2), rs.uniform(-5.2, -1.5), int(rs.choice([1, 2, 2, 3]))))
    for i in range(9):
        P.append((23 + int(rs.randint(0, 2)), WX0 + 1, WY1 - 22 + rs.uniform(-4, 6), -rs.uniform(0.5, 2.0), rs.uniform(-4.2, -1.2), int(rs.choice([1, 2, 2]))))
    return P
BP = _blood_particles()


def geyser_h(f):
    """Wysokość słupa krwi nad czaszą (lp)."""
    if f < HIT_F: return 0.0
    t = f - HIT_F
    up = 74 * eback(lin(0, 6, t), 2.2)
    pulse = 5 * math.sin(t * 0.9) * lin(6, 10, t)
    down = 1 - eio(lin(27, 37, t))
    return max((up + pulse) * down, 0.0)


def drop(L, x, y, vx, vy, sz, fade=1.0):
    """Kropla z ogonem wzdłuż prędkości."""
    sp = math.hypot(vx, vy)
    if sz <= 1:
        L.px(x, y, LIT if fade > 0.5 else MID, sol=False)
        if sp > 3: L.px(x - vx / sp, y - vy / sp, MID, sol=False)
        return
    n = int(min(sp * 1.1, 9)) if sz >= 2 else 0
    for i in range(n, 0, -1):
        t = i / float(max(n, 1)); w = 1 if t > 0.45 or sz == 2 else 2
        L.blk(x - vx / sp * i + (sz - w) * 0.5, y - vy / sp * i + (sz - w) * 0.5, w, w, MID if t > 0.5 else RED)
    if sz == 2:
        L.blk(x, y, 2, 2, RED); L.px(x, y, HOT)
    elif sz == 3:
        L.blk(x, y, 3, 3, RED); L.px(x + 2, y + 2, MID); L.px(x, y, LIT); L.px(x + 1, y, HOT); L.px(x, y + 1, SPEC)
    else:
        L.blk(x + 1, y, 2, 4, RED); L.blk(x, y + 1, 4, 2, RED); L.px(x + 2, y + 3, MID); L.px(x + 3, y + 2, MID)
        L.px(x + 1, y, LIT); L.px(x + 1, y + 1, SPEC); L.px(x, y + 1, HOT)


def blood_frame(f):
    """-> (body RGBA src, over RGBA src) dla klatki f wygranej big_blood."""
    u = f / float(NFR - 1)
    under, sym, front, over = Lay(), Lay(), Lay(), Lay()
    env = lin(0, 6, f) * (1 - lin(52, 58, f))                     # obwiednia „pole żyje”
    # ---------------- płytka: przyciemnienie i czerwień, błysk
    if env > 0:
        under.mask(WIN_LP, DEEPR, 0.62 * env)
        # zacieki po tylnej ścianie pola (spływają od góry)
        for i in range(9):
            x = WX0 + 3 + int(hsh(i, 1) * 38); d = 11 + hsh(i, 2) * 12
            ln = (WY1 - WY0) * eo(lin(d, d + 14, f)) * (0.45 + 0.55 * hsh(i, 3))
            if ln > 1:
                w = 1 + int(hsh(i, 4) > 0.55)
                under.blk(x, WY0, w, int(ln), DARK, 0.9 * env, sol=False); under.blk(x, WY0, 1, int(ln * 0.6), MID, 0.9 * env, sol=False)
                under.blk(x - 0, WY0 + int(ln) - 1, w + 1, 2, MID, env, sol=False)
        # pulsujący żar wokół kielicha
        pr = 15 + 3 * math.sin(f * 0.8)
        d2 = ((_xx - CX) / 1.0) ** 2 + ((_yy - (CY - 4)) / 1.1) ** 2
        for rr, a in ((pr + 7, 0.20), (pr, 0.26), (pr - 6, 0.30)):
            under.mask((d2 < rr * rr) & WIN_LP, DARK if rr > pr - 3 else MID, a * env)
    if f in (HIT_F, HIT_F + 1):
        under.mask(WIN_LP, WHITE if f == HIT_F else HOT, 0.92 if f == HIT_F else 0.55)

    # ---------------- kielich
    if f < HIT_F:                              # zapowiedź: krew wzbiera, kielich drży, zacieki rosną
        a = f / float(HIT_F)
        heap = eio(a); amp = 1 if f >= 3 else 0
        dx = amp * (1 if f % 2 else -1) if f >= 2 else 0
        dy = 1 if f >= 7 else 0               # przysiad przed wybuchem
        spr = chalice(heap=heap, dr=(1 + 0.5 * a, 1 + 1.6 * a, 1 + 0.3 * a, 1 + 2.4 * a), drop=min(2.0 * a, 1.9), flow=0.0, glint=f // 2)
        if f == HIT_F - 1: spr = brighten(spr, 0.25, SPEC)
        put_chalice(sym, spr, dx, dy)
    elif f < 56:
        t = f - HIT_F
        fl = eo(lin(0, 8, t)) * (1 - eio(lin(32, 44, t)))
        heap = 1.0 - 0.75 * lin(0, 3, t) + 0.12 * math.sin(t * 1.1) * fl
        heap = heap * (1 - lin(36, 46, t)) if t > 36 else heap
        k = 1 + 0.5 * fl
        spr = chalice(heap=max(heap, 0.0), dr=(k, 1 + 1.5 * fl, 1 + 0.3 * fl, 1 + 2.2 * fl), drop=None,
                      flow=round(fl * (0.9 + 0.1 * math.sin(t * 0.7)), 2), glint=f // 2)
        jump = (-3, -4, -2, -1, 1, 0)[t] if t < 6 else 0
        if t == 0: spr = brighten(spr, 0.7)
        elif t == 1: spr = brighten(spr, 0.3, SPEC)
        put_chalice(sym, spr, (1 if t % 2 else -1) * (1 if 6 <= t < 30 and t % 3 == 0 else 0), jump)
    else:                                      # powrót do spoczynku: kropla nad kielichem zbiera się na nowo
        t = f - 56
        spr = chalice(heap=0.0, dr=(1, 1, 1, 1), drop=(None, -2.0, -1.0, 0.0)[t], glint=0)
        put_chalice(sym, spr)

    # ---------------- zalanie pola: fala wpada z lewej, odbija się, poziom rośnie i opada
    lvl = 27 * eo(lin(10, 24, f)) * (1 - eio(lin(42, 55, f)))     # wysokość krwi od dna okna (lp)
    if lvl > 0.3 or 10 <= f <= 30:
        xs = np.arange(WX0, WX1)
        t = f - 10
        surf = np.full(len(xs), float(lvl))
        calm = 1 - lin(26, 40, f)
        surf += (1.1 + 1.9 * calm) * np.sin(xs * 0.24 - f * 0.75) * min(lvl / 6.0, 1) + 0.7 * np.sin(xs * 0.5 + f * 0.5) * min(lvl / 6.0, 1)
        # grzywa fali: biegnie w prawo (kl. 10–16), odbita w lewo (16–23), jeszcze raz w prawo (23–30)
        for (f0, f1, xa, xb, hgt) in ((10, 16, WX0 - 6, WX1 - 1, 17), (16, 23, WX1 - 1, WX0, 11), (23, 30, WX0, WX1 - 4, 6)):
            if f0 <= f <= f1 + 2:
                p = (f - f0) / float(f1 - f0); xc = xa + (xb - xa) * p
                hh = hgt * math.sin(min(p, 1.0) * math.pi * 0.85 + 0.25) * (1 - lin(f1, f1 + 2, f))
                d = (xs - xc) * (1 if xb > xa else -1)
                surf += hh * np.where(d < 0, np.exp(-(d / 9.0) ** 2), np.exp(-(d / 3.2) ** 2))
        surf = np.clip(surf, 0, WY1 - WY0 - 2)
        for i, x in enumerate(xs):
            h = int(round(surf[i]))
            if h <= 0: continue
            yt = WY1 - h
            front.blk(x, yt, 1, h, MID, sol=False)
            # pasma w głębi: ciemniejsze niżej, falujące
            b1 = yt + 3 + int(1.5 * math.sin(x * 0.5 + f * 0.5)); b2 = yt + 9 + int(2 * math.sin(x * 0.33 - f * 0.4))
            if b1 < WY1: front.blk(x, b1, 1, WY1 - b1, DARK if (x + f // 2) % 7 else MID, sol=False)
            if b2 < WY1: front.blk(x, b2, 1, WY1 - b2, CLOT, sol=False)
            front.px(x, yt, HOT, sol=False)
            if h > 2: front.px(x, yt + 1, LIT if (x * 3 + f) % 5 else RED, sol=False)
            if h > 3: front.px(x, yt + 2, RED, sol=False)
        # piana na grzbietach i bąble
        for i in range(1, len(xs) - 1):
            if surf[i] > surf[i - 1] + 0.6 and surf[i] >= surf[i + 1] and surf[i] > 3 and hsh(i, f // 2) > 0.35:
                front.px(xs[i], WY1 - int(round(surf[i])), SPEC, sol=False)
                front.px(xs[i], WY1 - int(round(surf[i])) - 1, HOT, sol=False)
        for i in range(7):
            ph = (f * 0.45 + i * 3.1) % 9.0; x = WX0 + 4 + int(hsh(i, 7) * 36)
            hgt = surf[x - WX0]
            if hgt > 8 and ph < hgt - 3:
                y = WY1 - 2 - ph * (hgt - 4) / 9.0
                front.px(x, y, RED, sol=False); front.px(x, y - 1, LIT if ph > 5 else RED, sol=False)

    # ---------------- NAD polami
    H = geyser_h(f)
    top = BOWL_Y - H
    if f in (HIT_F - 1,):                      # zapowiedź: krótkie igły światła
        for i in range(8):
            an = i * math.pi / 4 + 0.3
            over.line(CX + math.cos(an) * 26, CY - 6 + math.sin(an) * 28, CX + math.cos(an) * 30, CY - 6 + math.sin(an) * 32, HOT, sol=False)
    if HIT_F <= f <= HIT_F + 2:                # promienie uderzenia
        t = f - HIT_F
        for i in range(14):
            an = i * 2 * math.pi / 14 + 0.22
            r0 = 30 + 9 * t + 4 * (i % 2); r1 = r0 + (16, 12, 6)[t] + 5 * (i % 3)
            over.line(CX + math.cos(an) * r0, CY - 4 + math.sin(an) * r0 * 1.05, CX + math.cos(an) * r1, CY - 4 + math.sin(an) * r1 * 1.05,
                      (WHITE, SPEC, HOT)[t], w=2 if t == 0 else 1, sol=False)
    if HIT_F <= f <= HIT_F + 9:                # fale uderzeniowe (dwie)
        t = f - HIT_F
        ring(over, CX, CY - 2, 26 + 34 * eo(t / 9.0), (HOT, LIT, RED), 1.05, dash=1 - 0.085 * t, seed=f, w=2 if t < 4 else 1)
        if t >= 2: ring(over, CX, CY - 2, 20 + 26 * eo((t - 2) / 7.0), (RED, MID), 1.05, dash=0.9 - 0.11 * (t - 2), seed=f + 50)

    if H > 2:                                  # słup krwi
        # dwa boczne strumienie (niższe, odchylone) – za słupem głównym
        for sg in (-1, 1):
            Hs = H * (0.52 + 0.05 * math.sin(f * 0.8 + sg))
            for y in range(int(BOWL_Y - Hs), BOWL_Y + 1):
                v = (BOWL_Y - y) / max(Hs, 1.0)
                x = CX + sg * (5 + 15 * v ** 1.5 + 0.8 * math.sin(y * 0.3 + f * 1.2))
                hw = 2.9 - 1.6 * v
                over.blk(x - hw, y, max(int(round(hw * 2)), 1), 1, MID if sg > 0 else RED)
                if (y + f * 4) % 7 < 3: over.px(x - hw, y, LIT)
            over.disc(CX + sg * (20 + 0.8 * math.sin(f * 1.2)), BOWL_Y - Hs, 2.2, RED); over.px(CX + sg * 20 - 1, BOWL_Y - Hs - 1, HOT)
        for y in range(int(top), BOWL_Y + 1):
            v = (BOWL_Y - y) / max(H, 1.0)     # 0 u dołu, 1 u szczytu
            hw = 6.0 - 2.4 * v ** 0.7 + 0.55 * math.sin(y * 0.26 + f * 1.5) + 2.4 * (1 - lin(0, 0.1, v))
            sway = 1.2 * math.sin(y * 0.09 - f * 0.5) * v
            xl = int(round(CX - hw + sway)); xr = int(round(CX + hw + sway))
            over.blk(xl, y, xr - xl, 1, RED)
            over.blk(xl, y, 1, 1, LIT); over.blk(xr - 3, y, 3, 1, MID); over.blk(xr - 1, y, 1, 1, DARK)
            ph = (y + f * 5) % 13                # smugi pędzące w górę
            if ph < 7: over.px(xl + 1, y, HOT)
            if ph < 4: over.px(xl + 2, y, SPEC)
            if (y + f * 4) % 9 < 5 and xr - xl > 6: over.px(xl + 4, y, LIT)
            if (y + f * 6) % 15 < 6 and xr - xl > 7: over.px(xl + 5 + (y // 5) % 2, y, HOT)
            if (y * 2 + f * 5) % 13 < 6 and xr - xl > 7: over.px(xr - 4, y, DARK)
        # grzyb u szczytu
        cw = 10 + 2.0 * math.sin(f * 1.1); sway = 1.2 * math.sin(top * 0.09 - f * 0.5)
        for (dx, dy, r, c) in ((0, 0, cw * 0.62, RED), (-cw * 0.6, 2, cw * 0.42, RED), (cw * 0.6, 2, cw * 0.42, MID), (-2, -2, cw * 0.4, LIT), (cw * 0.25, 3, cw * 0.3, MID),
                               (-cw * 0.95, 5, cw * 0.22, RED), (cw * 0.95, 5, cw * 0.22, MID)):
            over.disc(CX + sway + dx, top + dy, r, c)
        over.blk(CX + sway - 5, top - 4, 3, 1, SPEC); over.blk(CX + sway - 6, top - 3, 1, 2, SPEC); over.px(CX + sway - 3, top - 2, HOT)
        # bryzgi u podstawy (krew bije z czaszy)
        for i in range(6):
            ph = (f * 0.9 + i * 1.7) % 4.0; sg = -1 if i % 2 else 1
            over.blk(CX + sg * (8 + ph * 2.2 + i % 3), BOWL_Y - 1 - (2.6 * ph - 0.75 * ph * ph) * 1.6, 2 if ph < 2 else 1, 2 if ph < 2 else 1, LIT if ph < 1.5 else RED)

    # łuki fontanny: wstęgi krwi opadające parasolem ze szczytu
    if f >= HIT_F + 2:
        streams = [(-1, 0.95, -3.3), (-1, 1.55, -2.5), (-1, 2.15, -1.5), (-1, 0.45, -3.9), (1, 1.0, -3.2), (1, 1.6, -2.4), (1, 2.2, -1.4), (1, 0.5, -4.0)]
        for j, (sg, vx, vy) in enumerate(streams):
            prev = None
            for ai in range(0, 120):
                a = ai * 0.33                   # wiek próbki (klatki)
                e = f - a                       # klatka emisji
                if e < HIT_F + 2 or e > 41 - (j % 4) * 1.5: prev = None; continue
                He = geyser_h(e)
                if He < 12: prev = None; continue
                wob = 1 + 0.10 * math.sin(e * 0.33 + j * 2.1)
                x = CX + sg * (4 + vx * wob * a); y = BOWL_Y - He + 2 + vy * wob * a + 0.5 * G * a * a
                if y > 200 or abs(x - CX) > 50: break
                w = 3 if a < 7 else (2 if a < 19 else 1)
                gap = a > 15 and hsh(int(e * 1.5), j) < lin(15, 30, a) * 0.9      # wstęga rwie się w krople
                if gap or (f > 51 and hsh(ai, j, f) < lin(51, 57, f)): continue
                col = RED if a < 17 else MID
                over.blk(x, y, w, w, col)
                if w >= 2: over.px(x, y, LIT if (int(e * 2) + j) % 4 else HOT)
                if w == 3: over.px(x + 2, y + 2, MID); over.px(x + 1, y, HOT if (int(e) + j) % 3 == 0 else LIT)

    # krople (korona uderzenia, mgiełka, odpryski ze szczytu, chlust fali za ramę)
    for (f0, x0, y0, vx, vy, sz) in BP:
        a = f - f0
        if a < 0: continue
        if y0 is None:
            He = geyser_h(f0)
            if He < 10: continue
            y0 = BOWL_Y - He
        x = x0 + vx * a; y = y0 + vy * a + 0.5 * G * a * a
        vyy = vy + G * a
        if y > LH - 6 or x < 2 or x > LW - 4 or y < 1: continue
        if y > 204 or abs(x - CX) > 50: continue
        fade = 1 - lin(178, 204, y)
        if abs(x - CX) > 42 and sz > 1: sz -= 1
        if sz >= 2 and fade < 0.5: sz -= 1
        if f > 50 and sz > 1: sz -= 1
        if f >= 57: continue
        drop(over, x, y, vx, vyy, sz, fade)

    # zacieki spod pola po ramie (pole się przelewa)
    for i in range(10):
        x = WX0 + 2 + int(hsh(i, 11) * 39); d = 17 + hsh(i, 12) * 12; lmax = 9 + hsh(i, 13) * 34; w = 1 + int(hsh(i, 14) > 0.5)
        if f < d: continue
        ln = lmax * eo(lin(d, d + 16, f))
        slide = 1.5 * lmax * ei(lin(44, 57, f))
        y0 = WY1 + 1 + slide; ln = max(ln - slide * 0.55, 0)
        if ln >= 2 and f < 57:
            over.blk(x, y0, w, int(ln), MID); over.blk(x, y0, 1, int(ln), RED)
            over.blk(x - 1, y0 + int(ln) - 2, w + 2, 2, RED); over.px(x - 1, y0 + int(ln) - 2, HOT)
    # przelana krawędź: krew stoi na dolnej listwie ramy, gdy poziom wysoki
    if lvl > 14:
        sp = eo(lin(14, 24, lvl))
        wdt = int((WX1 - WX0 - 6) * sp)
        over.blk(CX - wdt // 2, WY1, wdt, 2, RED, sol=False); over.blk(CX - wdt // 2, WY1, wdt, 1, LIT, sol=False)

    if f >= 57: over = Lay()
    over.outline(DEEPR)
    front.outline(DEEPR)
    body = compose([(under, True), (sym, False), (front, True)])
    return body, compose([(over, False)])


def blood_idle(i, n=24):
    """Pętla spoczynku (10 fps, 24 klatki): kropla nad kielichem pulsuje, z prawego zacieku odrywa się kropla, błysk wędruje."""
    sym = Lay()
    bead = None; k3 = 1.0
    if 6 <= i < 10: k3 = 1.0 + 0.03 * (i - 5)                    # zaciek rośnie
    elif 10 <= i < 16:                                           # kropla leci do stopy kielicha
        t = i - 10; bead = (30.6, 36 + 0.8 * t + 0.35 * t * t); k3 = 0.9 + 0.02 * t
        if bead[1] > 45: bead = None
    dp = (0, 0, 0.5, 1.0, 0.5, 0)[i % 6] if i >= 16 else 0
    g = 0 if i < 2 or i > 8 else (i - 1) // 2
    sym.sprite(chalice(dr=(1, 1, k3, 1), drop=dp, glint=g % 4, bead=None if bead is None else (bead[0], round(bead[1], 1))), SYM_X - SX, SYM_Y - SY, sol=False)
    return compose([(sym, False)])


# ================================================================== LATARNIA DUSZ
LXo, LYo = 10, 26
_LN = {}
def lantern(flame=0.0, fv=0, glass=True, cracks=0, cap=0.0, opened=False, face=True, motes=0, blink=False, show_flame=True, nocap=False, onlycap=False):
    """Latarnia (rysunek jak sym_big_souls). flame: 0..1 płomień rośnie i jaśnieje; fv: wariant migotania;
    cracks: 0..3 pęknięcia szybki; opened: bez szybki, pręty odgięte, daszek uniesiony o `cap` lp."""
    key = (round(flame, 2), fv, glass, cracks, round(cap, 1), opened, face, motes, blink, show_flame, nocap, onlycap)
    if key in _LN: return _LN[key]
    s = Sym(60, 80, seed=3); X, Y = LXo, LYo
    cy = -cap
    if glass and not onlycap:
        g = s.rect(11.5 + X, 16 + Y, 28.5 + X, 37 + Y)
        gr = GLASSR if flame < 0.5 else [mix(c, GREEN[1], 0.45 * flame) for c in GLASSR]
        s.part(g, gr, R=8, bulge=0.5, bias=0.1 + 0.25 * flame)
    if show_flame and not onlycap:
        k = 1 + 0.55 * flame; wob = (0, 0.7, -0.6, 0.3)[fv % 4]; tip = (0, -1.0, 0.6, -0.4)[fv % 4]
        fl = s.chain([(20 + X, 31 + Y, 5.6 * min(k, 1.3)), (19 + wob + X, 25 - 2 * flame + Y, 3.8 * k), (20.5 - wob + X, 20.5 - 2 * flame + Y, 1.8 * k), (21.5 + wob + X, 17.8 + tip - 1.2 * flame + Y, 0.6 + flame)])
        if glass: fl &= s.rect(11.5 + X, 16 + Y, 28.5 + X, 37 + Y)
        s.part(fl, GREEN, R=5, bulge=0.9, bias=0.12 + 0.3 * flame)
        core = s.chain([(20 + X, 31.5 + Y, 3.2 * k), (19.6 + X, 27 - 2 * flame + Y, 1.8 * k), (20.2 + X, 24 - 3 * flame + tip * 0.5 + Y, 0.8 * k)])
        if glass: core &= s.rect(11.5 + X, 16 + Y, 28.5 + X, 37 + Y)
        s.part(core, SOUL[1:], R=3, bias=0.2 + 0.35 * flame)
        if face:
            if blink: s.px([(18 + X, 31 + Y), (21 + X, 31 + Y)], SOUL[1])
            else: s.px([(18 + X, 31 + Y), (21 + X, 31 + Y)], DEEP)
            s.px([(19 + X, 33 + Y), (20 + X, 33 + Y)], DEEP)
            if flame > 0.5: s.px([(19 + X, 34 + Y), (20 + X, 34 + Y), (19 + X, 35 + Y), (20 + X, 35 + Y)], DEEP)   # usta otwierają się w krzyku
    if onlycap: pass
    elif not opened:
        for x in (11.5, 19.3, 27.2):
            s.part(s.rect(x + X, 16 + Y, x + 1.5 + X, 37 + Y), STEEL[:4], R=1, bias=0.1)
        if cracks:
            pale = hexc('#e6f6e4'); c2 = GREEN[4]
            segs = [[(14, 19), (15, 20), (15, 21), (16, 22), (17, 22), (17, 23)], [(26, 34), (25, 33), (25, 32), (24, 31), (23, 31), (24, 30), (25, 29)],
                    [(17, 23), (17, 24), (16, 25), (15, 26), (15, 27), (14, 28), (16, 22), (18, 21), (23, 19), (24, 20), (24, 21), (25, 22), (26, 22), (22, 27), (23, 28), (23, 29)]]
            for ci in range(min(cracks, 3)):
                s.px([(x + X, y + Y) for x, y in segs[ci]], pale if ci == cracks - 1 else c2)
    else:
        for sg, x in ((-1, 11.5), (1, 27.2)):                       # pręty odgięte na zewnątrz, urwane u góry
            b = s.chain([(x + 0.75 + X, 37 + Y, 0.8), (x + 0.75 + sg * 2.4 + X, 29 + Y, 0.8), (x + 0.75 + sg * 4.6 + X, 22 + Y, 0.7)])
            s.part(b, STEEL[:4], R=1, bias=0.1)
        s.part(s.rect(19.3 + X, 33.5 + Y, 20.8 + X, 37 + Y), STEEL[:4], R=1, bias=0.1)          # kikut środkowego pręta
    if onlycap: s.rgb[:] = 0; s.a[:] = False
    base = s.rect(9.5 + X, 37 + Y, 30.5 + X, 40 + Y) | s.poly([(11.5 + X, 40 + Y), (28.5 + X, 40 + Y), (26, 44 + Y), (14 + X, 44 + Y)])
    base = s.rect(9.5 + X, 37 + Y, 30.5 + X, 40 + Y) | s.poly([(11.5 + X, 40 + Y), (28.5 + X, 40 + Y), (26 + X, 44 + Y), (14 + X, 44 + Y)])
    capm = s.poly([(11 + X, 14 + Y + cy), (29 + X, 14 + Y + cy), (24 + X, 8.5 + Y + cy), (16 + X, 8.5 + Y + cy)]) | s.rect(9.5 + X, 13 + Y + cy, 30.5 + X, 16 + Y + cy)
    if not nocap:
        ringm = s.ellipse(20 + X, 5 + Y + cy, 4.2) & ~s.ellipse(20 + X, 5 + Y + cy, 2.2)
        s.part(ringm, STEEL, R=1.2, bias=0.1)
    if onlycap: s.part(capm, STEEL, R=3, bulge=0.9, noise=0.05)
    elif nocap: s.part(base, STEEL, R=3, bulge=0.9, noise=0.05)
    else: s.part(capm | base, STEEL, R=3, bulge=0.9, noise=0.05)
    if opened and not onlycap:                                       # zielone światło na podstawie
        s.px([(x + X, 37 + Y) for x in range(12, 29)], mix(STEEL[3], GREEN[4], 0.6))
    if onlycap:
        s.px([(x + X, int(15 + Y + cy)) for x in range(12, 29)], mix(STEEL[2], GREEN[3], 0.6))
    if motes is not None and not onlycap:
        mp = ((5, 22), (34, 19), (35, 30), (4, 33))
        for j, (x, y) in enumerate(mp):
            if motes == 0 or (j + motes) % 3: s.px([(x + X, y + Y - (motes > 0 and (j + motes) % 2))], GREEN[3])
        if motes == 0: s.px([(34 + X, 18 + Y), (5 + X, 21 + Y)], GREEN[4])
        elif motes % 2: s.px([(35 + X, 29 + Y), (4 + X, 32 + Y)], GREEN[4])
    _LN[key] = fin(s)
    return _LN[key]


lantern = _RS.wrap(lantern, "big_souls")


def put_lantern(L, spr, dx=0, dy=0):
    L.sprite(spr, SYM_X - LXo + dx, SYM_Y - LYo + dy, sol=False)


FIRE_COLS = [GREEN[0], GREEN[1], GREEN[2], GREEN[3], GREEN[4], SOUL[4]]
def fire(L, cx, base_y, h, hw, f, clipm=None, sol=True, seed=0.0, core=1.0):
    """Proceduralny ogień dusz: pole wartości (kształt łzy + szum płynący w górę), posteryzowane w pasma."""
    if h < 2: return
    v = (base_y - _yy) / float(h)                                   # 0 u podstawy, 1 u szczytu
    wd = hw * (0.66 + 0.42 * np.sin(np.clip(v * 1.7 + 0.1, 0, 1) * math.pi) ** 0.8) * (1 - 0.5 * np.clip(v, 0, 1) ** 1.8)
    sway = np.sin(_yy * 0.13 + f * 0.7 + seed) * 2.2 * np.clip(v, 0, 1) + np.sin(_yy * 0.31 - f * 1.1 + seed) * 1.0 * np.clip(v, 0, 1)
    uu = np.abs(_xx - cx - sway + 0.5) / np.maximum(wd, 0.3)
    n1 = nz(NZ1, _xx * 1.9 + seed * 7, _yy * 1.1 + f * 4.6); n2 = nz(NZ2, _xx * 3.1, _yy * 2.3 + f * 7.4)
    val = 0.95 - uu ** 1.3 - np.clip(v, 0, 2) ** 2.6 * 0.5 + 0.4 * np.clip(1 - v, 0, 1) * np.clip(1 - uu, 0, 1) + (n1 - 0.5) * (0.95 + 0.9 * np.clip(v, 0, 1)) + (n2 - 0.5) * 0.4
    val = np.where((v < -0.02) | (v > 1.25), -1, val)
    th = [0.0, 0.22, 0.44, 0.66, 0.88, 1.06 / max(core, 0.3)]
    for i, t in enumerate(th):
        m = val > t
        if clipm is not None: m &= clipm
        if m.any(): L.mask(m, FIRE_COLS[i], 1.0, sol and i == 0)


def _pix(rows, cmap):
    a = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in cmap: a[y, x] = tuple(cmap[ch]) + (255,)
    return a
GH_FRONT = _pix(["..lll..", ".lhhhh.", "lhEhEhs", "hhEhEhs", "hhhhhhs", ".hhMhs.", "..sss.."], {'l': SOUL[4], 'h': SOUL[3], 's': SOUL[2], 'E': DEEP, 'M': GDEEP})
GH_BACK = _pix([".lll.", "lEhEh", "hhhhs", "hhhss", ".sss."], {'l': GREEN[2], 'h': GREEN[1], 's': GREEN[0], 'E': GDEEP})
_BIGMAP = {'l': SOUL[4], 'h': SOUL[3], 's': SOUL[2], 'd': SOUL[1], 'E': DEEP, 'M': DEEP, 'g': GREEN[2]}
GH_BIG = [_pix(["..lllhh..", ".llhhhhs.", "lhEEhEEhs", "lhEghEghs", "hhhhhhhsd", "hhhMMMhsd", ".hhMMMsd.", ".hhMMMsd.", "..hssdd.."], _BIGMAP),
          _pix(["..lllhh..", ".llhhhhs.", "lhEEhEEhs", "lhgEhgEhs", "hhhhhhhsd", "hhhhhhhsd", ".hhMMMsd.", ".hhhhhsd.", "..hssdd.."], _BIGMAP)]

L_TOP = SYM_Y + 37                             # podstawa ognia w latarni (lp) – górna krawędź podstawy
N_SW = 14
def swarm_pos(i, f):
    """Pozycja i-tej duszy z chmary: dwa ramiona wspólnej spirali-leja w górę. -> (x, y, przód?, wiek) albo None."""
    e = HIT_F + 0.5 + i * 1.25
    a = f - e
    if a < 0: return None
    z = 2.1 * a + 0.05 * a * a                  # wznoszenie
    r = 5 + 2.25 * z ** 0.62 * (0.9 + 0.2 * hsh(i, 3))
    th = (i % 2) * math.pi + 1.1 + 0.33 * a + 0.003 * a * a
    return CX + r * math.cos(th), L_TOP - 14 - z + 0.30 * r * math.sin(th), math.sin(th) > -0.15, a
BIGS = [(HIT_F + 1, -1, 2.6, 0.085, 2.9), (HIT_F + 3, 1, 0.5, 0.095, 3.0), (HIT_F + 6, -1, 4.5, 0.075, 2.6), (HIT_F + 9, 1, 5.2, 0.08, 2.7)]   # (start, kierunek, kąt0, obrót/kl., prędkość)
def big_pos(b, f):
    f0, sg, th0, w, sp = BIGS[b]
    a = f - f0
    if a < 0: return None
    r = sp * a ** 0.9
    th = th0 + sg * (w * a + 0.9 * (1 - math.exp(-a / 6.0)))
    return CX + r * math.cos(th) * 1.0, CY - 4 + r * math.sin(th) * 0.9 - 0.6 * a, a


def _shards():
    rs = np.random.RandomState(8); out = []
    for i in range(26):
        an = math.radians(rs.uniform(0, 360)); sp = rs.uniform(2.0, 5.2)
        out.append((CX + rs.uniform(-7, 7), CY + 2 + rs.uniform(-9, 9), math.cos(an) * sp, math.sin(an) * sp - 1.8, int(rs.randint(0, 4)), int(rs.randint(0, 3))))
    return out
SHARDS = _shards()
SH_SHAPES = [[(0, 0), (1, 0), (0, 1), (2, 0)], [(0, 0), (1, 0), (1, 1), (2, 1), (2, 2)], [(1, 0), (0, 1), (1, 1), (1, 2), (0, 2)], [(0, 0), (0, 1), (1, 1), (2, 2), (1, 2)]]
SH_COLS = [hexc('#e6f6e4'), hexc('#9ad3b0'), hexc('#4f8a6c')]

_CAPS = {}
def cap_sprite(ang):
    """Daszek z uchem obrócony o ang (stopnie, skok 22,5), NEAREST na siatce lp."""
    ang = int(round(ang / 22.5)) % 16
    if ang not in _CAPS:
        full = lantern(onlycap=True, motes=None)
        ys, xs = np.where(full[..., 3] > 0)
        c = full[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        n = 34; pad = np.zeros((n, n, 4), np.uint8)
        oy, ox = (n - c.shape[0]) // 2, (n - c.shape[1]) // 2
        pad[oy:oy + c.shape[0], ox:ox + c.shape[1]] = c
        M = cv2.getRotationMatrix2D((n / 2.0 - 0.5, n / 2.0 - 0.5), -ang * 22.5, 1.0)
        _CAPS[ang] = cv2.warpAffine(pad, M, (n, n), flags=cv2.INTER_NEAREST)
    return _CAPS[ang]
CAP_T = 33                                      # czas lotu daszka (klatki): start w HIT_F, ląduje w HIT_F + CAP_T
CAP_REST = (CX, SYM_Y + 8)                      # środek daszka z uchem w spoczynku (lp)
def cap_flight(t):
    """-> (x, y, kąt) środka daszka po t klatkach od wybuchu."""
    g = 0.50; v = g * CAP_T / 2.0
    return CAP_REST[0] + 13 * math.sin(math.pi * t / CAP_T) * (1 if t < CAP_T else 0), CAP_REST[1] - v * t + 0.5 * g * t * t, 720.0 * eio(t / float(CAP_T))


def soul_trail(L, pts, front, big=False):
    """Ogon duszy: wstęga z krążków malejących wzdłuż minionych pozycji (pts od najstarszej do najnowszej)."""
    n = len(pts)
    for k, (x, y) in enumerate(pts):
        t = (k + 1) / float(n)                 # 1 przy głowie
        r = (0.4 + 3.8 * t ** 1.3) if big else (0.3 + 2.3 * t ** 1.4)
        if front: col = GREEN[1] if t < 0.3 else (GREEN[2] if t < 0.55 else (GREEN[3] if t < 0.8 else GREEN[4]))
        else: col = GDARK if t < 0.4 else (GREEN[0] if t < 0.75 else GREEN[1])
        L.disc(x, y, r, col)
    if front and n > 6:                        # jasna nitka grzbietem ogona
        for k in range(int(n * 0.55), n):
            L.px(pts[k][0] - 1, pts[k][1] - 1, SOUL[3] if k > n * 0.8 else GREEN[4])


def souls_frame(f):
    """-> (body RGBA src, over RGBA src) dla klatki f wygranej big_souls."""
    under, sym, front, over = Lay(), Lay(), Lay(), Lay()
    env = lin(0, 6, f) * (1 - lin(52, 58, f))
    t = f - HIT_F
    # ---------------- płytka: gaśnie, wir w głębi
    if env > 0:
        under.mask(WIN_LP, GDEEP, 0.80 * env)
        if f >= HIT_F:
            sw = eo(lin(0, 6, t)) * (1 - lin(38, 46, t))
            dx = _xx - CX + 0.5; dy = (_yy - (CY + 2)) * 1.08
            ang = np.arctan2(dy, dx); rad = np.sqrt(dx * dx + dy * dy)
            val = np.sin(3 * ang + rad * 0.42 - f * 0.55)
            under.mask(WIN_LP & (val > 0.15) & (rad > 5), GDARK, 0.95 * sw)
            under.mask(WIN_LP & (val > 0.72) & (rad > 9), GMID, 0.95 * sw)
            val2 = np.sin(3 * ang + rad * 0.42 - f * 0.55 + 1.2)
            under.mask(WIN_LP & (val2 > 0.95) & (rad > 12) & (((_xx + _yy + f) % 3) == 0), GREEN[1], 0.9 * sw)
        else:                                   # zapowiedź: poświata rośnie od latarni
            a = f / float(HIT_F); d2 = (_xx - CX) ** 2 + ((_yy - CY - 2) * 0.9) ** 2
            for rr, c in ((10 + 16 * a, GDARK), (6 + 11 * a, GMID)):
                under.mask(WIN_LP & (d2 < rr * rr), c, 0.8 * a)
    if f in (HIT_F, HIT_F + 1):
        under.mask(WIN_LP, hexc('#f2fff0') if f == HIT_F else GREEN[4], 0.95 if f == HIT_F else 0.55)

    # ---------------- latarnia
    fire_h = 0.0; fire_w = 0.0
    if f < HIT_F:
        a = f / float(HIT_F)
        dx = (1 if f % 2 else -1) if f >= 2 else 0
        spr = lantern(flame=eio(a), fv=f % 4, cracks=0 if f < 3 else (1 if f < 5 else (2 if f < 7 else 3)), motes=0 if f < 2 else None)
        if f == HIT_F - 1: spr = brighten(spr, 0.3, hexc('#e6f6e4'))
        put_lantern(sym, spr, dx, 0)
    elif t < CAP_T:                            # otwarta: daszek odstrzelony (leci w warstwie over), słup ognia
        grow = eback(lin(0, 5, t), 1.8) * (1 - ei(lin(CAP_T - 7, CAP_T, t)))
        fire_h = (80 + 7 * math.sin(t * 0.8)) * grow; fire_w = 12.5 + 1.5 * math.sin(t * 0.6)
        spr = lantern(opened=True, nocap=True, show_flame=False, motes=None)
        if t == 0: spr = brighten(spr, 0.75, hexc('#f2fff0'))
        elif t == 1: spr = brighten(spr, 0.35, GREEN[4])
        put_lantern(sym, spr, (1 if t % 2 else -1) * (1 if 5 < t < 26 and t % 4 == 0 else 0), 0)
        if fire_h > 2:                          # część ognia w oknie; czubki nad polem rysuje warstwa over
            fire(front, CX, L_TOP, fire_h, fire_w, f, clipm=WIN_LP)
            front.outline(GDEEP)
    elif f < 53:                                # daszek wrócił i zdusił ogień: latarnia bez szybki, mały płomyk
        k = t - CAP_T
        spr = lantern(glass=False, flame=max(0.5 - 0.1 * k, 0.0), fv=k % 4, motes=None)
        if k == 0: spr = brighten(spr, 0.4, GREEN[4])
        put_lantern(sym, spr, 0, (2, 1, 0, -1, 0)[k] if k < 5 else 0)
    else:                                       # szybka zrasta się (błysk), płomyk wraca
        k = f - 53
        spr = lantern(flame=(0.5, 0.3, 0.15, 0.0, 0.0, 0.0, 0.0)[k], fv=k % 4 if k < 3 else 0, motes=None if k < 4 else 0)
        if k < 3: spr = brighten(spr, (0.65, 0.4, 0.18)[k], hexc('#e6f6e4'))
        put_lantern(sym, spr)

    # ---------------- NAD polami
    if 3 <= f < HIT_F:                         # zapowiedź: światło bije przez pęknięcia
        n = 3 if f < 5 else (5 if f < 7 else 8)
        for i in range(n):
            an = (0.6, 3.9, 2.2, 5.3, 1.3, 4.6, 3.0, 0.1)[i]; ln = (10 + 5 * (f - 3)) * (0.7 + 0.5 * hsh(i, 2))
            for r in range(8, int(8 + ln)):
                if (r + f * 2 + i) % 4 == 3: continue
                over.px(CX + math.cos(an) * r * 1.0, CY + 2 + math.sin(an) * r, GREEN[4] if r < 8 + ln * 0.5 else GREEN[2], sol=False)
        for i in range(10):                    # iskry wciągane do latarni
            ph = (f * 0.16 + i * 0.37) % 1.0; an = i * 0.63 + 0.4
            r = 40 * (1 - ph) + 10
            over.px(CX + math.cos(an) * r, CY + math.sin(an) * r * 0.9, GREEN[3] if ph < 0.6 else GREEN[4], sol=False)
    if HIT_F <= f <= HIT_F + 3:                # gwiazda błysku (4 ramiona + skosy)
        ln = (50, 58, 44, 24)[t]; wd = (3, 2, 1, 1)[t]; c = (hexc('#f2fff0'), hexc('#e6f6e4'), GREEN[4], GREEN[3])[t]
        for an in (0, math.pi / 2, math.pi, 3 * math.pi / 2):
            for r in range(6, ln):
                w = wd if r < ln * 0.45 else 1
                if t >= 2 and r % 3 == 0: continue
                over.blk(CX + math.cos(an) * r - w // 2, CY + math.sin(an) * r - w // 2, w, w, c, sol=False)
        for an in (math.pi / 4, 3 * math.pi / 4, 5 * math.pi / 4, 7 * math.pi / 4):
            for r in range(10, int(ln * 0.55)):
                if t >= 1 and r % 2: continue
                over.px(CX + math.cos(an) * r, CY + math.sin(an) * r, c, sol=False)
    if HIT_F <= f <= HIT_F + 10:               # dwie fale uderzeniowe
        ring(over, CX, CY, 24 + 34 * eo(t / 10.0), (hexc('#e6f6e4'), GREEN[4], GREEN[3]), 0.95, dash=1 - 0.08 * t, seed=f, w=2 if t < 4 else 1)
        if t >= 2: ring(over, CX, CY, 18 + 26 * eo((t - 2) / 8.0), (GREEN[2], GREEN[1]), 0.95, dash=0.9 - 0.1 * (t - 2), seed=f + 9)

    # chmara: dusze z tyłu spirali (pod ogniem)
    sw = []
    for i in range(N_SW):
        p = swarm_pos(i, f)
        if p is None: continue
        x, y, fr, a = p
        life = (1 - lin(47, 56, f)) * (1 - lin(26, 12, y))
        if life <= 0 or y < 5: continue
        hist = min(a, 7.0) * life
        pts = []
        k = hist
        while k > 0.05:
            q = swarm_pos(i, f - k)
            if q is not None and q[1] > 3: pts.append((q[0], q[1]))
            k -= 0.2
        pts.append((x, y))
        sw.append((fr, x, y, pts, life, i))
    for fr, x, y, pts, life, i in sw:
        if not fr:
            soul_trail(over, pts, False)
            if life > 0.4: over.sprite(GH_BACK, x - 2, y - 2)
    # słup ognia nad polem (czubki płomienia wychodzą poza okno)
    if fire_h > (L_TOP - WY0):
        fire(over, CX, L_TOP, fire_h, fire_w, f, clipm=~WIN_LP & (_yy < WY0 + 1))
    # odłamki szkła
    if HIT_F <= f < HIT_F + 30:
        for j, (x0, y0, vx, vy, shp, ci) in enumerate(SHARDS):
            a = t
            x = x0 + vx * a; y = y0 + vy * a + 0.5 * 0.34 * a * a
            if a > 14 + j % 12 or y > 205 or x < 2 or x > LW - 4 or y < 2: continue
            sh = SH_SHAPES[(shp + a // 2) % 4]
            for (px_, py_) in sh:
                over.px(x + px_, y + py_, SH_COLS[(ci + (px_ + py_ + a // 2) % 2) % 3] if a > 1 else SH_COLS[0])
            if a % 5 == j % 5: over.px(x - 1, y - 1, hexc('#f2fff0'), sol=False)     # błysk na szkle
    # iskry ognia
    for i in range(50):
        e = HIT_F + 1 + (i * 0.71) % 26
        a = f - e
        if a < 0 or a > 22: continue
        x = CX + (hsh(i, 1) - 0.5) * 22 + math.sin(a * 0.5 + i) * (3 + a * 0.3) + (hsh(i, 5) - 0.5) * a * 1.8
        y = L_TOP - 20 - a * (2.4 + hsh(i, 2) * 2.4)
        if y < 3: continue
        over.px(x, y, GREEN[4] if a < 8 else (GREEN[3] if a < 15 else GREEN[1]), sol=False)
        if a < 5 and i % 3 == 0: over.px(x, y + 1, GREEN[2], sol=False)
    # chmara: dusze z przodu
    for fr, x, y, pts, life, i in sw:
        if fr:
            soul_trail(over, pts, True)
            if life > 0.4: over.sprite(GH_FRONT, x - 3, y - 3)
            else: over.disc(x, y, 1.2, SOUL[3])
    # wielkie dusze krzyczące – wylatują łukami
    for b in range(len(BIGS)):
        p = big_pos(b, f)
        if p is None: continue
        x, y, a = p
        life = 1 - lin(24, 34, a)
        if life <= 0 or y < 6: continue
        pts = []
        hist = min(a, 6.5) * life; k = hist
        while k > 0.05:
            q = big_pos(b, f - k)
            if q is not None:
                wv = math.sin(k * 1.3 - f * 0.9) * 2.0 * (k / max(hist, 0.1))
                pts.append((q[0] + wv, q[1] + wv * 0.6))
            k -= 0.2
        pts.append((x, y))
        soul_trail(over, pts, True, big=True)
        if life > 0.5: over.sprite(GH_BIG[(f + b) // 3 % 2], x - 4, y - 4)
        elif life > 0.15: over.disc(x, y, 1.6, SOUL[3])
    # daszek odstrzelony: koziołkuje w górę i spada z powrotem na latarnię
    if 0 <= t < CAP_T:
        x, y, ang = cap_flight(t)
        c = cap_sprite(ang)
        if t <= 1: c = brighten(c, 0.6 if t == 0 else 0.3, hexc('#f2fff0'))
        over.sprite(c, x - 17, y - 17, sol=False)
        if 1 <= t <= 6:                         # smuga za daszkiem
            for k in range(1, 5):
                q = cap_flight(t - k * 0.35)
                over.px(q[0] - 6 + 4 * k % 9, q[1] + 6 + k, GREEN[3], sol=False)
    if 0 <= t - CAP_T <= 3:                    # lądowanie: iskry spod daszka
        k = t - CAP_T
        for i in range(10):
            sg = -1 if i % 2 else 1; d = 12 + (2.5 + hsh(i, 4) * 2.5) * k
            over.px(CX + sg * d, SYM_Y + 15 - (1.5 + hsh(i, 6) * 2) * k + 0.4 * k * k, GREEN[4] if k < 2 else GREEN[2], sol=False)
    over.outline(GDEEP)
    body = compose([(under, True), (sym, False), (front, True)])
    return body, compose([(over, False)])


def souls_idle(i, n=20):
    """Pętla spoczynku (10 fps, 20 klatek): płomyk migocze, dusza mruga, drobinki pulsują."""
    sym = Lay()
    fv = (0, 0, 1, 1, 0, 2, 2, 0, 3, 3, 0, 1, 1, 0, 0, 2, 2, 3, 3, 0)[i]
    mt = (0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 0, 0, 0, 0, 0)[i]
    put_lantern(sym, lantern(fv=fv, motes=mt, blink=i in (11, 12)))
    return compose([(sym, False)])


# ================================================================== budowa taśm
KITS = {
    "big_blood": dict(win=blood_frame, idle=blood_idle, idle_n=24, idle_fps=10, gore="full",
                      hit="wybuch gejzeru z czaszy (biała płytka, korona kropel)",
                      desc="krew wzbiera w czaszy, kielich drży; gejzer bije wysoko nad pole, łuki fontanny i krople opadają, fala zalewa płytkę i odbija się od ścian, pole przelewa się po ramie"),
    "big_souls": dict(win=souls_frame, idle=souls_idle, idle_n=20, idle_fps=10, gore="none",
                      hit="szybka pęka (błysk-gwiazda, odłamki szkła)",
                      desc="płomyk rośnie, szybka pęka; latarnia otwiera się, słup zielonego ognia, chmara dusz wyrywa się spiralą-lejem w górę, trzy wielkie dusze wylatują łukami, wir w płytce"),
}


MODERN_C = {"big_blood": ("blood", "scab", "blood"), "big_souls": ("grace-dark", "ash-light", "grace")}


def _job(args):
    sym, f = args
    body, over = KITS[sym]["win"](f)
    return sym, f, to_game(body), to_game(over)


def build_tapes():
    from multiprocessing import Pool
    os.makedirs(OUT, exist_ok=True)
    meta = {}
    with Pool(4) as p:
        res = p.map(_job, [(s, f) for s in KITS for f in range(NFR)], chunksize=4)
    fr = {s: ([None] * NFR, [None] * NFR) for s in KITS}
    for sym, f, b, o in res:
        fr[sym][0][f] = b; fr[sym][1][f] = o
    for sym, kit in KITS.items():
        body, over = fr[sym]
        # 18.12.2026: wygrana „nowocześnie, mrocznie” (reels_win.modern_post): poświata, smugi, bloom, dym, żar
        body, over = RW.modern_post(body, over, MODERN_C[sym], HIT_F, big=True, seed=11 + list(KITS).index(sym))
        idle = [to_game(kit["idle"](i)) for i in range(kit["idle_n"])]
        assert np.array_equal(body[0], idle[0]), "klatka 0 wygranej != klatka 0 spoczynku"
        anims = {"win_%s" % sym: dict(runs=RW._merge_runs(body), loop=False, fps=FPS, layer="body"),
                 "win_%s_over" % sym: dict(runs=RW._merge_runs(over), loop=False, fps=FPS, layer="over"),
                 "idle_%s" % sym: dict(runs=RW._merge_runs(idle), loop=True, fps=kit["idle_fps"], layer="idle")}
        for name, a in anims.items():
            atlas, regs = RW.pack([x for x, _ in a["runs"]])
            fn = "reel_%s.png" % name
            Image.fromarray(atlas, "RGBA").save(os.path.join(OUT, fn), optimize=True)
            durs = [d for _, d in a["runs"]]
            hf = None
            if a["layer"] != "idle":            # indeks klatki (po scaleniu powtórzeń) zawierającej tik HIT_F
                acc = 0
                for i, d in enumerate(durs):
                    if acc + d > HIT_F: hf = i; break
                    acc += d
            meta[name] = dict(file=fn, regions=regs, durations=durs, loop=a["loop"], fps=a["fps"], big=False, layer=a["layer"],
                              atlas=list(atlas.shape[1::-1]), hit_frame=hf, hit_tick=None if hf is None else HIT_F, ticks=int(sum(durs)),
                              size=[CAN_W, CAN_H], anchor=[210, 210])
            print("%-24s atlas %4dx%-4d  klatek %2d  (%.1f MB tekstury)" % (name, atlas.shape[1], atlas.shape[0], len(durs), atlas.shape[0] * atlas.shape[1] * 4 / 1e6))
    json.dump(meta, open(os.path.join(OUT, "reels_bonus_meta.json"), "w"), indent=1)
    RW.TRES = os.path.join(OUT, "reels_bonus.tres"); RW.RES_DIR = "res://assets/anim/reels"
    RW.write_tres(meta)
    return meta


# ================================================================== podgląd w klatce gry
PX0 = 1920 - 519
def game_frame(syms):
    """Klatka gry z panelem B, licznikami HUD i statycznymi symbolami (None = pole puste, zagra taśma)."""
    sl = json.load(open(REPO + "/assets/ui/side_panel/v6/side-panel-slots.json"))
    frame = Image.open(ART + "/frame_end.png")
    f = frame.convert("RGBA")
    pan = Image.open(ART + "/best/side-panel-frame.png").convert("RGBA")
    hud = frame.crop((PX0, 0, 1920, 1080)).convert("RGBA")
    f.alpha_composite(pan, (PX0, 0))
    ha = np.asarray(hud).astype(int); pa = np.asarray(f.crop((PX0, 0, 1920, 1080))).copy()
    for (x, y, w, h) in ([150, 610, 225, 70], [113, 763, 300, 60]):
        reg = ha[y:y + h, x:x + w]; m = reg[..., :3].sum(-1) > 330
        pa[y:y + h, x:x + w][m] = reg[m]
    f.paste(Image.fromarray(pa.astype(np.uint8), "RGBA"), (PX0, 0))
    cent = []
    for i, k in enumerate(syms):
        x, y, w, h = sl["reel_%d" % i]
        cent.append((PX0 + x + w / 2.0, y + h / 2.0))
        if k:
            s = Image.open(ART + "/sym_%s.png" % k)
            s = s.resize((round(s.width * S), round(s.height * S)), Image.LANCZOS)
            f.alpha_composite(s, (PX0 + x + (w - s.width) // 2, y + (h - s.height) // 2))
    lev = Image.new("RGBA", f.size, (0, 0, 0, 0))
    for n, k in (("side-panel-lever.png", "lever_rod"), ("side-panel-lever-knob.png", "lever_knob")):
        lev.alpha_composite(Image.open(ART + "/best/" + n).convert("RGBA"), (PX0 + int(sl[k][0]), int(sl[k][1])))
    f.alpha_composite(lev)
    return f, cent


def _paste(dst, fr, cx, cy):
    im = Image.fromarray(fr, "RGBA")
    dst.alpha_composite(im, (int(round(cx - 210)), int(round(cy - 210))))


def preview(meta=None):
    meta = meta or json.load(open(os.path.join(OUT, "reels_bonus_meta.json")))
    RW.OUT_DIR = OUT
    os.makedirs(TMP, exist_ok=True)
    raw = os.path.join(TMP, "prev.mkv")
    enc = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1920x1080", "-r", "30", "-i", "-",
                            "-c:v", "libx264", "-qp", "0", "-preset", "ultrafast", raw], stdin=subprocess.PIPE)
    ROW = [3, 4, 5]
    n = 0; sheets = {}
    ZB = (1401 - 121, 150, 1920, 150 + 600)            # kadr zbliżenia: 640x600 -> x2
    for sym, other in (("big_blood", ["schematic", "big_souls", "scar", None, None, None, "big_sand", "big_blood", "jackpot"]),
                       ("big_souls", ["big_blood", "scar", "big_souls", None, None, None, "schematic", "jackpot", "big_sand"])):
        base, cent = game_frame(other)
        body = RW._unpack("win_" + sym, meta); over = RW._unpack("win_%s_over" % sym, meta); idle = RW._unpack("idle_" + sym, meta)
        istep = FPS // meta["idle_" + sym]["fps"]
        idle_cell = [i for i, k in enumerate(other) if k == sym]
        base_noidle, _ = game_frame([None if k == sym else k for k in other])
        seq = [("idle", i) for i in range(24)] + [("win", i) for i in range(NFR)] + [("idle", i) for i in range(21)]
        keep = []
        for kind, i in seq:
            im = base_noidle.copy()
            gi = (n // istep)
            for c in idle_cell: _paste(im, idle[(gi + 7) % len(idle)], *cent[c])
            for c in ROW:
                _paste(im, body[i] if kind == "win" else idle[(gi + 3 * c) % len(idle)], *cent[c])
            if kind == "win":
                for c in ROW: _paste(im, over[i], *cent[c])
            rgb = im.convert("RGB")
            enc.stdin.write(rgb.tobytes())
            if kind == "win": keep.append(rgb.crop(ZB))
            n += 1
        sheets[sym] = keep
    enc.stdin.close(); enc.wait()
    def ff(args): subprocess.run(["ffmpeg", "-y", "-loglevel", "error"] + args, check=True)
    ff(["-i", raw, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "14", os.path.join(HERE, "preview.mp4")])
    ff(["-i", raw, "-vf", "crop=%d:%d:%d:%d,scale=iw*2:ih*2:flags=neighbor" % (ZB[2] - ZB[0], ZB[3] - ZB[1], ZB[0], ZB[1]),
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "14", os.path.join(HERE, "preview_zblizenie.mp4")])
    ff(["-i", raw, "-vf", "crop=%d:%d:%d:%d,scale=iw*2:ih*2:flags=neighbor,setpts=3*PTS" % (ZB[2] - ZB[0], ZB[3] - ZB[1], ZB[0], ZB[1]),
        "-r", "30", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "16", os.path.join(HERE, "preview_zblizenie_3x_wolniej.mp4")])
    # arkusze kontaktowe: 12 kluczowych klatek na symbol
    pick = [0, 4, 7, 9, 10, 12, 15, 19, 24, 30, 36, 42, 47, 51, 55, 59]
    rows = []
    for sym in ("big_blood", "big_souls"):
        k = sheets[sym]
        tiles = [k[i].resize((320, 300), Image.LANCZOS) for i in pick]
        for r in range(2):
            rows.append(np.hstack([np.asarray(t) for t in tiles[r * 8:(r + 1) * 8]]))
        big = np.hstack([np.asarray(k[i]) for i in (9, 14, 22, 34)])
        Image.fromarray(big).save(os.path.join(HERE, "sheet_%s_duze.png" % sym))
    Image.fromarray(np.vstack(rows)).save(os.path.join(HERE, "sheet.png"))
    print("podgląd: preview.mp4, preview_zblizenie.mp4, sheet.png")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "all"
    m = None
    if cmd in ("all", "tapes"): m = build_tapes()
    if cmd in ("all", "preview"): preview(m)
