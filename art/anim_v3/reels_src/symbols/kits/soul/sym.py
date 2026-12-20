"""Zestaw symbolu DUSZA (soul): dopracowana grafika + animacja wygranej. Barwa przewodnia: widmowa zieleń.
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).
Wszystko deterministyczne w funkcji tau (stałe ziarna); fazy liczone z u = tau/dur."""
import os, sys, math, hashlib
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path: sys.path.insert(0, HERE)
import ghost as GH
import common as C

ID = "soul"
COLOR = C.SYM_COLOR[ID]                       # (96, 214, 132)
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True
LIGHT = (166, 242, 182); PALE = (214, 255, 222); WHITE = (236, 255, 233)
MID = (47, 166, 100); DARK = (29, 106, 68); DEEP = (18, 56, 38); VOID = (0x1b, 0x1a, 0x1d)
PX = 3
NPOSE = 64

def _cl(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def _eio(x): x = _cl(x); return x * x * (3 - 2 * x)
def _eoc(x): x = _cl(x); return 1 - (1 - x) ** 3
def _lerp(a, b, t): return a + (b - a) * t

# fazy pokazu (ułamki dur)
U_ANT, U_HIT, U_DEV, U_OUT = 0.15, 0.30, 0.80, 1.0

# ---------------------------------------------------------------- pozy symbolu
def _pose(u, big):
    R = GH.REST
    if u < U_ANT:                                           # zapowiedź: kuli się, wstrzymuje oddech, drży
        a = _eio(u / U_ANT); i = int(u * NPOSE)
        return dict(sy=1 - 0.24 * a, lift=1.0 * a, mouth=_lerp(0.55, 0.04, a), eyes=_lerp(1.0, 0.78, a), lean=(0.5 if i % 2 else -0.5) * a, sparks=0 if a > 0.4 else 1)
    if u < U_HIT:                                           # uderzenie: wyrywa się z płytki, krzyk, błysk
        b = (u - U_ANT) / (U_HIT - U_ANT)
        sy = _lerp(0.76, 1.30, _eoc(b / 0.3)) if b < 0.3 else _lerp(1.30, 1.18, _eio((b - 0.3) / 0.7))
        lift = _lerp(1.0, -7.0, C.ease_out_back(min(b / 0.55, 1.0), 2.2)); lift = max(lift, -7.0)
        return dict(sy=min(sy, 1.2) if lift < -5.5 else sy, lift=lift, mouth=1.5, eyes=1.32, arms=_eoc(b / 0.4), aura=_lerp(0.35, 1.0, _eoc(b / 0.5)),
                    flash=0.92 if b < 0.22 else 0.55 if b < 0.42 else 0.2 if b < 0.6 else 0.0, glow=1 if 0.42 <= b < 0.8 else 0, seed=int(b * 6), sparks=0)
    if u < U_DEV:                                           # rozwinięcie: unosi się i zawodzi, ogień faluje
        c = (u - U_HIT) / (U_DEV - U_HIT); w = 2 * math.pi * c
        p = dict(sy=1.13 + 0.06 * math.sin(w * 3 + 1.0), lift=_lerp(-7.0, -5.0, c) + 1.2 * math.sin(w * 3), mouth=1.0 + 0.45 * math.sin(w * 4),
                 eyes=1.15 + 0.08 * math.sin(w * 4 + 0.6), arms=0.78 + 0.22 * math.sin(w * 3 + 2.0), aura=0.72 + 0.22 * math.sin(w * 5),
                 tail=math.sin(w * 3), sway=math.sin(w * 2), lean=0.55 * math.sin(w * 2 + 0.5), seed=10 + int(c * 22), sparks=0)
        if big and 0.42 < c < 0.56:                         # wielka wygrana: drugi krzyk
            d = (c - 0.42) / 0.14
            p.update(mouth=1.5, eyes=1.32, sy=1.2, lift=-7.0, arms=1.0, aura=1.0, flash=0.7 if d < 0.3 else 0.3 if d < 0.55 else 0.0, glow=1 if d >= 0.55 else 0)
        p['lift'] = max(p['lift'], -7.0); p['sy'] = min(p['sy'], 1.2)
        return p
    d = (u - U_DEV) / (U_OUT - U_DEV)                       # wygaszenie: opada na miejsce, wraca do spoczynku
    if d > 0.72: return dict(R)
    e = _eio(d / 0.72); c = 1.0; w = 2 * math.pi
    return dict(sy=_lerp(1.13 + 0.06 * math.sin(w * 3 + 1.0), 1.0, e), lift=_lerp(-5.0, 0.0, e) + (0.8 * math.sin(e * math.pi * 2) * (1 - e)), mouth=_lerp(1.0, 0.55, e),
                eyes=_lerp(1.15, 1.0, e), arms=0.78 * (1 - e), aura=0.72 * (1 - e) ** 1.5, tail=math.sin(e * 5) * (1 - e), lean=0.3 * (1 - e), seed=40 + int(d * 8), sparks=1 if e > 0.6 else 0)

_FR = {}
def _key():
    h = hashlib.md5()
    for f in ("ghost.py", "sym.py"):
        src = open(os.path.join(HERE, f), encoding="utf-8").read()
        if f == "sym.py": src = src[src.index("# ---------------------------------------------------------------- pozy symbolu"):src.index("# ---------------------------------------------------------------- narzędzia efektów")]
        h.update(src.encode())
    return h.hexdigest()
def _frames(big):
    """NPOSE klatek RGBA na stałej kanwie (kotwica = środek), z pamięcią na dysku."""
    if big in _FR: return _FR[big]
    p = os.path.join(C.CACHE, "soul_frames_%s.npz" % ("big" if big else "std")); key = _key()
    try:
        z = np.load(p)
        if str(z["key"]) == key: _FR[big] = z["fr"]; return _FR[big]
    except Exception: pass
    fr = np.stack([GH.render(_pose((i + 0.5) / NPOSE, big)) for i in range(NPOSE)])
    try: np.savez_compressed(p, key=key, fr=fr)
    except Exception: pass
    _FR[big] = fr
    return fr

_BASE = {}
def base():
    if "b" not in _BASE: _BASE["b"] = GH.render(None, crop=True)
    return _BASE["b"]
def idle(t, cell=0):
    """Rzadkie mrugnięcie (0,12 s co ok. 3,7 s, faza zależna od pola). Poza tym None = base()."""
    try: ph = (int(cell) * 37 % 11) * 0.31
    except Exception: ph = 0.0
    if (t + ph) % 3.7 < 0.12:
        if "blink" not in _BASE: _BASE["blink"] = GH.render(dict(blink=True), crop=True)
        return _BASE["blink"]
    return None

def _uk(u, k):                                              # przesunięcie fazy wzdłuż linii, znika przed końcem
    return _cl(u - 0.028 * k * max(0.0, 1 - u / 0.7))
def win_sprite(tau, dur, k=0, big=False):
    u = _cl(tau / dur, 0.0, 0.9999); uk = _uk(u, k)
    i = min(int(uk * NPOSE), NPOSE - 1)
    lo, hi = int((U_HIT + 0.04) * NPOSE), int((U_DEV - 0.05) * NPOSE)
    if lo <= i <= hi and not (big and abs((uk - U_HIT) / (U_DEV - U_HIT) - 0.49) < 0.10): i = min(max(i + (0, 3, -2)[k % 3], lo), hi)   # każda zawodzi w innej fazie
    fr = _frames(bool(big))[i]
    if U_HIT < uk < U_DEV + 0.1:                            # własne kołysanie każdej duszy (skok o 1 piksel logiczny)
        sh = int(round(math.sin(2 * math.pi * (uk * 4.3 + k * 0.37)) * 0.9 * min(1.0, (U_DEV + 0.1 - uk) / 0.1)))
        if sh > 0: fr = np.roll(fr, sh * PX, axis=0)
    return fr

# ---------------------------------------------------------------- narzędzia efektów
def _blk(img, x, y, s, col, a=1.0):
    x = int(x) // PX * PX; y = int(y) // PX * PX
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + s, img.shape[1]), min(y + s, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else: img[y0:y1, x0:x1] = (img[y0:y1, x0:x1] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)

_RS = np.random.RandomState(4711)
_NOISE = _RS.rand(64, 64).astype(np.float32)               # szum blokowy (szron)
_NOISE_S = None
_FIRE = _RS.rand(32, 80).astype(np.float32)                # szum płomieni [klatka, kolumna]
_HASH = _RS.rand(256, 256).astype(np.float32)
_MASKS = {}
def _winmask(w, h):
    """Maska okna ze ściętymi rogami (12 px, schodki co 3 px)."""
    if (w, h) not in _MASKS:
        m = np.ones((h, w), bool)
        for r in range(12):
            cut = 12 - 3 * (r // 3)
            m[r, :cut] = False; m[r, w - cut:] = False; m[h - 1 - r, :cut] = False; m[h - 1 - r, w - cut:] = False
        _MASKS[(w, h)] = m
    return _MASKS[(w, h)]
_GRID = {}
def _grid(bw, bh):
    if (bw, bh) not in _GRID:
        yy, xx = np.mgrid[0:bh, 0:bw].astype(np.float32)
        rs = np.random.RandomState(bw * 131 + bh)
        def prof(n):                                         # profil kolców lodu wzdłuż krawędzi: ostre zęby różnej długości
            p = np.zeros(n, np.float32); i = 0
            while i < n:
                wdt = rs.randint(3, 7); hgt = rs.uniform(0.35, 1.0); c = i + wdt / 2.0
                for j in range(i, min(i + wdt, n)): p[j] = max(0.18, hgt * (1 - abs(j + 0.5 - c) / (wdt / 2.0)) ** 0.8)
                i += wdt
            return p
        pt, pb, pl, pr = prof(bw), prof(bw), prof(bh), prof(bh)
        d4 = np.stack([yy, bh - 1 - yy, xx, bw - 1 - xx])    # odległość od: góry, dołu, lewej, prawej
        sp = np.stack([np.broadcast_to(pt[None, :], (bh, bw)), np.broadcast_to(pb[None, :], (bh, bw)), np.broadcast_to(pl[:, None], (bh, bw)), np.broadcast_to(pr[:, None], (bh, bw))])
        fr = (d4 / (np.maximum(sp, 1e-3) * (min(bw, bh) / 2.0))).min(0)    # szron tam, gdzie fr < poziom
        _GRID[(bw, bh)] = (xx, yy, fr)
    return _GRID[(bw, bh)]

_TONG = {}
def _tongues(bw, tq, k):
    """Profil wysokości płomieni 0..1 dla klatki migotania tq (języki-trójkąty, które drgają i zmieniają wysokość)."""
    key = (bw, tq % 32, k % 3)
    if key not in _TONG:
        rs = np.random.RandomState(7 + k % 3); n = max(4, bw // 7)
        cs = (np.arange(n) + 0.5) * bw / n + rs.uniform(-1.5, 1.5, n); ws = rs.uniform(3.0, 5.5, n); ph = rs.uniform(0, 6.28, n)
        f = tq % 32; x = np.arange(bw, dtype=np.float32)[None, :]
        c = cs + np.sin(f * 0.9 + ph) * 1.6; hh = 0.45 + 0.55 * _FIRE[f, :n] * (0.6 + 0.4 * np.sin(f * 1.7 + ph * 2) ** 2)
        t = (hh[:, None] * np.clip(1 - np.abs(x - c[:, None]) / ws[:, None], 0, 1) ** 0.75).max(0)
        _TONG[key] = np.maximum(t, 0.16 + 0.08 * _FIRE[(f + 5) % 32, :bw])
    return _TONG[key]

def _levels(u, big):
    """(przyciemnienie, szron, ogień, błysk) w chwili u – schodkowo."""
    if u < U_ANT:
        a = u / U_ANT
        return 0.34 * math.floor(a * 4) / 3.0 if a < 0.75 else 0.34, 0.50 * a, 0.0, 0.0
    if u < U_HIT:
        b = (u - U_ANT) / (U_HIT - U_ANT)
        return 0.40, (0.62 if b < 0.25 else _lerp(0.62, 0.34, (b - 0.25) / 0.75)), _lerp(0.25, 0.80, _eoc(b / 0.5)) if b < 0.5 else _lerp(0.80, 0.42, (b - 0.5) / 0.5), (1.0 if b < 0.2 else 0.5 if b < 0.4 else 0.0)
    if u < U_DEV:
        c = (u - U_HIT) / (U_DEV - U_HIT)
        fl = 0.0
        if big and 0.42 < c < 0.50: fl = 0.7
        return 0.42, 0.32 + 0.05 * math.sin(c * 12.0), 0.40 + 0.06 * math.sin(c * 20.0) + (0.25 if fl else 0.0), fl
    d = (u - U_DEV) / (U_OUT - U_DEV)
    return 0.42 * (1 - _eio(d / 0.85)), (0.32 * (1 - d / 0.55) if d < 0.45 else 0.0), (0.40 * (1 - d / 0.6) if d < 0.52 else 0.0), 0.0

def win_under(img, rects, tau, dur, big=False):
    u = _cl(tau / dur, 0.0, 0.9999); tq = int(tau * 14)
    for k, (x, y, w, h) in enumerate(rects):
        uk = _uk(u, k)
        dim, frost, fire, flash = _levels(uk, big)
        if dim <= 0.004 and frost <= 0 and fire <= 0: continue
        bw, bh = (w + PX - 1) // PX, (h + PX - 1) // PX
        xx, yy, fr = _grid(bw, bh)
        reg = img[y:y + h, x:x + w]
        # 1) przyciemnienie z zielonym tonem (schodkowe)
        out = reg.astype(np.float32) * (1 - dim) + np.array(DEEP, np.float32) * (dim * 0.55)
        ov = np.zeros((bh, bw, 3), np.float32); al = np.zeros((bh, bw), np.float32)
        xi, yi = xx.astype(np.int32), yy.astype(np.int32)
        # 2) szron: kolce lodu rosną od krawędzi, jasna obwódka, kreskowanie kryształu, rzadkie skrzenie
        if frost > 0:
            fm = fr < frost
            inner = fm.copy(); inner[1:, :] &= fm[:-1, :]; inner[:-1, :] &= fm[1:, :]; inner[:, 1:] &= fm[:, :-1]; inner[:, :-1] &= fm[:, 1:]
            rim = fm & ~inner
            ov[fm] = (96, 172, 128); al[fm] = 0.55
            hat = fm & (((xi + yi) % 4) == 0); ov[hat] = LIGHT; al[hat] = 0.55
            ov[rim] = PALE; al[rim] = 0.9
            sp = fm & (_HASH[(yi * 7 + tq * 3) % 256, (xi * 5 + k * 31) % 256] > 0.988)
            ov[sp] = WHITE; al[sp] = 1.0
        # 3) fala uderzenia – romb rozchodzący się ze środka
        if U_ANT <= uk < U_HIT + 0.06:
            b = (uk - U_ANT) / (U_HIT + 0.06 - U_ANT); r = b * (bw * 0.5 + bh * 0.5 + 2)
            dd = np.abs(xx - (bw - 1) / 2.0) + np.abs(yy - (bh - 1) / 2.0)
            ring = (dd >= r - 3) & (dd < r); ring2 = (dd >= r - 5) & (dd < r - 3)
            if flash > 0: ins = dd < r - 5; ov[ins] = ov[ins] * 0.4 + np.array(LIGHT, np.float32) * 0.6; al[ins] = np.maximum(al[ins], 0.55 * flash)
            ov[ring2] = COLOR; al[ring2] = 0.85; ov[ring] = WHITE if b < 0.5 else LIGHT; al[ring] = 1.0
        elif flash > 0:
            ov[:] = ov * 0.5 + np.array(LIGHT, np.float32) * 0.5; al[:] = np.maximum(al, 0.45 * flash)
        if U_ANT <= uk < U_ANT + 0.09:                                                   # smugi pędu: dusza wyrywa się w górę
            b2 = (uk - U_ANT) / 0.09
            for q in range(7):
                sx_ = int(bw * (0.22 + 0.56 * _HASH[q * 9 + k, 3])); top = int(bh * (0.30 + 0.5 * b2 * _HASH[q, 77 + k])); bot = int(bh * (0.62 + 0.38 * (1 - b2)))
                ov[top:bot, sx_:sx_ + (2 if q % 3 == 0 else 1)] = PALE if b2 < 0.5 else LIGHT; al[top:bot, sx_:sx_ + (2 if q % 3 == 0 else 1)] = 1.0
        # 4) zielony ogień od dołu płytki: języki z ciemnym obrysem
        if fire > 0:
            hc = np.round(fire * bh * _tongues(bw, tq, k))                              # wysokość w blokach
            rb = (bh - 1 - yy)                                                           # wiersz od dołu
            fm = rb < hc[None, :]
            rel = rb / np.maximum(hc[None, :], 1.0)
            ov[fm] = MID; ov[fm & (rel < 0.62)] = COLOR; ov[fm & (rel < 0.34)] = LIGHT
            ov[fm & (rb < np.maximum(1, np.round(hc * 0.12))[None, :]) & (hc[None, :] > fire * bh * 0.5)] = PALE
            top = fm & (rb >= hc[None, :] - 1); ov[top] = DARK
            sid = fm.copy(); sid[:, 1:] &= fm[:, :-1]; sid[:, :-1] &= fm[:, 1:]; ov[fm & ~sid] = DARK      # boki języków
            al[fm] = 1.0
            cap = (~fm) & (rb < hc[None, :] + 1); ov[cap] = DEEP; al[cap] = np.maximum(al[cap], 0.85)   # obrys nad płomieniem
            emb = (~fm) & (rb < hc[None, :] + 7) & (rb > hc[None, :] + 1) & (_HASH[(yi + tq * 5) % 256, (xi * 3 + 11 + k * 17) % 256] > 0.93)
            ov[emb] = LIGHT; al[emb] = 1.0                                               # iskry nad językami
        A = np.repeat(np.repeat(al, PX, 0), PX, 1)[:h, :w, None]; O = np.repeat(np.repeat(ov, PX, 0), PX, 1)[:h, :w]
        out = out * (1 - A) + O * A
        m = _winmask(w, h)
        reg[m] = np.clip(out[m] + 0.5, 0, 255).astype(np.uint8)
    return img

# mini-dusze (ręcznie: 5x6 pikseli logicznych) – litery: o obrys, g zieleń, l jasna, e oko
_MINI = ["..ooo..", ".olllo.", "olelelo", "ollgllo", ".oglgo.", "..ogoo.", "...oo.."]
_MINI2 = [".oo.", "ollo", "oego", ".oo."]
def _mk(rows, dim=False):
    pal = {"o": VOID, "g": DARK if dim else COLOR, "l": COLOR if dim else LIGHT, "e": DEEP}
    h, w = len(rows), len(rows[0]); a = np.zeros((h * PX, w * PX, 4), np.uint8)
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch != ".": a[j * PX:(j + 1) * PX, i * PX:(i + 1) * PX] = pal[ch] + (255,)
    return a
_SPR = {"big": _mk(_MINI), "bigd": _mk(_MINI, True), "sm": _mk(_MINI2), "smd": _mk(_MINI2, True)}
def _spr(img, name, cx, cy):
    s = _SPR[name]; x = int(cx - s.shape[1] / 2) // PX * PX; y = int(cy - s.shape[0] / 2) // PX * PX
    C.blit_rgba(img, s, x, y)

_PR = np.random.RandomState(90210)
_WISP = _PR.rand(3, 12, 6)          # [pole, wisp, parametry]
_SPK = _PR.rand(3, 28, 5)           # [pole, iskra, parametry]
_RIB = _PR.rand(64)

def win_over(img, rects, tau, dur, big=False):
    u = _cl(tau / dur, 0.0, 0.9999); tq = int(tau * 14)
    cs = [(x + w / 2.0, y + h / 2.0) for (x, y, w, h) in rects]
    # ---- 1) wstęga dusz łącząca trzy pola (pleciona z 3 pasm, płynie od pierwszego do ostatniego pola)
    u0, u1 = U_ANT + 0.03, U_HIT + 0.02
    if LINE_FX and len(rects) > 1 and u >= u0 and u < 0.93:
        front = _cl((u - u0) / (u1 - u0)) if u < u1 else 1.0
        gone = _cl((u - U_DEV) / 0.12)                       # rozpad na końcu
        nst = 4 if big else 3; amp = 10.0 if big else 7.5
        segs = list(zip(cs, cs[1:])); tot = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in segs); done = 0.0
        for (ax, ay), (bx, by) in segs:
            L = math.hypot(bx - ax, by - ay); tx, ty = (bx - ax) / L, (by - ay) / L; nx, ny = -ty, tx
            n = int(L / PX)
            for i in range(n + 1):
                d = i * PX; sa = (done + d) / tot
                if sa > front: break
                if d < 44 or L - d < 44: continue             # nie zasłaniaj symboli
                env = min(1.0, (d - 44) / 14.0, (L - d - 44) / 14.0)
                for j in range(nst):
                    ph = 2 * math.pi * ((done + d) / 57.0 - tau * 1.6 + j / float(nst))
                    off = math.sin(ph) * amp * (0.45 + 0.55 * env); dep = math.cos(ph)
                    if gone > 0 and _RIB[(i * 7 + j * 13) % 64] < gone: continue
                    col = (LIGHT if dep > 0.35 else COLOR if dep > -0.35 else DARK)
                    px, py = ax + tx * d + nx * off, ay + ty * d + ny * off
                    _blk(img, px - 3, py - 3, 6 if dep > -0.2 else 3, VOID if False else col)
                    if dep > 0.8 and (i + tq) % 5 == 0: _blk(img, px, py - 3, 3, PALE)
            done += L
        if front < 1.0:                                       # czoło wstęgi: mini-dusza pędząca przez pola
            sa = front * tot; done = 0.0
            for (ax, ay), (bx, by) in segs:
                L = math.hypot(bx - ax, by - ay)
                if sa <= done + L:
                    f = (sa - done) / L; _spr(img, "big", ax + (bx - ax) * f, ay + (by - ay) * f); break
                done += L
        elif gone <= 0:                                       # mini-dusze jadące po wstędze
            for m in range(3 if big else 2):
                sa = ((tau * 0.55 + m / (3.0 if big else 2.0)) % 1.0) * tot; done = 0.0
                for (ax, ay), (bx, by) in segs:
                    L = math.hypot(bx - ax, by - ay)
                    if sa <= done + L:
                        d = sa - done
                        if 40 <= d <= L - 40: _spr(img, "sm", ax + (bx - ax) * d / L, ay + (by - ay) * d / L + math.sin(tau * 9 + m) * 4)
                        break
                    done += L
    # ---- 2) błysk ramek okien w chwili uderzenia
    for k, (x, y, w, h) in enumerate(rects):
        uk = _uk(u, k); b = (uk - U_ANT) / 0.075
        reps = [(b, 0)]
        if big:
            c = (uk - U_HIT) / (U_DEV - U_HIT); reps.append(((c - 0.42) / 0.10, 1))
        for b, _ in reps:
            if 0 <= b < 1:
                st = int(b * 4); o = 3 * st; col = (WHITE, PALE, LIGHT, COLOR)[st]
                for (rx, ry, rw, rh) in ((x - o - 3, y - o - 3, w + 2 * o + 6, 3), (x - o - 3, y + h + o, w + 2 * o + 6, 3), (x - o - 3, y - o, 3, h + 2 * o), (x + w + o, y - o, 3, h + 2 * o)):
                    x0, y0, x1, y1 = max(rx, 0), max(ry, 0), min(rx + rw, img.shape[1]), min(ry + rh, img.shape[0])
                    if x1 > x0 and y1 > y0: img[y0:y1, x0:x1] = col
    # ---- 3) mgła ścieląca się pod płytkami: kłęby, ząbkowana (ditherowana) tylko górna krawędź
    mist = _cl((u - U_ANT) / 0.1) * (1 - _cl((u - U_DEV) / 0.14))
    if mist > 0.05:
        dr = int(tau * 7)
        for k, (x, y, w, h) in enumerate(rects):
            nb = w // PX + 10
            for i in range(nb):
                f = (_FIRE[(k * 5 + 3) % 32, (i + dr) % 80] + _FIRE[(k * 5 + 4) % 32, (i + dr + 1) % 80] + _FIRE[(k * 5 + 5) % 32, (i // 3 + dr // 3) % 80] * 2) / 4.0
                edge = min(1.0, i / 4.0, (nb - 1 - i) / 4.0)
                hh = int(round((1.0 + 6.0 * f) * mist * edge))
                bx = x - 15 + i * PX; by = y + h + 9
                for j in range(hh):
                    topb = j == hh - 1
                    if topb and (i + dr) % 2: continue
                    _blk(img, bx, by - j * PX, 3, (150, 226, 170) if topb else (82, 150, 112), 0.75 if topb else 0.5)
    # ---- 4) iskry wybuchu
    ns = 28 if big else 16
    for k, (cx, cy) in enumerate(cs):
        uk = _uk(u, k)
        for rep in range(2 if big else 1):
            ub = U_ANT + 0.012 if rep == 0 else U_HIT + 0.42 * (U_DEV - U_HIT)
            age = (uk - ub) * dur / (dur / 2.0)                # w „sekundach” przy dur=2 (skaluje się z dur)
            if not (0 <= age < 0.62): continue
            for j in range(ns):
                p = _SPK[k, j]; life = 0.34 + 0.28 * p[2]
                if age > life: continue
                ang = 2 * math.pi * (j + p[0]) / ns; sp = 150 + 230 * p[1]
                dist = sp * (1 - math.exp(-4.2 * age)) / 4.2 * 2.1
                px = cx + math.cos(ang) * dist * 1.05; py = cy + math.sin(ang) * dist - 95 * age * age * (1.5 + p[3])
                r = age / life
                _blk(img, px - 3, py - 3, 6 if r < 0.45 else 3, WHITE if r < 0.18 else LIGHT if r < 0.45 else COLOR if r < 0.75 else DARK)
    # ---- 5) dusze wirujące spiralą w górę
    nw = 9 if big else 6
    rise = 300.0 if big else 250.0
    for k, (cx, cy) in enumerate(cs):
        uk = _uk(u, k)
        for j in range(nw):
            p = _WISP[k, j]
            ub = U_ANT + 0.02 + (0.44 if j else 0.0) * ((j - 1) / max(nw - 2, 1) if j else 0) + 0.02 * p[0]; life = 0.30 + 0.08 * p[1]
            a = (uk - ub) / life
            if not (0 <= a < 1): continue
            dirn = 1 if (j + k) % 2 else -1; w0 = 2 * math.pi * (1.6 + 0.5 * p[2]); ph0 = 2 * math.pi * p[3]
            def pos(aa):
                R = 26 + 30 * aa + 8 * p[4]
                ang = dirn * w0 * aa + ph0
                return cx + R * math.sin(ang), cy + 18 - rise * (aa ** 0.85) - 10 * p[5], math.cos(ang)
            hx, hy, dep = pos(a)
            for q in range(18, 0, -1):                         # ogon – wcześniejsze położenia (od końca, głowa na wierzchu)
                aa = a - q * 0.009
                if aa < 0: continue
                tx_, ty_, td = pos(aa)
                fat = q < 9 and a < 0.8
                _blk(img, tx_ - (3 if fat else 0), ty_ - (3 if fat else 0), 6 if fat else 3, (LIGHT if q < 5 else COLOR if q < 12 else DARK) if td > -0.3 else (MID if q < 8 else DARK))
            if a < 0.72: _spr(img, "big" if dep > -0.3 else "bigd", hx, hy)
            elif a < 0.9: _spr(img, "sm" if dep > -0.3 else "smd", hx, hy)
            else: _blk(img, hx - 3, hy - 3, 3, COLOR)
    return img

if __name__ == "__main__":
    import time
    from PIL import Image
    b = base(); Image.fromarray(b, "RGBA").save(os.path.join(C.MOCK, "symbols", "final", "soul.png"))
    print("base", b.shape[1], "x", b.shape[0], "-> symbols/final/soul.png")
    t = time.time(); f = _frames(False); g = _frames(True); print("klatki", f.shape, "%.1f s" % (time.time() - t))
    assert (win_sprite(1.999, 2.0, 0)[..., 3] > 0).sum() > 0
    # zgodność końca pokazu ze spoczynkiem: ostatnia klatka = base wyśrodkowany
    last = win_sprite(1.999, 2.0, 2); H, W = last.shape[:2]; bh, bw = b.shape[:2]
    y0, x0 = (H - bh) // 2, (W - bw) // 2
    print("koniec == base:", np.array_equal(last[y0:y0 + bh, x0:x0 + bw], b), "kanwa", W, "x", H)
