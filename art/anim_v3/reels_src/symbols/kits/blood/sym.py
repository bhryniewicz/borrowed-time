"""Zestaw symbolu KREW (blood): dopracowana kropla + animacja wygranej (makieta poza Godotem).
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).
Wszystko deterministyczne w funkcji tau. Barwa przewodnia: czerwień krwi (+ biel błysku, void)."""
import os, sys, math
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
MOCK = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
for p in (MOCK, os.path.join(MOCK, "symbols")):
    if p not in sys.path: sys.path.insert(0, p)
import common as C
from kit import Sym, ramp, hexc, VOID, PX

ID = "blood"
COLOR = C.SYM_COLOR[ID]
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True

# ---- paleta krwi (jedna barwa: od skrzepu po mokry połysk) ----
R6 = ramp('#2a0a10', '#560d15', '#84121a', '#b01820', '#d22a2a', '#ee5646')
CLOT, DARK, MID, RED, LIT, HOT = R6
SPEC = hexc('#ffd6cc'); WHITE = hexc('#fff3ec')
DEEP = hexc('#170609')

LW, LH = 57, 65                 # płótno klatki w pikselach logicznych (171x195 px + 2 px obróbki)
CX, CY = 28.5, 32.5             # środek płótna = środek okna (i środek obrysu symbolu bazowego)
WIN_T = CY - 25.2               # górna krawędź okna w płótnie (logiczne)
WIN_B = CY + 25.2

def grade(hi, sat=0.96, tint=(0.98, 0.94, 0.97), soften=0.6, pad=1):
    """Jak grade() w symbols/draw.py (dopasowanie do panelu), odrobinę mniej przygaszone – krew ma być nasycona."""
    a = np.asarray(hi).astype(np.float32)
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

def _finish(s, crop=False, shadow=True):
    """Obrys void + cień, bez przycinania (klatki animacji zostają na pełnym płótnie)."""
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    out = cv2.dilate(a, k4) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    if shadow:
        sh = np.zeros_like(out); sh[1:, 1:] = out[:-1, :-1]
        res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[a > 0, :3] = s.rgb[a > 0]; res[a > 0, 3] = 255
    if crop:
        ys, xs = np.where(res[..., 3] > 0)
        res = res[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return res

def _up(lo): return np.repeat(np.repeat(lo, PX, 0), PX, 1)

# ------------------------------------------------------------------ rysunek kropli
OX, OY = 27.0, 39.0             # środek brzucha kropli na płótnie (dobrane tak, by obrys bazy był wyśrodkowany)

def _drop(s, ox, oy, R=12.0, tip=26.0, spec=1, lean=1.0, sx=1.0, sy=1.0):
    """Kropla: brzuch (ox,oy) o promieniu R, szyjka wklęsła, czubek lekko w prawo. sx/sy = zgniecenie brzucha."""
    if abs(sx - 1) < 1e-3 and abs(sy - 1) < 1e-3:
        m = s.chain([(ox, oy, R), (ox + 0.25 * lean, oy - tip * 0.46, R * 0.50), (ox + 0.7 * lean, oy - tip * 0.74, R * 0.21),
                     (ox + 1.0 * lean, oy - tip, 0.75)])
    else:
        m = s.ellipse(ox, oy, R * sx, R * sy) | s.chain([(ox, oy - R * sy * 0.55, R * 0.48 * sx), (ox + 0.5 * lean, oy - R * sy - tip * 0.25, 0.7)])
    s.part(m, R6, R=R * min(sx, sy) * 0.98, bulge=0.92, noise=0.045, th=[0.02, 0.24, 0.47, 0.67, 0.88])
    # cień własny u dołu z prawej i odbite światło na samej krawędzi
    s.shift(s.chain([(ox + R * 0.30, oy + R * 0.74, 1.3), (ox + R * 0.66, oy + R * 0.44, 1.3)]) & m, -1)
    s.shift(s.chain([(ox + R * 0.52, oy + R * 0.80, 0.55), (ox + R * 0.86, oy + R * 0.38, 0.55)]) & m, +2)
    if spec:
        # mokry połysk: długa smuga z lewej + „okienko”
        s.shift(s.chain([(ox - R * 0.60 * sx, oy + R * 0.10, 1.05), (ox - R * 0.42 * sx, oy - R * 0.62, 0.85), (ox - R * 0.12, oy - tip * 0.52, 0.5)]) & m, +1)
        x0, y0 = int(round(ox - R * 0.56 * sx)), int(round(oy - R * 0.38 * sy))
        s.px([(x0, y0), (x0, y0 + 1), (x0, y0 + 2), (x0 + 1, y0 - 2), (x0 + 1, y0 - 1)], SPEC)
        s.px([(x0, y0 + 4)], HOT)
        if spec >= 2:   # błysk: większe okienko i gwiazdka
            s.px([(x0, y0 - 1), (x0 + 1, y0), (x0 + 1, y0 + 1), (x0 + 2, y0 - 3), (x0 + 2, y0 - 2)], SPEC)
            s.px([(x0 + 1, y0 - 1), (x0 + 1, y0 - 2), (x0, y0)], WHITE)
            s.px([(x0 - 1, y0 - 1), (x0 + 3, y0 - 1), (x0 + 1, y0 - 4), (x0 + 1, y0 + 2)], WHITE)
    return m

def _sat(s, x, y, r=2.7, tail=5.0):
    """Mała kropla-satelita."""
    d = s.chain([(x, y, r), (x + 0.15, y - tail, 0.55)])
    s.part(d, R6[1:], R=r, bulge=0.95, th=[0.15, 0.45, 0.72, 0.92])
    s.px([(int(round(x - r * 0.45)), int(round(y - r * 0.2)))], SPEC)

def _bead(s, x, y, r=1.25):
    d = s.ellipse(x, y, r)
    s.part(d, [DARK, RED, LIT], R=r, bulge=1.0, th=[0.2, 0.7])

def _base_sym(ox=OX, oy=OY, R=12.0, tip=26.0, spec=1, sat=(13.2, -17.5), bead=True, sx=1.0, sy=1.0):
    s = Sym(LW, LH, seed=2)
    _drop(s, ox, oy, R, tip, spec, sx=sx, sy=sy)
    if sat is not None: _sat(s, ox + sat[0], oy + sat[1])
    if bead: _bead(s, ox - 13.2, oy + 8.3)
    return s

# ------------------------------------------------------------------ pozy (klatki rysowane „ręcznie”, z pamięcią podręczną)
_POSES = {}
def _g(s): return grade(_up(_finish(s)))

def _star(i):
    """Pęknięcie kropli: 4 klatki – nabrzmiały kleks, jęzory z bulwami, rwące się jęzory, sam wieniec kropli."""
    s = Sym(LW, LH, seed=5); rs = np.random.RandomState(11)
    cx, cy = OX, OY - 3.0
    n = 9; ang = [(-90 + j * 360.0 / n + rs.uniform(-11, 11)) for j in range(n)]
    ln = [rs.uniform(0.66, 1.0) for _ in range(n)]
    core = [14.2, 10.5, 6.5, 0.0][i]; reach = [18.0, 22.5, 24.5, 25.5][i]; wid = [5.0, 3.6, 2.2, 0.0][i]
    bulb = [0.0, 2.3, 2.5, 2.3][i]
    if core > 0:
        m = s.ellipse(cx, cy, core, core * 0.95)
        for j, (a, l) in enumerate(zip(ang, ln)):
            r = reach * l; ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            r0 = core * 0.55 if i < 2 else r * 0.52                       # w 3. klatce jęzor odrywa się od środka
            w0 = wid if i < 2 else wid * 0.7
            m |= s.chain([(cx + ca * r0, cy + sa * r0, w0), (cx + ca * (r0 + r) * 0.5, cy + sa * (r0 + r) * 0.5, w0 * 0.5),
                          (cx + ca * r, cy + sa * r, max(bulb * (0.8 + 0.4 * (j % 3) / 2.0), 0.8))])
        if i == 2: m &= ~s.ellipse(cx + 0.4, cy + 0.6, 2.6, 2.3)
        rp = [R6[2], R6[3], R6[4], R6[5], SPEC] if i == 0 else R6
        s.part(m, rp, R=max(core * 0.55, 2.6), bulge=0.9, noise=0.05)
    else:                                                               # same krople, już daleko
        for j, (a, l) in enumerate(zip(ang, ln)):
            r = reach * l; ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            rr = bulb * (0.7 + 0.4 * (j % 3) / 2.0); x, y = cx + ca * r, cy + sa * r
            if 3 < x < LW - 4 and 3 < y < LH - 4:
                d = s.chain([(x, y, rr), (x - ca * rr * 1.7, y - sa * rr * 1.7, 0.5)])
                s.part(d, [DARK, RED, LIT, HOT], R=rr, bulge=1.0, th=[0.1, 0.5, 0.86])
    if i == 0:                                                          # żar w środku: najjaśniejsza klatka
        s.shift(s.ellipse(cx - 2, cy - 2, 8.0, 7.5), +1)
        s.fill(s.ellipse(cx - 3.0, cy - 3.5, 4.6, 4.0), SPEC); s.fill(s.ellipse(cx - 3.6, cy - 4.2, 2.9, 2.4), WHITE)
        s.px([(int(cx) + 4, int(cy) - 8), (int(cx) + 5, int(cy) - 7), (int(cx) - 9, int(cy) + 2)], SPEC)
    return s

def _hang(i):
    """Kropla zbiera się pod górną krawędzią okna i wisi na szyjce (0..5), aż się urwie."""
    s = Sym(LW, LH, seed=6)
    rb = [2.6, 4.6, 6.8, 8.8, 10.6, 11.8][i]; yb = WIN_T + 3.5 + i * 2.5 + rb * 0.15
    nw = [3.4, 3.0, 2.5, 2.0, 1.4, 0.9][i]
    top = WIN_T + 1.6                                                    # lejek tuż pod krawędzią okna (zlewa się z zaciekiem)
    m = s.chain([(OX, top + nw + 1.6, nw + 2.6), (OX, top + nw + 4.5, nw), (OX, yb - rb * 0.85, nw * 0.8), (OX, yb, rb)])
    m &= s.rect(0, top, LW, LH)
    s.part(m, R6, R=max(rb, 3.0) * 0.98, bulge=0.92, noise=0.045, th=[0.02, 0.24, 0.47, 0.67, 0.88])
    if rb > 4:
        s.shift(s.chain([(OX - rb * 0.58, yb + rb * 0.1, 0.9), (OX - rb * 0.40, yb - rb * 0.55, 0.7)]) & m, +1)
        x0, y0 = int(round(OX - rb * 0.55)), int(round(yb - rb * 0.3))
        s.px([(x0, y0), (x0, y0 + 1)] + ([(x0 + 1, y0 - 1)] if rb > 7 else []), SPEC)
        s.shift(s.chain([(OX + rb * 0.52, yb + rb * 0.80, 0.55), (OX + rb * 0.86, yb + rb * 0.38, 0.55)]) & m, +2)
    return s, yb

def _pose(key):
    if key in _POSES: return _POSES[key]
    kind = key[0]
    if kind == "base": out = _g(_base_sym(spec=key[1], sat=(13.2, -17.5 + key[2])))
    elif kind == "swell":                                   # 1..5: kropla pęcznieje, satelita wsiąka w brzuch
        l = key[1]; R = 12.0 + 0.62 * l; sat = None if l >= 3 else (13.2 - 1.6 * l, -17.5 + 1.4 * l)
        out = _g(_base_sym(oy=OY - 0.3 * l, R=R, tip=26.0 - 0.9 * l, spec=2 if l >= 4 else 1, sat=sat, bead=l < 2))
    elif kind == "flash":                                   # jedna klatka bieli tuż przed pęknięciem
        sm = _base_sym(oy=OY - 1.6, R=15.4, tip=21.5, spec=0, sat=None, bead=False)
        sm.rgb[sm.a] = WHITE; sm.rgb[sm.a & (sm.idx <= 1)] = SPEC
        out = _g(sm)
    elif kind == "burst": out = _g(_star(key[1]))
    elif kind == "hang": out = _g(_hang(key[1])[0])
    elif kind == "fall": out = _g(_base_sym(R=11.2, tip=30.0, sat=None, bead=False))
    elif kind == "squash":
        sx, sy, dy = [(1.24, 0.74, 3.2), (0.90, 1.10, -1.2)][key[1]]
        out = _g(_base_sym(oy=OY + dy, R=12.0, tip=[14.0, 28.0][key[1]], sat=None, bead=False, sx=sx, sy=sy))
    else: raise KeyError(key)
    _POSES[key] = out
    return out

def _shift(spr, dx, dy):
    """Przesunięcie klatki o całe piksele (bez zawijania)."""
    dx, dy = int(round(dx)), int(round(dy))
    if not dx and not dy: return spr
    out = np.zeros_like(spr); h, w = spr.shape[:2]
    xs0, xs1 = max(0, -dx), min(w, w - dx); ys0, ys1 = max(0, -dy), min(h, h - dy)
    if xs1 > xs0 and ys1 > ys0: out[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = spr[ys0:ys1, xs0:xs1]
    return out

_BBOX = None
def _bbox():
    """Ramka przycięcia symbolu bazowego na płótnie (px, po obróbce)."""
    global _BBOX
    if _BBOX is None:
        lo = _finish(_base_sym()); ys, xs = np.where(lo[..., 3] > 0)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        assert (LW - (x1 - x0)) == 2 * x0 and (LH - (y1 - y0)) == 2 * y0, ("symbol bazowy nie jest wyśrodkowany", x0, x1, y0, y1)
        _BBOX = (x0 * PX, y0 * PX, x1 * PX + 2, y1 * PX + 2)
    return _BBOX
def _crop(spr):
    x0, y0, x1, y1 = _bbox(); return spr[y0:y1, x0:x1]

def base():
    """Dopracowany symbol statyczny (RGBA, 101x125)."""
    return _crop(_pose(("base", 1, 0))).copy()

def idle(t, cell):
    """Spoczynek: co ok. 7 s mokry błysk, a w połowie okresu satelita na chwilę opada (kapnięcie)."""
    ph = (t + cell * 1.37) % 7.0
    if 3.0 <= ph < 3.13: return _crop(_pose(("base", 2, 0)))
    if 6.2 <= ph < 6.28: return _crop(_pose(("base", 1, 1)))
    if 6.28 <= ph < 6.40: return _crop(_pose(("base", 1, 2)))
    return None

# ------------------------------------------------------------------ czas
def _sm(a, b, x):
    x = min(max((x - a) / (b - a), 0.0), 1.0); return x * x * (3 - 2 * x)
def _lin(a, b, x): return min(max((x - a) / (b - a), 0.0), 1.0)
def _v(u, k):
    """Czas lokalny pola k: uderzenia idą po kolei wzdłuż linii, pod koniec pola się wyrównują."""
    return u - 0.04 * k * (1.0 - _sm(0.50, 0.80, u))
T_BURST = 0.15; T_HANG = 0.24; T_FALL = 0.40; T_LAND = 0.455; T_BOB = 0.54; T_OUT = 0.80
BEATS = (0.60, 0.71)

def win_sprite(tau, dur, k, big):
    u = min(max(tau / dur, 0.0), 1.0); v = _v(u, k); fr = int(tau * 30)        # klatkowanie 30/s
    if v < T_BURST:                                                            # zapowiedź: drżenie i pęcznienie
        l = max(0, min(5, int(v / T_BURST * 6)))
        if l == 0: return _pose(("base", 1, 0))
        amp = 0 if l <= 1 else (PX if l < 4 else 2 * PX)
        return _shift(_pose(("swell", l)), amp if fr % 2 else -amp, 0)
    if v < T_BURST + 0.016: return _pose(("flash",))
    if v < T_HANG: return _pose(("burst", min(3, int((v - T_BURST - 0.016) / (T_HANG - T_BURST - 0.016) * 4))))
    if v < T_FALL: return _pose(("hang", min(5, int((v - T_HANG) / (T_FALL - T_HANG) * 6))))
    if v < T_LAND:                                                             # urwała się: spada z przyspieszeniem
        p = (v - T_FALL) / (T_LAND - T_FALL); y0 = _hang(5)[1] - OY
        return _shift(_pose(("fall",)), 0, PX * round(y0 + (2.5 - y0) * p * p))
    if v < T_LAND + 0.045: return _pose(("squash", 0))
    if v < T_BOB: return _pose(("squash", 1))
    if v < T_OUT:                                                              # kołysze się w kałuży, bije jak serce
        fl = -3.0 * _lin(T_BOB, T_BOB + 0.04, v) * (1.0 - _lin(T_OUT - 0.05, T_OUT, v))        # unosi się na kałuży
        dy = PX * round(fl + 1.4 * math.sin((v - T_BOB) / 0.13 * 2 * math.pi) * (1.0 - _lin(T_OUT - 0.05, T_OUT, v)))
        for b in BEATS:
            if b <= v < b + 0.018: return _shift(_pose(("swell", 3 if big else 2)), 0, dy)
            if b + 0.018 <= v < b + 0.04: return _shift(_pose(("swell", 1)), 0, dy)
        return _shift(_pose(("base", 1, 0)), 0, dy)
    if 0.90 <= v < 0.955: return _pose(("base", 2, 0))                         # końcowy mokry błysk
    return _pose(("base", 1, 0))

# ------------------------------------------------------------------ efekty (bloki 3 px, bez miękkich poświat)
TINT = np.array([0.80, 0.20, 0.23], np.float32)
G = 3
def _s3(v): return int(math.floor(v / 3.0)) * 3
def _eo(x): x = min(max(x, 0.0), 1.0); return 1 - (1 - x) ** 3
def _ei(x): x = min(max(x, 0.0), 1.0); return x * x
def _bump(v, c, w):
    p = (v - c) / w
    return math.sin(math.pi * p) if 0.0 <= p < 1.0 else 0.0

def _blk(img, x, y, w, h, col, a=1.0, clip=None):
    x0, y0, x1, y1 = int(x), int(y), int(x + w), int(y + h)
    if clip is not None:
        x0 = max(x0, clip[0]); y0 = max(y0, clip[1]); x1 = min(x1, clip[2]); y1 = min(y1, clip[3])
    x0 = max(x0, 0); y0 = max(y0, 0); x1 = min(x1, img.shape[1]); y1 = min(y1, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.995: img[y0:y1, x0:x1] = col
    elif a > 0.02:
        r = img[y0:y1, x0:x1]
        r[:] = (r.astype(np.float32) * (1.0 - a) + np.array(col, np.float32) * a + 0.5).astype(np.uint8)

_DATA = {}
def _data(k, big, w, h):
    key = (k, bool(big), w, h)
    if key in _DATA: return _DATA[key]
    rs = np.random.RandomState(1000 + 17 * k + (500 if big else 0)); D = {}
    wl, hl = w // 3, h // 3
    # plama rozbryzgu na płytce (siatka logiczna): rnorm = kiedy piksel się pojawia
    yy, xx = np.mgrid[0:hl, 0:wl].astype(np.float32); cx, cy = wl / 2.0 - 1.5, hl / 2.0 + 3.5
    dist = np.hypot(xx - cx, yy - cy); m = dist < 9.5
    for j in range(10):
        a = rs.uniform(0, 2 * math.pi); L = rs.uniform(13, 25 if not big else 30); w0 = rs.uniform(2.0, 3.4)
        for q in np.linspace(0.3, 1.0, 14):
            px_, py_ = cx + math.cos(a) * L * q, cy + math.sin(a) * L * q
            m |= np.hypot(xx - px_, yy - py_) < (w0 * (1.15 - q) + (1.6 if q > 0.97 else 0.0))
    for j in range(16 if not big else 26):
        a = rs.uniform(0, 2 * math.pi); r = rs.uniform(15, 27)
        m |= np.hypot(xx - (cx + math.cos(a) * r), yy - (cy + math.sin(a) * r)) < rs.choice([0.8, 1.2, 1.7])
    er = cv2.erode(m.astype(np.uint8), np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
    col = np.zeros((hl, wl, 3), np.uint8); col[m] = CLOT; col[er] = DARK
    sp = er & (rs.rand(hl, wl) < 0.07); col[sp] = MID
    D["stain_m"] = np.repeat(np.repeat(m, 3, 0), 3, 1); D["stain_c"] = np.repeat(np.repeat(col, 3, 0), 3, 1).astype(np.float32)
    D["stain_r"] = np.repeat(np.repeat(dist / 27.0, 3, 0), 3, 1)
    # zacieki z górnej krawędzi
    xs = list(range(6, w - 15, 21)); rs.shuffle(xs)
    D["curt"] = [(int(x0) + int(rs.randint(0, 4)) * 3, int(rs.choice([3, 6, 6, 9])), rs.uniform(0.0, 0.11), rs.uniform(0.14, 0.62 if big else 0.50) ** 1.3 * 1.5 * h) for x0 in xs[:5 if big else 4]]
    D["lip"] = [3 * int(round(1.6 + 1.1 * math.sin(c * 0.55 + k * 2.1) + rs.uniform(-0.5, 0.9))) for c in range(wl + 1)]
    D["bead"] = [(int(rs.randint(2, wl - 2)) * 3, rs.uniform(0.02, 0.12)) for _ in range(6)]
    # cząstki pęknięcia
    n = 46 if big else 28; ang = rs.uniform(0, 2 * math.pi, n); up = rs.rand(n) < 0.35
    ang[up] = rs.uniform(math.pi * 1.05, math.pi * 1.95, up.sum())
    D["p_ang"] = ang; D["p_spd"] = rs.uniform(190, 600 if big else 520, n)
    D["p_sz"] = rs.choice([3, 3, 6, 6, 9], n); D["p_life"] = rs.uniform(0.16, 0.42, n)
    D["p_stick"] = rs.rand(n) < 0.6; D["p_len"] = rs.uniform(6, 60 if big else 42, n); D["p_dsp"] = rs.uniform(35, 95, n)
    D["p_col"] = rs.randint(0, 3, n)
    # chlupnięcie przy lądowaniu i uderzenia serca
    n2 = 16 if big else 10
    D["s_ang"] = rs.uniform(math.radians(205), math.radians(335), n2); D["s_spd"] = rs.uniform(170, 360, n2)
    D["s_life"] = rs.uniform(0.18, 0.34, n2); D["s_sz"] = rs.choice([3, 3, 6], n2)
    # przelewanie się przez dolną krawędź okna
    n3 = 6 if big else 4
    D["over"] = [(int(rs.randint(3, wl - 4)) * 3, int(rs.choice([3, 6, 6])), rs.uniform(0.30, 0.50), rs.uniform(30, 135) if big else rs.uniform(15, 62)) for _ in range(n3)]
    # bąble w kałuży
    D["bub"] = [(int(rs.randint(3, wl - 4)) * 3, rs.uniform(0.25, 0.5), rs.uniform(0, 1)) for _ in range(5)]
    _DATA[key] = D
    return D

def _level(v, u, h, big):
    L = (0.37 if big else 0.29) * h * _eo(_lin(0.19, 0.44, v))
    L += 0.06 * h * _bump(v, T_LAND, 0.07)
    for b in BEATS: L += 0.035 * h * _bump(v, b, 0.05)
    return L * (1.0 - _sm(0.80, 0.95, u))

def win_under(img, rects, tau, dur, big):
    u = min(max(tau / dur, 0.0), 1.0); fade = 1.0 - _sm(0.82, 0.97, u)
    for k, (x, y, w, h) in enumerate(rects):
        v = _v(u, k); clip = (x, y, x + w, y + h); D = _data(k, big, w, h)
        # 1. płytka nasiąka czerwienią
        at = (0.30 * _sm(0.0, T_BURST, v) + (0.34 if v >= T_BURST else 0.0)) * fade
        if at > 0.01:
            reg = img[y:y + h, x:x + w]
            reg[:] = (reg.astype(np.float32) * (1.0 - at + at * TINT) + np.array(CLOT, np.float32) * (at * 0.35)).astype(np.uint8)
        # 2. błysk uderzenia (schodkowy)
        if T_BURST <= v < T_BURST + 0.016: _blk(img, x, y, w, h, SPEC, 0.80)
        elif T_BURST + 0.016 <= v < T_BURST + 0.040: _blk(img, x, y, w, h, LIT, 0.48)
        elif T_BURST + 0.040 <= v < T_BURST + 0.064: _blk(img, x, y, w, h, RED, 0.24)
        # 3. plama rozbryzgu
        if v >= T_BURST + 0.016 and fade > 0.02:
            g = 0.45 + 0.75 * _lin(T_BURST + 0.016, T_BURST + 0.07, v)
            hh, ww = D["stain_m"].shape; reg = img[y:y + hh, x:x + ww]
            m = D["stain_m"] & (D["stain_r"] <= g); a = 0.93 * fade
            reg[m] = (reg[m].astype(np.float32) * (1 - a) + D["stain_c"][m] * a).astype(np.uint8)
        # 4. krew sączy się spod górnej krawędzi: perlenie, warga, zacieki
        if v < T_BURST:
            for bx, bt in D["bead"]:
                if v >= bt: _blk(img, x + bx, y, 3 if v < bt + 0.05 else 6, 3 if v < bt + 0.03 else (6 if v < bt + 0.07 else 9), RED, 1.0, clip)
        else:
            slide = _s3(h * 1.05 * _ei(_lin(0.80, 0.96, u)))
            lipg = _lin(T_BURST, T_BURST + 0.05, v) * (1.0 - _sm(0.80, 0.93, u))
            for xo, wd, d, lmax in D["curt"]:
                v0 = T_BURST + 0.02 + d
                if v < v0: continue
                ln = _s3(lmax * _eo(_lin(v0, v0 + 0.22, v)) + 14.0 * _lin(v0 + 0.22, T_OUT, v))
                y0 = y + slide; y1 = y + slide + ln
                if ln < 3: continue
                _blk(img, x + xo, y0, wd, ln, MID, 1.0, clip)
                _blk(img, x + xo, y0, 3, ln, RED, 1.0, clip)
                if wd >= 9: _blk(img, x + xo + wd - 3, y0, 3, ln, DARK, 1.0, clip)
                _blk(img, x + xo - 3, y1 - 9, wd + 6, 6, MID, 1.0, clip)                 # nabrzmiała główka zacieku
                _blk(img, x + xo, y1 - 3, wd, 3, MID, 1.0, clip)
                _blk(img, x + xo - 3, y1 - 9, 3, 3, LIT, 1.0, clip)
                _blk(img, x + xo + wd, y1 - 6, 3, 3, DARK, 1.0, clip)
            if lipg > 0.02:
                for c, lh in enumerate(D["lip"]):
                    hh = _s3(lh * lipg + 1.5)
                    if hh >= 3:
                        _blk(img, x + c * 3, y, 3, hh, MID, 1.0, clip); _blk(img, x + c * 3, y, 3, 3, RED, 1.0, clip)
                        _blk(img, x + c * 3, y + hh, 3, 3, CLOT, 0.8, clip)
        # 5. kałuża – tylna fala (symbol stoi między tylną a przednią)
        L = _level(v, u, h, big)
        if L > 2:
            for c in range(0, w, 3):
                xc = x + c
                ys = y + h - L - 9 + 4.0 * math.sin(xc * 0.085 + tau * 5.0 + k) + 2.5 * math.sin(xc * 0.19 - tau * 7.3)
                ys = _s3(ys)
                _blk(img, xc, ys, 3, y + h - ys, DARK, 1.0, clip); _blk(img, xc, ys, 3, 3, MID, 1.0, clip)

def _particles(img, cx, cy, D, dt, fade, big):
    if dt < 0.02: return
    g = 720.0
    for i in range(len(D["p_ang"])):
        ca, sa = math.cos(D["p_ang"][i]), math.sin(D["p_ang"][i]); sp = D["p_spd"][i]; sz = int(D["p_sz"][i]); T = D["p_life"][i]
        def pos(t): return cx + ca * (30 + sp * t), cy + sa * (30 + sp * t) * 0.95 + 0.5 * g * t * t
        col = (LIT, RED, MID)[D["p_col"][i]]
        if dt < T:
            px_, py_ = pos(dt)
            if dt > 0.03:
                qx, qy = pos(dt - 0.028); _blk(img, _s3(qx), _s3(qy), max(3, sz - 3), max(3, sz - 3), DARK)
            if sz >= 6 and dt > 0.07: _blk(img, _s3(px_) - 3, _s3(py_) - 3, sz + 6, sz + 6, DEEP)
            _blk(img, _s3(px_), _s3(py_), sz, sz, HOT if dt < 0.10 else col)
            if sz >= 6: _blk(img, _s3(px_), _s3(py_), 3, 3, SPEC if dt < 0.2 else HOT)
        elif D["p_stick"][i] and fade > 0.03:
            px_, py_ = pos(T); px_, py_ = _s3(px_), _s3(py_)
            ln = _s3(min(D["p_len"][i], D["p_dsp"][i] * (dt - T)))
            _blk(img, px_ - 3, py_, sz + 6, sz, DARK, fade); _blk(img, px_, py_ - 3, sz, sz + 6, DARK, fade)   # rozpryśnięta plamka
            _blk(img, px_, py_, sz, sz, MID, fade)
            if ln >= 3:
                _blk(img, px_, py_ + sz, 3, ln, MID, fade); _blk(img, px_, py_ + sz + ln - 3, 3, 3, RED, fade)
                if sz >= 6: _blk(img, px_ + 3, py_ + sz, 3, max(3, ln // 2), DARK, fade)

def _rope(img, rects, u, tau, big, fade):
    """Żyła krwi łącząca trafione pola: rysowana tylko na kamiennych listwach (w oknach znika pod kałużą)."""
    cen = [(x + w / 2.0, y + h / 2.0 + 12) for x, y, w, h in rects]
    T0 = 18 if big else 15
    T = _s3(T0 * (1.0 - _sm(0.80, 0.93, u)) + 1.5)
    if T < 3: return
    pts = []; dsum = 0.0
    for j in range(len(cen) - 1):
        (ax, ay), (bx, by) = cen[j], cen[j + 1]; L = math.hypot(bx - ax, by - ay); n = int(L / 3)
        ug = T_BURST + 0.04 * j + 0.025; grow = _lin(ug, ug + 0.04, u)
        if grow <= 0: dsum += L; continue
        nx, ny = -(by - ay) / L, (bx - ax) / L
        out = []
        for q in range(n + 1):
            px_, py_ = ax + (bx - ax) * q / n, ay + (by - ay) * q / n
            if any(rx - 3 <= px_ < rx + rw + 3 and ry - 3 <= py_ < ry + rh + 3 for rx, ry, rw, rh in rects): continue
            out.append((px_, py_, dsum + L * q / n, q))
        out = out[:max(1, int(len(out) * grow + 0.999))]
        for px_, py_, d, q in out:
            wob = 3 * round(1.3 * math.sin(d * 0.19 + j * 2.0) + 0.6 * math.sin(d * 0.07 + tau * 6.0))
            pts.append((_s3(px_ + nx * wob), _s3(py_ + ny * wob), d, j))
        dsum += L
    if not pts: return
    total = max(dsum, 1.0); pulse = ((tau * 2.4) % 1.0) * (total + 120) - 60
    for px_, py_, d, j in pts: _blk(img, px_ - T // 2 - 3, py_ - T // 2 - 3, T + 6, T + 6, DEEP)
    for px_, py_, d, j in pts:
        hot = abs(d - pulse) < 16; t2 = T + (3 if hot else 0)
        x0, y0 = px_ - t2 // 2, py_ - t2 // 2
        _blk(img, x0, y0, t2, t2, LIT if hot else RED)
        _blk(img, x0, y0, t2, 3, SPEC if hot else HOT); _blk(img, x0, y0 + t2 - 3, t2, 3, DARK)
    for idx in range(2, len(pts), 5):                                   # krople zwisające z żyły
        px_, py_, d, j = pts[idx]; ln = _s3(6 + 12 * (0.5 + 0.5 * math.sin(d * 0.9 + tau * 3.0 + j)))
        _blk(img, px_, py_ + T // 2, 3, ln, MID, fade); _blk(img, px_, py_ + T // 2 + ln, 3, 3, RED, fade)

def win_over(img, rects, tau, dur, big):
    u = min(max(tau / dur, 0.0), 1.0); fade = 1.0 - _sm(0.82, 0.97, u)
    Hh, Ww = img.shape[:2]
    if LINE_FX: _rope(img, rects, u, tau, big, fade)
    for k, (x, y, w, h) in enumerate(rects):
        v = _v(u, k); clip = (x, y, x + w, y + h); D = _data(k, big, w, h)
        cx, cy = x + w / 2.0 - 4.5, y + h / 2.0 + 10.5
        # 1. przednia fala kałuży + bąble
        L = _level(v, u, h, big)
        if L > 2:
            for c in range(0, w, 3):
                xc = x + c
                wv = 4.0 * math.sin(xc * 0.075 - tau * 5.6 + 1.3 * k) + 2.0 * math.sin(xc * 0.23 + tau * 9.0)
                ys = _s3(y + h - L + wv)
                _blk(img, xc, ys, 3, y + h - ys, MID, 1.0, clip)
                _blk(img, xc, ys, 3, 3, HOT if wv < -3.5 else LIT, 1.0, clip); _blk(img, xc, ys + 3, 3, 6, RED, 1.0, clip)
                _blk(img, xc, ys + 33, 3, y + h - ys - 33, DARK, 1.0, clip)
            for bx, per, ph in D["bub"]:
                p = ((tau / per) + ph) % 1.0; by = y + h - 6 - p * (L - 12)
                if L > 24 and p < 0.92:
                    _blk(img, x + bx, _s3(by), 6, 6, DARK, 1.0, clip); _blk(img, x + bx, _s3(by), 3, 3, LIT, 1.0, clip)
                elif L > 24:
                    _blk(img, x + bx - 3, _s3(y + h - L) - 6, 3, 3, HOT, 1.0, clip); _blk(img, x + bx + 6, _s3(y + h - L) - 6, 3, 3, HOT, 1.0, clip)
        # 2. krew przelewa się przez dolną krawędź okna i ścieka po ramie
        slide_a = _ei(_lin(0.80, 0.95, u))
        for i, (xo, wd, d, lmax) in enumerate(D["over"]):
            if v < d: continue
            ln = _s3(lmax * _eo(_lin(d, d + 0.25, v))); y0 = y + h + _s3(1.2 * lmax * slide_a)
            if ln >= 3:
                _blk(img, x + xo, y0, wd, ln, MID, fade); _blk(img, x + xo, y0, 3, ln, RED, fade)
                _blk(img, x + xo - 3, y0 + ln - 6, wd + 6, 6, RED, fade); _blk(img, x + xo - 3, y0 + ln - 6, 3, 3, HOT, fade)
            if i % 2 == 0:
                dt = (v - d - 0.30) * dur
                if 0 <= dt < 0.5 and fade > 0.02:
                    yd = y + h + lmax + 0.5 * 620 * dt * dt
                    _blk(img, x + xo, _s3(yd) - 6, 3, 6, DARK, max(0.0, 1 - dt * 2) * fade); _blk(img, x + xo, _s3(yd), 6, 6, RED, max(0.0, 1 - dt * 1.6) * fade)
        # 3. uderzenie: promieniste kreski rozbryzgu wylatujące spod okna (2-4 klatki)
        p = (v - T_BURST) / 0.085
        if 0.0 <= p < 1.0:
            nr = 16 if big else 12; r0 = 62 + (150 if big else 115) * _eo(p); ln = 30 * (1.0 - p) + 9
            col = HOT if p < 0.3 else (LIT if p < 0.6 else RED)
            for q in range(nr):
                a = (q + 0.5 * (k % 2)) * 2 * math.pi / nr + 0.2 * math.sin(q * 3.1 + k)
                ca, sa = math.cos(a), math.sin(a); rr = r0 * (0.82 + 0.3 * ((q * 5 + k) % 4) / 3.0)
                for st in range(0, int(ln), 3):
                    px_, py_ = cx + ca * (rr + st), cy + sa * (rr + st) * 0.92
                    hd = st >= ln - 6; sz = 6 if st > ln * 0.3 else 3
                    _blk(img, _s3(px_), _s3(py_), sz, sz, (SPEC if p < 0.3 else HOT) if hd else col)
        # 4. rozbryzg z pęknięcia (część kropli przykleja się do ramy i ścieka)
        _particles(img, cx, cy, D, (v - T_BURST - 0.016) * dur, fade, big)
        # 5. chlupnięcie przy lądowaniu nowej kropli + bicie serca
        ev = [(T_LAND, 1.0)] + ([(b, 0.6) for b in BEATS] if big else [])
        for te, scale in ev:
            dt = (v - te) * dur
            if 0 <= dt < 0.36:
                sy0 = y + h - _level(te + 0.001, min(u, 0.79), h, big)
                for i in range(len(D["s_ang"])):
                    if dt >= D["s_life"][i]: continue
                    ca, sa = math.cos(D["s_ang"][i]), math.sin(D["s_ang"][i]); sp = D["s_spd"][i] * scale; sz = int(D["s_sz"][i])
                    px_ = cx + ca * (28 + sp * dt) * 1.25; py_ = sy0 + sa * sp * dt + 0.5 * 900 * dt * dt
                    _blk(img, _s3(px_), _s3(py_), sz, sz, HOT if dt < 0.06 else (LIT if i % 2 else RED))
                    if sz >= 6: _blk(img, _s3(px_), _s3(py_), 3, 3, SPEC)
    # 6. wielka wygrana: krew spływa spod całej ramy bębnów
    if big and LINE_FX:
        gx, gy, gw, gh = C.GRID_RECT; rs = np.random.RandomState(77)
        for i in range(9):
            xo = gx + 24 + int(rs.randint(0, (gw - 48) // 3)) * 3; d = rs.uniform(0.30, 0.52); lmax = rs.uniform(45, 150); wd = int(rs.choice([3, 6, 6, 9]))
            if u < d: continue
            ln = _s3(lmax * _eo(_lin(d, d + 0.28, u))); y0 = gy + gh - 3 + _s3(1.15 * lmax * _ei(_lin(0.80, 0.95, u)))
            if ln >= 3:
                _blk(img, xo, y0, wd, ln, MID, fade); _blk(img, xo, y0, 3, ln, RED, fade)
                if wd >= 9: _blk(img, xo + wd - 3, y0, 3, ln, DARK, fade)
                _blk(img, xo - 3, y0 + ln - 6, wd + 6, 6, RED, fade); _blk(img, xo - 3, y0 + ln - 6, 3, 3, HOT, fade)

if __name__ == "__main__":
    b = base(); Image.fromarray(b, "RGBA").save(os.path.join(MOCK, "symbols", "final", ID + ".png"))
    print("zapisano symbols/final/%s.png" % ID, b.shape[1], "x", b.shape[0], "| klatka animacji", _pose(("base", 1, 0)).shape[1], "x", _pose(("base", 1, 0)).shape[0])
