"""Zestaw symbolu KORONA: bryła 3D renderowana do pixel-artu (obrót wokół osi pionowej), animacja wygranej.
Kontrakt: ID, COLOR, base(), idle(), win_sprite(), win_under(), win_over(). Wszystko deterministyczne w funkcji tau."""
import os, sys, math, functools
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
MOCK = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
if MOCK not in sys.path: sys.path.insert(0, MOCK)
import common as C

ID = "crown"
COLOR = C.SYM_COLOR[ID]
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True
PX = 3                      # piksel logiczny = 3 px źródła
SS = 4                      # nadpróbkowanie przy rasteryzacji bryły
def _hx(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
VOID = _hx("1b1a1d")
GOLD = [_hx(h) for h in ("2c1f0c", "5c4312", "93701a", "c69a26", "f0c43c", "fbe88c")]   # 6 tonów złota (żółte)
GEM = [_hx(h) for h in ("a48a36", "ecd98c", "fff3c0", "ffffff")]                      # klejnoty jasnozłote/białe
WHITE = _hx("fffbe6")
C_DARK, C_MID, C_LIGHT = GOLD[2], GOLD[4], GOLD[5]
G_TH = (0.12, 0.30, 0.49, 0.68, 0.875)
GEM_TH = (0.40, 0.62, 0.86)

# ---- bryła (jednostki: piksele logiczne) ----
RB, FLARE, HB, HTIP, HVAL, RY, RBALL = 13.4, 2.1, 7.0, 19.0, 3.6, 2.6, 2.05
PIV_Y = -13.0               # punkt skalowania/przechyłu względem dołu obręczy (y w dół)
P72 = 72.0
_rs = np.random.RandomState(11)
_WORN = (_rs.rand(10, 8).astype(np.float32) - 0.5) * 0.11      # wytarcia: łaty ok. 2x2 piksele
_SCR = (_rs.rand(10, 8) < 0.05)
LIGHT = np.array([-0.52, -0.64, 0.56]); LIGHT = LIGHT / np.linalg.norm(LIGHT)

def _prof(a_deg):
    """Wysokość zębów korony nad obręczą dla kąta obiektu a (stopnie) + znak zbocza."""
    u = ((a_deg / P72 + 0.5) % 1.0) - 0.5
    tri = 1.0 - 2.0 * np.abs(u)
    return HVAL + (HTIP - HVAL) * np.minimum(1.0, tri * 1.10) ** 1.45, np.sign(-u)       # zbocze: +1 gdy wysokość rośnie z kątem

_MD = np.array([-90, -72, -52, -38, -20, 0, 20, 38, 55, 70, 82, 90], np.float32)
_MV = np.array([0.52, 0.72, 0.95, 0.86, 0.77, 0.66, 0.56, 0.41, 0.35, 0.43, 0.58, 0.60], np.float32)
def _metal(phi):
    """Jasność polerowanego złota w funkcji kąta widzenia (rad): refleks z lewej-góry, ciemny pas odbicia, kontra z prawej."""
    return np.interp(np.degrees(phi), _MD, _MV)

def _raster(theta, s, roll, LW, LH, ox, oy):
    """Zwraca (lev float, mat uint8) w rozdzielczości SS*logiczna. mat: 0 nic, 1 złoto, 2 klejnot."""
    W, Hh = LW * SS, LH * SS
    lev = np.zeros((Hh, W), np.float32); mat = np.zeros((Hh, W), np.uint8)
    cr, sr = math.cos(math.radians(roll)), math.sin(math.radians(roll))
    def put(x, y, v, m):
        y = y - PIV_Y * s
        if roll: x, y = x * cr - y * sr, x * sr + y * cr
        X = np.floor((x + ox) * SS).astype(np.int32); Y = np.floor((y + oy) * SS).astype(np.int32)
        ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < Hh)
        lev[Y[ok], X[ok]] = v[ok] if isinstance(v, np.ndarray) else v
        mat[Y[ok], X[ok]] = m
    step = 0.7 / SS
    dphi = step / ((RB + FLARE) * s)
    hs = np.arange(0, HTIP * s + step, step) / s            # wysokość nad obręczą (jedn. modelu)
    hb = np.arange(0, HB * s + step, step) / s
    th = math.radians(theta)
    def wall(phis, front):
        P, Hm = np.meshgrid(phis, hs)
        a = np.degrees(P - th)
        Hp, slope = _prof(a)
        ok = Hm <= Hp
        R = (RB + FLARE * Hm / HTIP) * s
        x = R * np.sin(P); y = (-HB - Hm + RY * np.cos(P)) * s
        ai = (np.floor(a / P72 * 10) % 10).astype(int); hi = np.clip((Hm * 8 / HTIP).astype(int), 0, 7)
        if front:
            v = _metal(P) + 0.09 * (Hm / HTIP - 0.4) + _WORN[ai, hi]
            v = np.where(_SCR[ai, hi], v - 0.17, v)
            edge = (Hp - Hm) < 1.15
            v = np.where(edge, v + 0.15 * slope, v)                              # faza zębów: lewe zbocze jasne, prawe ciemne
            v = np.where(Hm < 0.95, v - 0.30, v)                                 # szew nad obręczą
        else:
            v = 0.09 + 0.23 * (0.5 + 0.5 * np.cos(P - math.radians(215))) + 0.5 * _WORN[ai, hi]
            v = np.where((Hp - Hm) < 1.0, v + 0.10, v)
            v = np.minimum(v, 0.44)
        put(x[ok], y[ok], v[ok].astype(np.float32), 1)
        # obręcz
        P2, B = np.meshgrid(phis, hb)
        x = (RB + 0.45) * s * np.sin(P2); y = (-B + RY * np.cos(P2)) * s
        if front:
            v = _metal(P2) - 0.05
            v = np.where(B > HB - 1.2, v + 0.17, v); v = np.where(B < 1.15, v - 0.24, v)
            v = np.where((B > 1.15) & (B < 2.1), v + 0.05, v)
        else:
            v = np.full(P2.shape, 0.14)
        put(x.ravel(), y.ravel(), v.ravel().astype(np.float32), 1)
    def ball(phi, front):
        cx = (RB + FLARE) * s * math.sin(phi); cy = (-HB - HTIP - 0.3 + RY * math.cos(phi)) * s; r = max(1.7, RBALL * s)
        ny = np.arange(0, 4.2 * s, step); nx = np.arange(-0.75 * s, 0.75 * s + step, step); NX, NY = np.meshgrid(nx, ny)   # szyjka pod kulką
        put((cx + NX).ravel(), (cy + NY).ravel(), (0.62 if front else 0.2) - 0.25 * (NX.ravel() > 0), 1)
        g = np.arange(-r, r + step, step); GX, GY = np.meshgrid(g, g); d2 = GX * GX + GY * GY; ok = d2 <= r * r
        nz = np.sqrt(np.clip(r * r - d2, 0, None)) / r
        L = (GX / r) * LIGHT[0] + (GY / r) * LIGHT[1] + nz * LIGHT[2]
        v = 0.22 + 0.78 * np.clip(L, 0, 1) ** 0.85
        v = np.where(L > 0.92, 1.05, v)
        if not front: v = v * 0.42
        put((cx + GX)[ok], (cy + GY)[ok], v[ok].astype(np.float32), 1)
    angs = [th + math.radians(P72 * i) for i in range(5)]
    wall(np.arange(math.pi / 2, 3 * math.pi / 2, dphi), False)
    for p in angs:
        if math.cos(p) < 0: ball(p, False)
    wall(np.arange(-math.pi / 2, math.pi / 2, dphi), True)
    for p in sorted(angs, key=lambda q: math.cos(q)):
        if math.cos(p) >= 0: ball(p, True)
    for i, p in enumerate(angs):                               # klejnoty pod zębami, ćwieki między nimi
        c = math.cos(p)
        if c > 0.14:
            cx = (RB + 0.45) * s * math.sin(p); cy = (-HB / 2 + RY * c) * s
            rx = max(1.0, 2.7 * s * c); ry = 2.7 * s
            g = np.arange(-ry - 1.2, ry + 1.2 + step, step); GX, GY = np.meshgrid(g, g)
            e = np.abs(GX) / (rx + 1.25) + np.abs(GY) / (ry + 1.25)
            put((cx + GX)[e <= 1], (cy + GY)[e <= 1], 0.02, 1)
            e = np.abs(GX) / rx + np.abs(GY) / ry; ok = e <= 1
            v = 0.66 - 0.30 * (GX / rx * 0.55 + GY / ry * 0.75)
            v = np.where(((GX / rx + 0.36) ** 2 + (GY / ry + 0.40) ** 2) < 0.10, 1.2, v)
            put((cx + GX)[ok], (cy + GY)[ok], v[ok].astype(np.float32), 2)
        q = p + math.radians(36); c = math.cos(q)
        if c > 0.30:
            cx = (RB + 0.45) * s * math.sin(q); cy = (-HB / 2 + RY * c) * s
            g = np.arange(-1.0, 1.0 + step, step); GX, GY = np.meshgrid(g, g)
            ok = (GX * GX + GY * GY) <= (0.8 * s) ** 2
            put((cx + 0.8 + GX)[ok], (cy + 0.8 + GY)[ok], 0.03, 1)
            put((cx + GX)[ok], (cy + GY)[ok], 1.0, 1)
    return lev, mat

def _down(lev, mat, LW, LH, tone=0):
    """Uśrednia do pikseli logicznych i kwantyzuje do rampy. Zwraca (rgb, alpha bool)."""
    m4 = mat.reshape(LH, SS, LW, SS)
    cov = (m4 > 0).mean((1, 3)); gem = (m4 == 2).mean((1, 3))
    l4 = lev.reshape(LH, SS, LW, SS)
    sg = (l4 * (m4 == 1)).sum((1, 3)) / np.maximum((m4 == 1).sum((1, 3)), 1)
    sj = (l4 * (m4 == 2)).sum((1, 3)) / np.maximum((m4 == 2).sum((1, 3)), 1)
    a = cov > 0.5
    isgem = a & (gem > 0.42)
    gi = np.zeros((LH, LW), int)
    for t in G_TH: gi += (sg > t)
    gi = np.clip(gi + tone, 0, len(GOLD) - 1)
    ji = np.zeros((LH, LW), int)
    for t in GEM_TH: ji += (sj > t)
    ji = np.clip(ji + (1 if tone else 0), 0, len(GEM) - 1)
    rgb = np.array(GOLD, np.uint8)[gi]
    rgb[isgem] = np.array(GEM, np.uint8)[ji[isgem]]
    if tone >= 3: rgb[a] = WHITE
    rgb[~a] = 0
    return rgb, a

def _finish(rgb, a, shadow=True):
    """Obrys void + cień, jak kit.Sym.finish (bez przycinania)."""
    A = a.astype(np.uint8)
    out = cv2.dilate(A, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    if shadow:
        sh = np.zeros_like(out); sh[1:, 1:] = out[:-1, :-1]
        res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[a, :3] = rgb[a]; res[a, 3] = 255
    return res

def _grade(hi, sat=0.92, tint=(0.97, 0.94, 0.98), soften=0.6, pad=1):
    """Ta sama obróbka końcowa co grade() w symbols/draw.py."""
    a = np.asarray(hi).astype(np.float32)
    a = np.pad(a, ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

def _up(lo): return np.repeat(np.repeat(lo, PX, 0), PX, 1)

# ---- kalibracja płótna: symbol spoczynkowy dokładnie na środku płótna animacji ----
_BW, _BH = 48, 48
def _calib():
    lev, mat = _raster(0.0, 1.0, 0.0, _BW, _BH, _BW / 2.0, 30.0)
    rgb, a = _down(lev, mat, _BW, _BH)
    res = _finish(rgb, a)
    ys, xs = np.where(res[..., 3] > 0)
    return res[ys.min():ys.max() + 1, xs.min():xs.max() + 1], (xs.min(), ys.min())
_BASE_LO, (_bx0, _by0) = _calib()
_bh, _bw = _BASE_LO.shape[:2]
MX, MY_T, MY_B = 10, 14, 14                    # marginesy płótna animacji (logiczne); symetryczne, żeby spoczynek = base()
LW, LH = _bw + 2 * MX, _bh + MY_T + MY_B
OX, OY = _BW / 2.0 - _bx0 + MX, 30.0 - _by0 + MY_T       # pozycja punktu obrotu na płótnie

@functools.lru_cache(maxsize=None)
def _base_cached():
    return _grade(_up(_BASE_LO))
def base():
    return _base_cached().copy()

N_TH = 18                                        # kroków obrotu na 72 stopnie (symetria pięciokrotna)
@functools.lru_cache(maxsize=1200)
def _frame(ti, si, ri, tone):
    """Klatka logiczna (rgb, a) na płótnie LWxLH dla skwantowanych parametrów."""
    theta = ti * P72 / N_TH; s = 1.0 + si * 0.04; roll = ri * 2.0
    lev, mat = _raster(theta, s, roll, LW, LH, OX, OY)
    return _down(lev, mat, LW, LH, tone)

STAR = {1: [(0, 0, 2), (1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1)],
        2: [(0, 0, 2), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2), (2, 0, 1), (-2, 0, 1), (0, 2, 1), (0, -2, 1)],
        3: [(0, 0, 2), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2), (2, 0, 2), (-2, 0, 2), (0, 2, 2), (0, -2, 2),
            (3, 0, 1), (-3, 0, 1), (0, 3, 1), (0, -3, 1), (1, 1, 1), (-1, 1, 1), (1, -1, 1), (-1, -1, 1)]}
STAR_COL = {1: C_LIGHT, 2: WHITE}
def _star_lo(rgb, a, x, y, size):
    for dx, dy, c in STAR[size]:
        X, Y = int(x + dx), int(y + dy)
        if 0 <= X < rgb.shape[1] and 0 <= Y < rgb.shape[0]: rgb[Y, X] = STAR_COL[c]; a[Y, X] = True

def _ease_back(x, s=1.9): x = min(max(x, 0.0), 1.0); return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2
def _smooth(x): x = min(max(x, 0.0), 1.0); return x * x * (3 - 2 * x)

def _pk(p, k):
    """Faza pola k: kolejne pola startują 3,5% później, ale wszystkie kończą przed końcem pokazu."""
    return (p - 0.035 * k) / 0.93

# fazy (ułamki dur)
P_ANT, P_HIT, P_DEV, P_END = 0.15, 0.30, 0.80, 0.97
def _pose(p, big, seed=0):
    """(theta, scale_idx, roll_idx, lift_lo, dx_lo, tone) dla fazy p w [0,1]."""
    if p <= 0 or p >= P_END: return 0.0, 0, 0, 0, 0, 0
    total = P72 * (8 if big else 5)
    smax = 6 if big else 5; lmax = 7 if big else 6
    if p < P_ANT:                                 # zapowiedź: przysiad i drżenie
        q = p / P_ANT
        dx = (1 if int(q * 9) % 2 else -1) if q > 0.45 else 0
        return 0.0, 0, (dx if q > 0.45 else 0), (-1 if q > 0.3 else 0), dx, (1 if q > 0.85 else 0)
    q = (p - P_ANT) / (P_END - 0.05 - P_ANT); q = min(q, 1.0)
    theta = total * (1 - (1 - q) ** 2.4)
    if p < P_HIT:                                 # uderzenie: wyskok, błysk, rozkręcenie
        h = (p - P_ANT) / (P_HIT - P_ANT)
        lift = int(round(lmax * _ease_back(h, 2.4))); si = int(round(smax * _ease_back(h, 2.0)))
        tone = 3 if h < 0.22 else (2 if h < 0.42 else (1 if h < 0.62 else 0))
        return theta, si, 0, lift, 0, tone
    if p < P_DEV:                                 # rozwinięcie: zawis, kołysanie, obrót
        h = (p - P_HIT) / (P_DEV - P_HIT)
        bob = int(round(math.sin(h * math.pi * 3.0)))
        roll = int(round(3.0 * math.sin(h * math.pi * 2.0 + seed) * (1 - 0.5 * h)))
        return theta, smax, roll, lmax + bob, 0, 0
    h = (p - P_DEV) / (P_END - P_DEV)             # wygaszenie: opadanie i osiadanie
    lift = int(round(lmax * (1 - _smooth(h / 0.75)))) if h < 0.75 else (-1 if h < 0.88 else 0)
    si = int(round(smax * (1 - _smooth(h / 0.7))))
    return theta, si, 0, lift, 0, 0

def _glints(p, k, big):
    """Lista (tip_index|-1 dla klejnotu środkowego, size) błysków w fazie p."""
    out = []
    if p < P_HIT or p > P_END: return out
    rs = np.random.RandomState(100 + k)
    n = 9 if big else 6
    for j in range(n):
        pc = P_HIT + (P_END - 0.08 - P_HIT) * (j + rs.rand() * 0.6) / n
        d = (p - pc) / 0.035
        which = rs.randint(0, 4)
        if abs(d) < 1.0: out.append((which, 3 if abs(d) < 0.34 else (2 if abs(d) < 0.67 else 1), rs.randint(-2, 3)))
    return out

def win_sprite(tau, dur, k=0, big=False):
    p = _pk(tau / dur, k)
    theta, si, ri, lift, dx, tone = _pose(p, big)
    ti = int(round(theta / (P72 / N_TH))) % N_TH
    return _sprite(ti, si, ri, lift, dx, tone, tuple(_glints(p, k, big)), big).copy()

@functools.lru_cache(maxsize=900)
def _sprite(ti, si, ri, lift, dx, tone, glints, big):
    theta = ti * P72 / N_TH
    rgb, a = _frame(ti, si, ri, tone)
    rgb = rgb.copy(); a = a.copy()
    if lift or dx:
        rgb = np.roll(np.roll(rgb, -lift, 0), dx, 1); a = np.roll(np.roll(a, -lift, 0), dx, 1)
    res = _finish(rgb, a, shadow=(lift <= 1))
    if lift > 1:                                   # cień zostaje na płytce i maleje, gdy korona się unosi
        w = max(4, int(_bw * (1.0 - 0.07 * lift) / 2)); cy = MY_T + _bh - 2; cx = LW // 2
        for yy, ww in ((cy, w), (cy + 1, w - 2)):
            seg = res[yy, cx - ww:cx + ww]
            seg[seg[:, 3] == 0] = (0x0d, 0x0c, 0x0f, 120)
    s = 1.0 + si * 0.04
    for which, size, jit in glints:                # błyski na czubkach i klejnocie
        if which == 3:
            gx = OX; gy = OY - PIV_Y * s + (-HB / 2 + RY) * s
        else:
            ang = math.radians(theta + (which - 1) * P72)
            if math.cos(ang) < -0.2: ang = math.radians(theta)
            gx = OX + (RB + FLARE) * s * math.sin(ang); gy = OY - PIV_Y * s + (-HB - HTIP - 0.3 + RY * math.cos(ang)) * s
        tmp_rgb = res[..., :3].copy(); tmp_a = res[..., 3] > 0
        _star_lo(tmp_rgb, tmp_a, round(gx) + dx + jit * 0, round(gy) - lift, size)
        new = tmp_a & ~(res[..., 3] > 0)
        res[..., :3] = tmp_rgb; res[new, 3] = 255
    return _grade(_up(res))

def idle(t, cell=0):
    """Rzadki pikselowy błysk na czubku albo klejnocie (co kilka sekund, inna faza na każdym polu)."""
    per = 5.3; ph = (t + cell * 1.37) % per
    if ph > 0.30: return None
    size = 1 if ph < 0.06 or ph > 0.24 else (2 if ph < 0.12 or ph > 0.18 else 3)
    which = int((t + cell * 1.37) // per + cell) % 4
    lo = _BASE_LO.copy(); rgb = lo[..., :3].copy(); a = lo[..., 3] > 0
    ox, oy = _BW / 2.0 - _bx0, 30.0 - _by0
    if which == 3: gx, gy = ox, oy - PIV_Y + (-HB / 2 + RY)
    else:
        ang = math.radians((which - 1) * P72)
        gx = ox + (RB + FLARE) * math.sin(ang); gy = oy - PIV_Y + (-HB - HTIP - 0.3 + RY * math.cos(ang))
    a0 = a.copy(); _star_lo(rgb, a, round(gx), round(gy), size)
    a &= a0 | False                                # błysk tylko w obrysie symbolu (rozmiar jak base)
    lo[..., :3] = rgb
    return _grade(_up(lo))

# ================= efekty na panelu =================
def _env(p):
    """Siła efektów tła/ramy w czasie pokazu."""
    if p < P_ANT - 0.02: return 0.25 * _smooth(p / (P_ANT - 0.02))
    if p < P_DEV: return 1.0
    return max(0.0, 1.0 - _smooth((p - P_DEV) / (P_END - P_DEV)))

@functools.lru_cache(maxsize=16)
def _winmask(w, h):
    """Maska okna ze ściętymi rogami (12 px schodkami co 3 px), jak w bębnach."""
    m = np.ones((h, w), bool)
    for i in range(4):
        c = 12 - 3 * i
        m[3 * i:3 * i + 3, :c] = False; m[3 * i:3 * i + 3, w - c:] = False
        m[h - 3 * i - 3:h - 3 * i, :c] = False; m[h - 3 * i - 3:h - 3 * i, w - c:] = False
    return m

def _blend(img, x, y, w, h, col, alpha, mask=None):
    x0, y0 = max(int(x), 0), max(int(y), 0); x1, y1 = min(int(x + w), img.shape[1]), min(int(y + h), img.shape[0])
    if x1 <= x0 or y1 <= y0 or alpha <= 0: return
    reg = img[y0:y1, x0:x1]
    if mask is None:
        if alpha >= 1: reg[:] = col
        else: reg[:] = (reg * (1 - alpha) + np.array(col, np.float32) * alpha + 0.5).astype(np.uint8)
    else:
        mk = mask[y0 - int(y):y1 - int(y), x0 - int(x):x1 - int(x)]
        reg[mk] = (reg[mk] * (1 - alpha) + np.array(col, np.float32) * alpha + 0.5).astype(np.uint8)

def _blk(img, x, y, col, n=1, alpha=1.0):
    """Blok n x n pikseli logicznych przyciągnięty do siatki 3 px."""
    X = int(round(x / PX)) * PX; Y = int(round(y / PX)) * PX
    _blend(img, X, Y, PX * n, PX * n, col, alpha)

def win_under(img, rects, tau, dur, big=False):
    p = tau / dur
    for k, (x, y, w, h) in enumerate(rects):
        pk = _pk(p, k)
        e = _env(pk)
        if e <= 0: continue
        m = _winmask(w, h)
        _blend(img, x, y, w, h, (44, 30, 9), 0.62 * e, m)                     # płytka przyciemniona na brąz – korona ma się odcinać
        bw, bh = (w + PX - 1) // PX, (h + PX - 1) // PX                        # promienie na siatce bloków 3 px
        gy, gx = np.mgrid[0:bh, 0:bw]
        dx = (gx + 0.5) * PX - w / 2.0; dy = (gy + 0.5) * PX - (h / 2.0 + 6)
        r = np.hypot(dx, dy); ang = np.arctan2(dy, dx)
        spin = tau * (1.1 if big else 0.7) + k * 0.4
        n = 14 if big else 12
        wedge = ((ang / (2 * math.pi) * n + spin) % 1.0)
        grow = _smooth((pk - P_ANT) / 0.10) if pk < P_HIT else 1.0             # promienie wystrzeliwują ze środka
        reach = r < (grow * 140 + 4)
        ray = (wedge < 0.5) & reach & (r > 14)
        thin = (wedge > 0.5) & (wedge < 0.58) & reach & (r > 30)
        fall = np.clip((r - 22) / 44.0, 0.30, 1.0)                             # przy koronie ciemniej
        lay = np.zeros((bh, bw, 4), np.float32)
        lay[ray, :3] = C_DARK; lay[ray, 3] = (0.80 * e * fall)[ray]
        hot = ray & (r > 52) & (((r / 9.0 - tau * 5.0).astype(int) % 4) == 0)   # jasne prążki wędrujące na zewnątrz
        lay[hot, :3] = COLOR; lay[hot, 3] = 0.85 * e
        lay[thin, :3] = C_LIGHT; lay[thin, 3] = (0.55 * e * fall)[thin]
        lay = np.repeat(np.repeat(lay, PX, 0), PX, 1)[:h, :w]
        reg = img[y:y + h, x:x + w].astype(np.float32)
        al = lay[..., 3:4] * m[..., None]
        img[y:y + h, x:x + w] = (reg * (1 - al) + lay[..., :3] * al + 0.5).astype(np.uint8)
        if P_ANT <= pk < P_ANT + 0.045:                                         # błysk uderzenia
            f = 1.0 - (pk - P_ANT) / 0.045
            _blend(img, x, y, w, h, C_LIGHT, 0.9 * f, m)

# ---- monety ----
_COIN_ROWS = {5: [1.5, 2.5, 2.5, 2.5, 1.5], 7: [1.5, 2.5, 3.5, 3.5, 3.5, 2.5, 1.5]}
_COIN_SQ = [1.0, 0.82, 0.45, 0.0, 0.45, 0.82]                 # szerokość monety w kolejnych klatkach obrotu
@functools.lru_cache(maxsize=None)
def _coin(fr, d=5):
    """Klatka obracającej się monety o średnicy d pikseli logicznych (z obrysem void): RGBA w px źródła."""
    sq = _COIN_SQ[fr % 6]; n = d + 2; c0 = d // 2
    a = np.zeros((n, n), bool); rgb = np.zeros((n, n, 3), np.uint8)
    for yy in range(d):
        half = _COIN_ROWS[d][yy] * sq
        for xx in range(d):
            dxx = xx - c0
            if sq == 0.0:
                if dxx != 0: continue
                col = GOLD[5] if yy < d // 2 else GOLD[3]
            else:
                if abs(dxx) > half - 0.01: continue
                col = GOLD[4]
                if dxx <= -half + 1.0 or yy == 0: col = GOLD[5]
                if dxx >= half - 1.0 or yy == d - 1: col = GOLD[2]
                if sq > 0.8 and abs(dxx) <= (d - 4) / 2.0 and abs(yy - c0) <= (d - 4) / 2.0: col = GOLD[3]     # wytłoczenie
                if sq > 0.8 and dxx == 0 and yy == c0: col = GOLD[5]
            a[yy + 1, xx + 1] = True; rgb[yy + 1, xx + 1] = col
    if sq > 0.8: rgb[2, 2 if d == 5 else 3] = WHITE
    lo = np.zeros((n, n, 4), np.uint8)
    out = cv2.dilate(a.astype(np.uint8), np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0
    lo[out] = VOID + (255,); lo[a, :3] = rgb[a]
    return _up(lo)

FLOOR_Y = 971.0             # górna krawędź parapetu pod bębnami
GRAV = 1500.0
FLOOR_DY = 32.0            # LINE_FX = False: „parapet” 32 px pod oknem pola (jak dla dolnego rzędu); moneta znika przy pierwszym kontakcie
def _coins(rects, dur, big):
    """Parametry monet (deterministyczne): fontanna z każdej korony + deszcz z góry."""
    rs = np.random.RandomState(4242 + (1 if big else 0) + int(dur * 100))
    out = []
    nb = 11 if big else 7
    for k, (x, y, w, h) in enumerate(rects):
        cx, cy = x + w / 2.0, y + h / 2.0 - 24
        for j in range(nb):
            t0 = (P_ANT * 0.93 + 0.035 * k + 0.01 + rs.rand() * 0.07) * dur
            out.append(dict(fl=FLOOR_Y if LINE_FX else y + h + FLOOR_DY, t0=t0, x=cx + rs.uniform(-18, 18), y=cy, vx=rs.uniform(-190, 190), vy=rs.uniform(-560, -300), ph=rs.randint(0, 6), sp=rs.uniform(9, 15), d=7 if rs.rand() < 0.45 else 5))
        for j in range(nb - 2):                                    # dosypka w trakcie obrotu
            t0 = (P_HIT + rs.rand() * (P_DEV - P_HIT - 0.12)) * dur
            out.append(dict(fl=FLOOR_Y if LINE_FX else y + h + FLOOR_DY, t0=t0, x=cx + rs.uniform(-30, 30), y=cy - 10, vx=rs.uniform(-120, 120), vy=rs.uniform(-380, -180), ph=rs.randint(0, 6), sp=rs.uniform(9, 15), d=7 if rs.rand() < 0.3 else 5))
    xs0 = min(r[0] for r in rects) - 30; xs1 = max(r[0] + r[2] for r in rects) + 30
    ytop = C.GRID_RECT[1] - 46
    for j in range((26 if big else 12) if LINE_FX else 0):                              # deszcz monet z nadproża
        t0 = (P_HIT - 0.04 + rs.rand() * (P_DEV - P_HIT - 0.10)) * dur
        out.append(dict(t0=t0, x=rs.uniform(xs0, xs1), y=ytop, vx=rs.uniform(-30, 30), vy=rs.uniform(60, 220), ph=rs.randint(0, 6), sp=rs.uniform(9, 15), d=7 if rs.rand() < 0.5 else 5))
    return out
_coin_cache = {}
def _coin_state(c, t):
    """Pozycja monety po czasie t od startu: lot, jedno odbicie od parapetu, drugi kontakt = znika. -> (x, y, state)"""
    vy = c["vy"]; y0 = c["y"]; FLOOR = c.get("fl", FLOOR_Y)
    dy = FLOOR - 10 - y0
    disc = vy * vy + 2 * GRAV * dy
    if disc <= 0: return c["x"] + c["vx"] * t, y0 + vy * t + 0.5 * GRAV * t * t, 0, 0.0
    t1 = (-vy + math.sqrt(disc)) / GRAV
    if t < t1: return c["x"] + c["vx"] * t, y0 + vy * t + 0.5 * GRAV * t * t, 0, 0.0
    if not LINE_FX: return c["x"] + c["vx"] * t1, FLOOR - 10, 2, t - t1
    v1 = -(vy + GRAV * t1) * 0.42; t2 = t1 + 2 * (-v1) / GRAV * -1 if False else t1 + 2 * abs(v1) / GRAV
    if t < t2:
        u = t - t1
        return c["x"] + c["vx"] * t1 + c["vx"] * 0.55 * u, FLOOR - 10 + v1 * u + 0.5 * GRAV * u * u, 1, 0.0
    return c["x"] + c["vx"] * t1 + c["vx"] * 0.55 * (t2 - t1), FLOOR - 10, 2, t - t2

def _stamp(img, spr, x, y):
    """Szybkie wklejenie sprite'a z alfą 0/255 (monety)."""
    h, w = spr.shape[:2]
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, img.shape[1]), min(y + h, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    sp = spr[y0 - y:y1 - y, x0 - x:x1 - x]
    m = sp[..., 3] > 0
    img[y0:y1, x0:x1][m] = sp[..., :3][m]

def _star(img, x, y, size, alpha=1.0):
    for dx, dy, c in STAR[size]:
        _blk(img, x + dx * PX, y + dy * PX, STAR_COL[c], 1, alpha)

def _ring(img, x, y, w, h, col, alpha=1.0, t=3):
    """Ramka okna (na zewnątrz okna, ścięte rogi 12 px)."""
    c = 12
    _blend(img, x + c, y - t, w - 2 * c, t, col, alpha); _blend(img, x + c, y + h, w - 2 * c, t, col, alpha)
    _blend(img, x - t, y + c, t, h - 2 * c, col, alpha); _blend(img, x + w, y + c, t, h - 2 * c, col, alpha)
    for i in range(4):                                             # schodki rogów
        o = 3 * i
        for sx, sy in ((x + c - 3 - o - 0, y - t + 3 + o), (x + w - c + o, y - t + 3 + o), (x + c - 3 - o, y + h + t - 6 - o), (x + w - c + o, y + h + t - 6 - o)):
            _blend(img, sx, sy, 3, 3, col, alpha)

def win_over(img, rects, tau, dur, big=False):
    p = tau / dur
    cents = [(x + w / 2.0, y + h / 2.0) for x, y, w, h in rects]
    # 1) ramki okien
    for k, (x, y, w, h) in enumerate(rects):
        pk = _pk(p, k); e = _env(pk)
        if pk < P_ANT - 0.02:
            if pk > 0.04 and int(pk * 40) % 2: _ring(img, x, y, w, h, C_DARK, 0.8)
            continue
        if e <= 0.02: continue
        blink = pk < P_HIT and int(tau * 22) % 2 == 0
        col = WHITE if (pk < P_ANT + 0.05 or blink) else (C_LIGHT if int(tau * 6 + k) % 2 == 0 else COLOR)
        if e < 0.5 and int(tau * 30) % 2: continue                  # wygaszenie: migocze i znika
        _ring(img, x - 3, y - 3, w + 6, h + 6, VOID, 1.0)
        _ring(img, x, y, w, h, col, 1.0)
    # 2) łączniki w szczelinach między polami: złota szyna z biegnącym błyskiem
    for k in range(len(rects) - 1):
        (x0, y0), (x1, y1) = cents[k], cents[k + 1]
        pk = _pk(p, k) - 0.02; e = _env(pk)
        if pk < P_ANT or e <= 0.02: continue
        L = math.hypot(x1 - x0, y1 - y0); n = int(L / PX)
        sweep = _smooth((pk - P_ANT) / 0.06)
        nx, ny = -(y1 - y0) / L, (x1 - x0) / L
        pulse = ((tau * 2.6 + k * 0.5) % 1.0)
        for i in range(n + 1):
            u = i / n
            if u > sweep: break
            X, Y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u
            if any(rx - 6 <= X < rx + rw + 6 and ry - 6 <= Y < ry + rh + 6 for rx, ry, rw, rh in (rects[k], rects[k + 1])): continue
            if e < 0.5 and (i + int(tau * 30)) % 2: continue
            for off, col in ((-2, VOID), (2, VOID), (-1, C_DARK), (1, C_DARK), (0, C_LIGHT)):
                _blk(img, X + nx * off * PX, Y + ny * off * PX, col)
            if abs(u - pulse) < 0.06: _blk(img, X, Y, WHITE)
    # 2b) pierścień uderzenia wokół każdej korony (kropkowany, rośnie i gaśnie)
    for k, (cx, cy) in enumerate(cents):
        pk = _pk(p, k); u = (pk - P_ANT) / (0.11 if big else 0.085)
        if 0 <= u < 1:
            rad = 34 + (150 if big else 112) * (1 - (1 - u) ** 2); nb_ = 30 if big else 22
            for j in range(nb_):
                if u > 0.55 and j % 2: continue
                an = 2 * math.pi * j / nb_ + k
                _blk(img, cx + math.cos(an) * rad, cy - 14 + math.sin(an) * rad * 0.86, WHITE if u < 0.3 else (C_LIGHT if u < 0.65 else COLOR), 2 if u < 0.45 else 1)
    # 3) błysk całej ramy bębnów przy wielkiej wygranej
    if LINE_FX and big and P_ANT <= p < P_ANT + 0.05:
        gx, gy, gw, gh = C.GRID_RECT
        _blend(img, gx, gy, gw, gh, C_LIGHT, 0.38 * (1 - (p - P_ANT) / 0.05))
    # 4) monety
    key = (tuple(rects), round(dur, 3), big)
    if key not in _coin_cache: _coin_cache[key] = _coins(rects, dur, big)
    tend = P_END * dur
    for c in _coin_cache[key]:
        t = tau - c["t0"]
        if t < 0: continue
        x, y, st, tv = _coin_state(c, t)
        if x < 6 or x > C.W - 6: continue
        if st == 2 or tau > tend - 0.10:                             # znika iskrą
            tv2 = tv if st == 2 else tau - (tend - 0.10)
            if tv2 < 0.10: _star(img, x, y, 2 if tv2 < 0.05 else 1)
            continue
        spr = _coin(int(c["ph"] + t * c["sp"]) % 6, c["d"])
        X = int(round((x - spr.shape[1] / 2.0) / PX)) * PX; Y = int(round((y - spr.shape[0] / 2.0) / PX)) * PX
        _stamp(img, spr, X, Y)
    # 5) iskry wokół pól
    rs = np.random.RandomState(77 + (5 if big else 0))
    ns = 26 if big else 16
    for j in range(ns):
        k = j % (len(rects) if LINE_FX else 3); x, y, w, h = rects[min(k, len(rects) - 1)]     # pojedyncze pole: gęstość jak pole 0 linii
        side = rs.randint(0, 4); u = rs.rand()
        sx = x - 14 + u * (w + 28) if side < 2 else (x - 14 if side == 2 else x + w + 14)
        sy = (y - 14 if side == 0 else y + h + 14) if side < 2 else y - 10 + u * (h + 20)
        pc = P_ANT + 0.03 + rs.rand() * (P_DEV - P_ANT); life = 0.05 + rs.rand() * 0.03
        if k >= len(rects): continue
        d = (p - pc) / life
        if abs(d) < 1.0: _star(img, sx, sy, 3 if abs(d) < 0.3 else (2 if abs(d) < 0.65 else 1))

if __name__ == "__main__":
    b = base(); print("base", b.shape, "płótno animacji", LW * PX + 2, LH * PX + 2)
    Image.fromarray(b, "RGBA").save(os.path.join(MOCK, "symbols", "final", ID + ".png"))
    Image.fromarray(b, "RGBA").save(os.path.join(HERE, "base.png"))
