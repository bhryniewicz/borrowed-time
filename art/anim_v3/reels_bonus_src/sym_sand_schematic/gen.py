"""Animacje wygranej „na jedno pole” maszyny bonusowej: big_sand (wór piasku) i schematic (zwój z rysunkiem).
Szkic do oceny autora – poza repo. Format taśm jak art/anim_v3/reels_win.py: płótno 420x480 px gry, środek pola
(210,210), 30 fps, 60 klatek; warstwy win_<id> (płytka + symbol), win_<id>_over (efekty poza polem), idle_<id>.

Wszystko rysowane kodem na siatce piksela panelu (1 lp = 3 px źródła art/boczny.png = 1,79 px gry).
Użycie:  python3 gen.py            # taśmy + meta + tres + podglądy
         python3 gen.py frames     # tylko klatki kontrolne do tmp/
"""
import os, sys, math, json
import numpy as np, cv2
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', '..'))
ART = os.path.normpath(os.path.join(HERE, "..", "_wejscie", "bonus_art"))
sys.path.insert(0, os.path.join(REPO, "art/anim_v3/reels_src/symbols"))
from kit import Sym, ramp, hexc, VOID  # noqa: E402
sys.path.insert(0, os.path.join(REPO, "art/anim_v3/reels_src"))
sys.path.insert(0, os.path.join(REPO, "art/anim_v3"))
import restyle as _RS  # noqa: E402  18.12.2026: farba w stylu ikon zakładek
import reels_win as _RW  # noqa: E402  18.12.2026: modern_post (wygrana nowocześnie, mrocznie)

S = 519.0 / 869.0
CAN_W, CAN_H = 420, 480
ANCHOR = (210.0, 210.0)
FPS = 30
NFR = 60
LW, LH = 236, 270                 # płótno logiczne (1 lp = 3 px źródła)
CX, CY = 118, 118                 # środek pola
WHX, WHY = 22, 25                 # pół okna pola (lp)
WIN_X = [(201, 332), (367, 499), (534, 667)]
WIN_Y = [(421, 573), (605, 755), (784, 939)]
PX0 = 1920 - 519

BLOOD = ramp('#2e0f13', '#5e1418', '#8c181b', '#b01d1d', '#d6453c')
GOLDB = ramp('#3e2a14', '#7a5420', '#b0822e', '#dcb048', '#f8e490')
WAX = ramp('#330a1a', '#5c0f26', '#8a1432', '#b51e3e', '#dc4d5c')
WOOD = ramp('#241619', '#3a2024', '#553034', '#70433f', '#8e5c50')
SAND = ramp('#7a5a4a', '#b08a6a', '#d8b58a', '#f0d8b0')
BLUE = ramp('#14203a', '#223c68', '#386096', '#6a96c8', '#b4d6f0')
SACK = ramp('#4a3424', '#7a5a38', '#a88450', '#cfae72', '#ecd69c')
GEAR = ramp('#1a2740', '#34507c', '#5c84b4', '#94bce0', '#d8ecfc')
PALE = (255, 246, 220)
WHITE = (255, 255, 255)
ICE = (212, 232, 250)
AMBER = (214, 138, 48)


def cl(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def smooth(x): x = cl(x); return x * x * (3 - 2 * x)
def eob(x, s=1.70158): x = cl(x); return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2
def eoc(x): x = cl(x); return 1 - (1 - x) ** 3
def eic(x): x = cl(x); return x ** 3
def lerp(a, b, t): return a + (b - a) * t


# ------------------------------------------------------------------ warstwa (premultiplied, logiczna)
class Lay:
    def __init__(s):
        s.p = np.zeros((LH, LW, 3), np.float32); s.a = np.zeros((LH, LW), np.float32)

    def px(s, x, y, col, a=1.0, sz=1):
        x = int(math.floor(x)); y = int(math.floor(y))
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + sz, LW), min(y + sz, LH)
        if x1 <= x0 or y1 <= y0 or a <= 0: return
        s.p[y0:y1, x0:x1] = s.p[y0:y1, x0:x1] * (1 - a) + np.array(col, np.float32) * a
        s.a[y0:y1, x0:x1] = s.a[y0:y1, x0:x1] * (1 - a) + a

    def mask(s, m, col, a=1.0):
        """m: bool albo float (0..1) HxW."""
        al = (m.astype(np.float32) * a)
        s.p = s.p * (1 - al[..., None]) + np.array(col, np.float32)[None, None] * al[..., None]
        s.a = s.a * (1 - al) + al

    def blit(s, spr, x, y, a=1.0, tint=None, ta=0.0):
        """spr uint8 hxwx4 (straight); (x,y) = lewy górny róg; tint: zamiana koloru (ta = siła)."""
        h, w = spr.shape[:2]; x = int(round(x)); y = int(round(y))
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, LW), min(y + h, LH)
        if x1 <= x0 or y1 <= y0: return
        q = spr[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32)
        rgb = q[..., :3]
        if tint is not None and ta > 0: rgb = rgb * (1 - ta) + np.array(tint, np.float32) * ta
        al = q[..., 3] / 255.0 * a
        s.p[y0:y1, x0:x1] = s.p[y0:y1, x0:x1] * (1 - al[..., None]) + rgb * al[..., None]
        s.a[y0:y1, x0:x1] = s.a[y0:y1, x0:x1] * (1 - al) + al

    def line(s, x0, y0, x1, y1, col, a=1.0, sz=1, dash=0, ph=0):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            if dash and ((i + ph) % (2 * dash)) >= dash: continue
            t = i / n
            s.px(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, col, a, sz)

    def rgba(s):
        a = np.clip(s.a, 0, 1)
        rgb = np.where(a[..., None] > 1e-4, s.p / np.maximum(a[..., None], 1e-4), 0)
        return np.dstack([rgb, a * 255.0])


def to_game(lay, frac=(0.0, 0.0)):
    """Warstwa logiczna -> RGBA uint8 płótna gry (BOX = średnia z powierzchni, jak reels_win.to_game)."""
    k = 1.0 / (3.0 * S)
    box = (CX + frac[0] - ANCHOR[0] * k, CY + frac[1] - ANCHOR[1] * k,
           CX + frac[0] + (CAN_W - ANCHOR[0]) * k, CY + frac[1] + (CAN_H - ANCHOR[1]) * k)
    ch = []
    for c in range(3):
        ch.append(np.asarray(Image.fromarray(np.ascontiguousarray(lay.p[..., c]), "F").resize((CAN_W, CAN_H), Image.BOX, box=box)))
    ch.append(np.asarray(Image.fromarray(np.ascontiguousarray(lay.a), "F").resize((CAN_W, CAN_H), Image.BOX, box=box)))
    p = np.dstack(ch); a = np.clip(p[..., 3], 0, 1)
    a[a < 1.5 / 255] = 0
    rgb = np.where(a[..., None] > 0, p[..., :3] / np.maximum(a[..., None], 1e-4), 0)
    out = np.clip(np.dstack([rgb, a * 255.0]) + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return out


def fin(s, shadow=True):
    """Sym -> RGBA uint8 całego płótna Sym + 2 lp marginesu (obrys void, cień)."""
    a = s.a.astype(np.uint8); pad = 2
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    A = np.pad(a, pad); RGB = np.pad(s.rgb, ((pad, pad), (pad, pad), (0, 0)))
    out = cv2.dilate(A, k4) > 0
    res = np.zeros(A.shape + (4,), np.uint8)
    if shadow:
        sh = np.roll(np.roll(out, 1, 0), 1, 1); res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[A > 0, :3] = RGB[A > 0]; res[A > 0, 3] = 255
    # dopasowanie do panelu jak draw.grade: lekkie przygaszenie + chłodny ton (bez rozmycia – robi je skala gry)
    f = res[..., :3].astype(np.float32); g = f.mean(-1, keepdims=True)
    res[..., :3] = np.clip((g + (f - g) * 0.92) * np.array((0.97, 0.94, 0.98), np.float32) + 0.5, 0, 255).astype(np.uint8)
    return res


def bbox_center(spr):
    ys, xs = np.where(spr[..., 3] > 0)
    return (xs.min() + xs.max() + 1) / 2.0, (ys.min() + ys.max() + 1) / 2.0


_yy, _xx = np.mgrid[0:LH, 0:LW]
DXF = _xx + 0.5 - CX; DYF = _yy + 0.5 - CY
WM = (np.abs(DXF) < WHX) & (np.abs(DYF) < WHY) & ((np.abs(DXF) + np.abs(DYF)) < WHX + WHY - 3)   # okno ze ściętymi rogami
RAD = np.sqrt(DXF ** 2 + DYF ** 2); ANG = np.arctan2(DYF, DXF)
_HASH = np.random.RandomState(11).rand(LH, LW).astype(np.float32)


def ring(lay, cx, cy, r, col, a=1.0, n=None, dash=1, ph=0, sz=1, sq=False):
    """Kropkowany okrąg (albo kwadrat sq=True) na siatce."""
    if r <= 0 or a <= 0: return
    n = n or max(8, int(2 * math.pi * r / (1.6 * sz)))
    for i in range(n):
        if dash > 1 and ((i + ph) % dash) != 0: continue
        an = 2 * math.pi * i / n
        if sq:
            c, s_ = math.cos(an), math.sin(an); m = max(abs(c), abs(s_)); c /= m; s_ /= m
        else:
            c, s_ = math.cos(an), math.sin(an)
        lay.px(cx + c * r, cy + s_ * r, col, a, sz)


def sparkle(lay, x, y, col, a=1.0, big=False):
    lay.px(x, y, WHITE, a)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        lay.px(x + dx, y + dy, col, a)
        if big: lay.px(x + 2 * dx, y + 2 * dy, col, a * 0.6)


# =================================================================== WÓR PIASKU
SO = 14                                    # przesunięcie układu bazowego (40x46) w płótnie Sym
MARK_COL = [SACK[0], GOLDB[2], GOLDB[3], GOLDB[4], PALE]
_sack_cache = {}


def sack(sw=0.0, sag=0.0, op=0.0, rope=True, mark=0, sand_in=False):
    key = (round(sw, 2), round(sag, 2), round(op, 2), rope, mark, sand_in)
    if key in _sack_cache: return _sack_cache[key]
    s = Sym(68, 72, seed=4); O = SO
    by = 43.0
    rx = 14.5 * (1 + 0.12 * sw + 0.12 * sag); ry = 13 * (1 + 0.12 * sw - 0.34 * sag); cy = by - ry
    ny = cy - 17 * (1 + 0.1 * sw) + 6 * sag
    P = lambda pts: [(x + O, y + O) for x, y in pts]
    body = s.ellipse(20 + O, cy + O, rx, ry) | s.poly(P([(12, cy - 8), (28, cy - 8), (25, ny), (15, ny)]))
    if op <= 0:
        neck = s.poly(P([(14, ny), (26, ny), (29.5, ny - 8), (24, ny - 5.5), (20, ny - 8.5), (16, ny - 5.5), (10.5, ny - 8)]))
        s.part(neck, SACK, R=3, bulge=0.8, noise=0.08, bias=-0.05)
    else:
        neck = s.poly(P([(14, ny), (26, ny), (27 + 4 * op, ny - 7), (13 - 4 * op, ny - 7)]))
        s.part(neck, SACK, R=3, bulge=0.8, noise=0.08, bias=-0.05)
        lip = s.ellipse(20 + O, ny - 7 + O, 7 + 4 * op, 2.6)
        s.part(lip, SACK, R=2, bulge=0.8, bias=0.12)
        s.fill(s.ellipse(20 + O, ny - 7 + O, 5.6 + 4 * op, 1.6), hexc('#2a1a14'))
        if sand_in:
            s.fill(s.ellipse(20 + O, ny - 6.6 + O, 4.2 + 3 * op, 1.0), SAND[2])
    s.part(body, SACK, R=11, bulge=0.9, noise=0.12, nscale=4)
    if rope:
        s.part(s.chain([(14 + O, ny + 0.5 + O, 1.5), (26 + O, ny + 0.5 + O, 1.5)]), BLOOD, R=1.5, bias=0.1)
        s.part(s.chain([(25 + O, ny + 1 + O, 1.0), (28 + O, ny + 6 + O, 0.9)]), BLOOD, R=1.0, bias=0.1)
    mc = MARK_COL[mark]; icy = int(round(cy)); k = rx / 14.5
    for y in range(icy - 6, icy + 7):
        t = abs(y - icy) / 6.0; hw = int(round((1 + 4 * t) * k))
        s.px([(x + O, y + O) for x in range(20 - hw, 20 + hw + 1)], mc)
    bw = int(round(6 * k))
    s.px([(x + O, icy - 6 + O) for x in range(20 - bw, 20 + bw + 1)] + [(x + O, icy + 6 + O) for x in range(20 - bw, 20 + bw + 1)], mc)
    pile = s.poly(P([(27, 44), (39, 44), (34.5, 37.5)])) | s.poly(P([(1, 44), (10, 44), (5, 40)]))
    s.part(pile, SAND, R=3, bulge=0.7, bias=0.15)
    for x, y in ((33, 34), (36, 36), (31, 31), (6, 37), (3, 39)):
        s.px([(x + O, y + O)], SAND[3])
    r = fin(s); _sack_cache[key] = r
    return r


def _sym_origin(base_spr):
    """Lewy górny róg sprite'a w świecie tak, by środek obwiedni klatki bazowej trafił w środek pola; reszta = frac."""
    bx, by = bbox_center(base_spr)
    ox = CX - bx; oy = CY - by
    ix, iy = math.floor(ox + 0.5), math.floor(oy + 0.5)
    return (ix, iy), (ix - ox, iy - oy)        # frac: przesunięcie skrzynki próbkowania


sack = _RS.wrap(sack, "big_sand")
SACK_ORG, SACK_FRAC = _sym_origin(sack())
SACK_MOUTH = (SACK_ORG[0] + 2 + SO + 20, SACK_ORG[1] + 2 + SO + 7)     # świat (lp): wylot worka

_rs = np.random.RandomState(5)
NG = 900
G_B = np.sort(_rs.rand(NG) ** 1.35 * 17.0)                      # chwila narodzin (czas symulacji, klatki)
_ang = (_rs.rand(NG) - 0.5) * 1.25 + (_rs.rand(NG) - 0.5) * 0.5
_spd = 4.6 + _rs.rand(NG) * 4.2
G_VX = np.sin(_ang) * _spd * 0.62; G_VY = -np.cos(_ang) * _spd
G_X0 = (_rs.rand(NG) - 0.5) * 9.0
G_COL = _rs.choice(5, NG, p=[0.14, 0.3, 0.3, 0.16, 0.10])
G_SZ = (_rs.rand(NG) < 0.38).astype(int) + 1
G_PAL = [SAND[1], SAND[2], SAND[3], GOLDB[3], GOLDB[4]]
G_GRAV = 0.42
G_PH = _rs.rand(NG)
HEAP_N = np.random.RandomState(8).rand(64)
S_FRZ = 21.0


def sand_time(f):
    """-> (s czas symulacji, faza: 'pre'|'fwd'|'frz'|'rew'|'end', p fazy)."""
    if f < 9: return 0.0, "pre", f / 9.0
    if f <= 30: return float(f - 9), "fwd", (f - 9) / 21.0
    if f <= 34: return S_FRZ + (f - 30) * 0.12, "frz", (f - 30) / 4.0
    if f < 52:
        p = (f - 34) / 18.0
        return (S_FRZ + 0.48) * (1 - smooth(p) ** 0.9), "rew", p
    return 0.0, "end", (f - 52) / 7.0


def heap_top(x, s):
    """Wysokość pryzmy (lp od dołu okna) w kolumnie x (wzgl. środka)."""
    hs = 23.0 * smooth((s - 2.0) / 15.0)
    i = int(x + 32)
    n = 0.5 * HEAP_N[i % 64] + 0.3 * HEAP_N[(i // 3) % 64] + 0.2 * HEAP_N[(i // 7 + 20) % 64]
    return hs * (0.72 + 0.16 * math.sin(x * 0.21 + 0.8) + 0.22 * n) if hs > 0.3 else 0.0


def grain_pos(i, s):
    age = s - G_B[i]
    if age <= 0: return None
    x = SACK_MOUTH[0] + G_X0[i] + G_VX[i] * age
    y = SACK_MOUTH[1] + G_VY[i] * age + 0.5 * G_GRAV * age * age
    return x, y, age


SIGIL = None
def sigil_spr():
    global SIGIL
    if SIGIL is None:
        w, h = 19, 25
        a = np.zeros((h, w, 4), np.uint8)
        def P(x, y, c):
            if 0 <= x < w and 0 <= y < h: a[y, x] = tuple(c) + (255,)
        for y in range(h):
            for x in range(w):
                t = abs(y - 12) / 10.0
                hw = 1 + 6.4 * t
                if y in (0, 1, 2, 22, 23, 24):
                    P(x, y, GOLDB[3] if y in (1, 23) else GOLDB[2]) if 1 <= x <= 17 or y in (1, 23) else None
                elif abs(x - 9) <= hw:
                    edge = abs(x - 9) > hw - 1.2
                    P(x, y, GOLDB[4] if edge else hexc('#3a2012'))
        for y in range(3, 8):                              # piasek u góry
            for x in range(w):
                if tuple(a[y, x][:3]) == hexc('#3a2012') and y >= 5: P(x, y, SAND[2])
        for y in range(16, 22):                            # kopczyk na dole
            for x in range(w):
                if tuple(a[y, x][:3]) == hexc('#3a2012') and abs(x - 9) <= (y - 15) * 1.1: P(x, y, SAND[3] if abs(x - 9) < 1 else SAND[2])
        for y in range(8, 16): P(9, y, SAND[3]) if tuple(a[y, 9][:3]) == hexc('#3a2012') else None
        # obrys void
        al = (a[..., 3] > 0).astype(np.uint8); al = np.pad(al, 2); full = np.zeros((h + 4, w + 4, 4), np.uint8)
        dil = cv2.dilate(al, np.ones((3, 3), np.uint8)) > 0
        full[dil] = VOID + (255,); full[2:-2, 2:-2][a[..., 3] > 0] = a[a[..., 3] > 0]
        SIGIL = full
    return SIGIL


def rot_spr(spr, deg):
    if deg % 360 == 0: return spr
    h, w = spr.shape[:2]; d = int(math.ceil(math.hypot(w, h))) + 2
    big = np.zeros((d, d, 4), np.uint8); oy, ox = (d - h) // 2, (d - w) // 2; big[oy:oy + h, ox:ox + w] = spr
    M = cv2.getRotationMatrix2D((d / 2.0 - 0.5, d / 2.0 - 0.5), deg, 1.0)
    return cv2.warpAffine(big, M, (d, d), flags=cv2.INTER_NEAREST)


def scale_spr(spr, k):
    if abs(k - 1) < 1e-3: return spr
    h, w = spr.shape[:2]
    return cv2.resize(spr, (max(1, int(round(w * k))), max(1, int(round(h * k)))), interpolation=cv2.INTER_NEAREST)


def blit_c(lay, spr, cx, cy, a=1.0, tint=None, ta=0.0):
    h, w = spr.shape[:2]
    lay.blit(spr, cx - w / 2.0, cy - h / 2.0, a, tint, ta)


def sand_frame(f):
    body, over = Lay(), Lay()
    s, ph, p = sand_time(f)
    rew = ph == "rew"; frz = ph == "frz"
    live = ph in ("fwd", "frz", "rew")
    # ---------- płytka
    if ph == "pre": ta = 0.10 + 0.25 * p
    elif live: ta = 0.5
    else: ta = 0.5 * (1 - cl(p * 1.4))
    body.mask(WM, (64, 30, 12), ta)
    if live or (ph == "end" and p < 0.5):
        env = 1.0 if live else 1 - p * 2
        rot = 0.085 * s + (0.5 if frz else 0)
        wedge = (np.floor((ANG + rot) / (math.pi / 7)).astype(int) % 2 == 0) & WM & (RAD > 9)
        lvl = np.where(RAD < 20, 0.34, 0.22)
        body.mask(wedge * lvl, PALE if frz and f % 2 == 0 else AMBER, env)
    for ff, a_ in ((9, 0.92), (10, 0.5), (11, 0.22), (30, 0.4), (31, 0.18), (52, 0.45), (53, 0.2)):
        if f == ff: body.mask(WM, PALE, a_)
    # ---------- wór
    dx = dy = 0; sw = sag = op = 0.0; rope = True; mark = 0; tint = None; tam = 0.0; sand_in = False
    if ph == "pre":
        sw = [0, .2, .1, .45, .25, .7, .5, 1.0, 1.0][f]
        dx = [0, 0, 1, -1, 1, -1, 2, -2, 2][f]; dy = [0, 0, 0, 0, 0, 1, 1, 2, 2][f]
        mark = [0, 0, 1, 1, 1, 2, 2, 3, 4][f]
    elif live:
        op = 1.0; rope = False; sag = 0.85 * smooth(s / 17.0); sand_in = s < 19.5
        dy = -int(round(5 * math.exp(-s / 2.2))) if ph == "fwd" else 0
        mark = 4 if frz else (3 if (f // 2) % 2 == 0 else 2)
        if rew: dx = (1 if f % 2 else -1) if p > 0.75 else 0
        if f == 9: tint, tam = PALE, 1.0
        elif f == 10: tint, tam = PALE, 0.5
        if frz and f % 2 == 0: tint, tam = PALE, 0.35
    else:
        sw = [0.7, 0.3, 0.0, 0.2, 0.08, 0, 0, 0][f - 52]
        dy = [-3, -1, 0, 0, 0, 0, 0, 0][f - 52]
        mark = [4, 3, 2, 1, 1, 0, 0, 0][f - 52]
        if f == 52: tint, tam = PALE, 0.8
        elif f == 53: tint, tam = PALE, 0.3
    spr = sack(sw, sag, op, rope, mark, sand_in)
    body.blit(spr, SACK_ORG[0] + dx, SACK_ORG[1] + dy, 1.0, tint, tam)
    # ---------- pryzma w polu (przed workiem)
    if s > 2.0:
        for x in range(-WHX, WHX):
            h = heap_top(x, s)
            if h < 0.5: continue
            ytop = CY + WHY - h
            for y in range(int(math.floor(ytop)), CY + WHY):
                if not WM[y, CX + x]: continue
                d = y - ytop; hv = _HASH[(y // 2) * 2, CX + (x // 2) * 2 + (y // 2) % 2]; h1 = _HASH[y, CX + x]
                c = SAND[3] if d < 1 else SAND[2] if d < 3 or hv > 0.42 else SAND[1] if hv > 0.07 else SAND[0]
                if d >= 1 and h1 > 0.93: c = GOLDB[3]
                if h1 > 0.975 and (f + x) % 4 < 2: c = PALE
                body.px(CX + x, y, c)
    # ---------- zapowiedź: strużki z szwów
    if ph == "pre" and f >= 3:
        for i in range(14):
            b = 3 + (i % 6); age = f - b
            if age <= 0: continue
            sg = -1 if i % 2 else 1
            x = CX + sg * (13 + age * (0.9 + 0.2 * (i % 3))); y = CY + 2 + (i % 5) * 3 - age * (1.2 - 0.1 * (i % 4)) + 0.25 * age * age
            over.px(x + dx, y, G_PAL[i % 5], 1.0 if age < 5 else 0.6)
    # ---------- nakładka
    mx, my = SACK_MOUTH
    if live:
        # fala uderzenia (kropkowany okrąg) i druga, wolniejsza
        for t0, r0, r1, n_ in ((9, 14, 96, 9), (11, 10, 70, 10)):
            q = (f - t0) / float(n_)
            if 0 <= q <= 1:
                r = lerp(r0, r1, eoc(q)); a_ = 1.0 if q < 0.5 else (0.6 if q < 0.8 else 0.3)
                ring(over, CX, CY, r, PALE if q < 0.3 else GOLDB[3], a_, dash=2 if q < 0.6 else 3, ph=f, sz=2 if q < 0.5 else 1)
        # sznur pęka: dwa kawałki
        for sg in (-1, 1):
            x = mx + sg * (6 + 3.4 * s); y = my + 6 - 3.6 * s + 0.5 * 0.4 * s * s
            if s > 0 and y < CY + 110:
                an = sg * s * 0.9
                for j in range(-3, 4):
                    over.px(x + math.cos(an) * j, y + math.sin(an) * j, BLOOD[3] if j % 2 else BLOOD[4], 1.0)
        # strugi przelewające się przez dolną krawędź pola
        L = 74.0 * cl((s - 8.0) / 9.0)
        if L > 1:
            for k, (sx, wd, sp) in enumerate(((-16, 4, 1.0), (1, 3, 0.8), (14, 4, 0.9), (-6, 2, 0.6), (9, 1, 0.5))):
                ln = L * sp
                for j in range(int(ln)):
                    y = CY + WHY - 1 + j
                    fade = (ln - j) / 16.0
                    for w_ in range(wd):
                        hv = _HASH[(j * 7 + int(s * 23) * 0 + k * 31) % LH, (w_ * 13 + k * 57 + int((j - s * 2.6)) * 5) % LW]
                        if fade < 1 and hv > fade: continue
                        wob = int(round(math.sin(j * 0.16 + k) * 1.2))
                        ci = int((j - s * 2.6 + w_ * 2 + k)) % 6
                        c = PALE if ci == 0 and w_ == 0 else SAND[3] if ci < 2 or w_ == 0 else SAND[2] if ci < 5 else GOLDB[3]
                        over.px(CX + sx + w_ + wob, y, c)
                # rozprysk na końcu strugi
                for j in range(5):
                    hv = _HASH[(k * 17 + j * 29 + int(s * 3)) % LH, (k * 41 + j * 13) % LW]
                    over.px(CX + sx + (hv - 0.5) * 12, CY + WHY - 1 + ln - hv * 8, G_PAL[j % 5], 0.8)
        # tarcza zegara: 12 znaczników + wskazówka
        RC = 57.0
        tk_in = eob((f - 9) / 7.0, 2.4)
        hand = s * (2 * math.pi / 50.0) if ph != "rew" else None
        a_frz = S_FRZ * (2 * math.pi / 50.0)
        if rew: hand = a_frz - smooth(p) * (a_frz + 4 * math.pi)
        fade_out = 1.0 if not rew or p < 0.86 else 0.5
        for k in range(12):
            an = k * math.pi / 6; r = lerp(18, RC, tk_in)
            d = abs((hand - an + math.pi) % (2 * math.pi) - math.pi)
            lit = d < 0.3 or frz
            c = PALE if lit else GOLDB[4] if k % 3 == 0 else GOLDB[3]
            ln = 5 if k % 3 == 0 else 3
            for j in range(-1, ln + 1):
                rr = r + j
                over.px(CX + math.sin(an) * rr - 2, CY - math.cos(an) * rr - 2, VOID, fade_out, 4)
            for j in range(ln):
                rr = r + j
                over.px(CX + math.sin(an) * rr - 1, CY - math.cos(an) * rr - 1, c, fade_out, 2)
        if f >= 13:
            ghosts = [(0.0, 1.0)] + ([(0.22, 0.55), (0.44, 0.35), (0.66, 0.2), (0.9, 0.1)] if rew and 0.08 < p < 0.92 else [])
            for da, al in reversed(ghosts):
                an = hand + da
                if da == 0:
                    for rr in range(30, 55):
                        over.px(CX + math.sin(an) * rr - 2, CY - math.cos(an) * rr - 2, VOID, fade_out, 4)
                for rr in range(31, 54):
                    c = (PALE if rr > 47 else GOLDB[4]) if da == 0 else GOLDB[3]
                    over.px(CX + math.sin(an) * rr - 1, CY - math.cos(an) * rr - 1, c, al * fade_out, 2)
                if da == 0:
                    tx, ty = CX + math.sin(an) * 54, CY - math.cos(an) * 54
                    over.px(tx - 2, ty - 2, PALE, fade_out, 4)
        # ziarna (fontanna; przy cofaniu ta sama symulacja wstecz + zawirowanie)
        swirl = math.sin(math.pi * p) * 1.5 if rew else 0.0
        ghosts = ((0.0, 1.0), (0.7, 0.5), (1.4, 0.25)) if rew else ((0.0, 1.0), (-0.6, 0.4))
        for i in range(NG):
            for ds, al in ghosts[::-1]:
                g = grain_pos(i, s + ds)
                if g is None: continue
                x, y, age = g
                rx_ = x - CX; ry_ = y - CY
                if abs(rx_) < WHX and ry_ > 0 and y >= CY + WHY - max(heap_top(rx_, s), 1.0): continue      # wpadło w pryzmę
                if ry_ > 98 or ry_ < -112: continue
                if ry_ > 62: al *= cl((98 - ry_) / 36.0)
                if swirl:
                    r = math.hypot(rx_, ry_ + 16); th = swirl * cl(r / 55.0) * (1.0 + 0.3 * G_PH[i])
                    c_, s_ = math.cos(-th), math.sin(-th)
                    x = CX + rx_ * c_ - (ry_ + 16) * s_; y = CY - 16 + rx_ * s_ + (ry_ + 16) * c_
                col = G_PAL[G_COL[i]]
                if frz and (i + f) % 3 == 0: col = PALE
                if rew and ds == 0 and (i + f) % 5 == 0: col = PALE
                over.px(x, y, col, al, int(G_SZ[i]) if ds == 0 else 1)
        # zwarty słup piasku z wylotu
        hj = min(27.0, s * 8.0) * (1 - smooth((s - 13.0) / 5.0))
        for j in range(int(hj)):
            wj = int(round(lerp(4.0, 1.5, j / 27.0) + 0.8 * math.sin(j * 0.9 + s * 2.0)))
            for x in range(-wj, wj + 1):
                ci = int(j - s * 3.1 + abs(x) * 1.5) % 5
                c = PALE if (ci == 0 and abs(x) < 2) else SAND[3] if ci < 2 else SAND[2] if abs(x) < wj else SAND[1]
                over.px(mx + x + int(round(math.sin(j * 0.35 + s) * 0.8)), my - 1 - j, c)
        # błysk wylotu
        if f in (9, 10):
            sparkle(over, mx, my - 2, PALE, 1.0, True)
    # ---------- znak klepsydry nad polem
    sg_y = CY - 45
    if live or ph == "end":
        sp = sigil_spr(); a_ = 1.0; k = 1.0; deg = 0; yy = sg_y; tint2 = None; t2 = 0.0
        if ph == "fwd":
            q = cl((f - 9) / 6.0); yy = lerp(my, sg_y, eob(q)); k = lerp(0.4, 1.0, eoc(q))
            if q < 0.34: tint2, t2 = PALE, 1.0
        elif frz:
            k = 1.0 + 0.25 * math.sin(math.pi * p); tint2, t2 = PALE, 0.9 if f % 2 == 0 else 0.4
        elif rew:
            deg = 180.0 * eob(cl(p / 0.3), 1.2) if p < 0.3 else 180.0
            deg = round(deg / 15.0) * 15
            yy = sg_y - (3 if (f // 3) % 2 else 2)
            if p > 0.8:
                q = (p - 0.8) / 0.2; yy = lerp(sg_y, my + 4, eic(q)); k = lerp(1.0, 0.45, q)
            if f % 4 == 0: tint2, t2 = PALE, 0.45
        else:
            a_ = 0.0
        if a_ > 0:
            # poświata-romby za znakiem
            if ph != "fwd" or f > 14:
                for j in range(8):
                    an = j * math.pi / 4 + f * (-0.2 if rew else 0.1)
                    rr = 17 + (f % 3)
                    over.px(CX + math.cos(an) * rr, yy + math.sin(an) * rr, GOLDB[4] if j % 2 else PALE, 0.9)
            blit_c(over, scale_spr(rot_spr(sp, deg), k), CX, yy, a_, tint2, t2)
    if ph == "end":
        # ponowne zawiązanie: iskry-gwiazdki wokół worka, opadające
        for j in range(10):
            an = j * 0.628 + 0.3; q = p * 7.0
            r = 12 + q * (5.5 - 0.3 * j % 2); x = CX + math.cos(an) * r * 1.2; y = CY - 6 + math.sin(an) * r + 0.35 * q * q
            life = 1.0 - p * (1.15 + 0.05 * j)
            if life > 0 and f < 59:
                if (j + f) % 2 == 0 and life > 0.4: sparkle(over, x, y, GOLDB[4], 1.0)
                else: over.px(x, y, GOLDB[4] if life > 0.4 else GOLDB[3], 1.0)
        if f == 52:
            ring(over, CX, CY - 2, 24, PALE, 1.0, dash=2, sz=2)
        elif f in (53, 54):
            ring(over, CX, CY - 2, 24 + (f - 52) * 9, GOLDB[3], 0.8 if f == 53 else 0.4, dash=3)
    return body, over


def sand_idle():
    """Pętla 3,2 s @10 Hz: ziarna sypią się ze szwu na prawy kopczyk, błysk na piasku. -> [(body Lay, ticks 1/10 s)]"""
    out = []
    spr = sack()
    seq = [(None, 9)] + [(i, 1) for i in range(9)] + [(None, 8)] + [("g0", 1), ("g1", 1), ("g2", 1)] + [(None, 3)]
    for st, d in seq:
        l = Lay(); l.blit(spr, *SACK_ORG)
        ox, oy = SACK_ORG[0] + 2 + SO, SACK_ORG[1] + 2 + SO
        if isinstance(st, int):
            for j in range(4):
                a = st - j * 1.6
                if 0 <= a < 5.5:
                    l.px(ox + 31 + a * 0.55 + (j % 2), oy + 27 + a * 1.2 + 0.12 * a * a, SAND[3] if j % 2 else SAND[2])
            if st >= 5: l.px(ox + 34 + (st % 2), oy + 36, SAND[3])
        elif st is not None:
            k = int(st[1])
            x, y = ox + 34, oy + 39
            if k == 1: sparkle(l, x, y, GOLDB[4])
            else: l.px(x, y, PALE)
        out.append((l, d))
    return out


# =================================================================== SCHEMAT
CO = (10, 15)                               # przesunięcie układu bazowego (40x46) w płótnie Sym 60x77
YC = 23.5
G_TARGET = [(-46.0, -30.0, 18, 15, 5), (-24.9, -47.7, 12, 9, 3), (-0.9, -42.6, 15, 12, 4), (44.0, 33.0, 14, 12, 4)]
G_SRC = [(-5, -7), (7, 5), (-5, -7), (7, 5)]
G_T0 = [24, 27, 30, 33]
G_DIR = [1, -1, 1, 1]
SEAL_HOVER = (40.0, -33.0)
SEAL_BIG = (10.0, 15.0)                     # miejsce pieczęci na dużym arkuszu (wzgl. środka)
SEAL_SMALL = (9.0, 12.5)


def small_lines():
    """Rysunek bazowy (układ 40x46) -> [(x, y, kolor)]."""
    ln = ICE; l2 = BLUE[3]; out = []
    for x in range(10, 31, 4): out += [(x, y, BLUE[1]) for y in range(13, 35, 2)]
    for y in range(14, 35, 4): out += [(x, y, BLUE[1]) for x in range(9, 32, 2)]
    for i in range(24):
        an = i * math.pi / 12; out.append((int(round(16 + 5.2 * math.cos(an))), int(round(21 + 5.2 * math.sin(an))), ln))
    for i in range(8):
        an = i * math.pi / 4; out.append((int(round(16 + 7 * math.cos(an))), int(round(21 + 7 * math.sin(an))), ln))
    out += [(x, y, ln) for x, y in ((15, 20), (16, 20), (17, 20), (15, 22), (16, 22), (17, 22), (15, 21), (17, 21))]
    def L(x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0))
        return [(round(x0 + (x1 - x0) * i / max(n, 1)), round(y0 + (y1 - y0) * i / max(n, 1)), c) for i in range(n + 1)]
    out += L(24, 14, 30, 14, ln) + L(30, 14, 30, 26, ln) + L(30, 26, 24, 20, ln) + L(24, 20, 24, 14, ln)
    out += L(10, 31, 30, 31, l2) + [(x, y, l2) for x, y in ((10, 30), (10, 32), (30, 30), (30, 32))]
    out += [(x, 33, l2) for x in (12, 13, 15, 16, 17, 20, 21)]
    return out


def _seg(x0, y0, x1, y1):
    n = int(max(abs(x1 - x0), abs(y1 - y0)))
    return [(int(round(x0 + (x1 - x0) * i / max(n, 1))), int(round(y0 + (y1 - y0) * i / max(n, 1)))) for i in range(n + 1)]


def big_strokes():
    """Kreski dużego rysunku: [(t0, t1, [(dx,dy)...], kolor, pióro)] – współrzędne wzgl. środka arkusza."""
    st = []
    c1 = [(int(round(-5 + 6.5 * math.cos(a))), int(round(-7 + 6.5 * math.sin(a)))) for a in np.linspace(-math.pi / 2, 1.5 * math.pi, 44)]
    st.append((13, 19, c1, ICE, 0))
    teeth = []
    for i in range(8):
        a = i * math.pi / 4 + 0.2
        teeth += [(int(round(-5 + r * math.cos(a))), int(round(-7 + r * math.sin(a)))) for r in (8.2, 9.2, 10.0)]
    st.append((19, 22.5, teeth, ICE, 0))
    st.append((22.5, 24, [(-6, -8), (-5, -8), (-4, -8), (-4, -7), (-4, -6), (-5, -6), (-6, -6), (-6, -7)], ICE, 0))
    blade = _seg(6, -18, 13, -18) + _seg(13, -18, 13, -3) + _seg(13, -3, 6, -10) + _seg(6, -10, 6, -18)
    st.append((16, 24, blade, ICE, 1))
    st.append((24, 26, _seg(8, -16, 11, -16) + _seg(11, -16, 11, -8), BLUE[3], 1))
    c2 = [(int(round(7 + 3.6 * math.cos(a))), int(round(5 + 3.6 * math.sin(a)))) for a in np.linspace(0, 2 * math.pi, 26)]
    t2 = []
    for i in range(6):
        a = i * math.pi / 3; t2 += [(int(round(7 + r * math.cos(a))), int(round(5 + r * math.sin(a)))) for r in (5.2, 6.0)]
    st.append((25, 28.5, c2 + t2 + [(7, 5)], ICE, 1))
    st.append((24, 27, [p for k, p in enumerate(_seg(-5, -7, 7, 5)) if k % 2 == 0][3:-2], BLUE[3], 0))
    dim = _seg(-13, 13, 4, 13) + [(-13, 12), (-13, 14), (4, 12), (4, 14)]
    st.append((28, 31.5, dim, BLUE[3], 0))
    st.append((31.5, 34, [(x, 16) for x in (-12, -11, -9, -8, -7, -5, -3, -2, -1)] + [(x, 18) for x in (-12, -11, -10, -8, -7)], BLUE[3], 0))
    st.append((29, 33, _seg(-13, -17, -13, -15) + _seg(-13, -17, -11, -17) + [(x, 9) for x in range(-13, 14, 2)], BLUE[3], 1))
    return st


SMALL = small_lines(); BIGS = big_strokes()
_scroll_cache = {}


def scroll(hw=13.0, hh=15.5, mode="small", t=99.0, seal=True, grid_x=99.0, glint=None, lit=0):
    """Zwój: hw/hh = pół szer./wys. arkusza. mode small/big/blank; t = czas rysowania (klatki) dla big.
    glint = (pozycja przekątnej) – rozbłysk linii; lit = rozjaśnienie arkusza 0..2."""
    key = (round(hw, 1), round(hh, 1), mode, round(t, 2), seal, round(grid_x, 1), glint, lit)
    if key in _scroll_cache: return _scroll_cache[key]
    s = Sym(60, 77, seed=5); ox, oy = CO
    x0, x1, y0, y1 = 20 - hw + ox, 20 + hw + ox, YC - hh + oy, YC + hh + oy
    pcol = [BLUE[2], BLUE[3], BLUE[4]][lit]
    if hh > 0.6:
        paper = s.rect(x0, y0, x1, y1); s.fill(paper, pcol)
        if lit == 0:
            s.fill(s.rect(x0, y0, x1, min(y0 + 4, y1)), BLUE[1]); s.fill(s.rect(x0, max(y1 - 3.5, y0), x1, y1), BLUE[1])
        ix0, ix1, iy0, iy1 = int(math.ceil(x0)) + 1, int(math.floor(x1)) - 2, int(math.ceil(y0)) + 1, int(math.floor(y1)) - 2
        def put(x, y, c):
            if ix0 <= x <= ix1 and iy0 <= y <= iy1: s.rgb[y, x] = c
        if mode == "small":
            for x, y, c in SMALL:
                if glint is not None and c != BLUE[1] and abs((x + y) - glint) < 4: c = WHITE
                put(x + ox, y + oy, c)
        elif mode == "big":
            cxp, cyp = 20 + ox, 23 + oy
            gc = BLUE[1] if lit == 0 else BLUE[2]
            for gx in range(-12, 13, 4):
                for gy in range(-19, 20, 2):
                    if gx <= grid_x: put(cxp + gx, cyp + gy, gc)
            for gy in range(-18, 19, 4):
                for gx in range(-13, 14, 2):
                    if gx <= grid_x: put(cxp + gx, cyp + gy, gc)
            for (t0, t1, pts, col, pen) in BIGS:
                if t <= t0: continue
                n = len(pts); k = n if t >= t1 else int(n * (t - t0) / (t1 - t0))
                for j in range(k):
                    age = (t - t0) - (t1 - t0) * j / n
                    c = WHITE if age < 2.5 and t < 40 else col
                    if glint is not None and abs((pts[j][0] + pts[j][1]) - glint) < 5: c = WHITE
                    put(cxp + pts[j][0], cyp + pts[j][1], c)
    for sg in (-1, 1):
        y = YC + oy + sg * (hh + 1.5); rl = hw + 2
        s.part(s.chain([(20 + ox - rl, y, 3.0), (20 + ox + rl, y, 3.0)]), BLUE, R=3, bulge=1.0, seam=VOID, bias=0.1, noise=0.04)
        for sx in (-1, 1):
            s.part(s.ellipse(20 + ox + sx * (rl + 1.5), y, 2.4, 3.4), WOOD, R=2.4, seam=VOID, bias=0.2)
    if seal:
        sx, sy = (SEAL_SMALL if mode == "small" else SEAL_BIG)
        s.part(s.ellipse(20 + ox + sx, YC + oy + sy, 3.2), WAX, R=3.2, seam=VOID, bias=0.12)
    r = fin(s); _scroll_cache[key] = r
    return r


scroll = _RS.wrap(scroll, "schematic")
SCR_ORG, SCR_FRAC = _sym_origin(scroll())
SCR_C = (SCR_ORG[0] + 2 + CO[0] + 20, SCR_ORG[1] + 2 + CO[1] + 23)     # świat: środek arkusza (piksel 20,23)

_gear_cache = {}
def gear(R, n, ang, holes, k=1.0):
    per = 2 * math.pi / math.gcd(n, holes) if holes else 2 * math.pi / n
    q = int(round((ang % per) / per * 48)) % 48
    key = (R, n, q, holes, round(k, 2))
    if key in _gear_cache: return _gear_cache[key]
    ang = q / 48.0 * per; Rk = R * k
    size = int(2 * Rk + 8); s = Sym(size, size, seed=9); c = size / 2.0
    pts = []; pt = 2 * math.pi / n; root = Rk - max(1.6, 3.0 * k)
    for i in range(n):
        a0 = ang + i * pt
        for da, rr in ((-0.5, root), (-0.27, root), (-0.17, Rk), (0.17, Rk), (0.27, root)):
            pts.append((c + math.cos(a0 + da * pt) * rr, c + math.sin(a0 + da * pt) * rr))
    m = s.poly(pts) & ~s.ellipse(c, c, 0.22 * Rk)
    if Rk >= 8:
        for j in range(holes):
            a = ang + (j + 0.5) * 2 * math.pi / holes
            m &= ~s.ellipse(c + math.cos(a) * 0.62 * Rk, c + math.sin(a) * 0.62 * Rk, 0.17 * Rk)
    s.part(m, GEAR, R=3.0, bulge=0.8, noise=0.05, bias=0.05)
    hub = s.ellipse(c, c, 0.42 * Rk) & ~s.ellipse(c, c, 0.2 * Rk)
    if Rk >= 5: s.part(hub, GOLDB, R=1.5, seam=GEAR[0], bias=0.1)
    r = fin(s, shadow=False); _gear_cache[key] = r
    return r


_seal_cache = {}
def seal_spr(r):
    r = round(r * 2) / 2.0
    if r in _seal_cache: return _seal_cache[r]
    n = int(2 * r + 10); s = Sym(n, n, seed=3); c = n / 2.0
    m = s.ellipse(c, c, r)
    if r >= 4.5:
        for an in (0.4, 1.7, 2.9, 4.2, 5.4):
            m |= s.ellipse(c + math.cos(an) * r * 0.92, c + math.sin(an) * r * 0.92, r * 0.3)
    s.part(m, WAX, R=r, seam=VOID, bias=0.12)
    if r >= 4.5:
        ic = int(c)
        for d in range(-int(r * 0.45), int(r * 0.45) + 1):
            s.px([(ic + d, ic), (ic, ic + d)], WAX[1])
        s.px([(ic, ic)], WAX[4])
    res = fin(s); _seal_cache[r] = res
    return res


def arc(lay, x0, y0, x1, y1, seed, a=1.0):
    """Wyładowanie: łamana z losowym przesunięciem punktów pośrednich."""
    rs = np.random.RandomState(seed)
    pts = [(x0, y0), (x1, y1)]
    amp = math.hypot(x1 - x0, y1 - y0) * 0.38
    for _ in range(4):
        new = [pts[0]]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            mx, my = (ax + bx) / 2 + (rs.rand() - 0.5) * amp, (ay + by) / 2 + (rs.rand() - 0.5) * amp
            new += [(mx, my), (bx, by)]
        pts = new; amp *= 0.62
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        lay.line(ax, ay + 1, bx, by + 1, BLUE[3], a * 0.8, 2)
        lay.line(ax, ay, bx, by, WHITE if rs.rand() > 0.3 else ICE, a)
    for (px_, py_) in (pts[0], pts[-1]):
        sparkle(lay, px_, py_, BLUE[4], a, True)


def schem_frame(f):
    body, over = Lay(), Lay()
    hit, stamp = 9, 48
    # ---------- płytka
    if f < hit: ta = 0.2 + 0.5 * f / 9.0
    elif f < 52: ta = 0.72
    else: ta = 0.72 * (1 - cl((f - 52) / 6.0))
    body.mask(WM, BLUE[0], ta)
    if hit <= f < 54:
        env = 1.0 if f < 50 else (54 - f) / 4.0
        off = f // 2
        g = (((_xx + off) % 6 == 0) | ((_yy + off) % 6 == 0)) & WM
        body.mask(g, BLUE[1], 0.75 * env)
        g2 = (((_xx + off) % 12 == 0) & ((_yy + off) % 12 == 0)) & WM
        body.mask(g2, BLUE[3], env)
    for ff, a_, c in ((9, 0.9, ICE), (10, 0.5, ICE), (11, 0.22, BLUE[4]), (48, 0.75, (255, 214, 214)), (49, 0.4, WAX[4]), (50, 0.15, WAX[4])):
        if f == ff: body.mask(WM, c, a_)
    # ---------- zwój
    dx = dy = 0; tint = None; tam = 0.0
    if f < hit:
        hh = [15.5, 15.5, 14.5, 12, 9, 6, 3, 0.5, 0.5][f]
        seal_on = f < 3
        spr = scroll(13, hh, "small", seal=seal_on)
        dx = [0, 1, -1, 0, 0, 0, 1, -1, 1][f]; dy = [0, 0, 0, 0, 0, 0, 0, 1, 1][f]
        if f >= 7: tint, tam = ICE, 0.25 * (f - 6)
    elif f < stamp:
        k = [0.7, 1.14, 0.94, 1.03, 1.0][min(f - hit, 4)]
        hw = lerp(13, 18, cl((f - hit + 1) / 2.0)); hh = 21.5 * k
        lit = 2 if f == 9 else 1 if f == 10 else 0
        gl = None
        if 37 <= f < 44: gl = (f - 37) * 9 - 28
        spr = scroll(hw, hh, "big", t=float(f), seal=False, grid_x=(f - 10) * 9 - 14, glint=gl, lit=lit)
        if 44 <= f < stamp: dy = 1 if f >= 46 else 0
    else:
        q = f - stamp
        if q == 0:
            spr = scroll(18, 21.5, "big", t=99, seal=True, lit=2); dy = 2
        else:
            e = 1 - math.exp(-q / 1.6) * math.cos(q * 1.1)
            hw = lerp(18, 13, cl(e)); hh = lerp(21.5, 15.5, e)
            if q >= 7: hw, hh = 13, 15.5
            gl = (q - 4) * 9 + 12 if 4 <= q <= 9 else None
            spr = scroll(hw, hh, "small", seal=True, glint=gl, lit=1 if q == 1 else 0)
            dy = [0, 2, -1, 1, 0, 0, 0, 0, 0, 0, 0, 0][q]
    body.blit(spr, SCR_ORG[0] + dx, SCR_ORG[1] + dy, 1.0, tint, tam)
    scx, scy = SCR_C[0] + dx, SCR_C[1] + dy
    # ---------- zapowiedź: iskry przy zwiniętym zwoju
    if 4 <= f < hit:
        rs = np.random.RandomState(100 + f)
        for j in range(2 + f // 2):
            an = rs.rand() * 6.283; r = 8 + rs.rand() * 14
            x, y = scx + math.cos(an) * r * 1.3, scy + math.sin(an) * r * 0.6
            if rs.rand() < 0.45: sparkle(over, x, y, BLUE[4])
            else: over.px(x, y, ICE)
        if f >= 6:
            arc(over, scx - 18, scy + (f % 3) - 1, scx + 18, scy - (f % 2), 300 + f, 0.9)
    # ---------- uderzenie: kwadratowa fala + narożniki ramy konstrukcyjnej
    if f >= hit:
        for t0, r0, r1, n_ in ((9, 16, 92, 9), (11, 12, 64, 9)):
            q = (f - t0) / float(n_)
            if 0 <= q <= 1:
                r = lerp(r0, r1, eoc(q))
                ring(over, CX, CY, r, WHITE if q < 0.3 else BLUE[4] if q < 0.65 else BLUE[3], 1.0 if q < 0.5 else 0.6 if q < 0.8 else 0.3,
                     n=int(8 * r / 3) * 2, dash=2 if q < 0.6 else 3, ph=f, sz=2 if q < 0.25 else 1, sq=True)
    if hit <= f < 55:
        e = eob((f - hit) / 6.0, 2.0)
        if f >= 50: e = 1 - eic((f - 50) / 5.0) * 0.6
        bx, by_ = lerp(18, 31, e), lerp(20, 35, e)
        al = 1.0 if f < 51 else 0.5
        c = ICE if f < 14 else BLUE[3]
        for sx in (-1, 1):
            for sy in (-1, 1):
                for j in range(9):
                    over.px(CX + sx * (bx - j) - (0 if sx < 0 else 1), CY + sy * by_ - (0 if sy < 0 else 1), c, al)
                    over.px(CX + sx * bx - (0 if sx < 0 else 1), CY + sy * (by_ - j) - (0 if sy < 0 else 1), c, al)
        # linia wymiarowa pod polem (rysuje się od środka), podziałka
        if f >= 13:
            ext = lerp(0, 30, eoc((f - 13) / 6.0)) * (1.0 if f < 50 else 1 - (f - 50) / 5.0)
            y = CY + 41
            for x in range(-int(ext), int(ext) + 1):
                if (x + f // 2) % 4 < 3: over.px(CX + x, y, BLUE[3], al)
                if x % 6 == 0: over.px(CX + x, y - 2, BLUE[3], al); over.px(CX + x, y - 1, BLUE[3], al)
            for sx in (-1, 1):
                xe = CX + sx * int(ext)
                for j in range(-3, 4): over.px(xe, y + j, ICE, al)
                for j in range(1, 4): over.px(xe - sx * j, y - j, ICE, al); over.px(xe - sx * j, y + j, ICE, al)
    # ---------- pióra światła na arkuszu
    if 13 <= f < 35:
        for (t0, t1, pts, col, pen) in BIGS:
            if t0 < f <= t1 + 0.99:
                k = min(len(pts) - 1, int(len(pts) * (f - t0) / (t1 - t0)))
                x, y = scx + pts[k][0], scy + pts[k][1]
                sparkle(over, x, y, BLUE[4], 1.0, True)
                rs = np.random.RandomState(f * 7 + pen)
                for j in range(4):
                    over.px(x + (rs.rand() - 0.5) * 8, y + 1 + rs.rand() * 7, ICE if j % 2 else BLUE[3], 0.9)
    # ---------- zębatki
    gpos = []
    for i, (tx, ty, R, n, holes) in enumerate(G_TARGET):
        t0 = G_T0[i]
        if f < t0 - 4 or f >= stamp: gpos.append(None); continue
        wx, wy = CX + tx, CY + ty
        # widmo zębatki: przerywany okrąg + krzyż osi (4 klatki przed nadejściem, zostaje pod spodem)
        if f < 45:
            ring(over, wx, wy, R + 3, BLUE[3], 0.9, n=int(6.3 * (R + 3) / 1.2), dash=2, ph=f // 2)
            for j in range(-3, 4):
                over.px(wx + j, wy, BLUE[4], 0.9); over.px(wx, wy + j, BLUE[4], 0.9)
            # linia odniesienia od rysunku
            sx_, sy_ = scx + G_SRC[i][0], scy + G_SRC[i][1]
            over.line(sx_, sy_, wx, wy, BLUE[3], 0.7, dash=2, ph=-f)
        if f < t0: gpos.append(None); continue
        if f < 44:
            q = (f - t0) / 7.0; e = eob(q, 1.6)
            x = lerp(scx + G_SRC[i][0], wx, e); y = lerp(scy + G_SRC[i][1], wy, e); k = lerp(0.3, 1.0, eoc(q))
            spin = max(0, f - t0 - 5)
        else:
            q = (f - 44) / 4.0; e = eic(q)
            x = lerp(wx, scx, e); y = lerp(wy, scy, e); k = lerp(1.0, 0.3, q); spin = 39 - t0 + (f - 44) * 3
        # zazębienie: prędkość odwrotnie do liczby zębów
        ang = G_DIR[i] * 0.16 * spin * 12.0 / n + [0.0, math.pi / 8, 0.1, 0.0][i]
        g = gear(R, n, ang, holes, k)
        tint_g = (WHITE, 0.8) if f - t0 < 2 else (None, 0.0)
        blit_c(over, g, x, y, 1.0, tint_g[0], tint_g[1])
        gpos.append((x, y, R * k) if 0 <= (f - t0) and f < 44 else None)
    # iskry w zazębieniach
    for (i, j) in ((0, 1), (1, 2)):
        if gpos[i] and gpos[j] and f >= G_T0[j] + 6:
            (xa, ya, ra), (xb, yb, rb) = gpos[i], gpos[j]
            mx_, my_ = xa + (xb - xa) * ra / (ra + rb), ya + (yb - ya) * ra / (ra + rb)
            rs = np.random.RandomState(f * 13 + i)
            for q in range(6):
                age = rs.rand() * 5; an = -1.2 + (rs.rand() - 0.5) * 2.4
                x = mx_ + math.cos(an) * age * 2.2; y = my_ + math.sin(an) * age * 2.2 + 0.3 * age * age
                over.px(x, y, WHITE if age < 1.5 else BLUE[4] if age < 3 else BLUE[3], 1.0)
            if f % 2 == 0: sparkle(over, mx_, my_, BLUE[4])
    # wyładowania między zębatkami
    if 37 <= f < 44 and gpos[2] and gpos[3]:
        arc(over, gpos[2][0] + 12, gpos[2][1] + 6, gpos[3][0], gpos[3][1] - 12, 500 + f)
        if f % 2 == 0 and gpos[0]:
            arc(over, gpos[0][0] - 2, gpos[0][1] + 16, CX - 30, CY + 41, 600 + f, 0.9)
    # ---------- pieczęć: odskakuje, wisi, uderza
    if 3 <= f < stamp:
        hx, hy = CX + SEAL_HOVER[0], CY + SEAL_HOVER[1]
        if f < 10:
            q = (f - 3) / 7.0; e = eoc(q)
            x = lerp(scx + SEAL_SMALL[0], hx, e); y = lerp(scy + SEAL_SMALL[1], hy, e) - 22 * math.sin(math.pi * q); r = lerp(3.2, 6.0, e)
        elif f < 44:
            x, y, r = hx, hy + [0, 1, 1, 0, -1, -1][(f // 2) % 6], 6.0
        elif f < 46:
            x, y, r = hx - 2 * (f - 43), hy - 5 * (f - 43), 6.5 + 0.5 * (f - 43)
        else:
            q = (f - 46) / 2.0; x0_, y0_ = hx - 4, hy - 10
            x = lerp(x0_, scx + SEAL_BIG[0], q); y = lerp(y0_, scy + SEAL_BIG[1], q * q); r = lerp(7.5, 4.5, q)
            for g_ in (1, 2):                                   # smuga
                qq = max(0.0, q - 0.22 * g_)
                over.px(lerp(x0_, scx + SEAL_BIG[0], qq) - 1, lerp(y0_, scy + SEAL_BIG[1], qq * qq) - 1, WAX[3], 0.6 / g_, 3)
        sp = seal_spr(r)
        blit_c(over, sp, x, y)
        if 10 <= f < 44 and f % 6 < 2: over.px(x - 2, y - 3, (255, 214, 214))
    if f >= stamp:
        q = f - stamp
        px_, py_ = scx + SEAL_BIG[0], scy + SEAL_BIG[1]
        if q <= 6:
            r = lerp(5, 40, eoc(q / 6.0))
            ring(over, px_, py_, r, (255, 214, 214) if q < 2 else WAX[4] if q < 4 else WAX[3], 1.0 if q < 4 else 0.5, dash=2, ph=q, sz=2 if q < 3 else 1)
        if q <= 9:
            for j in range(14):
                an = j * 0.449 + 0.2; sp_ = 2.4 + (j % 4) * 0.8
                x = px_ + math.cos(an) * sp_ * q; y = py_ + math.sin(an) * sp_ * q * 0.8 - 1.5 * q + 0.3 * q * q
                if j % 3 == 0: over.px(x, y, ICE if q < 5 else BLUE[3], 1.0 if q < 7 else 0.5)
                else: over.px(x - (j % 2), y - (j % 2), WAX[4] if j % 2 else WAX[3], 1.0 if q < 7 else 0.5, 1 + (j % 2))
        if q == 0: sparkle(over, px_, py_, WHITE, 1.0, True)
        if 2 <= q <= 10:                                         # ostatnie błękitne iskry wokół arkusza
            rs = np.random.RandomState(900 + f)
            for j in range(max(0, 7 - q // 2)):
                x = CX + (rs.rand() - 0.5) * 60; y = CY + (rs.rand() - 0.5) * 66
                if rs.rand() < 0.4: sparkle(over, x, y, BLUE[4])
                else: over.px(x, y, ICE)
    return body, over


def schem_idle():
    """Pętla 3,4 s @10 Hz: błysk przebiega po liniach rysunku, potem błysk pieczęci."""
    out = []
    seq = [(None, 12)] + [(g, 1) for g in (26, 32, 38, 44, 50, 56, 62)] + [(None, 9), ("s1", 1), ("s2", 1), ("s1", 1), (None, 3)]
    for st, d in seq:
        l = Lay()
        l.blit(scroll(glint=st if isinstance(st, int) else None), *SCR_ORG)
        if isinstance(st, str):
            x, y = SCR_C[0] + 9 - 1, SCR_C[1] + 13 - 2
            if st == "s2": sparkle(l, x, y, (255, 214, 214))
            else: l.px(x, y, (255, 214, 214))
        out.append((l, d))
    return out


# =================================================================== pakowanie (jak reels_win.pack)
def _bbox(fr):
    ys, xs = np.where(fr[..., 3] > 0)
    if not len(xs): return None
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def pack(frames, max_w=2048):
    uniq = {}; order = []
    for fr in frames:
        h = hash(fr.tobytes())
        if h not in uniq: uniq[h] = len(order); order.append(fr)
    items = []
    for fr in order:
        bb = _bbox(fr)
        if bb is None: items.append(None); continue
        items.append((max(bb[0] - 1, 0), max(bb[1] - 1, 0), min(bb[2] + 1, fr.shape[1]), min(bb[3] + 1, fr.shape[0])))
    pos = [None] * len(order); x, y, row_h = 2, 0, 2; W = 2
    idx = sorted(range(len(order)), key=lambda i: -(items[i][3] - items[i][1]) if items[i] else 0)
    for i in idx:
        if items[i] is None: continue
        w = items[i][2] - items[i][0]; h = items[i][3] - items[i][1]
        if x + w > max_w: x, y, row_h = 0, y + row_h, 0
        pos[i] = (x, y); x += w; row_h = max(row_h, h); W = max(W, x)
    H = y + row_h
    atlas = np.zeros((H, W, 4), np.uint8); regions = []
    for i, fr in enumerate(order):
        if items[i] is None:
            regions.append(((0, 0, 2, 2), (0, 0, CAN_W - 2, CAN_H - 2))); continue
        x0, y0, x1, y1 = items[i]; px, py = pos[i]
        atlas[py:py + y1 - y0, px:px + x1 - x0] = fr[y0:y1, x0:x1]
        regions.append(((int(px), int(py), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(CAN_W - (x1 - x0)), int(CAN_H - (y1 - y0)))))
    return atlas, [regions[uniq[hash(fr.tobytes())]] for fr in frames]


def write_tres(all_anims, path, res_dir="res://assets/anim/reels"):
    names = sorted(all_anims); ext = {n: i + 1 for i, n in enumerate(names)}
    sub = []; anim_txt = []; sid = 0
    for n in names:
        a = all_anims[n]; fr_txt = []; seen = {}
        for (reg, mar), d in zip(a["regions"], a["durations"]):
            key = (tuple(reg), tuple(mar))
            if key not in seen:
                sid += 1; seen[key] = sid
                sub.append('[sub_resource type="AtlasTexture" id="AtlasTexture_%d"]\natlas = ExtResource("%d")\n'
                           'region = Rect2(%d, %d, %d, %d)\nmargin = Rect2(%d, %d, %d, %d)\nfilter_clip = true\n' % (sid, ext[n], *reg, *mar))
            fr_txt.append('{\n"duration": %s,\n"texture": SubResource("AtlasTexture_%d")\n}' % (float(d), seen[key]))
        anim_txt.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                        % (", ".join(fr_txt), "true" if a["loop"] else "false", n, float(a["fps"])))
    head = '[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n' % (len(names) + sid + 1)
    exts = "".join('[ext_resource type="Texture2D" path="%s/%s" id="%d"]\n' % (res_dir, all_anims[n]["file"], ext[n]) for n in names)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(head + exts + "\n" + "\n".join(sub) + "\n" + '[resource]\nanimations = [%s]\n' % ", ".join(anim_txt))


# =================================================================== budowa
SYMS = {
    "big_sand": dict(frame=sand_frame, idle=sand_idle, frac=SACK_FRAC, hit=9, static="sym_big_sand.png"),
    "schematic": dict(frame=schem_frame, idle=schem_idle, frac=SCR_FRAC, hit=9, static="sym_schematic.png"),
}


MODERN_C = {"big_sand": ("scab", "ash-light", "flesh"), "schematic": ("scab", "ash-light", "bone-shade")}


def render_sym(sym):
    d = SYMS[sym]; body, over = [], []
    for f in range(NFR):
        b, o = d["frame"](f)
        body.append(to_game(b, d["frac"])); over.append(to_game(o, d["frac"]))
    idle = [(to_game(l, d["frac"]), t) for l, t in d["idle"]()]
    return body, over, idle


def _merge(frames):
    out = []
    for fr in frames:
        if out and np.array_equal(out[-1][0], fr): out[-1][1] += 1
        else: out.append([fr, 1])
    return out


def build():
    out_dir = os.path.join(HERE, "strips"); os.makedirs(out_dir, exist_ok=True)
    meta = {}; full = {}
    for sym in SYMS:
        body, over, idle = render_sym(sym)
        body, over = _RW.modern_post(body, over, MODERN_C[sym], SYMS[sym]["hit"], big=True, seed=21 + list(SYMS).index(sym))
        full[sym] = (body, over, idle)
        for name, runs, loop, fps, layer in (("win_%s" % sym, _merge(body), False, FPS, "body"),
                                              ("win_%s_over" % sym, _merge(over), False, FPS, "over"),
                                              ("idle_%s" % sym, idle, True, 10, "idle")):
            atlas, regs = pack([r[0] for r in runs])
            fn = "reel_%s.png" % name
            Image.fromarray(atlas, "RGBA").save(os.path.join(out_dir, fn), optimize=True)
            durs = [int(r[1]) for r in runs]
            hf = None
            if layer != "idle":
                acc = 0
                for i, dd in enumerate(durs):
                    if acc + dd > SYMS[sym]["hit"]: hf = i; break
                    acc += dd
            meta[name] = dict(file=fn, regions=regs, durations=durs, loop=loop, fps=fps, layer=layer, atlas=[int(atlas.shape[1]), int(atlas.shape[0])],
                              size=[CAN_W, CAN_H], anchor=list(ANCHOR), hit_frame=hf, mb=round(atlas.shape[0] * atlas.shape[1] * 4 / 1e6, 2))
            print("%-26s atlas %4dx%-4d %5.2f MB  klatek %d  hit %s" % (name, atlas.shape[1], atlas.shape[0], meta[name]["mb"], len(durs), hf), flush=True)
    json.dump(meta, open(os.path.join(out_dir, "meta.json"), "w"), indent=1)
    write_tres(meta, os.path.join(out_dir, "bonus_reels.tres"))
    return full


# =================================================================== podgląd
def _over(dst, src, x, y):
    h, w = src.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, dst.shape[1]), min(y + h, dst.shape[0])
    if x1 <= x0 or y1 <= y0: return
    q = src[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32); a = q[..., 3:4] / 255.0
    dst[y0:y1, x0:x1] = (dst[y0:y1, x0:x1].astype(np.float32) * (1 - a) + q[..., :3] * a + 0.5).astype(np.uint8)


def game_bg():
    """Klatka gry z panelem B (jak bonus_art/final.py), bez symboli."""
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
    for n, k in (("side-panel-lever.png", "lever_rod"), ("side-panel-lever-knob.png", "lever_knob")):
        f.alpha_composite(Image.open(ART + "/best/" + n), (PX0 + int(sl[k][0]), int(sl[k][1])))
    return np.asarray(f.convert("RGB")).copy()


def cell_pos(i):
    c, r = i % 3, i // 3
    cx = (WIN_X[c][0] + WIN_X[c][1] + 1) / 2.0; cy = (WIN_Y[r][0] + WIN_Y[r][1] + 1) / 2.0
    return int(round(PX0 + cx * S - ANCHOR[0])), int(round(cy * S - ANCHOR[1]))


def static_sym(name):
    s = Image.open(ART + "/sym_%s.png" % name)
    s = s.resize((round(s.width * S), round(s.height * S)), Image.LANCZOS)
    can = np.zeros((CAN_H, CAN_W, 4), np.uint8)
    x, y = int(round(ANCHOR[0] - s.width / 2.0)), int(round(ANCHOR[1] - s.height / 2.0))
    can[y:y + s.height, x:x + s.width] = np.asarray(s)
    return can


def expand(runs):
    out = []
    for fr, d in runs: out += [fr] * d
    return out


def preview(full):
    import subprocess
    bg = game_bg()
    others = ["big_blood", "big_souls", "scar", None, None, None, "jackpot", "big_blood", "big_souls"]
    stat = {k: static_sym(k) for k in ("big_blood", "big_souls", "scar", "jackpot", "big_sand", "schematic")}
    idle = {s: [f for f in expand([(fr, d * 3) for fr, d in full[s][2]])] for s in SYMS}     # 10 Hz -> 30 fps
    tmp = os.path.join(HERE, "tmp", "pv"); os.makedirs(tmp, exist_ok=True)
    for fn in os.listdir(tmp): os.remove(os.path.join(tmp, fn))
    n = 0; t_idle = 0
    def emit(row_sym, wf):
        """wf = None (spoczynek) albo numer klatki wygranej."""
        nonlocal n, t_idle
        im = bg.copy()
        for i in range(9):
            if others[i]: _over(im, stat[others[i]], *cell_pos(i))
        for i in (3, 4, 5):
            if wf is None:
                seq = idle[row_sym]; _over(im, seq[(t_idle + (i - 3) * 31) % len(seq)], *cell_pos(i))
            else:
                _over(im, full[row_sym][0][wf], *cell_pos(i))
        if wf is not None:
            for i in (3, 4, 5): _over(im, full[row_sym][1][wf], *cell_pos(i))
        Image.fromarray(im).save(os.path.join(tmp, "f%04d.png" % n), compress_level=1); n += 1; t_idle += 1
        return im
    keep = {}
    for sym in ("big_sand", "schematic"):
        for _ in range(36): emit(sym, None)
        for wf in range(NFR): keep[(sym, wf)] = emit(sym, wf)
        for _ in range(70): emit(sym, None)
    def enc(out, vf):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", "30", "-i", os.path.join(tmp, "f%04d.png"), "-vf", vf,
                        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "14", os.path.join(HERE, out)], check=True)
    enc("preview.mp4", "null")
    enc("preview_zoom.mp4", "crop=519:540:1401:170,scale=1038:1080:flags=neighbor")
    # arkusz kontaktowy: 2 symbole x 12 klatek, wycinek panelu x2
    sel = [0, 4, 8, 9, 11, 14, 18, 24, 30, 33, 37, 41, 45, 48, 50, 52, 54, 59]
    x0, y0, x1, y1 = PX0 + 20, 190, 1920 - 20, 690
    rows = []
    for sym in ("big_sand", "schematic"):
        tiles = [keep[(sym, f)][y0:y1, x0:x1] for f in sel]
        for r in range(3):
            rows.append(np.hstack(tiles[r * 6:(r + 1) * 6]))
    Image.fromarray(np.vstack(rows)).save(os.path.join(HERE, "sheet.png"))
    for sym in ("big_sand", "schematic"):
        ims = [Image.fromarray(keep[(sym, f)][y0:y1, x0:x1]) for f in range(NFR)]
        ims[0].save(os.path.join(HERE, "win_%s.gif" % sym), save_all=True, append_images=ims[1:], duration=33, loop=0)
    print("podgląd gotowy:", n, "klatek")


def check_frames(sym, fs, zoom=3):
    """Klatki kontrolne: jedno pole na tle panelu, powiększone."""
    bg = game_bg(); d = SYMS[sym]
    x, y = cell_pos(4)
    out = []
    for f in fs:
        b, o = d["frame"](f)
        im = bg.copy(); _over(im, to_game(b, d["frac"]), x, y); _over(im, to_game(o, d["frac"]), x, y)
        out.append(im[max(y, 0):y + CAN_H - 60, x + 40:x + CAN_W - 40])
    sheet = np.hstack(out)
    im = Image.fromarray(sheet)
    if zoom != 1: im = im.resize((im.width * zoom // 2, im.height * zoom // 2), Image.NEAREST)
    return im


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "all"
    if cmd == "frames":
        sym = sys.argv[2]; fs = [int(v) for v in sys.argv[3].split(",")]
        check_frames(sym, fs, int(sys.argv[4]) if len(sys.argv) > 4 else 2).save(os.path.join(HERE, "tmp", "chk_%s.png" % sym))
    else:
        full = build()
        preview(full)
