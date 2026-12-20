"""Zestaw symbolu `seal` (Pieczęć): fioletowy lak z rogatym znakiem + rytualna animacja wygranej.
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).
Wszystko deterministyczne w funkcji tau; klatki symbolu kwantowane do 20 kl./s (ręczna animacja pixel-art)."""
import os, sys, math
from functools import lru_cache
import numpy as np
import cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
SYMS = os.path.dirname(os.path.dirname(HERE)); MOCK = os.path.dirname(SYMS)
for _p in (MOCK, SYMS):
    if _p not in sys.path: sys.path.insert(0, _p)
import common as C
from kit import Sym, ramp, hexc, VOID, PX

ID = "seal"
COLOR = C.SYM_COLOR[ID]
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True

# ---- paleta: jedna barwa (fiolet) + biel błysku + void ----
WAX = ramp('#1f0f38', '#3a1b63', '#5a2a94', '#8040c4', '#ad6ee6')          # lak
WAXHI = hexc('#dcb4fa')                                                    # połysk laku
RIB = ramp('#1b1532', '#2d2250', '#433371', '#5e4a98')                     # wstążki (ciemniejszy, chłodniejszy fiolet)
SIG = [hexc(h) for h in ('#c98cf2', '#e2b0fb', '#f3d6ff')]                 # znak wyciśnięty (dół, środek, góra)
HOT = [hexc(h) for h in ('#7a32c8', '#b05cf0', '#dc9cff', '#f6e0ff', '#ffffff')]   # żar: od ciemnego do bieli
DEEP = hexc('#0d0b14')
EMBER = [hexc(h) for h in ('#4a2180', '#8a3cd6', '#c47cf6', '#f0d0ff')]

LW, LH = 56, 62            # płótno klatki w pikselach logicznych (168x186 px)
CX, CY = 28, 24            # środek krążka laku na płótnie

SIGIL = ["#.............#",
         "##...........##",
         ".##.........##.",
         ".###...#...###.",
         "..####.#.####..",
         "...#########...",
         "...#..###..#...",
         "...##.###.##...",
         "...#########...",
         "....###.###....",
         ".....##.##.....",
         ".....#.#.#.....",
         "......###......",
         ".......#......."]
SIG_W, SIG_H = len(SIGIL[0]), len(SIGIL)
SIG_OX, SIG_OY = CX - SIG_W // 2, CY - 7

BUMPS = [(0.20, 3.6, 11.3), (0.95, 3.0, 12.2), (1.60, 4.0, 10.9), (2.35, 3.1, 12.3), (3.05, 3.8, 11.2), (3.80, 3.0, 12.3),
         (4.45, 3.9, 11.1), (5.20, 3.2, 12.0), (5.80, 3.5, 11.6)]
DRIPS = [(-7.0, 13.0, 2.3), (1.5, 17.0, 2.0), (7.5, 10.0, 2.6), (-2.5, 8.0, 1.6)]     # (dx od środka, maks. długość, promień)
BUBBLES = [(-6, -5), (5, -7), (7, 3), (-8, 4), (0, 8), (-3, -9), (9, -2), (3, 5)]

def _h(i, f, m=65535):
    """Tani deterministyczny szum 0..1."""
    x = (i * 73856093) ^ (f * 19349663) ^ 0x9e3779b9
    x = (x ^ (x >> 13)) * 1274126177 & 0xffffffff
    return ((x ^ (x >> 16)) & m) / float(m)

def _draw(melt=0.0, glow=0.0, grow=0.0, wob=0.0, fr=0, bub=0.0):
    """Jedna klatka pieczęci w pikselach logicznych. Zwraca Sym (bez obrysu) + listę pikseli znaku."""
    s = Sym(LW, LH, seed=8)
    cx, cy = CX, CY
    # wstążki z wycięciem „V”, lewa wychodzi spod laku bardziej w bok
    for pts in ([(cx - 7, cy + 6), (cx - 0.5, cy + 8), (cx - 4.0, cy + 26), (cx - 7.3, cy + 22.2), (cx - 11.5, cy + 25.5)],
                [(cx + 7, cy + 6), (cx + 0.5, cy + 8), (cx + 4.5, cy + 25.5), (cx + 7.6, cy + 21.6), (cx + 11.5, cy + 24.5)]):
        s.part(s.poly(pts), RIB, R=3, bulge=0.6)
    # fałdy wstążek: ciemny pasek wzdłuż wewnętrznej krawędzi
    s.shift(s.poly([(cx - 3.2, cy + 9), (cx - 0.5, cy + 8), (cx - 4.0, cy + 26), (cx - 5.8, cy + 24)]), -1, only=RIB)
    s.shift(s.poly([(cx + 3.2, cy + 9), (cx + 0.5, cy + 8), (cx + 4.5, cy + 25.5), (cx + 6.2, cy + 23.5)]), -1, only=RIB)
    R0 = 11.8 + grow
    disc = s.ellipse(cx, cy, R0)
    for i, (a, r, d) in enumerate(BUMPS):
        dd = d + grow + wob * 0.9 * math.sin(fr * 0.9 + i * 2.1)
        rr = r + wob * 0.5 * math.sin(fr * 0.7 + i * 1.3)
        disc |= s.ellipse(cx + dd * math.cos(a), cy + dd * math.sin(a), rr)
    disc |= s.chain([(cx + 8.0, cy + 8.5, 2.3), (cx + 9.0, cy + 13.5 + melt * 2, 1.5)])      # stały zaciek laku
    disc |= s.chain([(cx - 9.5, cy + 6.0, 2.0), (cx - 10.2, cy + 9.0 + melt * 2, 1.2)])
    if melt > 0.01:                                                                         # topnienie: krople ściekają w dół
        for i, (dx, L, r) in enumerate(DRIPS):
            ln = L * max(0.0, min(1.0, melt * 1.25 - i * 0.08))
            if ln <= 0.3: continue
            y0 = cy + math.sqrt(max(R0 * R0 - dx * dx, 1.0)) - 1.5
            sway = 0.5 * math.sin(fr * 0.5 + i)
            disc |= s.chain([(cx + dx, y0, r + 0.8), (cx + dx + sway * 0.3, y0 + ln * 0.6, r * 0.62), (cx + dx + sway, y0 + ln, r * 0.55)])
            disc |= s.ellipse(cx + dx + sway, y0 + ln + 0.3, r * (0.95 + 0.15 * math.sin(fr * 0.8 + i * 2)))   # kropla na końcu
    s.part(disc, WAX, R=3.8, bulge=1.0, seam=VOID)
    inner = s.ellipse(cx, cy, 9.6 + grow * 0.6)
    s.part(inner, WAX, R=40, bulge=0.0, th=[-9, 2, 3, 4])                                   # płaskie, wciśnięte dno (ton 1)
    ring = inner & ~s.ellipse(cx, cy, 8.5 + grow * 0.6)
    s.shift(ring & s.poly([(0, 0), (LW, 0), (0, 2 * cy + 8)]), -1)                          # cień pod górną-lewą krawędzią odcisku
    s.shift(ring & s.poly([(LW, LH), (LW, cy - 14), (cx - 16, LH)]), +1)                    # światło na dolnej-prawej
    # połysk laku na wałku (lewa-góra) i drobne rysy
    s.px([(cx - 9, cy - 8), (cx - 10, cy - 7), (cx - 8, cy - 9), (cx - 7, cy - 10)], WAXHI)
    s.px([(cx + 10, cy + 5), (cx + 9, cy + 7)], WAX[0])
    # bąble wrzącego laku
    if bub > 0.01:
        for i, (bx, by) in enumerate(BUBBLES):
            ph = (fr * 0.17 + _h(i, 3)) % 1.0
            if _h(i, 11) > bub: continue
            x, y = cx + bx, cy + by
            if ph < 0.45:   s.px([(x, y)], WAX[4])
            elif ph < 0.8:  s.px([(x, y), (x + 1, y), (x, y + 1)], WAX[4]); s.px([(x + 1, y + 1)], WAX[1])
            elif ph < 0.92: s.px([(x - 1, y), (x + 2, y), (x, y - 1), (x + 1, y + 2), (x, y + 2), (x + 1, y - 1)], WAXHI); s.px([(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)], WAX[1])
    # znak: wyciśnięty rogaty łeb (cień w prawo-dół, trzy tony z góry na dół) albo żar
    pts = [(SIG_OX + x, SIG_OY + y) for y, row in enumerate(SIGIL) for x, ch in enumerate(row) if ch == '#']
    s.px([(x + 1, y + 1) for x, y in pts], WAX[0] if glow < 0.5 else HOT[0])
    for x, y in pts:
        r = y - SIG_OY
        if glow <= 0.01:
            col = SIG[2] if r <= 4 else (SIG[1] if r <= 9 else SIG[0])
        else:
            lvl = glow * 3.2 + (1.0 - r / float(SIG_H)) * 1.1 + (_h(x * 31 + y, fr) - 0.5) * 0.9
            col = HOT[int(max(1, min(4, round(lvl))))]
        s.px([(x, y)], col)
    return s, pts

def _finish_fixed(s):
    """Obrys void + cień, bez przycinania; wynik w px źródła (x3), RGBA."""
    a = s.a.astype(np.uint8)
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    out = cv2.dilate(a, k4) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    sh = np.roll(np.roll(out, 1, 0), 1, 1)
    res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[a > 0, :3] = s.rgb[a > 0]; res[a > 0, 3] = 255
    return res

def _up(lo): return np.repeat(np.repeat(lo, PX, 0), PX, 1)

def _grade(a, sat=0.92, tint=(0.97, 0.94, 0.98), soften=0.6):
    """Ta sama obróbka co grade() w draw.py (przygaszenie, ton panelu, zmiękczenie krawędzi)."""
    a = a.astype(np.float32)
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

@lru_cache(maxsize=None)
def _rest_lo():
    s, _ = _draw()
    return _finish_fixed(s)

@lru_cache(maxsize=None)
def _center_off():
    """Przesunięcie (px), które ustawia środek obrysu symbolu statycznego na środku płótna."""
    lo = _rest_lo(); ys, xs = np.where(lo[..., 3] > 0)
    bx = (xs.min() + xs.max() + 1) / 2.0; by = (ys.min() + ys.max() + 1) / 2.0
    return int(round((LW / 2.0 - bx) * PX)), int(round((LH / 2.0 - by) * PX)), (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)

def _shift_px(a, dx, dy):
    out = np.zeros_like(a); h, w = a.shape[:2]
    x0, x1 = max(dx, 0), min(w + dx, w); y0, y1 = max(dy, 0), min(h + dy, h)
    out[y0:y1, x0:x1] = a[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
    return out

@lru_cache(maxsize=None)
def _base():
    lo = _rest_lo(); _, _, (x0, y0, x1, y1) = _center_off()
    hi = _up(lo[y0:y1, x0:x1])
    hi = np.pad(hi, ((1, 1), (1, 1), (0, 0)))
    return _grade(hi)

def base():
    return _base().copy()

# =====================================================================================================
#  ANIMACJA SYMBOLU
# =====================================================================================================
FPSQ = 20.0                # klatki ręcznej animacji na sekundę

def _lerp(a, b, x): return a + (b - a) * max(0.0, min(1.0, x))
def _seg(u, a, b): return max(0.0, min(1.0, (u - a) / (b - a))) if b > a else float(u >= b)

def _flames(lo, fr, power, big):
    """Języki fioletowego ognia nad znakiem – rysowane na gotowej klatce (bez obrysu), piksele logiczne."""
    if power <= 0.02: return
    tongues = [(-9.0, 5.0, 1.5, 1), (-5.0, 9.0, 2.5, 0), (0.0, 13.5, 3.2, 0), (5.0, 9.5, 2.5, 0), (9.0, 5.5, 1.5, 1)]
    for i, (dx, H, w0, hi_base) in enumerate(tongues):
        h = H * power * (0.72 + 0.40 * _h(i, fr // 2)) * (1.22 if big else 1.0)
        if h < 2.0: continue
        yb = CY - 5 - 2 * hi_base
        sway = 1.6 * math.sin(fr * 0.8 + i * 1.7)
        for layer, (wk, col) in enumerate(((1.0, HOT[0]), (0.74, HOT[1]), (0.48, HOT[2]), (0.24, HOT[3]))):
            hh = h * (1.0 - 0.17 * layer)
            for dy in range(int(hh) + 1):
                f = dy / max(hh, 1e-3)
                prof = min(1.0, 0.55 + f * 2.6) * (1.0 - f) ** 0.62            # łza: najszersza nisko, ostry czubek
                w = w0 * wk * prof + (0.3 if layer == 0 else 0.0)
                xc = CX + dx + sway * f * f + 0.6 * math.sin(fr * 1.3 + dy * 0.9 + i) * f
                x0, x1 = int(round(xc - w)), int(round(xc + w))
                y = int(yb - dy)
                if 0 <= y < LH and x1 >= x0:
                    lo[y, max(x0, 0):min(x1 + 1, LW), :3] = col; lo[y, max(x0, 0):min(x1 + 1, LW), 3] = 255
        for j in range(2):                                                     # oderwane iskry nad językiem
            ph = (fr * 0.21 + _h(i * 7 + j, 5)) % 1.0
            x = int(round(CX + dx + sway + (j * 2 - 1) * (1 + 2 * ph))); y = int(yb - h - 1 - ph * 6)
            if 0 <= y < LH and 0 <= x < LW and ph < 0.8:
                lo[y, x, :3] = HOT[3] if ph < 0.3 else (HOT[2] if ph < 0.55 else HOT[1]); lo[y, x, 3] = 255

def _params(u, big):
    """Parametry rysunku dla fazy u = 0..1 (zapowiedź 0-15%, uderzenie 15-30%, rozwinięcie 30-80%, wygaszenie 80-100%)."""
    p = dict(melt=0.0, glow=0.0, grow=0.0, wob=0.0, bub=0.0, flame=0.0, white=0.0, jit=0.0)
    if u < 0.15:                                   # zapowiedź: drżenie, znak się rozżarza
        a = u / 0.15
        p.update(glow=0.15 + 0.45 * a, jit=a, wob=0.25 * a, flame=0.18 * a * a)
    elif u < 0.30:                                 # uderzenie
        a = (u - 0.15) / 0.15
        p.update(glow=1.0, grow=(2.4 if big else 1.9) * (1 - a) ** 2 + 0.4 * a, wob=0.6, flame=1.35 - 0.3 * a,
                 white=1.0 if a < 0.14 else (0.5 if a < 0.30 else 0.0), bub=0.4 * a, melt=0.12 * a)
    elif u < 0.80:                                 # rozwinięcie: lak topnieje i bąbluje, znak płonie
        a = (u - 0.30) / 0.50
        p.update(glow=0.85, grow=0.4, wob=1.0, flame=1.0, bub=1.0, melt=0.12 + 0.88 * min(1.0, a / 0.55))
    else:                                          # wygaszenie: krople się cofają i krzepną, znak stygnie
        a = (u - 0.80) / 0.20
        p.update(glow=_lerp(0.85, 0.0, a / 0.85), grow=0.4 * (1 - min(1.0, a / 0.5)), wob=1.0 - min(1.0, a / 0.6),
                 flame=max(0.0, 1.0 - a / 0.45), bub=max(0.0, 1.0 - a / 0.3), melt=max(0.0, 1.0 - a / 0.7) ** 1.5)
    return p

@lru_cache(maxsize=None)
def _frame(q, nq, big):
    """Klatka nr q z nq (kwantyzacja 20 kl./s). Zwraca RGBA w px źródła, płótno 168x186, wyśrodkowane jak base()."""
    u = q / float(max(nq, 1))
    p = _params(u, big)
    s, _pts = _draw(melt=p["melt"], glow=p["glow"], grow=p["grow"], wob=p["wob"], fr=q, bub=p["bub"])
    lo = _finish_fixed(s)
    if p["white"] > 0:                              # klatka błysku: cała sylwetka rozjaśniona do bieli/jasnego fioletu
        m = (lo[..., 3] == 255) & ~((lo[..., 0] == VOID[0]) & (lo[..., 1] == VOID[1]) & (lo[..., 2] == VOID[2]))
        tgt = np.array(HOT[4] if p["white"] >= 1.0 else HOT[3], np.float32); k = 0.88 if p["white"] >= 1.0 else 0.55
        lo[m, :3] = (lo[m, :3].astype(np.float32) * (1 - k) + tgt * k).astype(np.uint8)
    _flames(lo, q, p["flame"], big)
    if p["flame"] > 0.02:                           # znak zostaje czytelny na tle ognia
        for (x, y) in _pts:
            r = y - SIG_OY
            lvl = p["glow"] * 3.2 + (1.0 - r / float(SIG_H)) * 1.1 + (_h(x * 31 + y, q) - 0.5) * 0.9
            lo[y, x, :3] = HOT[int(max(2, min(4, round(lvl))))]; lo[y, x, 3] = 255
    dx, dy, _ = _center_off()
    if p["jit"] > 0.05:                             # drżenie: o 1 piksel logiczny, na zmianę
        j = [(1, 0), (0, 0), (-1, 0), (0, 1), (0, 0), (1, -1)][q % 6]
        if p["jit"] > 0.35 or q % 2 == 0: dx += j[0] * PX; dy += j[1] * PX
    hi = _shift_px(_up(lo), dx, dy)
    return _grade(hi)[1:LH * PX - 2, 1:LW * PX - 2]    # 165x183: nieparzysty jak base() i różnica połówek parzysta -> to samo zaokrąglenie przy środkowaniu

def _q(tau, dur, k):
    nq = max(1, int(round(dur * FPSQ)))
    us = max(0.0, tau - 0.03 * k * dur)             # pola zapalają się jedno po drugim
    return min(nq, int(us * FPSQ)), nq

def win_sprite(tau, dur, k, big):
    q, nq = _q(tau, dur, k)
    return _frame(q, nq, bool(big))

@lru_cache(maxsize=None)
def _idle_frame(g):
    s, _ = _draw(glow=g)
    lo = _finish_fixed(s); _, _, (x0, y0, x1, y1) = _center_off()
    return _grade(np.pad(_up(lo[y0:y1, x0:x1]), ((1, 1), (1, 1), (0, 0))))

def idle(t, cell):
    """Co ok. 3,4 s znak na chwilę się rozżarza (każde pole w innej fazie). Poza tym None = base()."""
    ph = (t + cell * 0.47) % 3.4
    if ph < 0.10: return _idle_frame(0.12)
    if ph < 0.25: return _idle_frame(0.3)
    if ph < 0.40: return _idle_frame(0.12)
    return None

# =====================================================================================================
#  EFEKTY W PŁYTKACH I NAD PLANSZĄ
# =====================================================================================================
B = PX                      # blok piksela efektu

def _blk(img, x, y, w, h, col, a=1.0, clip=None):
    x0, y0, x1, y1 = int(x), int(y), int(x + w), int(y + h)
    cx0, cy0, cx1, cy1 = clip if clip else (0, 0, img.shape[1], img.shape[0])
    x0, y0, x1, y1 = max(x0, cx0), max(y0, cy0), min(x1, cx1), min(y1, cy1)
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else: img[y0:y1, x0:x1] = (img[y0:y1, x0:x1].astype(np.float32) * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)

def _snap(v): return int(round(v / B)) * B
def _centers(rects): return [(x + w / 2.0, y + h / 2.0) for x, y, w, h in rects]
def _fq(tau): return int(tau * FPSQ)

RUNE_T = (0.32, 0.5, 0.68)   # możliwe położenia runy na boku – wybierane najdalsze od oka
TINT_DARK = (22, 9, 42)
TINT_FLASH = (214, 168, 250)

def win_under(img, rects, tau, dur, big):
    u = tau / dur; f = _fq(tau)
    for k, (x, y, w, h) in enumerate(rects):
        uk = max(0.0, u - 0.03 * k); clip = (x, y, x + w, y + h)
        # --- zabarwienie płytki: schodkowo ---
        if uk < 0.15:   a, col = int(uk / 0.15 * 4) / 4.0 * 0.38, TINT_DARK
        elif uk < 0.19: a, col = 0.72, TINT_FLASH
        elif uk < 0.23: a, col = 0.35, TINT_FLASH
        elif uk < 0.80: a, col = 0.62 + (0.07 if (f // 4) % 2 else 0.0), TINT_DARK
        else:           a, col = (1.0 - int((uk - 0.80) / 0.20 * 5) / 5.0) * 0.62 * 0.9, TINT_DARK
        if a > 0.01: _blk(img, x, y, w, h, col, a)
        if uk < 0.15 or uk > 0.97: continue
        cx, cy = x + w / 2.0, y + h / 2.0
        vis = 1.0 if uk < 0.80 else max(0.0, 1.0 - (uk - 0.80) / 0.15)
        # --- krąg rytualny za pieczęcią: dwa pierścienie znaczków obracane skokowo w przeciwne strony ---
        grow = min(1.0, (uk - 0.15) / 0.10)
        for ring, (R, n, sp, sz) in enumerate(((60.0, 18, 1, 6), (72.0, 12, -1, 6))):
            rr = R * (0.55 + 0.45 * grow)
            ang0 = sp * (f // 2) * (math.pi / 36.0)
            for i in range(n):
                if _h(i + ring * 40 + k * 7, 2) > vis: continue
                an = ang0 + i * 2 * math.pi / n
                px_, py_ = _snap(cx + rr * math.cos(an) - sz / 2), _snap(cy + rr * math.sin(an) * 1.0 - sz / 2)
                lit = ((i + f // 3) % 6 == 0)
                _blk(img, px_, py_, sz, sz, HOT[3] if lit else (EMBER[2] if i % 2 == 0 else EMBER[1]), 1.0, clip)
                if i % 3 == 0: _blk(img, px_ + (3 if sp > 0 else -3), py_ - 3, 3, 3, EMBER[1], 1.0, clip)
        # --- żar unoszący się w płytce ---
        for i in range(12 if big else 8):
            sp_ = 34.0 + 40.0 * _h(i, 21 + k)
            ph = (tau * sp_ / h + _h(i, 31 + k)) % 1.0
            ex = x + 6 + _h(i, 41 + k) * (w - 12) + 6 * math.sin(tau * 3 + i)
            ey = y + h - ph * h
            if _h(i, 51 + k) > vis: continue
            c = EMBER[3] if ph < 0.25 else (EMBER[2] if ph < 0.55 else EMBER[1])
            _blk(img, _snap(ex), _snap(ey), 3 if ph > 0.5 else (6 if i % 3 == 0 else 3), 3, c, 1.0, clip)

# ---- runy na bokach trójkąta (własne znaki 5x5) ----
RUNES = [["#...#", "##.##", ".###.", "..#..", "..#.."],
         ["..#..", ".###.", "#.#.#", "..#..", ".#.#."],
         ["#.#.#", ".###.", "..#..", ".#.#.", "#...#"]]

def _rune(img, cx, cy, i, col, pop=1.0):
    g = RUNES[i % 3]; sz = B * 2
    ox, oy = _snap(cx - 2.5 * sz), _snap(cy - 2.5 * sz)
    m = sz + (6 if pop > 1.05 else 0)
    _blk(img, ox - m - 3, oy - m - 3, 5 * sz + 2 * m + 6, 5 * sz + 2 * m + 6, VOID)
    _blk(img, ox - m, oy - m, 5 * sz + 2 * m, 5 * sz + 2 * m, HOT[0] if pop > 1.05 else EMBER[0])
    _blk(img, ox - m + 3, oy - m + 3, 5 * sz + 2 * m - 6, 5 * sz + 2 * m - 6, TINT_DARK)
    for r, row in enumerate(g):
        for c, ch in enumerate(row):
            if ch == '#': _blk(img, ox + c * sz, oy + r * sz, sz, sz, col)

def _geometry(rects):
    """Wierzchołki trójkąta i środek oka. Dla trzech pól w linii: wierzchołkiem staje się oko nad linią."""
    P = _centers(rects)
    (ax, ay), (bx, by), (cx, cy) = P
    area = abs((bx - ax) * (cy - ay) - (cx - ax) * (by - ay)) / 2.0
    if area > 4000.0:
        eye = ((ax + bx + cx) / 3.0, (ay + by + cy) / 3.0)
        return P, [(0, 1), (1, 2), (2, 0)], eye, False
    # współliniowe: skrajne pola + wierzchołek (oko) odsunięty prostopadle
    d = [(P[i][0] - P[j][0]) ** 2 + (P[i][1] - P[j][1]) ** 2 for i, j in ((0, 1), (1, 2), (0, 2))]
    i0, i1 = ((0, 1), (1, 2), (0, 2))[int(np.argmax(d))]
    A, Cc = P[i0], P[i1]; mx, my = (A[0] + Cc[0]) / 2.0, (A[1] + Cc[1]) / 2.0
    L = math.hypot(Cc[0] - A[0], Cc[1] - A[1]); nx, ny = -(Cc[1] - A[1]) / L, (Cc[0] - A[0]) / L
    gx, gy = C.GRID_RECT[0] + C.GRID_RECT[2] / 2.0, C.GRID_RECT[1] + C.GRID_RECT[3] / 2.0
    dot = (gx - mx) * nx + (gy - my) * ny
    if abs(dot) < 20.0:
        if ny > 0 or (abs(ny) < 1e-6 and nx < 0): nx, ny = -nx, -ny      # przez środek planszy: w górę
    elif dot < 0: nx, ny = -nx, -ny
    eye = (mx + nx * 172.0, my + ny * 172.0)
    V = [A, Cc, eye]
    return V, [(0, 1), (1, 2), (2, 0)], eye, True

def _burn_line(img, A, Bp, prog, f, seed, inset_a, inset_b, die=0.0, big=False, gap=None):
    """Płonąca kreska A->B narysowana do ułamka prog; die = wypalanie się (0..1)."""
    L = math.hypot(Bp[0] - A[0], Bp[1] - A[1])
    if L < 1: return
    ux, uy = (Bp[0] - A[0]) / L, (Bp[1] - A[1]) / L; nx, ny = -uy, ux
    s0, s1 = inset_a, inset_a + (L - inset_a - inset_b) * max(0.0, min(1.0, prog))
    n = int((s1 - s0) / B)
    pts = []
    for i in range(n + 1):
        sd = s0 + i * B
        if die > 0 and _h(i + seed * 97, 7) < die: continue
        if gap is not None and abs(sd - gap[0]) < gap[1]: continue      # omiń pieczęć leżącą na kresce
        pts.append((i, A[0] + ux * sd, A[1] + uy * sd))
    for i, x, y in pts:                              # ciemna podkładka (czytelność na jasnych płytkach)
        _blk(img, _snap(x) - 6, _snap(y) - 6, 12, 12, VOID)
    for i, x, y in pts:                              # poszarpany żar po bokach
        for sgn in (-1, 1):
            r = _h(i * 2 + (sgn > 0) + seed * 131, f // 2)
            if r < 0.62:
                o = 6 if r > 0.18 else 9
                _blk(img, _snap(x + nx * o * sgn) - 1, _snap(y + ny * o * sgn) - 1, 3, 3, EMBER[1] if r > 0.3 else EMBER[2])
    for i, x, y in pts:                              # rdzeń
        r = _h(i + seed * 17, f)
        _blk(img, _snap(x) - 3, _snap(y) - 3, 6, 6, HOT[1] if r < 0.2 else HOT[2])
    for i, x, y in pts:
        r = _h(i + seed * 29, f // 2)
        _blk(img, _snap(x) - 1, _snap(y) - 1, 3, 3, HOT[4] if r > 0.75 else HOT[3])
    # języki ognia wzdłuż kreski (w górę ekranu)
    step = 6 if big else 8
    for i, x, y in pts:
        if i % step != (seed * 3) % step: continue
        hgt = int(4 + 8 * _h(i + seed * 5, f // 2) * (1.3 if big else 1.0))
        for j in range(hgt):
            fx = x + 3 * math.sin((f + i) * 0.8 + j * 0.9) * (j / float(hgt))
            c = HOT[3] if j < hgt * 0.3 else (HOT[2] if j < hgt * 0.6 else (HOT[1] if j < hgt * 0.85 else HOT[0]))
            wdt = 6 if j < hgt * 0.5 else 3
            _blk(img, _snap(fx) - wdt // 2, _snap(y) - 6 - j * 3, wdt, 3, c)
    if 0.0 < prog < 1.0 and pts:                     # iskra na czole rysującej się kreski
        _, x, y = pts[-1]
        _blk(img, _snap(x) - 6, _snap(y) - 6, 12, 12, HOT[4]); _blk(img, _snap(x) - 9, _snap(y) - 1, 18, 3, HOT[3]); _blk(img, _snap(x) - 1, _snap(y) - 9, 3, 18, HOT[3])

# ---- oko demona ----
EYE_SC = [hexc(h) for h in ('#8f6cc4', '#c3a2ea', '#e8d6fb', '#f8f0ff')]     # białko: cień pod powieką -> środek
IRIS = [hexc(h) for h in ('#3c1470', '#7a30c8', '#a858ee', '#d49cff')]
LID = [hexc(h) for h in ('#241040', '#43207a', '#6a36b0')]

@lru_cache(maxsize=256)
def _eye_sprite(a_half, open_q, look_q, fr, flash):
    """Oko w pikselach logicznych -> RGBA x3. open_q 0..10 (0 = zamknięte), look_q -3..3 (przesunięcie źrenicy)."""
    a = a_half; b = a * 0.56; o = open_q / 10.0
    W, Hh = 2 * a + 13, int(2 * b) + 15
    cx, cy = W // 2, Hh // 2
    out = np.zeros((Hh, W, 4), np.uint8)
    xs = np.arange(W) - cx
    H = b * np.clip(1.0 - (np.abs(xs) / float(a)) ** 1.55, 0, 1)                # półwysokość migdała
    Hu = np.round(H * o * 1.00).astype(int); Hd = np.round(H * o * 0.82).astype(int)
    inside = np.zeros((Hh, W), bool)
    for x in range(W):
        if abs(xs[x]) > a: continue
        if o <= 0.0: continue
        inside[cy - Hu[x]:cy + Hd[x] + 1, x] = True
    if o < 0.12:                                                               # szczelina: żarząca się kreska
        ln = int(a * (0.35 + 0.65 * min(1.0, open_q / 1.0))) if open_q > 0 else 0
        if ln > 0:
            out[cy - 1:cy + 2, cx - ln - 1:cx + ln + 2] = VOID + (255,)
            out[cy, cx - ln:cx + ln + 1] = HOT[3] + (255,)
            out[cy, cx - ln // 2:cx + ln // 2 + 1] = HOT[4] + (255,)
        return np.repeat(np.repeat(out, PX, 0), PX, 1)
    yy, xx = np.mgrid[0:Hh, 0:W]
    # białko z cieniem pod górną powieką
    dist_top = yy - (cy - Hu[None, :].repeat(Hh, 0))
    sc = np.full((Hh, W), 2, int)
    sc[np.abs(xx - cx) > a * 0.62] = 1
    sc[(np.abs(xx - cx) < a * 0.30)] = 3
    sc[dist_top <= 1] = 0; sc[(dist_top == 2) & (sc > 1)] = 1
    cols = np.array(EYE_SC, np.uint8)
    out[inside, :3] = cols[sc[inside]]; out[inside, 3] = 255
    # tęczówka + pionowa źrenica
    ix = cx + look_q * max(1, a // 8); ri = b * 0.98
    d = np.hypot((xx - ix), (yy - cy) * 1.0)
    ir = inside & (d <= ri)
    ic = np.full((Hh, W), 2, int)
    ic[d > ri - 1.5] = 0; ic[(d > ri - 3.5) & (d <= ri - 1.5)] = 1
    ang = np.arctan2(yy - cy, xx - ix)
    streak = ((np.floor(ang * 7 / math.pi) + fr // 3) % 3 == 0) & (d > ri * 0.35) & (d <= ri - 3.5)
    ic[streak] = 3
    icols = np.array(IRIS, np.uint8)
    out[ir, :3] = icols[ic[ir]]
    pw = max(1.0, a * (0.07 if not flash else 0.16)); ph_ = ri * 0.86
    pup = ir & (np.abs(xx - ix) <= pw * np.sqrt(np.clip(1 - ((yy - cy) / ph_) ** 2, 0, 1)) + 0.35) & (np.abs(yy - cy) <= ph_)
    out[pup, :3] = DEEP
    hl = ir & (np.abs(xx - (ix - int(ri * 0.42))) <= 1) & (np.abs(yy - (cy - int(ri * 0.45))) <= 1) & ~pup
    out[hl, :3] = (255, 255, 255)
    hl2 = ir & (xx == ix + int(ri * 0.5)) & (yy == cy + int(ri * 0.4)) & ~pup
    out[hl2, :3] = IRIS[3]
    # powieki: górna grubsza (2 px), dolna 1 px, obrys void
    m = inside.astype(np.uint8)
    up = (np.roll(m, -1, 0) > 0) & ~inside; up2 = (np.roll(m, -2, 0) > 0) & ~inside & ~up
    dn = (np.roll(m, 1, 0) > 0) & ~inside
    side = (cv2.dilate(m, np.ones((1, 3), np.uint8)) > 0) & ~inside & ~up & ~dn
    out[up2, :3] = LID[0]; out[up2, 3] = 255
    out[up, :3] = LID[2]; out[up, 3] = 255
    out[dn & ~up, :3] = LID[1]; out[dn & ~up, 3] = 255
    out[side & (out[..., 3] == 0), :3] = LID[1]; out[side, 3] = 255
    # kolce nad i pod okiem (tylko gdy szeroko otwarte)
    if o > 0.55:
        for sx, hgt in ((-0.62, 3), (-0.32, 4), (0.0, 5), (0.32, 4), (0.62, 3)):
            x = int(round(cx + sx * a)); top = cy - Hu[x] - 2
            for j in range(hgt):
                yj = top - 1 - j
                if 0 <= yj < Hh:
                    out[yj, x, :3] = LID[2] if j < hgt - 2 else HOT[1]; out[yj, x, 3] = 255
                    if j < hgt - 2 and x + 1 < W: out[yj, x + 1, :3] = LID[1]; out[yj, x + 1, 3] = 255
        for sx, hgt in ((-0.45, 2), (0.0, 3), (0.45, 2)):
            x = int(round(cx + sx * a)); bot = cy + Hd[x] + 1
            for j in range(hgt):
                yj = bot + 1 + j
                if 0 <= yj < Hh: out[yj, x, :3] = LID[1]; out[yj, x, 3] = 255
    # obrys void wokół całości
    al = (out[..., 3] > 0).astype(np.uint8)
    edge = (cv2.dilate(al, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)) > 0) & (al == 0)
    out[edge] = VOID + (255,)
    if flash:
        mm = out[..., 3] > 0
        out[mm, :3] = (out[mm, :3].astype(np.float32) * 0.45 + np.array(HOT[4], np.float32) * 0.55).astype(np.uint8)
    return np.repeat(np.repeat(out, PX, 0), PX, 1)

def _eye_state(u):
    """(open 0..10, look -3..3, flash) dla fazy u."""
    if u < 0.30: return 0, 0, False
    if u < 0.335: return 1, 0, False                    # szczelina
    if u < 0.44:
        a = (u - 0.335) / 0.105
        return int(round(10 * C.ease_out_back(a, 2.2))), 0, a < 0.25
    if u < 0.52: return 10, -3, False                   # patrzy w lewo
    if u < 0.60: return 10, 3, False                    # w prawo
    if u < 0.685: return 10, 0, False
    if u < 0.705: return 3, 0, False                    # mrugnięcie
    if u < 0.725: return 0, 0, False
    if u < 0.745: return 4, 0, False
    if u < 0.84: return 10, 0, False                    # wpatruje się w gracza
    if u < 0.93:
        a = (u - 0.84) / 0.09
        return int(round(10 * (1 - a) ** 1.5)), 0, False
    if u < 0.96: return 1, 0, False
    return -1, 0, False

def _ring_blocks(img, cx, cy, R, n, col, sz, ang0=0.0, skip=None):
    for i in range(n):
        if skip is not None and skip(i): continue
        an = ang0 + i * 2 * math.pi / n
        _blk(img, _snap(cx + R * math.cos(an)) - sz // 2, _snap(cy + R * math.sin(an)) - sz // 2, sz, sz, col)

def win_over(img, rects, tau, dur, big):
    u = tau / dur; f = _fq(tau)
    V, sides, eye, collinear = _geometry(rects) if LINE_FX else (None, [], (0.0, 0.0), False)
    P = _centers(rects)
    ex, ey = eye
    # --- błysk całego okna bębnów w chwili uderzenia (płaski, schodkowy) ---
    if LINE_FX and 0.15 <= u < 0.21:
        gx, gy, gw, gh = C.GRID_RECT
        _blk(img, gx, gy, gw, gh, TINT_FLASH, 0.34 if u < 0.18 else 0.16)
    # --- zmierzch nad planszą na czas rytuału (schodkowo), trafione okna zostają jasne ---
    if LINE_FX and 0.21 <= u < 0.92:
        al = 0.14 if u < 0.25 else (0.30 if u < 0.82 else (0.18 if u < 0.87 else 0.08))
        gx, gy, gw, gh = C.GRID_RECT
        keep = [(x, y, w, h, img[y:y + h, x:x + w].copy()) for x, y, w, h in rects]
        _blk(img, gx, gy, gw, gh, (12, 5, 26), al)
        for x, y, w, h, c in keep: img[y:y + h, x:x + w] = c
    # --- fale uderzeniowe od każdej pieczęci: jasny pierścień + ciemniejszy ogon ---
    for wave in range(2 if big else 1):
        uu = u - 0.15 - wave * 0.07
        if 0.0 <= uu < 0.20:
            a = uu / 0.20; R = 46 + 150 * C.ease_out_cubic(a)
            col = HOT[4] if a < 0.25 else (HOT[2] if a < 0.6 else HOT[0])
            for k, (px_, py_) in enumerate(P):
                n = int(R * 0.40)
                if a > 0.12: _ring_blocks(img, px_, py_, R - 12, n, EMBER[1] if a < 0.6 else EMBER[0], 3, ang0=k + 0.4, skip=(lambda i, a=a, k=k: _h(i + k * 50, 8) < 0.3 + a * 0.6))
                _ring_blocks(img, px_, py_, R, n, col, 6 if a < 0.55 else 3, ang0=k, skip=(lambda i, a=a, k=k: _h(i + k * 50, 9) < a * 0.8))
    # --- rozbryzg stopionego laku przy uderzeniu (krople lecą łukiem i spadają) ---
    if 0.15 <= u < 0.62:
        td = (u - 0.15) * dur
        for k, (px_, py_) in enumerate(P):
            for i in range(16 if big else 10):
                an = -math.pi / 2 + (_h(i, 100 + k) - 0.5) * 3.6
                sp = (150 + 190 * _h(i, 110 + k)) * (1.15 if big else 1.0)
                life = 0.38 + 0.42 * _h(i, 120 + k)
                if td > life: continue
                x = px_ + math.cos(an) * (34 + sp * td); y = py_ - 10 + math.sin(an) * (34 + sp * td) + 520 * td * td
                sz = 6 if (i % 3 and td < life * 0.7) else 3
                _blk(img, _snap(x) + 3, _snap(y) + 3, sz, sz, WAX[0])
                _blk(img, _snap(x), _snap(y), sz, sz, WAX[3] if i % 2 else WAX[4])
                if sz == 6: _blk(img, _snap(x), _snap(y), 3, 3, WAXHI)
    if u < 0.15: 
        # zapowiedź: pojedyncze iskry ściągane do pieczęci
        for k, (px_, py_) in enumerate(P):
            for i in range(6):
                ph = (u / 0.15 * 1.6 + _h(i, 60 + k)) % 1.0
                an = _h(i, 70 + k) * 6.283; R = 86 * (1 - ph)
                _blk(img, _snap(px_ + R * math.cos(an)), _snap(py_ + R * math.sin(an)), 3, 3, EMBER[2] if ph < 0.6 else HOT[3])
        return
    # --- płonący trójkąt ---
    prog = _seg(u, 0.15, 0.29)
    die = _seg(u, 0.82, 0.95) ** 1.3
    if die < 1.0:
        for si, (i0, i1) in enumerate(sides):
            A, Bp = V[i0], V[i1]
            ia = 150.0 if (collinear and i0 == 2) else 56.0
            ib = 150.0 if (collinear and i1 == 2) else 56.0
            if not collinear:
                ia = ib = 58.0
            gap = (math.hypot(Bp[0] - A[0], Bp[1] - A[1]) / 2.0, 58.0) if (collinear and si == 0) else None
            _burn_line(img, A, Bp, prog, f, si + 1, ia if not (collinear and i0 == 2) else 96.0, ib if not (collinear and i1 == 2) else 96.0, die, big, gap)
    # --- runy na środkach boków ---
    if 0.27 <= u < 0.90:
        for si, (i0, i1) in enumerate(sides):
            if collinear and si == 0: continue                    # bok przechodzi przez środkową pieczęć
            A, Bp = V[i0], V[i1]; tt = max(RUNE_T, key=lambda q: (round(math.hypot(A[0] + (Bp[0] - A[0]) * q - ex, A[1] + (Bp[1] - A[1]) * q - ey) / 12.0), -abs(q - 0.5)))
            mx, my = A[0] + (Bp[0] - A[0]) * tt, A[1] + (Bp[1] - A[1]) * tt
            t0 = 0.27 + si * 0.03
            if u < t0: continue
            if u > 0.84 and _h(si, f) < (u - 0.84) / 0.06: continue
            pop = 1.3 if u - t0 < 0.03 else 1.0
            col = HOT[4] if (u - t0 < 0.05 or (f + si * 3) % 9 == 0) else HOT[2]
            _rune(img, mx, my, si, col, pop)
    # --- żar ściągany z boków do oka ---
    n = 60 if big else 36
    if LINE_FX and 0.22 <= u < 0.93:
        for i in range(n):
            life = 0.16 + 0.10 * _h(i, 81)
            born = 0.22 + _h(i, 82) * (0.84 - 0.22)
            a = (u - born) / life
            if not (0.0 <= a < 1.0): continue
            si = i % 3; A, Bp = V[sides[si][0]], V[sides[si][1]]; tpos = 0.15 + 0.7 * _h(i, 83)
            ox, oy = A[0] + (Bp[0] - A[0]) * tpos, A[1] + (Bp[1] - A[1]) * tpos
            e = a * a
            x = ox + (ex - ox) * e; y = oy + (ey - oy) * e
            dx_, dy_ = ex - ox, ey - oy; ln = math.hypot(dx_, dy_) + 1e-3
            wig = 16 * math.sin(a * 6.283 * (1 + _h(i, 84)) + i) * (1 - a)
            x += -dy_ / ln * wig; y += dx_ / ln * wig - 14 * math.sin(a * math.pi)
            c = HOT[3] if a > 0.75 else (EMBER[3] if a > 0.4 else EMBER[2])
            sz = 6 if (i % 4 == 0 and a < 0.7) else 3
            _blk(img, _snap(x), _snap(y), sz, sz, c)
            if a > 0.1:                                             # krótki ogon
                e2 = (a - 0.06) ** 2
                _blk(img, _snap(ox + (ex - ox) * e2), _snap(oy + (ey - oy) * e2 - 14 * math.sin((a - 0.06) * math.pi)), 3, 3, EMBER[1])
    # --- oko demona ---
    op, look, flash = _eye_state(u)
    a_half = 25 if big else 20
    if LINE_FX and op >= 0 and u >= 0.30:
        # ciemna aureola pod okiem (schodkowa) + obracający się wieniec znaczków
        if op >= 3:
            Rw = (a_half + 9) * PX
            for rr, al in ((Rw + 6, 0.35), (Rw - 9, 0.55)):
                ry = int(rr * 0.72)
                for yy_ in range(-ry, ry + 1, B):
                    hw = int(rr * math.sqrt(max(0.0, 1 - (yy_ / float(ry)) ** 2)))
                    _blk(img, _snap(ex - hw), _snap(ey + yy_), _snap(2 * hw), B, TINT_DARK, al)
            nt = 16
            ang0 = (f // 2) * (math.pi / 48.0)
            for i in range(nt):
                an = ang0 + i * 2 * math.pi / nt
                x = ex + (Rw + 3) * math.cos(an); y = ey + (Rw + 3) * 0.72 * math.sin(an)
                lit = (i + f // 2) % 4 == 0
                _blk(img, _snap(x) - 6, _snap(y) - 6, 12, 12, VOID)
                _blk(img, _snap(x) - 3, _snap(y) - 3, 6, 6, HOT[4] if lit else EMBER[1])
                if lit: _blk(img, _snap(x) - 1, _snap(y) - 1, 3, 3, (255, 255, 255))
            # promienie: 8 kresek pulsujących na zmianę
            for i in range(8):
                an = i * math.pi / 4 + math.pi / 8
                on = ((f // 3) + i) % 2 == 0
                r0 = Rw + 15; ln = 5 if on else 3
                for j in range(ln):
                    r = r0 + j * 6
                    _blk(img, _snap(ex + r * math.cos(an)) - 1, _snap(ey + r * 0.72 * math.sin(an)) - 1, 3, 3, HOT[2] if j < 2 else EMBER[1])
        spr = _eye_sprite(a_half, max(op, 0) if op > 0 else 0, look, f if op >= 10 else 0, flash)
        if op == 0: spr = _eye_sprite(a_half, 0, 0, 0, False)
        if op >= 1 or (0.705 <= u < 0.725):
            if op == 0: spr = _eye_sprite(a_half, 1, 0, 0, False)   # zamknięte = sama szczelina
            C.blit_rgba(img, spr, _snap(ex - spr.shape[1] / 2.0), _snap(ey - spr.shape[0] / 2.0))
    # --- wygaszenie: ostatnie iskry opadają z miejsca oka ---
    if LINE_FX and u >= 0.93:
        a = (u - 0.93) / 0.07
        for i in range(10):
            an = _h(i, 90) * 6.283; R = 10 + 60 * a * (0.5 + _h(i, 91))
            if _h(i, 92) < a * 0.7: continue
            _blk(img, _snap(ex + R * math.cos(an)), _snap(ey + R * math.sin(an) + 30 * a * a), 3, 3, EMBER[2] if a < 0.5 else EMBER[1])

if __name__ == "__main__":
    Image.fromarray(base(), "RGBA").save(os.path.join(SYMS, "final", ID + ".png"))
    print("zapisano", os.path.join(SYMS, "final", ID + ".png"), base().shape)
