"""Zestaw symbolu CZASZKA: grafika + animacja wygranej (śmiech, pękające płytki, piszczele, odłamki kości).
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).
Barwa przewodnia: kość / zimna biel. Wszystko deterministyczne w funkcji tau."""
import os, sys, math
from functools import lru_cache
import numpy as np, cv2
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
SYMDIR = os.path.dirname(os.path.dirname(HERE)); MOCK = os.path.dirname(SYMDIR)
for _p in (MOCK, SYMDIR):
    if _p not in sys.path: sys.path.insert(0, _p)
import common as C
from kit import Sym, ramp, hexc, VOID, SS

ID = "skull"
COLOR = C.SYM_COLOR[ID]
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True
PX = 3
BONE = ramp('#454350', '#737082', '#a5a2a9', '#d3cec6', '#f3eee0')      # zimna kość: fioletowoszary cień -> kremowa biel
BONE_BK = ramp('#34323e', '#56536a', '#84818e', '#b4b0ae', '#d6d1c6')   # piszczele za czaszką (ciemniejsze)
WHITE = (255, 255, 248)
PALE = hexc('#d3d6e6')
EMBER = hexc('#8f8da2')
DEEP = hexc('#0d0c0f')
RIM = hexc('#2a2834')
SEAM = hexc('#2b2935')
LW, LH = 56, 64
PIVOT = (28, 33)
K4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)

# ------------------------------------------------------------------ rysunek czaszki (rozdzielczość logiczna)
def _draw(jaw, tilt, glow):
    """jaw: rozwarcie żuchwy w px logicznych (0..8), tilt: przechył głowy w stopniach, glow: 0..3 żar oczodołów."""
    s = Sym(LW, LH, seed=11)
    def T(m, dy=0.0):
        if dy: m = np.roll(m, int(round(dy * SS)), 0)
        if tilt: m = s.rot(m, tilt, *PIVOT)
        return m
    dj = float(jaw)
    # --- żuchwa (osobna część, za czaszką) ---
    s.fill(T(s.poly([(19, 38), (37, 38), (36.6, 43.4 + dj), (19.4, 43.4 + dj)])), DEEP)            # wnętrze paszczy
    body = s.poly([(14.8, 35.5), (18.4, 35.5), (19.4, 43.4), (36.6, 43.4), (37.6, 35.5), (41.2, 35.5),
                   (40.4, 44.6), (36.4, 50.0), (19.6, 50.0), (15.6, 44.6)])
    jb = T(body, dj)
    s.part(jb, BONE, R=4.5, bulge=0.75, bias=-0.30)
    s.shift(T(s.poly([(30, 46.6), (40.6, 43), (40.4, 44.6), (36.4, 50), (26, 50)]), dj), -1)       # cień pod brodą
    s.shift(T(s.rect(20.5, 47.0, 27, 48.0), dj), +1)                                                # połysk brody
    for x0, x1 in ((19.6, 21), (22, 25), (26, 29), (30, 33), (34, 36.4)):                          # dolne zęby (na zakładkę z górnymi)
        s.fill(T(s.rect(x0 + 0.05, 42.1, x1 - 0.05, 45.9), dj), BONE[3])
        s.fill(T(s.rect(x0 + 0.05, 42.1, x1 - 0.05, 43.0), dj), BONE[4])
        s.fill(T(s.rect(x1 - 0.95, 43.0, x1 - 0.05, 45.9), dj), BONE[2])
    for x in (21, 25, 29, 33):                                                                      # szpary między dolnymi zębami
        s.fill(T(s.rect(x + 0.05, 42.1, x + 0.95, 45.9), dj), DEEP)
    # --- czaszka z górną szczęką ---
    m = (s.ellipse(28, 24.4, 15.5, 13.3) | s.ellipse(28, 32.4, 13.4, 6.4) | s.poly([(19, 33), (37, 33), (36.7, 38.7), (19.3, 38.7)])
         | s.ellipse(13.9, 31.6, 1.9, 2.5) | s.ellipse(42.1, 31.6, 1.9, 2.5))                       # + łuki jarzmowe
    s.part(T(m), BONE, R=11, bulge=0.82, noise=0.05, nscale=7, seam=SEAM, bias=0.07)
    for sg in (-1, 1):                                                                              # zapadnięte policzki
        s.shift(T(s.poly([(28 + sg * 14.6, 33.4), (28 + sg * 9.2, 34.2), (28 + sg * 8.4, 38.7), (28 + sg * 11.6, 38.2)])), -1)
    s.shift(T(s.rect(20.2, 20.2, 26.6, 21.2)), +1)                                                  # wał nadoczodołowy w świetle
    for sg in (-1, 1):                                                                              # oczodoły: brew opada do środka (gniew)
        ex = 28 + sg * 6.9
        e = s.ellipse(ex, 28.2, 5.6, 6.0) & ~s.poly([(ex - sg * 9, 14), (ex + sg * 8, 14), (ex + sg * 8, 21.0), (ex - sg * 9, 25.4)])
        em = T(e)
        le = s.fill(em, WHITE if glow >= 3 else DEEP)
        if glow < 3:
            lo = np.zeros_like(le); lo[:-1] = le[:-1] & ~le[1:]
            s.rgb[lo] = RIM                                                                         # dolna krawędź oczodołu
        px = int(math.floor(ex - 0.5 * sg)); py = 29
        def dot(x, y, col): s.fill(T(s.rect(x + 0.02, y + 0.02, x + 0.98, y + 0.98)), col)
        if glow == 0: dot(px, py, EMBER)
        elif glow == 1: dot(px, py, PALE); dot(px, py - 1, EMBER)
        elif glow == 2:                                                                         # blada pionowa źrenica
            dot(px, py - 2, EMBER); dot(px, py - 1, PALE); dot(px, py, WHITE); dot(px, py + 1, PALE)
        else:
            ring = cv2.dilate(le.astype(np.uint8), K4) > 0
            s.rgb[ring & ~le & s.a] = BONE[4]
    s.fill(T(s.poly([(28, 32.3), (31.0, 37.3), (25.0, 37.3)])), DEEP)                               # nos
    s.fill(T(s.rect(27.55, 35.9, 28.45, 37.3)), BONE[1])
    for x in (20, 24, 28, 32):                                                                      # górne zęby
        s.fill(T(s.rect(x + 0.05, 38.1, x + 2.95, 40.95)), BONE[4])
        s.fill(T(s.rect(x + 0.05, 40.0, x + 2.95, 40.95)), BONE[3])
        s.fill(T(s.rect(x + 2.0, 38.1, x + 2.95, 40.0)), BONE[3])
    s.fill(T(s.rect(19.05, 38.1, 19.95, 39.9)), BONE[2]); s.fill(T(s.rect(36.05, 38.1, 36.95, 39.9)), BONE[2])
    def crack(pts, col):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            s.fill(T(s.chain([(x0 + .5, y0 + .5, 0.52), (x1 + .5, y1 + .5, 0.52)])), col)
    crack([(34, 12), (33, 15), (34, 17), (32, 19), (32, 21)], BONE[1])                              # pęknięcie ciemienia
    crack([(33, 15), (36, 16)], BONE[1])
    crack([(14, 25), (16, 27), (16, 29)], BONE[1])                                                  # rysa na skroni
    crack([(23, 13), (23, 14)], BONE[2])
    s.erase(T(s.rect(36.0, 11.6, 38.2, 13.1)))                                                      # wyszczerbienie
    return s

def _finish(s):
    a = s.a.astype(np.uint8)
    out = cv2.dilate(a, K4) > 0
    res = np.zeros((LH, LW, 4), np.uint8)
    res[np.roll(np.roll(out, 1, 0), 1, 1)] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,)
    res[s.a, :3] = s.rgb[s.a]; res[s.a, 3] = 255
    return res

def _grade(hi, sat=0.92, tint=(0.97, 0.94, 0.98), soften=0.6, pad=1):
    """Ta sama obróbka co grade() w symbols/draw.py (przygaszenie, fioletowy ton, zmiękczenie krawędzi)."""
    a = np.pad(hi.astype(np.float32), ((pad, pad), (pad, pad), (0, 0)))
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = (g + (a[..., :3] - g) * sat) * np.array(tint, np.float32)
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4] / 255.0
    pm = cv2.GaussianBlur(pm, (0, 0), soften)
    al = np.clip(pm[..., 3:4], 1e-3, 255)
    pm[..., :3] = pm[..., :3] / (al / 255.0)
    return np.clip(pm + 0.5, 0, 255).astype(np.uint8)

@lru_cache(maxsize=None)
def _bbox0():
    lo = _finish(_draw(0, 0, 0)); ys, xs = np.where(lo[..., 3] > 0)
    return int(xs.min()), int(xs.max()), int(ys.min()), int(ys.max())

@lru_cache(maxsize=None)
def _frame(jaw, tilt, glow, px=PX):
    """Klatka na stałym płótnie; środek płótna = środek zamkniętej czaszki (jak w base())."""
    lo = _finish(_draw(jaw, tilt, glow))
    x0, x1, y0, y1 = _bbox0()
    mx = min(x0, LW - 1 - x1); my = min(y0, LH - 1 - y1)
    lo = lo[y0 - my:y1 + my + 1, x0 - mx:x1 + mx + 1]
    return _grade(np.repeat(np.repeat(lo, px, 0), px, 1))

@lru_cache(maxsize=None)
def _base():
    lo = _finish(_draw(0, 0, 0)); x0, x1, y0, y1 = _bbox0()
    return _grade(np.repeat(np.repeat(lo[y0:y1 + 1, x0:x1 + 1], PX, 0), PX, 1))

def base():
    return _base().copy()

def idle(t, cell):
    """Co ok. 6,5 s (każde pole w innej fazie) czaszka dwa razy kłapie i żarzy się blado."""
    ph = (t + cell * 1.37) % 6.5
    if ph >= 0.30: return None
    f = _frame(1 if int(ph / 0.075) % 2 == 0 else 0, 0, 1)
    h, w = f.shape[:2]; bh, bw = _base().shape[:2]
    cw, ch = min(w, bw + 6), min(h, bh + 12)
    return f[(h - ch) // 2:(h - ch) // 2 + ch, (w - cw) // 2:(w - cw) // 2 + cw].copy()

# ------------------------------------------------------------------ oś czasu pokazu
A_, H_, D_ = 0.15, 0.30, 0.80          # zapowiedź | uderzenie | rozwinięcie | wygaszenie
STAG = 0.028                            # przesunięcie fazy na kolejnych polach linii
def _n_clacks(dur): return max(4, int(round(dur * (D_ - H_) * 8.5)))
def _hash(*a):
    h = 1469598103934665603
    for v in a: h = ((h ^ (int(v) & 0xffffffff)) * 1099511628211) & 0xffffffffffffffff
    return h
def _rnd(*a): return (_hash(*a) >> 11) / float(1 << 53)

def _state(tau, dur, k, big):
    """Parametry klatki symbolu: (jaw, tilt, glow, px, dx, dy)."""
    p = min(max(tau / dur - STAG * k, 0.0), 0.9999)
    f30 = int(tau * 30)
    if p < A_:                                           # zapowiedź: głowa odchyla się i przysiada, drży
        u = p / A_
        tilt = -3 if u < 0.4 else -6
        return 0, tilt, (0 if u < 0.5 else 1), PX, (3 if f30 % 2 else -3) if u > 0.3 else 0, int(round(2 * u)) * PX
    if p < H_:                                           # uderzenie: paszcza na oścież, skok, oczy na biało
        v = (p - A_) / (H_ - A_)
        jaw = 4 if v < 0.12 else (8 if big else 7)
        px = 4 if v < (0.62 if big else 0.42) else PX
        dy = -4 * PX if v < 0.5 else -2 * PX
        return jaw, (4 if v < 0.5 else 2), (3 if v < 0.72 else 2), px, (3 if f30 % 2 else -3) if v < 0.5 else 0, dy
    if p < D_:                                           # śmiech: klapanie szczęką, kiwanie głową
        n = _n_clacks(dur); q = (p - H_) / (D_ - H_) * n; j = int(q); fr = q - j
        jaw = (6 if big else 5) if fr < 0.5 else 1
        tilt = 7 if (j // 2) % 2 == 0 else -7
        if j == 0 and fr < 0.5: tilt = 4
        return jaw, tilt, (3 if fr < 0.18 else 2), PX, 0, (-PX if fr < 0.5 else 0)
    w = (p - D_) / (1 - D_)                              # wygaszenie
    if w < 0.25: return 2, 3, 2, PX, 0, 0
    if w < 0.5: return 1, 0, 1, PX, 0, 0
    return 0, 0, (1 if w < 0.75 else 0), PX, 0, 0

def win_sprite(tau, dur, k, big):
    jaw, tilt, glow, px, dx, dy = _state(tau, dur, k, big)
    f = _frame(jaw, tilt, glow, px)
    if not dx and not dy: return f
    h, w = f.shape[:2]; M = 15
    out = np.zeros((h + 2 * M, w + 2 * M, 4), np.uint8)
    out[M + dy:M + dy + h, M + dx:M + dx + w] = f
    return out

# ------------------------------------------------------------------ prymitywy efektów (bloki 3 px)
def _blk(img, x, y, w, h, col, a=1.0):
    x = int(x) // PX * PX; y = int(y) // PX * PX
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, img.shape[1]), min(y + h, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else: img[y0:y1, x0:x1] = (img[y0:y1, x0:x1] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)

@lru_cache(maxsize=None)
def _tile_mask(w, h, cut=12):
    m = np.ones((h, w), bool)
    for i in range(cut):
        n = (cut - i + PX - 1) // PX * PX
        m[i, :n] = False; m[i, w - n:] = False; m[h - 1 - i, :n] = False; m[h - 1 - i, w - n:] = False
    return m

def _tint(img, rect, col, a):
    if a <= 0.003: return
    x, y, w, h = rect; m = _tile_mask(w, h)
    reg = img[y:y + h, x:x + w]
    reg[m] = (reg[m] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)

def _heat(h):
    """h: 1 gorąco (biel) -> 0 zimno (czarna szczelina)."""
    if h > 0.8: return WHITE
    if h > 0.55: return BONE[4]
    if h > 0.3: return BONE[2]
    if h > 0.12: return BONE[0]
    return DEEP

# ------------------------------------------------------------------ pęknięcia płytki
@lru_cache(maxsize=None)
def _tile_cracks(w, h, seed, big):
    """Lista (bx, by, order) w blokach względem rogu okna; order rośnie od środka."""
    rs = np.random.RandomState(seed); bw, bh = w // PX, h // PX; mask = _tile_mask(w, h)
    out = {}; nray = 6 if big else 5; a0 = rs.uniform(0, 6.28)
    def walk(x, y, ang, o0, nmax, depth):
        o = o0; n = 0; turn = rs.randint(2, 5)
        while n < nmax:
            x += math.cos(ang); y += math.sin(ang) * 1.0; n += 1; o += 1
            bx, by = int(round(x)), int(round(y))
            if not (0 <= bx < bw and 0 <= by < bh) or not mask[min(by * PX + 1, h - 1), min(bx * PX + 1, w - 1)]: return
            out.setdefault((bx, by), o)
            turn -= 1
            if turn <= 0:
                ang += rs.uniform(-0.75, 0.75); turn = rs.randint(2, 5)
                if depth < 2 and rs.rand() < (0.55 if big else 0.4):
                    walk(x, y, ang + rs.choice([-1, 1]) * rs.uniform(0.6, 1.2), o, rs.randint(4, 11), depth + 1)
    for i in range(nray):
        walk(bw / 2.0, bh / 2.0, a0 + i * 6.283 / nray + rs.uniform(-0.3, 0.3), 0, 60, 0)
    mo = max(out.values())
    return [(bx, by, o / mo) for (bx, by), o in out.items()]

def _draw_cracks(img, rect, grow, heat, alpha, seed, big):
    x, y, w, h = rect
    col = _heat(heat); dark = heat <= 0.12
    for bx, by, o in _tile_cracks(w, h, seed, big):
        if o > grow: continue
        X, Y = x + bx * PX, y + by * PX
        if alpha >= 0.999: img[Y:Y + PX, X:X + PX] = col
        else: img[Y:Y + PX, X:X + PX] = (img[Y:Y + PX, X:X + PX] * (1 - alpha) + np.array(col, np.float32) * alpha).astype(np.uint8)
        if dark and alpha > 0.5 and Y + PX < y + h and X + PX < x + w:      # jaśniejsza krawędź od strony światła (dłuto)
            img[Y + PX, X:X + PX] = (img[Y + PX, X:X + PX] * 0.72 + 40).astype(np.uint8)

# ------------------------------------------------------------------ skrzyżowane piszczele
@lru_cache(maxsize=None)
def _bones(e_idx, rot_idx):
    ext = (0.38, 0.72, 1.0, 1.13)[e_idx]; L = 21.5 * ext; n = 54; c = n / 2.0
    s = Sym(n, n, seed=5)
    for bi, base_ang in enumerate((135.0, 45.0)):
        a = math.radians(base_ang + rot_idx * 22.5); ux, uy = math.cos(a), math.sin(a); vx, vy = -uy, ux
        m = s.chain([(c - ux * L, c - uy * L, 1.7), (c + ux * L, c + uy * L, 1.7)])
        for sg in (-1, 1):
            ex, ey = c + sg * ux * L, c + sg * uy * L
            for t in (-1, 1): m |= s.ellipse(ex + sg * ux * 0.6 + t * vx * 2.0, ey + sg * uy * 0.6 + t * vy * 2.0, 2.5)
        s.part(m, BONE_BK, R=2.6, bulge=0.9, seam=SEAM if bi else None)
    a = s.a.astype(np.uint8); out = cv2.dilate(a, K4) > 0
    res = np.zeros((n, n, 4), np.uint8)
    res[np.roll(np.roll(out, 1, 0), 1, 1)] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = VOID + (255,); res[s.a, :3] = s.rgb[s.a]; res[s.a, 3] = 255
    return _grade(np.repeat(np.repeat(res, PX, 0), PX, 1))

def _bones_state(p, dur, big):
    """(e_idx, rot_idx) albo None."""
    if p < A_: return None
    if p < H_:
        v = (p - A_) / (H_ - A_)
        e = 0 if v < 0.15 else (1 if v < 0.3 else (3 if v < 0.65 else 2))
        r = int(v * 8) % 4 if (big and v < 0.75) else 0
        return e, r
    if p < D_:
        n = _n_clacks(dur); q = (p - H_) / (D_ - H_) * n; j = int(q); fr = q - j
        return (3 if (j % 2 == 0 and fr < 0.35) else 2), 0
    w = (p - D_) / (1 - D_)
    if w < 0.3: return 2, 0
    if w < 0.55: return 1, 0
    if w < 0.75: return 0, 0
    return None

# ------------------------------------------------------------------ duże odłamki (sprite'y z obrysem)
def _mini_finish(s, n_w, n_h):
    a = s.a.astype(np.uint8); out = cv2.dilate(a, K4) > 0
    res = np.zeros((n_h, n_w, 4), np.uint8)
    res[out] = VOID + (255,); res[s.a, :3] = s.rgb[s.a]; res[s.a, 3] = 255
    return _grade(np.repeat(np.repeat(res, PX, 0), PX, 1), soften=0.5)

@lru_cache(maxsize=None)
def _chunk(kind, rot):
    """kind: 0 kostka, 1 ząb, 2 odprysk czaszki, 3 mały odprysk; rot: 0..3."""
    if kind == 0:
        n = 15; c = n / 2.0; s = Sym(n, n, seed=3); a = math.radians(rot * 45.0); ux, uy = math.cos(a), math.sin(a); vx, vy = -uy, ux; L = 4.3
        m = s.chain([(c - ux * L, c - uy * L, 0.95), (c + ux * L, c + uy * L, 0.95)])
        for sg in (-1, 1):
            for t in (-1, 1): m |= s.ellipse(c + sg * ux * (L + 0.3) + t * vx * 1.15, c + sg * uy * (L + 0.3) + t * vy * 1.15, 1.35)
        s.part(m, BONE, R=1.6, bulge=0.9, bias=0.1)
        return _mini_finish(s, n, n)
    if kind == 1:
        n = 11; s = Sym(n, n, seed=4)
        m = s.poly([(3.2, 2), (7.8, 2), (7.8, 5.2), (6.9, 9), (5.5, 6.2), (4.1, 9), (3.2, 5.2)])
        m = s.rot(m, rot * 90.0 + 20.0, n / 2.0, n / 2.0)
        s.part(m, BONE, R=2.0, bulge=0.8, bias=0.28)
        return _mini_finish(s, n, n)
    n = 13 if kind == 2 else 9; s = Sym(n, n, seed=6 + kind)
    if kind == 2: m = s.poly([(2.5, 4), (6, 2.2), (10.5, 3.5), (9.2, 7.5), (10, 10.2), (5.5, 9.4), (3.2, 8)])
    else: m = s.poly([(2.2, 3.2), (6.2, 2.2), (6.8, 5.5), (4.2, 6.9)])
    m = s.rot(m, rot * 90.0, n / 2.0, n / 2.0)
    s.part(m, BONE, R=2.4, bulge=0.7, noise=0.1, nscale=3)
    return _mini_finish(s, n, n)

def _put(img, spr, X, Y, alpha=1.0):
    h, w = spr.shape[:2]; C.blit_rgba(img, spr, (int(X - w / 2.0)) // PX * PX, (int(Y - h / 2.0)) // PX * PX, alpha)

# ------------------------------------------------------------------ pod symbolem
def win_under(img, rects, tau, dur, big):
    for k, rect in enumerate(rects):
        p = min(max(tau / dur - STAG * k, 0.0), 0.9999)
        x, y, w, h = rect; seed = (x * 7 + y * 13 + 3) % 100000
        if p < A_:                                           # płytka gaśnie przed ciosem, pierwsze rysy
            u = p / A_
            _tint(img, rect, DEEP, 0.34 * (0.5 if u < 0.5 else 1.0))
            if u > 0.45: _draw_cracks(img, rect, 0.16 if u < 0.75 else 0.26, 0.5, 1.0, seed, big)
        elif p < H_:                                         # cios: biała płytka, pęknięcia świecą od środka
            v = (p - A_) / (H_ - A_)
            fl = 0.85 if v < 0.16 else (0.5 if v < 0.34 else (0.24 if v < 0.6 else 0.12))
            if big and 0.34 <= v < 0.46: fl = 0.7           # drugi błysk przy wielkiej wygranej
            _tint(img, rect, WHITE if v < 0.34 else BONE[4], fl)
            _draw_cracks(img, rect, min(1.0, 0.3 + v * 1.6), 1.0 if v < 0.55 else 0.7, 1.0, seed, big)
        elif p < D_:                                         # śmiech: płytka pulsuje blado w rytm kłapnięć
            n = _n_clacks(dur); q = (p - H_) / (D_ - H_) * n; j = int(q); fr = q - j
            _tint(img, rect, BONE[3], 0.15 if fr < 0.22 else (0.09 if fr < 0.5 else 0.05))
            cool = (p - H_) / (D_ - H_)
            heat = 0.6 if cool < 0.12 else (0.4 if cool < 0.25 else (0.2 if cool < 0.4 else 0.0))
            if fr < 0.16 and j % 2 == 0: heat = max(heat, 0.45)       # co drugie kłapnięcie szczeliny znów jaśnieją
            _draw_cracks(img, rect, 1.0, heat, 1.0, seed, big)
        else:                                                # wygaszenie: szczeliny zarastają
            w_ = (p - D_) / (1 - D_)
            al = 1.0 if w_ < 0.2 else (0.7 if w_ < 0.45 else (0.42 if w_ < 0.7 else 0.2))
            _draw_cracks(img, rect, 1.0, 0.0, al, seed, big)
        bs = _bones_state(p, dur, big)
        if bs is not None:
            spr = _bones(*bs); sh, sw = spr.shape[:2]
            C.blit_rgba(img, spr, x + w / 2.0 - sw / 2.0, y + h / 2.0 - sh / 2.0 + 6)

# ------------------------------------------------------------------ nad symbolami
def _centers(rects): return [(x + w / 2.0, y + h / 2.0) for x, y, w, h in rects]

@lru_cache(maxsize=None)
def _link_path(key, big):
    """Pęknięcie przez całą linię: lista (X, Y, order 0..1, gałąź?) w px panelu, kolejność = kierunek biegu."""
    cs = [(key[i], key[i + 1]) for i in range(0, len(key), 2)]
    rs = np.random.RandomState(int(abs(key[0] * 3 + key[1] * 5 + key[-1])) % 99991)
    d0 = np.array(cs[1]) - np.array(cs[0]); d0 = d0 / (np.hypot(*d0) + 1e-6)
    d1 = np.array(cs[-1]) - np.array(cs[-2]); d1 = d1 / (np.hypot(*d1) + 1e-6)
    ext = 96 if big else 78
    pts = [tuple(np.array(cs[0]) - d0 * ext)] + cs + [tuple(np.array(cs[-1]) + d1 * ext)]
    out = []; seen = set(); off = 0.0; total = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:])); done = 0.0
    for a, b in zip(pts, pts[1:]):
        L = math.hypot(b[0] - a[0], b[1] - a[1]); ux, uy = (b[0] - a[0]) / L, (b[1] - a[1]) / L; nx, ny = -uy, ux
        steps = int(L / PX)
        for i in range(steps):
            if i % 3 == 0: off = max(-9.0, min(9.0, off + rs.choice([-PX, 0, PX])))
            X = a[0] + ux * i * PX + nx * off; Y = a[1] + uy * i * PX + ny * off
            o = (done + i * PX) / total
            key2 = (int(X) // PX, int(Y) // PX)
            if key2 not in seen: seen.add(key2); out.append((X, Y, o, 0))
            if rs.rand() < (0.11 if big else 0.07):                       # drzazgi w bok
                sg = rs.choice([-1, 1]); bl = rs.randint(2, 6 if big else 5)
                for j in range(1, bl + 1):
                    bx = X + nx * sg * j * PX + ux * j * PX * 0.6; by = Y + ny * sg * j * PX + uy * j * PX * 0.6
                    k2 = (int(bx) // PX, int(by) // PX)
                    if k2 not in seen: seen.add(k2); out.append((bx, by, o + j * 0.004, 1))
        done += L
    return out

@lru_cache(maxsize=None)
def _ring_pts(r):
    n = max(12, int(2 * math.pi * r / PX)); pts = set()
    for i in range(n):
        a = 2 * math.pi * i / n; pts.add((int(round(math.cos(a) * r / PX)), int(round(math.sin(a) * r / PX))))
    return tuple(pts)

SHAPES = {  # bloki (dx, dy, ton 0=jasny 1=średni 2=cień)
    0: ((0, 0, 0), (1, 0, 1), (0, 1, 1), (1, 1, 2)),                                # grudka
    1: ((0, 0, 0), (0, 1, 0), (1, 1, 1), (1, 2, 2)),                                # odprysk
    2: ((0, 0, 0), (1, 0, 0), (2, 0, 1), (1, 1, 1), (2, 1, 2)),                     # płytka kości
    3: ((0, 0, 0), (1, 0, 1)),                                                      # okruch
    4: ((0, 0, 0), (1, 0, 1), (0, 1, 0), (1, 1, 1), (0, 2, 1), (1, 2, 2), (0, 3, 2)),   # ząb z korzeniem
    5: ((0, 0, 0), (1, 1, 0), (2, 2, 1), (3, 3, 1), (0, 1, 1), (1, 0, 0), (3, 4, 2), (4, 3, 2)),   # kostka z główkami
    6: ((0, 2, 0), (1, 1, 0), (2, 0, 1), (1, 2, 2)),                                # drzazga
}
TONES = (BONE[4], BONE[3], BONE[1])
def _shard(img, x, y, shape, fade):
    for dx, dy, tn in SHAPES[shape]:
        col = TONES[tn] if fade < 0.5 else (TONES[min(tn + 1, 2)] if fade < 0.8 else BONE[0])
        _blk(img, x + dx * PX, y + dy * PX, PX, PX, col)
        if fade >= 0.8: break

def win_over(img, rects, tau, dur, big):
    cs = _centers(rects); G = 980.0
    pg = min(max(tau / dur, 0.0), 0.9999)
    # --- pęknięcie łączące pola (biegnie od pierwszego do ostatniego, pod czaszkami niewidoczne) ---
    path = _link_path(tuple(v for c in cs for v in c), big) if (LINE_FX and len(cs) > 1) else []
    if path and pg >= A_ * 0.55:
        run = min(1.0, (pg - A_ * 0.55) / (H_ - A_ * 0.55) * 1.15)          # czoło pęknięcia
        if pg < H_: mode = "run"
        elif pg < D_: mode = "dev"
        else: mode = "fade"
        n = _n_clacks(dur); q = (pg - H_) / (D_ - H_) * n if mode == "dev" else 0.0
        pulse = (q * 0.5) % 1.0
        wf = (pg - D_) / (1 - D_) if mode == "fade" else 0.0
        al = 1.0 if mode != "fade" else (1.0 if wf < 0.2 else (0.7 if wf < 0.45 else (0.42 if wf < 0.7 else 0.2)))
        skip2 = 51.0 ** 2
        for X, Y, o, br in path:
            if o > run: continue
            if any((X - cx) ** 2 + ((Y - cy) * 0.86) ** 2 < skip2 for cx, cy in cs): continue
            if mode == "run":
                d = run - o; col = WHITE if d < 0.10 else (BONE[4] if d < 0.22 else BONE[2])
            elif mode == "dev":
                d = (pulse - o) % 1.0
                col = WHITE if d < 0.035 else (BONE[4] if d < 0.07 else (BONE[1] if d < 0.11 else DEEP))
                if big:
                    d2 = (pulse + 0.5 - o) % 1.0
                    if d2 < 0.035: col = WHITE
                    elif d2 < 0.07 and col == DEEP: col = BONE[4]
            else: col = DEEP
            _blk(img, X, Y, PX, PX if br else 2 * PX, col, al)
    if LINE_FX and big and A_ <= pg < H_:                                            # widmo wielkiej czaszki nad całą linią (2 mignięcia)
        v = (pg - A_) / (H_ - A_)
        al = 0.50 if v < 0.22 else (0.0 if v < 0.36 else (0.28 if v < 0.55 else 0.0))
        if al > 0:
            g = _frame(8, 0, 3, 9); mx = sum(c[0] for c in cs) / len(cs); my = sum(c[1] for c in cs) / len(cs)
            C.blit_rgba(img, g, mx - g.shape[1] / 2.0, my - g.shape[0] / 2.0 - 20, al)
    for k, (cx, cy) in enumerate(cs):
        p = min(max(tau / dur - STAG * k, 0.0), 0.9999)
        sd = int(cx) * 31 + int(cy) * 17
        # --- promienie i pierścień uderzenia ---
        if A_ <= p < H_ + 0.06:
            v = (p - A_) / (H_ - A_)
            if v < 0.62:                                                   # 8 kresek wokół czaszki, schodkowo na zewnątrz
                st = int(v / 0.62 * 3); r0 = 70 + st * 15; ln = (4, 3, 2)[st]
                for i in range(8 if not big else 12):
                    a = i * 2 * math.pi / (8 if not big else 12) + 0.39
                    sz = 2 * PX if st == 0 else PX
                    for j in range(ln):
                        _blk(img, cx + math.cos(a) * (r0 + j * sz) - sz / 2, cy + math.sin(a) * (r0 + j * sz) * 0.95 - sz / 2, sz, sz, WHITE if st == 0 else BONE[4 - st])
            for ri, dl in enumerate((0.0, 0.32) if big else (0.0,)):
                vv = v - dl
                if 0 <= vv < 1.0:
                    st = int(vv * 5); r = 40 + st * 20 + ri * 6
                    col = (WHITE, BONE[4], BONE[3], BONE[2], BONE[1])[st]
                    thick = 2 if st < 2 else 1; nseg = 14
                    for bx, by in _ring_pts(r):
                        ang = math.atan2(by, bx); seg = int((ang + math.pi) / (2 * math.pi) * nseg + ri * 0.5) % nseg
                        gap = ((ang + math.pi) / (2 * math.pi) * nseg + ri * 0.5) % 1.0
                        if gap > (0.78 - st * 0.11) or _rnd(sd, ri, seg, 5) < st * 0.12: continue      # łuki rwą się i nikną
                        for tt in range(thick):
                            rr = 1.0 + tt * PX / float(r)
                            _blk(img, cx + bx * PX * rr, cy + by * PX * rr * 0.95, PX, PX, col)
        # --- odłamki kości z uderzenia: duże kawałki (kostki, zęby, odpryski) + okruchy ---
        tn = (p - (A_ + 0.012)) * 2.0                                      # „sekundy” znormalizowane do pokazu 2 s
        if tn >= 0:
            nch = 13 if big else 8
            for i in range(nch):
                life = 0.62 + _rnd(sd, i, 11) * 0.42
                if tn > life: continue
                a = (i + _rnd(sd, i, 12) * 0.8) * 2 * math.pi / nch + 0.3
                sp = (230 + _rnd(sd, i, 13) * 260) * (1.22 if big else 1.0)
                vx = math.cos(a) * sp; vy = math.sin(a) * sp * 0.85 - 190
                X = cx + math.cos(a) * 54 + vx * tn; Y = cy + math.sin(a) * 50 + vy * tn + 0.5 * G * tn * tn
                kind = (0, 2, 1, 0, 3, 1, 2, 0)[i % 8]
                spin = int(tn * (10 + _rnd(sd, i, 14) * 8)) + i
                fd = tn / life
                _put(img, _chunk(kind, spin % 4), X, Y, 1.0 if fd < 0.78 else 0.55)
            nsh = 18 if big else 10
            for i in range(nsh):
                life = 0.4 + _rnd(sd, i, 1) * 0.4
                if tn > life: continue
                a = _rnd(sd, i, 2) * 2 * math.pi; sp = (160 + _rnd(sd, i, 3) * 330) * (1.2 if big else 1.0)
                vx = math.cos(a) * sp; vy = math.sin(a) * sp * 0.9 - 120
                r0 = 30 + _rnd(sd, i, 6) * 16
                X = cx + math.cos(a) * r0 + vx * tn; Y = cy + math.sin(a) * r0 + vy * tn + 0.5 * G * tn * tn
                _shard(img, X, Y, (0, 3, 6, 3, 1)[i % 5], tn / life)
        # --- kreski kłapnięcia po bokach szczęki ---
        if H_ <= p < D_:
            n = _n_clacks(dur); q = (p - H_) / (D_ - H_) * n; fr = q - int(q)
            if fr < 0.30:
                st = 0 if fr < 0.15 else 1
                for sg in (-1, 1):
                    for i, (ox, oy) in enumerate(((50, 22), (56, 34), (50, 46))):
                        ox2 = ox + st * 6
                        for j in range(3 - st):
                            _blk(img, cx + sg * (ox2 + j * PX) - 1, cy + oy + (i - 1) * j * 2, PX, PX, WHITE if st == 0 else BONE[3])
        # --- zęby i odpryski wypadające przy każdym kłapnięciu ---
        if H_ <= p < D_ + 0.14:
            n = _n_clacks(dur); span = (D_ - H_) / n
            for j in range(n):
                tj = (p - (H_ + j * span)) * 2.0
                if tj < 0 or tj > 0.56: continue
                for i in range(3 if big else 2):
                    sg = -1 if (i + j) % 2 == 0 else 1
                    vx = sg * (70 + _rnd(sd, j, i, 7) * 150); vy = -(150 + _rnd(sd, j, i, 8) * 170)
                    X = cx + sg * (8 + i * 6) + vx * tj; Y = cy + 30 + vy * tj + 0.5 * G * tj * tj
                    if i == 0: _put(img, _chunk(1, (j + int(tj * 12)) % 4), X, Y, 1.0 if tj < 0.44 else 0.55)
                    else: _shard(img, X, Y, (3, 0, 6)[(i + j) % 3], tj / 0.56)
    return img

if __name__ == "__main__":
    b = base(); print("base", b.shape[1], "x", b.shape[0])
    Image.fromarray(b, "RGBA").save(os.path.join(SYMDIR, "final", "skull.png"))
    Image.fromarray(b, "RGBA").resize((b.shape[1] * 4, b.shape[0] * 4), Image.NEAREST).save(os.path.join(HERE, "base_x4.png"))
    # arkusz klatek symbolu
    st = [(0, 0, 0), (0, -6, 1), (7, 4, 3), (5, 7, 2), (1, 7, 2), (5, -7, 3), (1, -7, 2), (2, 3, 2), (1, 0, 1)]
    fr = [_frame(*s) for s in st]; h = max(f.shape[0] for f in fr); w = sum(f.shape[1] + 8 for f in fr)
    sheet = np.zeros((h + 16, w + 8, 3), np.uint8); sheet[:] = (58, 52, 62); xx = 8
    for f in fr:
        C.blit_rgba(sheet, f, xx, 8); xx += f.shape[1] + 8
    Image.fromarray(sheet).resize((sheet.shape[1] * 2, sheet.shape[0] * 2), Image.NEAREST).save(os.path.join(HERE, "frames.png"))
