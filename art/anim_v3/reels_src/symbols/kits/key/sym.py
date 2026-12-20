"""Zestaw symbolu KLUCZ: zimny błękit stali. Wygrana: klucz wbija się w zamek, obraca, łańcuch pęka, snop zimnego światła.
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(img, rects, tau, dur, big), win_over(...).
Wszystko deterministyczne w funkcji tau (stałe ziarna, czas kwantowany tam, gdzie coś migocze)."""
import sys, os, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); MOCK = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
for p in (HERE, MOCK):
    if p not in sys.path: sys.path.insert(0, p)
import common as C
import keyart

ID = "key"
COLOR = C.SYM_COLOR[ID]                      # (84, 150, 232)
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True
WHITE = (244, 251, 255); PALE = (206, 234, 255); LIGHT = (140, 196, 250)
MID = (62, 112, 176); DARK = (34, 62, 112); DEEP = (16, 28, 52); VOID = (27, 26, 29)
PX = 3
CW, CH = 175, 194                            # płótno sprite'a wygranej (środek = środek okna)
SLIT_DY = 57                                 # szczelina zamka: tyle px pod środkiem okna
HOVER = -18; SUNK = 21                       # przesunięcie klucza: zawis nad zamkiem / wbity
REST_ANG = 40.0
# fazy (ułamek dur)
T_A = 0.13; STAG = 0.025; SLAM = 0.035; TURN = 0.08; BREAK = 0.30; POP = 0.06; T_OUT = 0.80
G = 1500.0                                   # grawitacja cząstek, px/s^2

def q(v): return int(round(v / PX)) * PX
def lerp(a, b, t): return a + (b - a) * t

# ------------------------------------------------------------------ klatki klucza
_FR = {}
def _frame(ang, phi_deg, hot=0):
    ang = int(round(ang / 5.0)) * 5; phi_deg = int(round(phi_deg / 15.0)) * 15 % 360
    key = (ang, phi_deg, hot)
    if key not in _FR:
        a = keyart.anchored(float(ang), math.radians(phi_deg), bias=0.30 * hot, size=(CW, CH))
        if hot:                                           # rozgrzany: jaśniejszy, lekko wybielony
            f = a[..., :3].astype(np.float32); f = f + (np.array(PALE, np.float32) - f) * (0.30 * hot)
            a = a.copy(); a[..., :3] = np.clip(f, 0, 255).astype(np.uint8)
        _FR[key] = a
    return _FR[key]

_OUT = {}
def _outline(key_frame_id, fr):
    """Twardy obrys 3 px wokół sprite'a (maska bool) – 'naładowany' klucz."""
    if key_frame_id not in _OUT:
        import cv2
        a = (fr[..., 3] > 120).astype(np.uint8)
        d = cv2.dilate(a, np.ones((2 * PX + 1, 2 * PX + 1), np.uint8))
        _OUT[key_frame_id] = (d > 0) & (a == 0)
    return _OUT[key_frame_id]

_BASE = None
def base():
    global _BASE
    if _BASE is None: _BASE = keyart.trim(_frame(REST_ANG, 0)).copy()
    return _BASE

def _gem_xy(ang, dy=0.0):
    """Środek kamienia w uchu względem środka okna (px)."""
    x, y = keyart._rotpt(24.0, 11.2, ang, 24.0, 25.0)
    return (x - 24.0) * PX, (y - 25.0) * PX + dy

def idle(t, cell):
    """Rzadki błysk kamienia w uchu (co ok. 5 s, każde pole w innej chwili)."""
    ph = (t + cell * 0.73) % 5.2
    if ph > 0.16: return None
    b = base().copy(); h, w = b.shape[:2]
    gx, gy = _gem_xy(REST_ANG); cx = int(w / 2 + gx); cy = int(h / 2 + gy) - 1
    arm = 2 if 0.04 < ph < 0.12 else 1
    for d in range(-arm, arm + 1):
        for (xx, yy) in ((cx + d * PX, cy), (cx, cy + d * PX)):
            if 0 <= xx < w - PX and 0 <= yy < h - PX: b[yy:yy + PX, xx:xx + PX] = WHITE + (255,)
    return b

# ------------------------------------------------------------------ stan klucza w czasie
def _times(k):
    ts = T_A + STAG * k; te = ts + SLAM; tc = te + TURN
    return ts, te, tc

def _state(u, k, big):
    """-> dict(ang, phi, dy, clip, hot, glow)."""
    ts, te, tc = _times(k)
    st = dict(ang=0.0, phi=0.0, dy=0.0, clip=False, hot=0, glow=False)
    if u < ts:                                           # zapowiedź: prostuje się i unosi nad zamek
        a = u / ts
        st["ang"] = REST_ANG * (1 - C.ease_in_out(min(a / 0.75, 1.0)))
        st["dy"] = HOVER * C.ease_out_cubic(min(a / 0.8, 1.0)) - (6 if a > 0.85 else 0)   # zamach w górę tuż przed ciosem
    elif u < te:                                         # cios w zamek
        p = (u - ts) / SLAM
        st["dy"] = lerp(HOVER - 6, SUNK, p * p); st["clip"] = True
    elif u < tc:                                         # obrót w zamku
        p = (u - te) / TURN
        st["phi"] = 180.0 * C.ease_in_out(p); st["dy"] = SUNK + (3 if p < 0.15 else 0); st["clip"] = True
        st["hot"] = 1 if p < 0.2 else 0
    elif u < BREAK:                                      # zatrzaśnięty, czeka na resztę
        st["phi"] = 180.0; st["dy"] = SUNK + (3 if u - tc < 0.012 else 0); st["clip"] = True
        st["hot"] = 1 if u - tc < 0.02 else 0
    elif u < T_OUT:                                      # zamek puszcza: klucz wyskakuje i wiruje w snopie światła
        p = (u - BREAK) / (T_OUT - BREAK)
        turns = 2.5 if big else 1.5
        st["phi"] = 180.0 + 360.0 * turns * C.ease_out_cubic(p)
        if u < BREAK + POP:
            st["dy"] = lerp(SUNK, HOVER - 9, C.ease_out_cubic((u - BREAK) / POP)); st["clip"] = True
        else:
            st["dy"] = HOVER + 5 * math.sin((u - BREAK - POP) * 2 * math.pi * 3.0 + k * 1.3) - 9 * max(0.0, 1 - (u - BREAK - POP) / 0.05)
        st["hot"] = 1 if u < BREAK + 0.05 else 0
        st["glow"] = True
    else:                                                # wygaszenie: wraca na swoje miejsce
        p = (u - T_OUT) / (1 - T_OUT)
        e = C.ease_in_out(min(p / 0.8, 1.0))
        st["ang"] = REST_ANG * e; st["dy"] = HOVER * (1 - e)
        st["glow"] = p < 0.25
    return st

def win_sprite(tau, dur, k, big):
    u = C.clamp(tau / dur, 0.0, 0.9999)
    st = _state(u, k, big)
    fr = _frame(st["ang"], st["phi"], st["hot"])
    cv = np.zeros((CH, CW, 4), np.uint8)
    ox, oy = _rest_off(); f = st["ang"] / REST_ANG       # w pozie spoczynkowej sprite pokrywa się z base()
    dy = q(st["dy"]) + int(round(oy * f)); dx = int(round(ox * f))
    if st["glow"]:                                       # twardy obrys w barwie przewodniej, pulsuje schodkowo
        m = _outline((int(round(st["ang"] / 5.0)) * 5, int(round(st["phi"] / 15.0)) * 15 % 360), fr)
        col = PALE if int(tau / 0.07) % 2 == 0 else LIGHT
        g = np.zeros((CH, CW, 4), np.uint8); g[m] = col + (255,)
        _shift_into(cv, g, dy, dx)
    _shift_over(cv, fr, dy, dx)
    if st["clip"]: cv[CH // 2 + SLIT_DY - 3:, :, 3] = 0   # część pod szczeliną siedzi w zamku
    return cv

def _shift_into(dst, src, dy, dx=0):
    H, W = dst.shape[:2]
    ys0, ys1 = max(0, -dy), min(H, H - dy); xs0, xs1 = max(0, -dx), min(W, W - dx)
    if ys1 <= ys0 or xs1 <= xs0: return
    dst[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = src[ys0:ys1, xs0:xs1]

def _shift_over(dst, src, dy, dx=0):
    """src nad dst, alfa prosta (nie premultiplikowana)."""
    tmp = np.zeros_like(dst); _shift_into(tmp, src, dy, dx)
    if not dst[..., 3].any(): dst[:] = tmp; return
    at = tmp[..., 3:4].astype(np.float32) / 255.0; ad = dst[..., 3:4].astype(np.float32) / 255.0
    ao = at + ad * (1 - at); safe = np.maximum(ao, 1e-4)
    dst[..., :3] = ((tmp[..., :3] * at + dst[..., :3] * ad * (1 - at)) / safe + 0.5).astype(np.uint8)
    dst[..., 3] = (ao[..., 0] * 255 + 0.5).astype(np.uint8)

_REST_OFF = None
def _rest_off():
    """Przesunięcie, które w pozie spoczynkowej ustawia środek obrysu klucza w środku okna (tak rysuje go warstwa bębnów)."""
    global _REST_OFF
    if _REST_OFF is None:
        fr = _frame(REST_ANG, 0); ys, xs = np.where(fr[..., 3] > 0)
        _REST_OFF = (int(round(CW / 2.0 - (xs.min() + xs.max() + 1) / 2.0)), int(round(CH / 2.0 - (ys.min() + ys.max() + 1) / 2.0)))
    return _REST_OFF

# ------------------------------------------------------------------ prymitywy pikselowe
def fill(img, x, y, w, h, col, a=1.0, clip=None):
    x, y, w, h = int(x), int(y), int(w), int(h)
    x0, y0, x1, y1 = x, y, x + w, y + h
    cx0, cy0, cx1, cy1 = clip if clip else (0, 0, img.shape[1], img.shape[0])
    x0 = max(x0, cx0, 0); y0 = max(y0, cy0, 0); x1 = min(x1, cx1, img.shape[1]); y1 = min(y1, cy1, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else:
        r = img[y0:y1, x0:x1].astype(np.float32)
        img[y0:y1, x0:x1] = (r + (np.array(col, np.float32) - r) * a + 0.5).astype(np.uint8)

def add(img, x, y, w, h, col, a, clip=None):
    """Światło: dodawanie koloru (rozjaśnia, nie zakrywa)."""
    x, y, w, h = int(x), int(y), int(w), int(h)
    cx0, cy0, cx1, cy1 = clip if clip else (0, 0, img.shape[1], img.shape[0])
    x0 = max(x, cx0, 0); y0 = max(y, cy0, 0); x1 = min(x + w, cx1, img.shape[1]); y1 = min(y + h, cy1, img.shape[0])
    if x1 <= x0 or y1 <= y0 or a <= 0: return
    r = img[y0:y1, x0:x1].astype(np.float32) + np.array(col, np.float32) * a
    img[y0:y1, x0:x1] = np.clip(r, 0, 255).astype(np.uint8)

def ring(img, x, y, w, h, t, col, a=1.0):
    fill(img, x, y, w, t, col, a); fill(img, x, y + h - t, w, t, col, a)
    fill(img, x, y + t, t, h - 2 * t, col, a); fill(img, x + w - t, y + t, t, h - 2 * t, col, a)

def plus(img, x, y, arm, col):
    x, y = q(x), q(y)
    fill(img, x - arm * PX, y, (2 * arm + 1) * PX, PX, col); fill(img, x, y - arm * PX, PX, (2 * arm + 1) * PX, col)

AGE_COLS = [WHITE, PALE, LIGHT, COLOR, MID, DARK]
def sparks(img, x0, y0, t, seed, n, speed, life=0.34, up=0.6, spread=math.pi, g=G, big_px=True):
    """Iskry balistyczne z punktu (x0,y0); t = sekundy od zdarzenia."""
    if t < 0 or t > life * 1.25: return
    rs = np.random.RandomState(seed)
    ang = -math.pi / 2 + (rs.rand(n) - 0.5) * spread
    sp = speed * (0.35 + 0.65 * rs.rand(n)); lf = life * (0.55 + 0.7 * rs.rand(n))
    vx = np.cos(ang) * sp; vy = np.sin(ang) * sp * (0.6 + up)
    for i in range(n):
        if t > lf[i]: continue
        a = t / lf[i]
        x = x0 + vx[i] * t; y = y0 + vy[i] * t + 0.5 * g * t * t
        col = AGE_COLS[min(int(a * len(AGE_COLS)), len(AGE_COLS) - 1)]
        s = 2 * PX if (big_px and a < 0.4 and i % 2 == 0) else PX
        fill(img, q(x), q(y), s, s, col)
        if a < 0.5:                                       # krótki ogon
            fill(img, q(x - vx[i] * 0.012), q(y - (vy[i] + g * t) * 0.012), PX, PX, AGE_COLS[min(int(a * 6) + 2, 5)])

# ------------------------------------------------------------------ geometria pokazu
def _centers(rects): return [(x + w / 2.0, y + h / 2.0) for (x, y, w, h) in rects]
def _slit(r):
    x, y, w, h = r
    return q(x + w / 2.0), q(y + h / 2.0 + SLIT_DY)

CHAIN_DY = -21                                # łańcuch biegnie przez płytki: za szyjką klucza, a po wbiciu przez jego ucho
def _chain_pts(rects, sag):
    """Ogniwa łańcucha: lista (x, y, typ) wzdłuż linii przez trzy pola, przedłużona do ramy okna bębnów."""
    cs = [(cx, cy + CHAIN_DY) for cx, cy in _centers(rects)]
    d0 = (cs[1][0] - cs[0][0], cs[1][1] - cs[0][1]); d1 = (cs[2][0] - cs[1][0], cs[2][1] - cs[1][1])
    gx, gy, gw, gh = C.GRID_RECT
    def ext(p, d, sgn):
        L = math.hypot(*d) or 1.0; ux, uy = d[0] / L * sgn, d[1] / L * sgn
        best = 0.0
        for s in range(0, 140, 3):
            x, y = p[0] + ux * s, p[1] + uy * s
            if not (gx + 9 <= x <= gx + gw - 9 and gy + 9 <= y <= gy + gh - 9): break
            best = s
        return (p[0] + ux * best, p[1] + uy * best)
    anchors = [ext(cs[0], d0, -1), cs[0], cs[1], cs[2], ext(cs[2], d1, 1)]
    pts = []; idx = 0; STEP = 18.0
    for i in range(4):
        a, b = anchors[i], anchors[i + 1]
        L = math.hypot(b[0] - a[0], b[1] - a[1]); n = max(1, int(round(L / STEP)))
        for j in range(n):
            f = j / n
            x = lerp(a[0], b[0], f); y = lerp(a[1], b[1], f) + sag * 4 * f * (1 - f)
            pts.append((x, y, idx % 2)); idx += 1
    pts.append((anchors[-1][0], anchors[-1][1], idx % 2))
    return pts

def _link(img, x, y, typ, hot=False, small=False):
    """Jedno ogniwo: 0 = widziane na płasko (oczko 24x18), 1 = z boku (pręt 15x12)."""
    x, y = q(x), q(y)
    hi, mid, lo = (WHITE, PALE, LIGHT) if hot else (LIGHT, MID, DARK)
    if small:
        fill(img, x - 6, y - 3, 12, 9, VOID); fill(img, x - 3, y, 6, 3, mid); fill(img, x - 3, y, 3, 3, hi); return
    if typ == 0:
        fill(img, x - 12, y - 9, 24, 18, VOID)
        fill(img, x - 9, y - 6, 18, 12, mid); fill(img, x - 9, y - 6, 18, 3, hi); fill(img, x - 9, y + 3, 18, 3, lo)
        fill(img, x - 6, y - 3, 12, 6, VOID if not hot else DARK)
        fill(img, x - 9, y - 6, 3, 3, PALE if not hot else WHITE)
    else:
        fill(img, x - 9, y - 6, 18, 12, VOID)
        fill(img, x - 6, y - 3, 12, 6, mid); fill(img, x - 6, y - 3, 12, 3, hi)

# ------------------------------------------------------------------ pod symbolem
def _beam(img, cx, y_from, y_to, w0, grow, amp, tick, clip=None, seed=0, tsec=0.0):
    """Snop zimnego światła w górę od y_from do y_to: schodkowy trapez, jasny rdzeń, pionowe smugi i drobiny lecące w górę."""
    if amp <= 0: return
    fl = (1.0, 0.80, 0.94, 0.72)[tick % 4]
    H = max(y_from - y_to, 1)
    y = y_from
    while y > y_to:
        d = (y_from - y); w = q(w0 + grow * d); fade = 1.0 - 0.65 * min(d / 320.0, 1.0)
        add(img, cx - w // 2, y - 6, w, 6, COLOR, 0.26 * amp * fl * fade, clip)
        wc = q(max(w * 0.36, 6)); add(img, cx - wc // 2, y - 6, wc, 6, PALE, 0.38 * amp * fl * fade, clip)
        y -= 6
    rs = np.random.RandomState(500 + seed)
    for i in range(5):                                    # pionowe smugi o różnej wysokości, migoczą schodkowo
        off = (rs.rand() - 0.5) * 0.8; hh = (0.45 + 0.55 * rs.rand()) * H; on = (tick + i * 3 + seed) % 5 != 0
        if not on: continue
        y = y_from
        while y > y_from - hh:
            d = y_from - y; w = w0 + grow * d
            add(img, q(cx + off * w * 0.5), y - 6, PX, 6, WHITE, 0.22 * amp * (1 - d / hh), clip)
            y -= 6
    for i in range(7):                                    # drobiny światła unoszone snopem
        sp = 260 + 240 * rs.rand(); ph = rs.rand(); off = (rs.rand() - 0.5) * 0.9
        d = ((tsec * sp / 300.0 + ph) % 1.0) * H
        w = w0 + grow * d
        x = q(cx + off * w * 0.5); yy = q(y_from - d)
        if clip is None or (clip[0] <= x < clip[2] - PX and clip[1] <= yy < clip[3] - PX):
            if yy > y_to: fill(img, x, yy, PX, PX if d / H > 0.6 else 2 * PX, WHITE if d / H < 0.5 else PALE, min(1.0, amp))

def _beam_amp(u):
    if u < BREAK: return 0.0
    if u < BREAK + 0.04: return 1.35
    if u < 0.70: return 1.0
    if u < 0.86: return 1.0 - (u - 0.70) / 0.16
    return 0.0

def win_under(img, rects, tau, dur, big):
    u = C.clamp(tau / dur, 0.0, 0.9999)
    tick = int(tau / 0.055)
    # łańcuch pod kluczami (klucz wchodzi "przed" łańcuch)
    if LINE_FX and 0.0 <= u < BREAK:
        sag = 14.0 * (1 - C.ease_out_cubic(C.clamp((u - 0.05) / 0.08)))
        pts = _chain_pts(rects, sag)
        n = len(pts)
        rattle = 0
        for k in range(3):
            ts, te, tc = _times(k)
            if te <= u < te + 0.012 or tc <= u < tc + 0.012: rattle = 3
        for i, (x, y, typ) in enumerate(pts):
            appear = 0.005 + 0.075 * (abs(i - n / 2.0) / (n / 2.0))   # zaciąga się od środka ku ramie
            if u < appear: continue
            drop = -9 if u < appear + 0.012 else 0
            jit = rattle * (1 if (i + tick) % 2 else -1)
            _link(img, x, y + drop + jit, typ, hot=(u > BREAK - 0.02))
    for k, r in enumerate(rects):
        x, y, w, h = r; clip = (x, y, x + w, y + h)
        ts, te, tc = _times(k)
        sx, sy = _slit(r)
        # chłodne przyciemnienie płytki, potem rozświetlenie
        if u < BREAK:
            ti = 0.42 * C.ease_out_cubic(C.clamp(u / T_A))
            fill(img, x, y, w, h, DEEP, ti)
            if te <= u < te + 0.016: fill(img, x, y, w, h, LIGHT, 0.45)         # cios
            if tc <= u < tc + 0.014: fill(img, x, y, w, h, LIGHT, 0.30)         # klik
        else:
            ti = 0.42 * (1 - C.ease_in_out(C.clamp((u - 0.62) / 0.36)))
            fill(img, x, y, w, h, DEEP, ti)
            if u < BREAK + 0.035: fill(img, x, y, w, h, PALE, 0.78 - 14.0 * (u - BREAK))
        # rygle po bokach płytki: wysunięte, odskakują przy kliku
        if 0.03 <= u < tc + 0.03:
            ext = 24 if u < tc else (12 if u < tc + 0.012 else (3 if u < tc + 0.03 else 0))
            if u < 0.05: ext = 12
            by = q(y + h / 2.0 + 3)
            for side in (0, 1):
                if ext <= 0: break
                bx = x if side == 0 else x + w - ext
                fill(img, bx, by - 3, ext, 24, VOID, clip=clip)
                ix = bx if side == 0 else bx + 3
                fill(img, ix, by, ext - 3, 18, MID, clip=clip)
                fill(img, ix, by, ext - 3, 3, LIGHT, clip=clip); fill(img, ix, by + 15, ext - 3, 3, DARK, clip=clip)
                hx = bx + ext - 9 if side == 0 else bx + 3                      # łeb rygla
                fill(img, hx, by + 3, 6, 12, PALE if u >= tc else LIGHT, clip=clip)
        # snop światła wewnątrz płytki (pod kluczem)
        ba = _beam_amp(u) * (1.25 if big else 1.0)
        if ba > 0: _beam(img, sx, sy - 3, y, 24, 0.30, ba, tick + k, clip, seed=k, tsec=tau)
        # okucie zamka ze szczeliną
        if 0.03 <= u < 0.90:
            pop = 1.0 if u > 0.055 else 0.6
            opening = 0 if u < BREAK else q(12 * C.ease_out_back(C.clamp((u - BREAK) / 0.05)))
            if u > 0.82: opening = q(12 * (1 - C.clamp((u - 0.82) / 0.06)))
            pw, ph = q(54 * pop), 21
            if u > 0.86: ph = 15
            for side in (-1, 1):                          # dwie połówki okucia; po otwarciu rozjeżdżają się na boki
                hx = sx - pw // 2 - opening if side < 0 else sx + opening
                hw = pw // 2
                fill(img, hx - 3 if side < 0 else hx, sy - ph // 2 - 3, hw + 3, ph + 6, VOID, clip=clip)
                fill(img, hx, sy - ph // 2, hw, ph, MID, clip=clip)
                fill(img, hx, sy - ph // 2, hw, 3, LIGHT, clip=clip)
                fill(img, hx, sy + ph // 2 - 3, hw, 3, DARK, clip=clip)
                rvx = hx + 3 if side < 0 else hx + hw - 6                       # nit
                fill(img, rvx, sy - 3, 3, 3, PALE, clip=clip); fill(img, rvx, sy, 3, 3, DEEP, clip=clip)
            # szczelina
            sw = 18 + 2 * opening
            lit = u >= tc
            if not lit:
                fill(img, sx - 9, sy - 6, 18, 12, VOID, clip=clip); fill(img, sx - 6, sy - 3, 12, 6, DEEP, clip=clip)
            else:
                core = WHITE if (u >= BREAK or tick % 2 == 0) else PALE
                fill(img, sx - sw // 2, sy - 6, sw, 12, LIGHT, clip=clip)
                fill(img, sx - sw // 2 + 3, sy - 3, sw - 6, 6, core, clip=clip)

# ------------------------------------------------------------------ nad symbolami
def _arc(img, a, b, seed, jit=12.0, col=WHITE, col2=LIGHT):
    """Łamana 'błyskawica' między a i b z bloków 3 px."""
    rs = np.random.RandomState(seed)
    n = 7
    pts = [a]
    dx, dy = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dy) or 1.0; nx, ny = -dy / L, dx / L
    for i in range(1, n):
        f = i / n; o = (rs.rand() - 0.5) * 2 * jit * (1 - abs(f - 0.5) * 0.8)
        pts.append((a[0] + dx * f + nx * o, a[1] + dy * f + ny * o))
    pts.append(b)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        m = max(1, int(max(abs(x1 - x0), abs(y1 - y0)) / PX))
        for j in range(m + 1):
            x = x0 + (x1 - x0) * j / m; y = y0 + (y1 - y0) * j / m
            fill(img, q(x), q(y) + PX, PX, PX, col2); fill(img, q(x), q(y), PX, PX, col)

DIRS8 = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, 1), (1, -1), (-1, -1)]
def burst(img, x, y, t, life, L, diag=True, col=WHITE, col2=PALE):
    """Pikselowa gwiazda uderzenia: promienie odlatują od środka (t = s od zdarzenia)."""
    if t < 0 or t >= life: return
    a = t / life
    r0 = L * a * 0.75; r1 = L * min(1.0, 0.35 + a * 1.1)
    c = col if a < 0.5 else col2
    for i, (dx, dy) in enumerate(DIRS8):
        if i >= 4 and not diag: break
        k = 0.72 if i >= 4 else 1.0
        r = r0 * k
        while r <= r1 * k:
            fill(img, q(x + dx * r), q(y + dy * r), PX, PX, c)
            r += PX
    if a < 0.35: fill(img, q(x) - PX, q(y) - PX, 3 * PX, 3 * PX, WHITE)

def win_over(img, rects, tau, dur, big):
    u = C.clamp(tau / dur, 0.0, 0.9999)
    tick = int(tau / 0.055)
    cs = _centers(rects)
    mult = 1.6 if big else 1.0
    for k, r in enumerate(rects):
        x, y, w, h = r
        ts, te, tc = _times(k); sx, sy = _slit(r)
        # cios klucza w zamek i klik obrotu
        sparks(img, sx, sy - 6, (u - te) * dur, 100 + k, int(9 * mult), 330, life=0.26, spread=2.2)
        sparks(img, sx, sy - 6, (u - tc) * dur, 200 + k, int(16 * mult), 430, life=0.32, spread=2.9)
        burst(img, sx, sy - 9, (u - te) * dur, 0.07, 30, diag=False)
        burst(img, sx, sy - 9, (u - tc) * dur, 0.09, 42 if not big else 54)
        # po otwarciu: zamek "oddycha" – jasne kreski rozbiegają się od szczeliny po dolnej krawędzi płytki
        if BREAK + 0.03 <= u < 0.74:
            f = ((u - BREAK) * dur / 0.17 + 0.31 * k) % 1.0
            o = q(15 + 48 * f); cc = (WHITE, PALE, LIGHT, COLOR)[min(int(f * 4), 3)]
            cl = (x, y, x + w, y + h)
            fill(img, sx - o - 9, sy - 3, 9, 3, cc, clip=cl); fill(img, sx + o, sy - 3, 9, 3, cc, clip=cl)
        if tc <= u < tc + 0.045:                          # ramka okna mruga przy kliku
            st = int((u - tc) / 0.015); o = (0, 6, 12)[min(st, 2)]
            ring(img, x - o, y - o, w + 2 * o, h + 2 * o, 3, (WHITE, LIGHT, COLOR)[min(st, 2)], (1.0, 0.8, 0.5)[min(st, 2)])
        # snop światła ponad oknem – wychodzi poza ramę
        ba = _beam_amp(u) * (1.25 if big else 1.0)
        if ba > 0:
            reach = (260 if big else 130) * C.ease_out_cubic(C.clamp((u - BREAK) / 0.05))
            d0 = (sy - 3) - y
            _beam(img, sx, y, y - reach, 24 + 0.30 * d0, 0.30, ba * 0.58, tick + k, seed=10 + k, tsec=tau)
        # fala po pęknięciu łańcucha
        for wave in range(2 if big else 1):
            t0 = BREAK + 0.05 * wave
            if t0 <= u < t0 + 0.07:
                st = int((u - t0) / 0.0175); o = (3, 9, 18, 27)[min(st, 3)]
                ring(img, x - o, y - o, w + 2 * o, h + 2 * o, 3 if st else 6, (WHITE, PALE, LIGHT, COLOR)[min(st, 3)], (1.0, 0.85, 0.6, 0.35)[min(st, 3)])
        sparks(img, sx, sy - 6, (u - BREAK) * dur, 300 + k, int(26 * mult), 640, life=0.5, spread=2.6, up=0.9)
        stb = _state(min(BREAK + 0.02, 0.9999), k, big); gxb, gyb = _gem_xy(0.0, SUNK)
        burst(img, cs[k][0] + gxb, cs[k][1] + gyb, (u - BREAK) * dur, 0.13, 110 if big else 78)
    # błysk wzdłuż linii w chwili pęknięcia (najmocniejsza klatka)
    if LINE_FX and BREAK <= u < BREAK + 0.04:
        st = int((u - BREAK) / 0.0134); th = (18, 12, 6)[min(st, 2)]
        pts = _chain_pts(rects, 0.0)
        for (x, y, typ) in pts:
            fill(img, q(x) - 9, q(y) - th // 2, 18, th, (WHITE, PALE, LIGHT)[min(st, 2)], (1.0, 0.9, 0.7)[min(st, 2)])
    # odłamki łańcucha
    tb = (u - BREAK) * dur
    if LINE_FX and 0 <= tb < 0.9:
        pts = _chain_pts(rects, 0.0); rs = np.random.RandomState(77)
        n = len(pts)
        ang = rs.rand(n) * 2 * math.pi; sp = 180 + 420 * rs.rand(n); lf = 0.45 + 0.4 * rs.rand(n)
        for i, (x, y, typ) in enumerate(pts):
            if tb > lf[i]: continue
            vx = math.cos(ang[i]) * sp[i]; vy = -abs(math.sin(ang[i])) * sp[i] * 0.9 - 120
            px_ = x + vx * tb; py_ = y + vy * tb + 0.5 * G * tb * tb
            a = tb / lf[i]
            _link(img, px_, py_, (typ + int(tb / 0.07) + i) % 2, hot=(tb < 0.07), small=(a > 0.7))
    # wyładowania między kamieniami kluczy
    arc_end = 0.74 if big else 0.62
    if LINE_FX and BREAK + POP <= u < arc_end:
        slot = int(tau / 0.045)
        gems = []
        for k in range(3):
            st = _state(u, k, big); gx, gy = _gem_xy(0.0, q(st["dy"]))
            gems.append((cs[k][0] + gx, cs[k][1] + gy))
        for i in range(2):
            rs = np.random.RandomState(900 + slot * 7 + i)
            if rs.rand() < (0.8 if big else 0.6):
                _arc(img, gems[i], gems[i + 1], 1000 + slot * 13 + i, jit=14.0 if big else 10.0)
        if big:                                           # przy wielkiej wygranej wyładowania biją też w ramę
            gx, gy, gw, gh = C.GRID_RECT
            for i, g in enumerate((gems[0], gems[2])):
                rs = np.random.RandomState(1500 + slot * 5 + i)
                if rs.rand() < 0.45:
                    tgt = (gx + 6 if g[0] < gx + gw / 2 else gx + gw - 6, g[1] + (rs.rand() - 0.5) * 80)
                    _arc(img, g, tgt, 1700 + slot * 3 + i, jit=9.0, col=PALE, col2=COLOR)
    # skrzenie wokół linii
    if LINE_FX and BREAK <= u < 0.88:
        xs = [c[0] for c in cs]; ys = [c[1] for c in cs]
        x0, x1 = min(xs) - 80, max(xs) + 80; y0, y1 = min(ys) - 95, max(ys) + 80
        n = 22 if big else 12
        rs = np.random.RandomState(4242)
        px_ = x0 + rs.rand(n) * (x1 - x0); py_ = y0 + rs.rand(n) * (y1 - y0); ph = rs.rand(n); per = 0.22 + 0.25 * rs.rand(n)
        tt = (u - BREAK) * dur
        for i in range(n):
            f = ((tt / per[i]) + ph[i]) % 1.0
            cyc = int((tt / per[i]) + ph[i])
            if f > 0.5: continue
            jx = ((cyc * 37 + i * 11) % 41) - 20; jy = ((cyc * 53 + i * 7) % 37) - 18
            arm = 1 if 0.12 < f < 0.38 else 0
            plus(img, px_[i] + jx, py_[i] + jy, arm, WHITE if arm else PALE)
    # końcowy błysk na kamieniu, klucz już na miejscu
    for k in range(len(cs)):
        t0 = 0.93 + 0.012 * k
        if t0 <= u < t0 + 0.05:
            gx, gy = _gem_xy(REST_ANG); arm = 2 if (u - t0) < 0.03 else 1
            plus(img, cs[k][0] + gx, cs[k][1] + gy, arm, WHITE)

if __name__ == "__main__":
    from PIL import Image
    b = base(); print("base", b.shape)
    Image.fromarray(b, "RGBA").save(os.path.join(MOCK, "symbols", "final", "key.png"))
