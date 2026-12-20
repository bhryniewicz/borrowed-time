"""Zestaw symbolu OCALONY (survivor): wychudzona postać wyrwana z kajdan (17.12.2026, Animator).
Barwa przewodnia: blada zieleń łaski (`grace`) – jedyny symbol obok duszy, któremu wolno jej użyć (ocalenie).
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).

Spoczynek: postać z rękami w górę, na nadgarstkach żelazne obręcze z urwanymi ogniwami, za głową blada aureola,
pod stopami kość. Wygrana (u = tau/dur): 0–0,05 łańcuchy wystrzeliwują z dolnych rogów płytki i ściągają ręce w dół,
0,05–0,15 szarpanie (drży, kuli się, oczy zapalają się zielenią), **0,15 = uderzenie**: łańcuchy pękają (błysk,
ogniwa lecą), postać wyrywa się w górę, 0,2–0,8 unosi się w bladym świetle (aureola, poświata, ogniki łaski w górę),
0,8–1,0 opada do spoczynku. Wariant big: obręcze spadają z nadgarstków, drugi puls światła w połowie.
Wszystko deterministyczne w funkcji tau; tylko 21 tokenów (po skali gry taśmy i tak przechodzą przez kwantyzację)."""
import os, sys, math
import numpy as np
import cv2
HERE = os.path.dirname(os.path.abspath(__file__))
KITS = os.path.dirname(HERE)
SYMS_DIR = os.path.dirname(KITS)
for p in (HERE, SYMS_DIR, os.path.dirname(SYMS_DIR)):
    if p not in sys.path: sys.path.insert(0, p)
import common as C
from kit import Sym, SS

ID = "survivor"
LINE_FX = True


def hx(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


T = {k: hx(v) for k, v in {
    "void": "#1b1a1d", "void-2": "#24232a", "panel": "#353441", "ash-light": "#4b4a5a", "bone": "#f3d8d8",
    "bone-shade": "#d8b5b5", "flesh": "#b18b8b", "flesh-dark": "#8a6a6c", "alarm": "#ef1a1a", "blood": "#ac1717",
    "scab": "#6e1719", "grace": "#9ad37f", "grace-dark": "#4f8a4c", "void-deep": "#0d0c0f", "iron-shadow": "#141317",
    "scab-dark": "#3a1416", "scab-deep": "#2a1517"}.items()}
COLOR = T["grace"]
GRACE, GRACE_D = T["grace"], T["grace-dark"]
BONE, BONE_S = T["bone"], T["bone-shade"]
VOID, DEEP = T["void"], T["void-deep"]
PX = 3
LW, LH = 48, 72                         # płótno sprite'a w pikselach logicznych (środek = środek okna pola)
OY = 8                                  # zapas u góry/dołu płótna (postać unosi się do 7 lp)

R_SKIN = [T["scab-deep"], T["flesh-dark"], T["flesh"], T["bone-shade"], T["bone"]]
R_BONE = [T["flesh-dark"], T["bone-shade"], T["bone"]]
R_RAG = [T["scab-deep"], T["scab-dark"], T["scab"]]
R_IRON = [T["panel"], T["ash-light"], T["bone-shade"]]

U_HIT, U_DEV = 0.15, 0.80


def _cl(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def _eio(x): x = _cl(x); return x * x * (3 - 2 * x)
def _eoc(x): x = _cl(x); return 1 - (1 - x) ** 3
def _lerp(a, b, t): return a + (b - a) * t
def _lp(a, b, t): return (_lerp(a[0], b[0], t), _lerp(a[1], b[1], t))


REST = dict(lift=0, arm=1.0, crouch=0.0, glow=0.0, halo=0.35, eyes=0.35, flash=0.0, mouth=0.25,
            chain="dangle", swing=0.0, extend=0.0, shake=0, cuffs=True, glint=-1)

# geometria (lp): ramiona, łokcie, nadgarstki – w górze (spoczynek) i ściągnięte w dół
SH = [(18.5, 24.0), (29.5, 24.0)]
EL_UP = [(12.5, 15.5), (35.5, 15.5)]; WR_UP = [(9.0, 6.5), (39.0, 6.5)]
EL_DN = [(14.0, 31.5), (34.0, 31.5)]; WR_DN = [(10.5, 40.5), (37.5, 40.5)]
ANCH = [(3.0, 53.0 + OY), (45.0, 53.0 + OY)]      # kotwy łańcuchów w dolnych rogach okna (lp płótna)

# ogniwo łańcucha 3x4 (o = jasne żelazo, d = cień)
LINK_A = ["oo.", "d.d", "d.d", ".dd"]
LINK_B = [".o", ".o", ".d", ".d"]


# ---------------------------------------------------------------- rysowanie postaci
def _stamp(s, rows, x, y, cols):
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch in cols:
                s.px([(int(round(x)) + i, int(round(y)) + j)], cols[ch])


def _chain(s, p0, p1, step=2.6, broken_end=False, start_frac=0.0):
    """Ogniwa od p0 do p1 (lp), naprzemiennie przodem i bokiem."""
    L = math.hypot(p1[0] - p0[0], p1[1] - p0[1]); n = max(1, int(L / step))
    cols = {"o": T["bone-shade"], "d": T["ash-light"]}
    for i in range(n + 1):
        f = i / n
        if f < start_frac: continue
        x = _lerp(p0[0], p1[0], f); y = _lerp(p0[1], p1[1], f)
        rows = LINK_A if i % 2 == 0 else LINK_B
        if broken_end and i == n: rows = ["o..", "d..", "d.d", ".d."]          # urwane, rozgięte ogniwo
        _stamp(s, rows, x - 1, y - 2, cols)


def render_pose(P):
    """Poza -> RGBA uint8 (LH*PX, LW*PX) na stałym płótnie."""
    s = Sym(LW, LH, seed=5)
    lift = int(P["lift"]) + OY; cr = P["crouch"]; arm = P["arm"]; sx = P["shake"]
    dy_head = lift + int(round(cr * 3)); dy_sh = lift + int(round(cr * 2)); dy_hip = lift + int(round(cr * 1))
    # 1) aureola za głową
    hc = (24 + sx, 13 + dy_head)
    if P["halo"] > 0:
        ring = s.ellipse(hc[0], hc[1], 10.2, 10.2) & ~s.ellipse(hc[0], hc[1], 8.6, 8.6)
        col = GRACE if P["halo"] >= 0.6 else GRACE_D
        s.fill(ring, col)
        if P["halo"] >= 0.6:                                     # jaśniejsze pasmo u góry (światło z góry)
            top = ring & s.rect(0, 0, LW, hc[1] - 6)
            s.fill(top, BONE if P["halo"] >= 0.95 else GRACE)
        if P["glint"] >= 0:                                      # błysk biegnący po aureoli (spoczynek)
            a = P["glint"]; gx = hc[0] + 9.4 * math.cos(a); gy = hc[1] + 9.4 * math.sin(a)
            s.px([(int(round(gx)), int(round(gy)))], BONE)
    # 2) kość pod stopami (nie unosi się)
    bone = s.chain([(13, 48.5 + OY, 1.5), (35, 48.5 + OY, 1.5)])
    for ex in (11.8, 36.2):
        bone |= s.ellipse(ex, 47.2 + OY, 1.7) | s.ellipse(ex, 49.8 + OY, 1.7)
    s.part(bone, R_BONE, R=1.6)
    s.px([(x, 49 + OY) for x in range(15, 33, 5)], T["flesh-dark"])  # rysy kości
    # 3) łańcuchy napięte (pod postacią)
    wr = [_lp(WR_DN[i], WR_UP[i], arm) for i in range(2)]
    wr = [(w[0] + sx, w[1] + lift + (cr * 1.5 if arm < 0.5 else 0)) for w in wr]
    if P["chain"] == "taut" and P["extend"] > 0:
        for i in range(2):
            a = ANCH[i]; tgt = _lp(a, wr[i], P["extend"])
            _chain(s, a, tgt)
            s.px([(int(a[0]) + d, int(a[1])) for d in (-1, 0, 1)], T["iron-shadow"])
    # 4) przepaska (szmaty w krwi)
    hy = 37 + dy_hip
    rag = s.poly([(20 + sx, hy), (28 + sx, hy), (30.5 + sx, hy + 7), (27.5 + sx, hy + 5), (25.5 + sx, hy + 8),
                  (23 + sx, hy + 5), (20.5 + sx, hy + 7.5), (17.5 + sx, hy + 6.5)])
    s.part(rag, R_RAG, R=2.0, noise=0.15)
    # 5) tułów (wychudzony, żebra)
    sy_ = 23 + dy_sh
    torso = s.poly([(17.5 + sx, sy_), (30.5 + sx, sy_), (29 + sx, sy_ + 7), (27.6 + sx, hy + 1), (20.4 + sx, hy + 1), (19 + sx, sy_ + 7)])
    s.part(torso, R_SKIN, R=3.0)
    for j, ry in enumerate(range(sy_ + 3, hy - 3, 2)):
        w = 4 - (j > 2)
        s.shift(s.rect(24 - w - 1 + sx, ry, 23.2 + sx, ry + 1), -1)
        s.shift(s.rect(24.8 + sx, ry, 24 + w + 1 + sx, ry + 1), -1)
    s.shift(s.rect(20 + sx, hy - 2, 28 + sx, hy + 1), -1)          # zapadnięty brzuch
    # 6) ręce
    for i in range(2):
        sh = (SH[i][0] + sx, SH[i][1] + dy_sh)
        el = _lp(EL_DN[i], EL_UP[i], arm); el = (el[0] + sx, el[1] + lift + cr * 1.5)
        w = wr[i]
        armm = s.chain([(sh[0], sh[1], 1.5), (el[0], el[1], 1.15), (w[0], w[1], 0.95)])
        d = (w[0] - el[0], w[1] - el[1]); L = math.hypot(*d) or 1; d = (d[0] / L, d[1] / L)
        hand = s.chain([(w[0], w[1], 1.1), (w[0] + d[0] * 2.2, w[1] + d[1] * 2.2, 1.35)])
        s.part(armm | hand, R_SKIN, R=1.6)
        tip = (w[0] + d[0] * 3.4, w[1] + d[1] * 3.4)              # rozczapierzone palce
        nx, ny = -d[1], d[0]
        for f in (-1, 0, 1):
            s.px([(int(round(tip[0] + nx * f * 1.2)), int(round(tip[1] + ny * f * 1.2)))], T["bone-shade"])
        c0 = (w[0] - d[0] * 1.6, w[1] - d[1] * 1.6)
        if P["cuffs"]:
            cuff = s.chain([(c0[0] - d[0] * 1.2, c0[1] - d[1] * 1.2, 1.9), (c0[0] + d[0] * 1.0, c0[1] + d[1] * 1.0, 1.9)])
            s.part(cuff, R_IRON, R=1.2)
            s.px([(int(round(c0[0] - d[0] * 2.8)), int(round(c0[1] - d[1] * 2.8)))], T["blood"])    # krew spod obręczy
            if P["chain"] == "dangle":                          # urwany łańcuch kołysze się pod obręczą
                ang = math.radians(90 + (22 if i == 0 else -22) + P["swing"] * 28)
                p0 = (c0[0] + (-1.2 if i == 0 else 1.2), c0[1] + 1.5)
                p1 = (p0[0] + math.cos(ang) * 7.5, p0[1] + math.sin(ang) * 7.5)
                _chain(s, p0, p1, broken_end=True)
        else:                                                   # obręcze spadły: otarte, krwawe nadgarstki
            s.px([(int(round(c0[0] + nx * f * 0.9)), int(round(c0[1] + ny * f * 0.9))) for f in (-1, 0, 1)], T["blood"])
            s.px([(int(round(c0[0] - d[0])), int(round(c0[1] - d[1])))], T["scab"])
    # 7) szyja i głowa
    neck = s.rect(22.8 + sx, 18 + dy_head, 25.2 + sx, sy_ + 1)
    s.part(neck, R_SKIN, R=1.0)
    head = s.ellipse(hc[0], hc[1] + 1, 4.6, 5.4) | s.chain([(hc[0], hc[1] + 3, 3.4), (hc[0], hc[1] + 5.5, 2.0)])
    s.part(head, R_SKIN, R=2.6)
    s.shift(s.ellipse(hc[0] - 2.8, hc[1] + 3.2, 0.9, 1.4), -1)      # zapadnięte policzki
    s.shift(s.ellipse(hc[0] + 2.8, hc[1] + 3.2, 0.9, 1.4), -1)
    for ex in (-1.9, 1.9):                                          # oczodoły
        ey = hc[1] + 1.2
        s.fill(s.ellipse(hc[0] + ex, ey, 1.25, 1.45), DEEP)
        if P["eyes"] >= 0.3:
            pc = GRACE if P["eyes"] >= 0.7 else GRACE_D
            s.px([(int(round(hc[0] + ex - 0.2)), int(round(ey)))], pc)
            if P["eyes"] >= 0.95: s.px([(int(round(hc[0] + ex - 0.2)), int(round(ey - 1)))], BONE)
    mo = 0.6 + 1.2 * P["mouth"]
    s.fill(s.ellipse(hc[0], hc[1] + 5.2, 0.9, mo * 0.7), T["scab-deep"])
    # ---------------- wykończenie: poświata, obrys, cień, błysk
    a = s.a.copy(); rgb = s.rgb.copy()
    if P["flash"] > 0:
        f = P["flash"]
        if f >= 0.66: rgb[a] = BONE
        elif f >= 0.33:
            lum = rgb[..., 0].astype(int) + rgb[..., 1] + rgb[..., 2]
            rgb[a & (lum > 300)] = BONE; rgb[a & (lum <= 300)] = BONE_S
    k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
    out = cv2.dilate(a.astype(np.uint8), k4) > 0
    res = np.zeros((LH, LW, 4), np.uint8)
    if P["glow"] > 0:                                               # poświata łaski: obwódka + dither
        g1 = (cv2.dilate(out.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0) & ~out
        g2 = (cv2.dilate(out.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0) & ~out & ~g1
        yy, xx = np.mgrid[:LH, :LW]
        res[g1] = (GRACE if P["glow"] >= 0.75 else GRACE_D) + (255,)
        if P["glow"] >= 0.5:
            dm = g2 & ((xx + yy) % 2 == 0)
            res[dm] = GRACE_D + (255,)
    else:
        sh = np.roll(np.roll(out, 1, 0), 1, 1) & ~out
        res[sh] = DEEP + (110,)
    res[out] = VOID + (255,)
    res[a, :3] = rgb[a]; res[a, 3] = 255
    return np.repeat(np.repeat(res, PX, 0), PX, 1)


_POSE = {}
def _render(P):
    key = tuple(sorted((k, round(v, 3) if isinstance(v, float) else v) for k, v in P.items()))
    if key not in _POSE: _POSE[key] = render_pose(P)
    return _POSE[key]


def _q(v, n=4):
    """Kwantyzacja do n poziomów (schodkowo – bez płynnego przejścia)."""
    return math.floor(_cl(v) * n + 1e-6) / n


# ---------------------------------------------------------------- pozy w czasie
def pose(u, big):
    P = dict(REST)
    if u <= 0: return P
    if u < 0.05:                                                    # łańcuchy wystrzeliwują i ściągają ręce
        a = u / 0.05
        P.update(chain="taut", extend=_q(_eoc(a), 4), arm=1 - _q(_eio(a), 4), crouch=_q(a, 2), halo=0.35, mouth=0.6)
        return P
    if u < U_HIT:                                                   # szarpanie
        b = (u - 0.05) / (U_HIT - 0.05); i = int(u * 30 * 2.0)
        P.update(chain="taut", extend=1.0, arm=0.0, crouch=1.0, shake=(1 if i % 2 else -1) if b > 0.2 else 0,
                 eyes=0.35 if b < 0.4 else 0.7 if b < 0.8 else 1.0, halo=0.35 if b < 0.5 else 0.6, mouth=1.0,
                 glow=0.0 if b < 0.6 else 0.5)
        return P
    if u < U_HIT + 0.05:                                            # uderzenie: zerwane, wyrywa się w górę
        b = (u - U_HIT) / 0.05
        P.update(chain="none", arm=1.0, lift=-3 if b < 0.34 else -6, crouch=0.0, flash=1.0 if b < 0.34 else 0.5 if b < 0.67 else 0.0,
                 glow=1.0, halo=1.0, eyes=1.0, mouth=1.0, cuffs=not big)
        return P
    if u < U_DEV:                                                   # unosi się w świetle
        c = (u - U_HIT - 0.05) / (U_DEV - U_HIT - 0.05); w = 2 * math.pi * c
        lift = -5 + int(round(1.2 * math.sin(w * 2.5)))
        P.update(chain="dangle" if not big else "none", swing=round(math.sin(w * 3.5) * (1 - 0.6 * c) * 4) / 4, arm=1.0,
                 lift=lift, glow=1.0 if (int(c * 16) % 4) != 3 else 0.5, halo=1.0, eyes=1.0,
                 mouth=1.0 if c < 0.3 else 0.5 if c < 0.6 else 0.25, cuffs=not big)
        if big and 0.42 < c < 0.52:                                 # drugi puls
            d = (c - 0.42) / 0.10
            P.update(lift=-7, flash=0.5 if d < 0.4 else 0.0, mouth=1.0)
        return P
    d = (u - U_DEV) / (1 - U_DEV)                                   # opada do spoczynku
    if d > 0.75: return dict(REST)
    e = d / 0.75
    P.update(lift=int(round(-5 * (1 - _eio(e)))), glow=0.5 if e < 0.4 else 0.0, halo=1.0 if e < 0.3 else 0.6 if e < 0.7 else 0.35,
             eyes=1.0 if e < 0.5 else 0.35, swing=round(math.sin(e * 9) * (1 - e) * 4) / 4, mouth=0.25,
             chain="dangle" if not big or e > 0.5 else "none", cuffs=(not big) or e > 0.5)
    return P


_BASE = {}
def base():
    if "b" not in _BASE: _BASE["b"] = render_pose(dict(REST))
    return _BASE["b"]


def base_cropped():
    b = base(); ys, xs = np.where(b[..., 3] > 0)
    return b[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


IDLE_PER = 4.2
def idle(t, cell=0):
    """Co ok. 4,2 s: urwane łańcuchy kołyszą się (3 pozy) i błysk przebiega po aureoli. Poza tym None = base()."""
    try: ph = (int(cell) * 29 % 7) * 0.41
    except Exception: ph = 0.0
    p = (t + ph) % IDLE_PER
    if p >= 0.6: return None
    st = int(p / 0.1)                                              # 6 kroków po 0,1 s
    P = dict(REST)
    P["swing"] = (0.5, 1.0, 0.5, -0.5, -0.25, 0.0)[st]
    P["glint"] = -math.pi / 2 + (st - 2) * 0.55 if st >= 1 else -1
    if st == 5: P["glint"] = -1
    return _render(P)


def _uk(u, k): return _cl(u - 0.02 * k * max(0.0, 1 - u / 0.7))


def win_sprite(tau, dur, k=0, big=False):
    u = _cl(tau / dur, 0.0, 0.9999)
    return _render(pose(_uk(u, k), big))


# ---------------------------------------------------------------- efekty (px źródła, bloki PX)
def _blk(img, x, y, s, col, a=1.0, clip=None):
    x = int(x) // PX * PX; y = int(y) // PX * PX
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + s, img.shape[1]), min(y + s, img.shape[0])
    if clip: x0, y0, x1, y1 = max(x0, clip[0]), max(y0, clip[1]), min(x1, clip[2]), min(y1, clip[3])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else: img[y0:y1, x0:x1] = (img[y0:y1, x0:x1] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)


_MASKS = {}
def _winmask(w, h):
    if (w, h) not in _MASKS:
        m = np.ones((h, w), bool)
        for r in range(12):
            cut = 12 - 3 * (r // 3)
            m[r, :cut] = False; m[r, w - cut:] = False; m[h - 1 - r, :cut] = False; m[h - 1 - r, w - cut:] = False
        _MASKS[(w, h)] = m
    return _MASKS[(w, h)]


_RS = np.random.RandomState(31337)
_H = _RS.rand(256, 256).astype(np.float32)
_MOTE = _RS.rand(3, 40, 6)
_FRAG = _RS.rand(3, 24, 6)


def _levels(u, big):
    """(przyciemnienie, światło łaski 0..1, błysk 0..1) – schodkowo."""
    if u < U_HIT:
        return 0.42 * _q(u / U_HIT, 3), 0.0, 0.0
    if u < U_HIT + 0.05:
        b = (u - U_HIT) / 0.05
        return 0.42, 1.0, 1.0 if b < 0.34 else 0.5 if b < 0.67 else 0.0
    if u < U_DEV:
        c = (u - U_HIT - 0.05) / (U_DEV - U_HIT - 0.05)
        fl = 0.5 if (big and 0.42 < c < 0.47) else 0.0
        return 0.42, 0.75 + 0.25 * (int(c * 16) % 2), fl
    d = (u - U_DEV) / (1 - U_DEV)
    return 0.42 * (1 - _q(d / 0.85, 4)), max(0.0, 0.75 - _q(d / 0.6, 3)), 0.0


def win_under(img, rects, tau, dur, big=False):
    u = _cl(tau / dur, 0.0, 0.9999); tq = int(tau * 12)
    for k, (x, y, w, h) in enumerate(rects):
        uk = _uk(u, k)
        dim, light, flash = _levels(uk, big)
        if dim <= 0.004 and light <= 0 and flash <= 0: continue
        bw, bh = (w + PX - 1) // PX, (h + PX - 1) // PX
        yy, xx = np.mgrid[0:bh, 0:bw].astype(np.float32)
        xi, yi = xx.astype(int), yy.astype(int)
        reg = img[y:y + h, x:x + w]
        out = reg.astype(np.float32) * (1 - dim) + np.array(DEEP, np.float32) * dim * 0.6
        ov = np.zeros((bh, bw, 3), np.float32); al = np.zeros((bh, bw), np.float32)
        cxb, cyb = (bw - 1) / 2.0, (bh - 1) / 2.0
        # pęknięcia w dolnych rogach, skąd wychodzą łańcuchy
        if 0.0 < uk < U_HIT + 0.08:
            for sgn in (-1, 1):
                ax = 1 if sgn < 0 else bw - 2
                for j in range(9):
                    px_ = int(ax - sgn * (j * 0.9 + (_H[j, 7 + k] > 0.5)))
                    py_ = int(bh - 2 - j * 0.7 - (_H[j + 9, 11] > 0.6))
                    if 0 <= px_ < bw and 0 <= py_ < bh:
                        ov[py_, px_] = DEEP; al[py_, px_] = 1.0
                        if j % 3 == 1 and py_ > 0: ov[py_ - 1, px_] = T["ash-light"]; al[py_ - 1, px_] = 1.0
        # światło łaski: plama za postacią (dither), słupy światła
        if light > 0:
            r = np.hypot((xx - cxb) / (bw * 0.55), (yy - cyb + bh * 0.12) / (bh * 0.6))
            th = _H[yi % 256, xi % 256] * 0.0 + ((xi + yi) % 2) * 0.5 + ((xi // 2 + yi // 2) % 2) * 0.25
            inner = r < 0.45 * light
            mid = (r < 0.8 * light) & ~inner & (th >= 0.5)
            ov[inner] = GRACE_D; al[inner] = 0.55
            ov[mid] = GRACE_D; al[mid] = 0.4
            core = r < 0.22 * light
            ov[core & ((xi + yi) % 2 == 0)] = GRACE; al[core & ((xi + yi) % 2 == 0)] = 0.6
            for q_ in range(5):                                  # pionowe słupy z dołu
                cx_ = int(bw * (0.18 + 0.64 * _H[q_ * 13 + k, 40]))
                hgt = int(bh * (0.35 + 0.4 * _H[(q_ * 7 + tq) % 256, 50 + k]) * light)
                col_ = slice(max(0, bh - hgt), bh)
                ov[col_, cx_] = GRACE_D; al[col_, cx_] = np.maximum(al[col_, cx_], 0.7)
                if q_ % 2 == 0: ov[max(0, bh - hgt), cx_] = GRACE; al[max(0, bh - hgt), cx_] = 1.0
            # ogniki w płytce
            for j in range(10):
                f = (_H[j, 90 + k] + tau * (0.5 + _H[j, 91])) % 1.0
                mx_, my_ = int(bw * (0.1 + 0.8 * _H[j, 92])), int(bh * (1 - f))
                if 0 <= my_ < bh: ov[my_, mx_] = GRACE if f < 0.6 else GRACE_D; al[my_, mx_] = 1.0
        # błysk uderzenia + fala-romb
        if U_HIT <= uk < U_HIT + 0.08:
            b = (uk - U_HIT) / 0.08; rr = b * (bw * 0.5 + bh * 0.5 + 2)
            dd = np.abs(xx - cxb) + np.abs(yy - cyb)
            ins = dd < rr - 4
            if flash >= 0.99: ov[ins] = BONE; al[ins] = 0.85
            elif flash > 0: ov[ins] = BONE_S; al[ins] = 0.45
            ring = (dd >= rr - 2) & (dd < rr); ring2 = (dd >= rr - 4) & (dd < rr - 2)
            ov[ring2] = GRACE; al[ring2] = 0.9; ov[ring] = BONE; al[ring] = 1.0
        elif flash > 0:
            ov[:] = GRACE; al[:] = np.maximum(al, 0.35)
        A = np.repeat(np.repeat(al, PX, 0), PX, 1)[:h, :w, None]; O = np.repeat(np.repeat(ov, PX, 0), PX, 1)[:h, :w]
        out = out * (1 - A) + O * A
        m = _winmask(w, h)
        reg[m] = np.clip(out[m] + 0.5, 0, 255).astype(np.uint8)
    return img


def _link_blk(img, x, y, kind, col1, col2):
    rows = LINK_A if kind == 0 else (["....", "oodd", "....", "...."] if kind == 1 else LINK_B)
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch == "o": _blk(img, x + i * PX, y + j * PX, PX, col1)
            elif ch == "d": _blk(img, x + i * PX, y + j * PX, PX, col2)


def win_over(img, rects, tau, dur, big=False):
    u = _cl(tau / dur, 0.0, 0.9999); tq = int(tau * 15)
    G = 1400.0
    for k, (x, y, w, h) in enumerate(rects):
        uk = _uk(u, k)
        cx, cy = x + w / 2.0, y + h / 2.0
        age = (uk - U_HIT) * dur
        # 1) ogniwa zerwanego łańcucha lecą z nadgarstków i wzdłuż łańcucha
        nf = 16 if big else 10
        if 0 <= age < 0.75:
            for j in range(nf):
                p = _FRAG[k, j]; side = -1 if j % 2 == 0 else 1
                t0 = (p[0] * 0.6)                                    # miejsce na łańcuchu: 0 = nadgarstek, 1 = kotwa
                lx = cx + side * (40 + 22 * t0) * 1.0; ly = cy + 30 + 55 * t0
                vx = side * (180 + 260 * p[1]); vy = -(260 + 380 * p[2])
                px_ = lx + vx * age; py_ = ly + vy * age + 0.5 * G * age * age
                life = 0.5 + 0.25 * p[3]
                if age > life: continue
                kind = (int(age * 18) + j) % 3
                _link_blk(img, px_, py_, kind, T["bone-shade"], T["ash-light"])
        # 2) obręcze spadają z nadgarstków (big)
        if big and 0 <= age < 0.9:
            for side in (-1, 1):
                px_ = cx + side * (45 + 60 * age); py_ = cy - 66 - 120 * age + 0.5 * G * age * age
                for j, r in enumerate([".oo.", "o..d", "o..d", ".dd."]):
                    for i, ch in enumerate(r):
                        if ch != ".": _blk(img, px_ + i * PX, py_ + j * PX, PX, T["ash-light"] if ch == "o" else T["panel"])
                _blk(img, px_ + 3, py_ + 12, PX, T["blood"])
        # 3) iskry kości z nadgarstków
        if 0 <= age < 0.4:
            for j in range(14 if big else 9):
                p = _FRAG[k, (j + 7) % 24]; ang = -math.pi * (0.1 + 0.8 * p[4]); sp = 220 + 260 * p[5]
                for side in (-1, 1):
                    sx_ = cx + side * 45 + math.cos(ang) * sp * age * side; sy_ = cy - 60 + math.sin(ang) * sp * age + 0.5 * 900 * age * age
                    r_ = age / (0.25 + 0.15 * p[3])
                    if r_ < 1: _blk(img, sx_, sy_, 6 if r_ < 0.3 else 3, BONE if r_ < 0.4 else BONE_S if r_ < 0.7 else T["flesh-dark"])
        # 4) promienie i pierścień łaski w chwili uderzenia (+ drugi puls w big)
        pulses = [age]
        if big:
            c0 = U_HIT + 0.05 + 0.42 * (U_DEV - U_HIT - 0.05); pulses.append((uk - c0) * dur)
        for pa in pulses:
            if 0 <= pa < 0.2:
                st = int(pa / 0.05)
                nr = 12 if big else 8
                for j in range(nr):
                    a = 2 * math.pi * (j + 0.5 * (j % 2)) / nr - math.pi / 2
                    r0 = 60 + 70 * st; r1 = r0 + (60 if j % 2 == 0 else 36)
                    for q_ in range(int((r1 - r0) / PX)):
                        rr = r0 + q_ * PX
                        _blk(img, cx + math.cos(a) * rr, cy - 10 + math.sin(a) * rr * 0.9, PX * (2 if q_ < 4 and st < 2 else 1),
                             (BONE, GRACE, GRACE, GRACE_D)[st])
            if 0 <= pa < 0.27:
                st = int(pa / 0.045); R_ = 80 + 46 * st
                for q_ in range(72):
                    a = 2 * math.pi * q_ / 72
                    if (q_ + st) % 3 == 0: continue
                    _blk(img, cx + math.cos(a) * R_, cy - 10 + math.sin(a) * R_ * 0.8, PX, (BONE, GRACE, GRACE, GRACE_D, GRACE_D, GRACE_D)[min(st, 5)])
        # 5) słup bladego światła nad płytką (dither), ogniki łaski w górę
        if U_HIT + 0.02 <= uk < U_DEV + 0.1:
            amp = 1.0 if uk < U_DEV else 1 - (uk - U_DEV) / 0.1
            reach = (230 if big else 160) * _eoc((uk - U_HIT) / 0.08) * amp
            half = 24 + (6 if big else 0)
            ytop = y - reach
            for by in range(int(ytop) // PX * PX, int(y) - 6, PX):
                f = (y - by) / max(reach, 1.0)
                wdt = int(half * (1 - 0.6 * f)) // PX * PX
                for bx in range(int(cx - wdt) // PX * PX, int(cx + wdt), PX):
                    bi, bj = bx // PX, by // PX
                    edge = abs(bx - cx) > wdt - 2 * PX
                    if f > 0.7 and (bi + bj) % 2: continue
                    if (bi + bj + tq) % 2 == 0 or not edge:
                        if edge or (bi * 3 + bj * 5 + tq) % 4 == 0:
                            _blk(img, bx, by, PX, GRACE_D if edge else GRACE, 0.55 if not edge else 0.75)
        nm = 36 if big else 22
        for j in range(nm):
            p = _MOTE[k, j]
            ub = U_HIT + 0.01 + 0.5 * p[0]; life = 0.22 + 0.12 * p[1]
            a = (uk - ub) / life
            if not (0 <= a < 1): continue
            mx_ = cx + (p[2] - 0.5) * 110 + math.sin(a * 6 + p[3] * 6) * 9
            my_ = y + h * (0.3 + 0.5 * p[4]) - a * (200 + 160 * p[5])
            col = BONE if a < 0.15 else GRACE if a < 0.6 else GRACE_D
            _blk(img, mx_, my_, 6 if (a < 0.4 and p[1] > 0.5) else 3, col)
            if a < 0.5: _blk(img, mx_, my_ + 6, PX, GRACE_D)
    return img


if __name__ == "__main__":
    from PIL import Image
    b = base_cropped(); print("base", b.shape)
    last = win_sprite(1.999, 2.0, 0); print("koniec == base:", np.array_equal(last, base()))
    print("start == base:", np.array_equal(win_sprite(0.0, 2.0, 0), base()))
