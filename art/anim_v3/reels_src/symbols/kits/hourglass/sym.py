"""Zestaw symbolu KLEPSYDRA (bursztyn): grafika + animacja wygranej „czas się cofa”.
Kontrakt: ID, COLOR, base(), idle(t, cell), win_sprite(tau, dur, k, big), win_under(...), win_over(...).
Przebieg pokazu (u = tau/dur): 0-15% zapowiedź (drżenie, żar) | 15-30% uderzenie (obrót o 180°, błysk)
| 30-80% piasek sypie W GÓRĘ, wir ziaren, ziarna lecą do tabliczki czasu | 80-100% wygaszenie do stanu spoczynku."""
import sys, os, math, pickle, atexit
import numpy as np, cv2
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path: sys.path.insert(0, HERE)
import importlib.util as _ilu
_spec = _ilu.spec_from_file_location("hourglass_art", os.path.join(HERE, "art.py")); art = _ilu.module_from_spec(_spec); _spec.loader.exec_module(art)
import common as C

ID = "hourglass"
COLOR = C.SYM_COLOR[ID]                     # (236, 128, 44)
# Taśmy do gry (art/anim_v3/reels_win.py): LINE_FX = False wyłącza efekty łączące linię / całą planszę
# (gra rysuje je natywnie); True = zachowanie jak w makiecie.
LINE_FX = True
A_DEEP = (58, 24, 12); A_DARK = (138, 60, 16); A_MID = COLOR; A_LIGHT = (255, 176, 80); A_PALE = (255, 226, 164); A_WHITE = (255, 246, 220)
VOID = (0x1b, 0x1a, 0x1d)
TOP0, BOT0 = 0.75, 0.25                     # stan spoczynku: dużo piasku u góry (dużo czasu)
NQ = 16                                     # kroki poziomu piasku przy cofaniu
TIMER_C = (435, 1076)                       # środek tabliczki czasu pod bębnami
T_A, T_FLIP, T_C0, T_C1 = 0.15, 0.12, 0.30, 0.80
STAG = 0.03                                 # przesunięcie fazy obrotu na kolejnych polach

# ---------------- klatki symbolu (cache w pamięci i na dysku) ----------------
_CACHE_P = os.path.join(C.CACHE, "hourglass_frames.cache")
_SIG = (os.path.getmtime(os.path.join(HERE, "art.py")), os.path.getsize(os.path.join(HERE, "art.py")))
_frames = {}; _dirty = [False]
try:
    with open(_CACHE_P, "rb") as fh:
        sig, d = pickle.load(fh)
        if sig == _SIG: _frames = d
except Exception: pass
def _save():
    if _dirty[0]:
        try:
            with open(_CACHE_P, "wb") as fh: pickle.dump((_SIG, _frames), fh, protocol=4)
        except Exception: pass
atexit.register(_save)
def _frame(rot, top, bot):
    key = (int(round(rot)), round(top, 4), round(bot, 4))
    f = _frames.get(key)
    if f is None:
        fr = art.render(key[0], top, bot)
        f = dict(rgb=fr.rgb, a=fr.a, sand=fr.sand, sidx=fr.sidx, body=fr.body); _frames[key] = f; _dirty[0] = True
    o = art.Frame(); o.rgb, o.a, o.sand, o.sidx, o.body = f["rgb"], f["a"], f["sand"], f["sidx"], f["body"]
    return o

def _surf_top(top): return art.INNER_TOP[1] - (art.INNER_TOP[1] - art.INNER_TOP[0]) * (top ** 0.72)
def _peak_bot(bot): return art.INNER_BOT[1] - (art.INNER_BOT[1] - art.INNER_BOT[0]) * (bot ** 0.62) - 0.6
def _stream_down(top, bot, ph):
    """Cienka struga w dół (spoczynek): jedna kolumna, kreski schodzą."""
    y1 = int(_peak_bot(bot)) + 1
    return [(26, y, 3 if (y - ph) % 4 == 0 else 2) for y in range(24, y1 + 1)]
def _stream_up(top, bot, ph):
    """Gruba struga w górę (cofanie): dwie kolumny, jasne kreski wędrują do góry, fontanna nad powierzchnią."""
    y0 = int(math.floor(_surf_top(top))) + 1; y1 = int(_peak_bot(bot)) + 2
    out = []
    for y in range(y0, y1 + 1):
        b = (y + ph) % 3 == 0
        out.append((25, y, 4 if b else 3)); out.append((26, y, 3 if b else 4))
    j = ph % 4
    out += [(25 - (j == 1), y0 - 1 - (j % 2), 4), (26 + (j == 2), y0 - 1 - ((j + 1) % 2), 4), (25 + (j == 3), y0 - 3 + (j == 0), 3)]
    return out

_BASE = {}
def _base_pack():
    if "rgba" not in _BASE:
        f = _frame(0, TOP0, BOT0)
        full = art.compose(f, stream=_stream_down(TOP0, BOT0, 0))
        ys, xs = np.where(full[..., 3] > 0)
        _BASE["box"] = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
        x0, y0, x1, y1 = _BASE["box"]; _BASE["rgba"] = np.ascontiguousarray(full[y0:y1, x0:x1])
        _BASE["cx"] = (x0 + x1) / 2.0; _BASE["cy"] = (y0 + y1) / 2.0; _BASE["full"] = full.shape[:2]
    return _BASE
def base():
    return _base_pack()["rgba"].copy()
_IDLE = {}
def idle(t, cell):
    """Spoczynek: ziarna spadają strugą (kreski schodzą co 0,12 s; pola mają różne fazy)."""
    ph = int(t / 0.12 + cell * 1.7) % 4
    if ph not in _IDLE:
        b = _base_pack(); x0, y0, x1, y1 = b["box"]
        _IDLE[ph] = np.ascontiguousarray(art.compose(_frame(0, TOP0, BOT0), stream=_stream_down(TOP0, BOT0, ph))[y0:y1, x0:x1])
    return _IDLE[ph]

# ---------------- stan animacji ----------------
def _cl(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def _state(u, k, big):
    """Parametry symbolu w chwili u (0..1) dla pola k."""
    fl = T_FLIP * (1.25 if big else 1.0); turns = 540.0 if big else 180.0
    u0 = T_A + STAG * k; u1 = u0 + fl                      # obrót [u0, u1]
    st = dict(rot=0, top=TOP0, bot=BOT0, glow=0, flash=0.0, dx=0, dy=0, scale=1.0, stream=None, ghosts=[], upright=True)
    if u < u0:                                             # zapowiedź: drżenie narasta, struga gaśnie, żar
        p = u / u0
        amp = 0 if p < 0.25 else 3
        st["dx"] = amp * (1 if int(u * 60) % 2 else -1) * (2 if p > 0.75 else 1) // (1 if p > 0.5 else 2 if amp else 1)
        st["dy"] = 3 if p > 0.7 else 0                    # przysiad przed skokiem
        st["glow"] = 1 if p > 0.45 else 0
        st["stream"] = ("down", int(u * 40)) if p < 0.35 else None
        return st
    if u < u1:                                             # obrót ze skokiem
        p = (u - u0) / fl
        ang = turns * C.ease_out_back(p, 2.2)
        q = int(round(ang / 15.0)) * 15
        land = ang >= turns - 1e-6 or q >= turns          # doszedł do pionu (potem przeskok i powrót)
        if q >= turns:
            st["rot"] = int(q - turns) % 180; st["top"], st["bot"] = BOT0, TOP0   # piasek już po nowej stronie
        else:
            st["rot"] = q % 360
            if st["rot"] >= 180:                           # druga połowa pełnego obrotu = ten sam kształt, piasek zamieniony
                st["rot"] -= 180; st["top"], st["bot"] = BOT0, TOP0
        st["upright"] = st["rot"] == 0
        st["dy"] = -int(round(18 * math.sin(math.pi * min(p * 1.15, 1.0)) / 3.0)) * 3
        st["glow"] = 2
        st["scale"] = 1.0 + (0.16 if big else 0.12) * math.sin(math.pi * min(p * 1.1, 1.0))
        st["flash"] = 1.0 if p > 0.62 and p < 0.80 else 0.55 if p >= 0.80 else 0.0
        for g, al in ((30, 0.34), (60, 0.16)):
            ga = q - g
            if ga >= 0 and p < 0.85: st["ghosts"].append((ga % 180, al))
        return st
    c0 = max(T_C0, u1)
    if u < T_C1:                                           # cofanie czasu: piasek w górę
        p = _cl((u - c0) / (T_C1 - 0.02 - c0))
        e = C.ease_in_out(p)
        i = int(round(e * NQ)); top = BOT0 + (TOP0 - BOT0) * i / NQ
        st["top"], st["bot"] = top, 1.0 - top
        st["flash"] = max(0.0, 0.45 - (u - u1) * 9.0) if u - u1 < 0.05 else 0.0
        st["glow"] = 2 if (int(u * 100 / 4) % 3 == 0) else 1
        st["dy"] = -6 - (3 if int(u * 50 + k * 2) % 6 < 3 else 0)            # lewitacja, schodkowe kołysanie
        st["stream"] = ("up", int(u * dur_ticks[0]))
        st["scale"] = 1.0 + max(0.0, 0.08 - (u - u1) * 1.6)
        ech = []
        for j in range(3 if big else 2):                   # impulsy co 0,11 u
            q = ((u - c0) / 0.11 - j * 0.5) % 1.0
            if c0 + 0.02 < u < T_C1 - 0.12: ech.append((int(q * 48) // 3 * 3 + 6, round((1 - q) * 0.30 * 4) / 4.0))
        st["echo"] = [e for e in ech if e[1] > 0]
        return st
    p = (u - T_C1) / (1.0 - T_C1)                          # wygaszenie
    st["glow"] = 1 if p < 0.3 else 0
    st["dy"] = -3 if p < 0.2 else 3 if p < 0.34 else 0     # opada i lekko przysiada
    st["stream"] = ("down", int(u * 40)) if p > 0.34 else None
    return st
dur_ticks = [70]

CAN_W, CAN_H = 204, 228
def _place(canvas, spr, cx, cy, alpha=1.0):
    h, w = spr.shape[:2]; x = int(round(cx - w / 2.0)); y = int(round(cy - h / 2.0))
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, canvas.shape[1]), min(y + h, canvas.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if alpha >= 0.999 and not canvas[y0:y1, x0:x1, 3].any():      # puste płótno: zwykła kopia
        canvas[y0:y1, x0:x1] = spr[y0 - y:y1 - y, x0 - x:x1 - x]; return
    s = spr[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32); d = canvas[y0:y1, x0:x1].astype(np.float32)
    sa = s[..., 3:4] / 255.0 * alpha; da = d[..., 3:4] / 255.0
    oa = sa + da * (1 - sa)
    rgb = (s[..., :3] * sa + d[..., :3] * da * (1 - sa)) / np.clip(oa, 1e-4, 1)
    canvas[y0:y1, x0:x1, :3] = np.clip(rgb + 0.5, 0, 255).astype(np.uint8); canvas[y0:y1, x0:x1, 3] = np.clip(oa[..., 0] * 255 + 0.5, 0, 255).astype(np.uint8)

_SPR = {}
def _sprite(rot, top, bot, glow, flash, stream):
    """RGBA pełnego płótna (środek klepsydry w spoczynku = środek zwracanego obrazu)."""
    key = (rot, round(top, 4), glow, round(flash, 2), stream)
    s = _SPR.get(key)
    if s is None:
        st = None
        if stream and rot == 0:
            st = _stream_up(top, bot, stream[1]) if stream[0] == "up" else _stream_down(top, bot, stream[1])
        full = art.compose(_frame(rot, top, bot), glow=glow, flash=flash, stream=st)
        b = _base_pack(); H, W = full.shape[:2]
        # przytnij tak, by środek spoczynkowej klepsydry wypadł w środku
        hx = int(min(b["cx"], W - b["cx"])); hy = int(min(b["cy"], H - b["cy"]))
        s = np.ascontiguousarray(full[int(b["cy"] - hy):int(b["cy"] + hy), int(b["cx"] - hx):int(b["cx"] + hx)])
        if len(_SPR) > 600: _SPR.clear()
        _SPR[key] = s
    return s

def win_sprite(tau, dur, k, big):
    u = _cl(tau / dur); dur_ticks[0] = int(round(34 * dur))        # struga: ok. 34 kroki/s niezależnie od dur
    st = _state(u, k, big)
    stream = None
    if st["stream"]:
        stream = (st["stream"][0], st["stream"][1] % (3 if st["stream"][0] == "up" else 4) if st["stream"][0] == "down" else st["stream"][1] % 12)
    canvas = np.zeros((CAN_H, CAN_W, 4), np.uint8)
    cx, cy = CAN_W / 2.0 + st["dx"], CAN_H / 2.0 + st["dy"]
    for ga, al in st["ghosts"][::-1]:                      # smuga obrotu
        g = _sprite(ga, TOP0, BOT0, 2, 0.7, None)
        _place(canvas, g, cx, cy, al)
    for off, al in st.get("echo", []):                     # echa czasu: kopie odpływają w górę i gasną
        _place(canvas, _sprite(0, st["top"], st["bot"], 2, 0.55, None), cx, cy - off, al)
    spr = _sprite(st["rot"], st["top"], st["bot"], st["glow"], st["flash"], stream)
    if abs(st["scale"] - 1.0) > 0.015:
        sc = round(st["scale"] * 24) / 24.0
        spr = cv2.resize(spr, None, fx=sc, fy=sc, interpolation=cv2.INTER_NEAREST)
    _place(canvas, spr, cx, cy)
    return canvas

# ---------------- rysowanie w panelu ----------------
def _blk(img, x, y, col, s=3, a=1.0):
    x = int(x) // 3 * 3; y = int(y) // 3 * 3
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + s, img.shape[1]), min(y + s, img.shape[0])
    if x1 <= x0 or y1 <= y0: return
    if a >= 0.999: img[y0:y1, x0:x1] = col
    else: img[y0:y1, x0:x1] = (img[y0:y1, x0:x1] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)

_MASKS = {}
def _mask(w, h):
    m = _MASKS.get((w, h))
    if m is None:
        m = np.ones((h, w), bool)
        for yy in range(12):
            cut = ((12 - yy - 1) // 3 + 1) * 3
            m[yy, :cut] = False; m[yy, w - cut:] = False; m[h - 1 - yy, :cut] = False; m[h - 1 - yy, w - cut:] = False
        er = cv2.erode(m.astype(np.uint8), np.ones((7, 7), np.uint8), borderValue=0) > 0
        _MASKS[(w, h)] = m = (m, m & ~er)
    return m
_GR = {}
def _grid(w, h):
    if (w, h) not in _GR: _GR[(w, h)] = np.mgrid[0:h, 0:w].astype(np.float32)
    return _GR[(w, h)]
def _in_rects(x, y, rects, pad=0):
    for rx, ry, rw, rh in rects:
        if rx - pad <= x < rx + rw + pad and ry - pad <= y < ry + rh + pad: return True
    return False
def _centers(rects): return [(x + w / 2.0, y + h / 2.0) for x, y, w, h in rects]
def _env(u, a0, a1, b0, b1):
    """Obwiednia schodkowa 0..1: narasta a0->a1, trzyma, gaśnie b0->b1 (4 poziomy)."""
    v = _cl((u - a0) / max(a1 - a0, 1e-6)) if u < a1 else 1.0 - _cl((u - b0) / max(b1 - b0, 1e-6))
    return round(v * 4) / 4.0
def _hit_u(k, big): return T_A + STAG * k + T_FLIP * (1.25 if big else 1.0) * 0.66      # chwila błysku pola k

_RS = np.random.RandomState(4107)
_R = dict(streak_x=_RS.rand(3, 14), streak_v=_RS.uniform(0.9, 2.0, (3, 14)), streak_l=_RS.randint(3, 9, (3, 14)) * 3, streak_o=_RS.rand(3, 14),
          b_ang=_RS.uniform(0, 2 * math.pi, (3, 44)), b_v=_RS.uniform(55, 170, (3, 44)), b_life=_RS.uniform(0.6, 1.0, (3, 44)), b_big=_RS.rand(3, 44) < 0.3,
          s_s=_RS.rand(110), s_ph=_RS.uniform(0, 2 * math.pi, 110), s_off=_RS.uniform(-6, 6, 110), s_big=_RS.rand(110) < 0.22,
          v_ph=_RS.uniform(0, 2 * math.pi, 96), v_r=_RS.uniform(0.86, 1.14, 96), v_w=_RS.uniform(0.8, 1.25, 96), v_big=_RS.rand(96) < 0.25,
          t_u=_RS.rand(3, 16), t_side=_RS.uniform(-1, 1, (3, 16)), t_jx=_RS.uniform(-70, 70, (3, 16)), t_sx=_RS.uniform(-22, 22, (3, 16)))

def _path(rects):
    """Łamana przez środki trzech pól, wydłużona poza końce; zwraca funkcję s(0..1) -> (x, y, nx, ny)."""
    c = _centers(rects); (x0, y0), (x2, y2) = c[0], c[-1]
    L = math.hypot(x2 - x0, y2 - y0) or 1.0; dx, dy = (x2 - x0) / L, (y2 - y0) / L; ext = 78.0
    ax, ay = x0 - dx * ext, y0 - dy * ext; tot = L + 2 * ext
    def f(s): return ax + dx * tot * s, ay + dy * tot * s, -dy, dx
    return f, (dx, dy), L

def _stream_grains(rects, u, big):
    """Struga piasku łącząca pola: wąż, który omija symbole (górą, dołem, górą) i przecina listwy między polami.
    Ziarna płyną wstecz (od ostatniego pola do pierwszego). Zwraca listę (x, y, kolor, rozmiar)."""
    amp = _env(u, 0.27, 0.36, 0.74, 0.86)
    if amp <= 0: return []
    f, _, L = _path(rects); n = 150 if big else 100; out = []
    ext = 78.0; tot = L + 2 * ext; pitch = L / 2.0                   # odległość między środkami pól
    A = 71.0 + 3.0 * math.sin(u * 20)
    for i in range(n):
        if (i % 10) / 10.0 >= amp: continue
        lane = i % 3
        s = (_R["s_s"][i % 110] + (i // 110) * 0.37 - u * 1.25 * (1.0 + 0.12 * lane)) % 1.0
        x, y, nx, ny = f(s)
        d = s * tot - ext                                          # odległość od środka pierwszego pola wzdłuż linii
        wob = -A * math.cos(math.pi * d / pitch)                   # w środkach pól maksymalne wychylenie (na przemian)
        edge = min(s, 1 - s) / 0.08
        if edge < 1: wob *= edge
        wob += (lane - 1) * 6.0 + _R["s_off"][i % 110] * 0.5
        col = A_WHITE if i % 9 == 0 else A_PALE if i % 3 == 0 else A_LIGHT if i % 2 else A_MID
        if edge < 1: col = A_DARK if edge < 0.5 else A_MID
        out.append((x + nx * wob, y + ny * wob, col, (6 if (i % 3 != 2) else 3) if edge >= 0.6 else 3))
    return out

def win_under(img, rects, tau, dur, big):
    u = _cl(tau / dur)
    for j, (x, y, w, h) in enumerate(rects):
        sub = img[y:y + h, x:x + w]; m, _ = _mask(w, h); hu = _hit_u(j, big)
        # 1) barwa płytki: żar narasta, błysk przy uderzeniu, ciemny bursztyn podczas cofania, wygaszenie
        if u < hu:
            a = round(_cl(u / hu) * 4) / 4.0 * 0.34; col = A_DARK
        elif u < hu + 0.07:
            p = (u - hu) / 0.07; a = 0.88 if p < 0.35 else 0.62 if p < 0.7 else 0.42; col = (255, 206, 128) if p < 0.35 else A_LIGHT
        else:
            a = 0.50 * _env(u, hu, hu, 0.80, 1.0); col = A_DEEP
        if a > 0.01:
            sub[m] = (sub[m].astype(np.float32) * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)
        # 1b) schodkowa poświata bursztynu pod symbolem (romby), pulsuje
        ga = _env(u, hu, hu + 0.03, 0.78, 0.90)
        if ga > 0:
            yy_, xx_ = _grid(w, h); pul = 1.0 + 0.10 * (1 if int(u * dur * 6) % 2 else 0)
            dd = np.abs(xx_ - w / 2.0) / (w * 0.5) + np.abs(yy_ - h / 2.0) / (h * 0.5)
            for thr, al in ((0.95, 0.16), (0.68, 0.20), (0.42, 0.24)):
                sel = m & (dd < thr * pul)
                sub[sel] = (sub[sel].astype(np.float32) * (1 - al * ga) + np.array(A_MID, np.float32) * al * ga).astype(np.uint8)
        # 2) smugi piasku lecące w górę po płytce (kolumny kresek, jasne czoło)
        amp = _env(u, hu + 0.04, hu + 0.10, 0.76, 0.88)
        if amp > 0:
            ns = 14 if big else 11
            for i in range(ns):
                if i / ns >= amp: continue
                sx = 9 + int(_R["streak_x"][j][i] * (w - 24)) // 3 * 3; L = int(_R["streak_l"][j][i]) + 9
                span = h + L; yy = int(h - ((_R["streak_o"][j][i] + u * 2.1 * _R["streak_v"][j][i]) % 1.0) * span) // 3 * 3
                wide = 6 if i % 4 == 0 else 3
                y0 = max(yy, 0); y1 = min(yy + L, h)
                if y1 > y0:
                    seg = sub[y0:y1, sx:sx + wide]; mm = m[y0:y1, sx:sx + wide]
                    fade = np.linspace(0.85, 0.15, L)[y0 - yy:y1 - yy]; fade = (np.round(fade * 4) / 4.0)[:, None, None]
                    blend = seg.astype(np.float32) * (1 - fade) + np.array(A_MID, np.float32) * fade
                    seg[mm] = blend.astype(np.uint8)[mm]
                    if 0 <= yy < h - 3 and m[yy, sx]: sub[yy:yy + 3, sx:sx + wide][m[yy:yy + 3, sx:sx + wide]] = A_PALE if i % 2 else A_LIGHT
    return img

def win_over(img, rects, tau, dur, big):
    u = _cl(tau / dur); cs = _centers(rects)
    # 1) ramki okien w bursztynie (pulsują, przy uderzeniu białe)
    for j, (x, y, w, h) in enumerate(rects):
        hu = _hit_u(j, big); _, ring = _mask(w, h)
        if u < hu: a = 0.9 if u > hu * 0.45 else 0.0; col = A_DARK if int(u * 40) % 2 else A_MID
        elif u < hu + 0.06: a = 1.0; col = A_WHITE
        elif 0.775 <= u < 0.815: a = 1.0; col = A_WHITE                 # „czas wrócił”: ostatni błysk ramek
        elif u < 0.86: a = 1.0; col = A_LIGHT if int(u * dur * 8) % 2 else A_MID
        elif u < 0.95: a = 0.6; col = A_DARK
        else: a = 0.0
        if a > 0:
            sub = img[y:y + h, x:x + w]
            sub[ring] = (sub[ring] * (1 - a) + np.array(col, np.float32) * a).astype(np.uint8)
    # 2) struga-wąż między polami (nad wszystkim; omija symbole)
    if LINE_FX:
        for gx, gy, col, sz in _stream_grains(rects, u, big): _blk(img, gx, gy, col, sz)
    # 3) wir wokół trzech pól, przeciwnie do wskazówek zegara: komety z długimi ogonami + luźne ziarna
    amp = _env(u, 0.29, 0.38, 0.72, 0.86)
    if LINE_FX and amp > 0:
        f, (dx, dy), L = _path(rects); mx = sum(c[0] for c in cs) / 3.0; my = sum(c[1] for c in cs) / 3.0
        a_ax = L / 2.0 + 112.0; b_ax = 112.0
        def pt(ph, r): 
            ex, ey = math.cos(ph) * a_ax * r, -math.sin(ph) * b_ax * r
            return mx + dx * ex - dy * ey, my + dy * ex + dx * ey
        narm = 7 if big else 5; ntail = 22 if big else 16
        for a_i in range(narm):
            if a_i / narm >= amp: continue
            ph0 = a_i * 2 * math.pi / narm + u * (8.5 if big else 7.0) + 0.6 * math.sin(a_i * 1.7)
            r0 = 1.0 + 0.07 * math.sin(a_i * 2.3 + u * 6)
            for tr in range(ntail, -1, -1):
                q = tr / float(ntail)
                px_, py_ = pt(ph0 - tr * 0.045, r0 + 0.012 * math.sin(tr * 1.9 + a_i))
                col = A_WHITE if tr == 0 else A_PALE if q < 0.2 else A_LIGHT if q < 0.45 else A_MID if q < 0.75 else A_DARK
                sz = 12 if tr == 0 else 9 if q < 0.25 else 6 if q < 0.7 else 3
                _blk(img, px_ - sz // 2, py_ - sz // 2, col, sz)
        n = 60 if big else 34
        for i in range(n):
            if (i % 8) / 8.0 >= amp: continue
            px_, py_ = pt(_R["v_ph"][i] + u * 5.5 * _R["v_w"][i], _R["v_r"][i] * (1.0 + 0.05 * math.sin(u * 14 + i)))
            _blk(img, px_, py_, A_LIGHT if i % 3 else A_PALE, 3)
    # 4) uderzenie: fala (romb) + rozprysk ziaren, które zwalniają i odpływają W GÓRĘ
    for j, (cx, cy) in enumerate(cs):
        hu = _hit_u(j, big); p = (u - hu) / 0.13
        if 0 <= p < 1:
            for ring_i in range(2 if big else 1):
                pp = p - ring_i * 0.22
                if pp < 0: continue
                rad = 36 + (250 if big else 190) * C.ease_out_cubic(pp); col = A_WHITE if pp < 0.25 else A_LIGHT if pp < 0.6 else A_DARK
                nseg = int(rad / 9)
                for q in range(nseg):
                    if pp > 0.55 and q % 2: continue
                    a_ = q * 9.0; b_ = rad - a_
                    for sx, sy in ((1, 1), (1, -1), (-1, 1), (-1, -1)): _blk(img, cx + sx * a_, cy + sy * b_, col, 6 if pp < 0.6 else 3)
        p = (u - hu) / 0.05
        if 0 <= p < 1:                                      # gwiazda błysku
            Ls = int((54 if big else 42) * (0.6 + 0.4 * p)) // 3 * 3
            for d in range(-Ls, Ls + 1, 3):
                col = A_WHITE if abs(d) < Ls * 0.6 else A_PALE
                _blk(img, cx + d, cy, col, 3); _blk(img, cx, cy + d, col, 3)
            for d in range(-Ls // 2, Ls // 2 + 1, 3): _blk(img, cx + d, cy + d, A_PALE, 3); _blk(img, cx + d, cy - d, A_PALE, 3)
        nb = 44 if big else 28
        for i in range(nb):
            life = 0.34 * _R["b_life"][j][i]; p = (u - hu) / life
            if not 0 <= p < 1: continue
            e = C.ease_out_cubic(p); v = _R["b_v"][j][i] * (1.25 if big else 1.0); ang = _R["b_ang"][j][i]
            px_ = cx + math.cos(ang) * v * e; py_ = cy + math.sin(ang) * v * e * 0.9 - 120.0 * p * p
            col = A_WHITE if p < 0.15 else A_PALE if p < 0.35 else A_LIGHT if p < 0.6 else A_MID if p < 0.82 else A_DARK
            _blk(img, px_, py_, col, (9 if p < 0.25 else 6) if _R["b_big"][j][i] else (6 if p < 0.45 else 3))
    if 0.775 <= u < 0.84:
        p = (u - 0.775) / 0.065; Ls = int(18 + 18 * p) // 3 * 3
        for cx, cy in cs:
            for d in range(-Ls, Ls + 1, 3):
                col = A_WHITE if p < 0.5 else A_PALE
                _blk(img, cx + d, cy - 60, col, 3); _blk(img, cx, cy - 60 + d, col, 3)
    # 5) ziarna czasu lecą łukiem do tabliczki pod bębnami; przy trafieniu iskra i mrugnięcie tabliczki
    nt = (16 if big else 9) if LINE_FX else 0; hits = 0
    for j, (cx, cy) in enumerate(cs):
        for i in range(nt):
            ul = 0.40 + 0.38 * _R["t_u"][j][i]; fl = 0.17; p = (u - ul) / fl
            tx, ty = TIMER_C[0] + _R["t_jx"][j][i], TIMER_C[1] - 30
            if 0 <= p < 1:
                e = C.ease_in_cubic(p) * 0.65 + p * 0.35
                sx0, sy0 = cx + _R["t_sx"][j][i], cy - 40
                kx = (sx0 + tx) / 2.0 + _R["t_side"][j][i] * 150.0; ky = min(sy0, ty) - 90.0
                for tr in range(4):
                    q = max(e - tr * 0.035, 0.0)
                    px_ = (1 - q) ** 2 * sx0 + 2 * (1 - q) * q * kx + q * q * tx; py_ = (1 - q) ** 2 * sy0 + 2 * (1 - q) * q * ky + q * q * ty
                    _blk(img, px_, py_, (A_WHITE, A_LIGHT, A_MID, A_DARK)[tr], 6 if tr == 0 else 3)
            elif 1 <= p < 1.5:
                hits += 1; q = (p - 1) / 0.5
                for d in range(4):
                    ang = d * math.pi / 2 + i; rr = 6 + 18 * q
                    _blk(img, tx + math.cos(ang) * rr, ty + math.sin(ang) * rr * 0.6 - 6 * q, A_PALE if q < 0.5 else A_MID, 3)
    if hits:                                                # tabliczka czasu: bursztynowe narożniki mrugają przy trafieniach
        x0, y0, x1, y1 = TIMER_C[0] - 132, TIMER_C[1] - 36, TIMER_C[0] + 132, TIMER_C[1] + 36
        col = A_LIGHT if hits > 1 else A_MID
        for d in range(0, 30, 3):
            for (bx, by, sx, sy) in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
                _blk(img, bx + sx * d, by, col, 3); _blk(img, bx, by + sy * d, col, 3)
    return img

if __name__ == "__main__":
    from PIL import Image
    b = base(); Image.fromarray(b, "RGBA").save(os.path.join(os.path.dirname(os.path.dirname(HERE)), "final", "hourglass.png"))
    print("base", b.shape[1], "x", b.shape[0]); _save()
