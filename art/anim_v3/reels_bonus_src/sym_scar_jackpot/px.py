"""Wspólna maszyneria taśm symboli bonusowych (szkic poza repo).
Rysujemy na siatce pikseli logicznych (1 lp = 3 px źródła panelu = 1,79 px gry), płótno LW x LH lp,
środek pola w (CX, CY). Wynik -> płótno gry 420x480 (środek pola 210,210) filtrem BOX, jak art/anim_v3/reels_win.py.
"""
import math
import numpy as np
import cv2
from PIL import Image

S = 519.0 / 869.0
K = 3.0 * S                               # px gry na piksel logiczny
LW, LH, CX, CY = 236, 270, 118, 118       # płótno logiczne; (CX, CY) = środek pola (granica pikseli)
GW, GH, AX, AY = 420, 480, 210.0, 210.0   # płótno gry i punkt zaczepienia (jak istniejące taśmy)
TW, TH = 44, 50                           # okno pola w lp (132 x 150 px źródła)
TX0, TY0 = CX - TW // 2, CY - TH // 2
FPS, NFR = 30, 60


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(*hs):
    return [hexc(h) for h in hs]


VOID = hexc('1b1a1d')
DEEP = hexc('0d0c0f')
BONE = ramp('#5d4a52', '#8a6a6c', '#b18b8b', '#d8b5b5', '#f3d8d8')
BLOOD = ramp('#2e0f13', '#5e1418', '#8c181b', '#b01d1d', '#d6453c')
GOLDB = ramp('#3e2a14', '#7a5420', '#b0822e', '#dcb048', '#f8e490')
FIRE = ramp('#b8201f', '#e2571e', '#f59a2a', '#fbd35a', '#fff4c0')
FLESH = ramp('#3a1a22', '#5a2a36', '#8c4850', '#b86e68', '#d89a88')
WHITE = (255, 248, 226)


def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def smooth(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


def ease_out(x, p=3):
    x = clamp(x)
    return 1 - (1 - x) ** p


def ease_back(x, s=1.9):
    x = clamp(x)
    return 1 + (s + 1) * (x - 1) ** 3 + s * (x - 1) ** 2


def win_mask():
    """Maska okna pola ze ściętymi rogami (schodki 4,3,2,1 lp) na pełnym płótnie logicznym."""
    m = np.zeros((LH, LW), bool)
    m[TY0:TY0 + TH, TX0:TX0 + TW] = True
    for i in range(4):
        c = 4 - i
        m[TY0 + i, TX0:TX0 + c] = False; m[TY0 + i, TX0 + TW - c:TX0 + TW] = False
        m[TY0 + TH - 1 - i, TX0:TX0 + c] = False; m[TY0 + TH - 1 - i, TX0 + TW - c:TX0 + TW] = False
    return m


WIN = win_mask()
_k4 = np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]], np.uint8)
WIN_EDGE = WIN & ~(cv2.erode(WIN.astype(np.uint8), _k4) > 0)          # wewnętrzna krawędź okna (1 lp)
WIN_RIM = (cv2.dilate(WIN.astype(np.uint8), _k4) > 0) & ~WIN          # zewnętrzna krawędź (na ramce)


class Grid:
    """Siatka pikseli warstwy. LP: piksele logiczne (-> gra filtrem BOX, x1,79). HALF: połowa rozdzielczości gry
    (210x240, w grze skala x2 NEAREST) – dla dużych, rzadkich efektów (promienie, cząstki), 4x lżejsze.
    Współrzędne zawsze podajemy w lp; q = px siatki na lp."""

    def __init__(g, w, h, cx, cy, q, name):
        g.w, g.h, g.cx, g.cy, g.q, g.name = w, h, cx, cy, q, name
        gy, gx = np.mgrid[0:h, 0:w]
        g.XX = (CX + (gx + 0.5 - cx) / q - 0.5).astype(np.float32)   # lp środka piksela (minus 0,5 jak w siatce LP)
        g.YY = (CY + (gy + 0.5 - cy) / q - 0.5).astype(np.float32)
        g.CHECK = ((gx + gy) % 2 == 0)
        xi = np.clip(np.round(g.XX).astype(int), 0, LW - 1); yi = np.clip(np.round(g.YY).astype(int), 0, LH - 1)
        g.WIN = WIN[yi, xi]; g.WIN_EDGE = WIN_EDGE[yi, xi]; g.WIN_RIM = WIN_RIM[yi, xi]

    def tx(g, x):
        return g.cx + (np.asarray(x, np.float32) - CX) * g.q

    def ty(g, y):
        return g.cy + (np.asarray(y, np.float32) - CY) * g.q


LP = Grid(LW, LH, CX, CY, 1.0, 'lp')
HALF = Grid(GW // 2, GH // 2, AX / 2, AY / 2, K / 2.0, 'half')
YY, XX, CHECK = LP.YY, LP.XX, LP.CHECK


class Layer:
    """Warstwa RGBA (premultiplied float) na siatce g; współrzędne w lp."""

    def __init__(s, g=None):
        s.g = g or LP
        s.b = np.zeros((s.g.h, s.g.w, 4), np.float32)

    def blit(s, spr, x, y, alpha=1.0):
        """spr: uint8 RGBA (straight), lewy górny róg w (x, y) lp; sprite nie jest skalowany (środek zachowany)."""
        h, w = spr.shape[:2]
        if s.g.q != 1.0:
            x = float(s.g.tx(x + w / 2.0)) - w / 2.0; y = float(s.g.ty(y + h / 2.0)) - h / 2.0
        x = int(round(x)); y = int(round(y))
        x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, s.g.w), min(y + h, s.g.h)
        if x1 <= x0 or y1 <= y0:
            return
        p = spr[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32) / 255.0
        a = p[..., 3:4] * alpha
        d = s.b[y0:y1, x0:x1]
        d[..., :3] = d[..., :3] * (1 - a) + p[..., :3] * a
        d[..., 3:4] = d[..., 3:4] * (1 - a) + a

    def mask(s, m, col, a=1.0):
        """m: bool albo float w kształcie siatki warstwy."""
        al = (m.astype(np.float32) * a)[..., None]
        c = np.array(col, np.float32) / 255.0
        s.b[..., :3] = s.b[..., :3] * (1 - al) + c * al
        s.b[..., 3:4] = s.b[..., 3:4] * (1 - al) + al

    def _raw(s, xs, ys, col, a=1.0):
        xs = np.round(np.asarray(xs, np.float32)).astype(int); ys = np.round(np.asarray(ys, np.float32)).astype(int)
        ok = (xs >= 0) & (xs < s.g.w) & (ys >= 0) & (ys < s.g.h)
        xs, ys = xs[ok], ys[ok]
        c = np.array(col, np.float32) / 255.0
        if c.ndim == 2:
            c = c[ok]
        s.b[ys, xs, :3] = s.b[ys, xs, :3] * (1 - a) + c * a
        s.b[ys, xs, 3] = s.b[ys, xs, 3] * (1 - a) + a

    def dots(s, xs, ys, col, a=1.0):
        if s.g.q != 1.0:
            xs = s.g.tx(xs); ys = s.g.ty(ys)
        s._raw(xs, ys, col, a)

    def box(s, x, y, w, h, col, a=1.0):
        if s.g.q != 1.0:
            x = float(s.g.tx(x + w / 2.0)) - w / 2.0; y = float(s.g.ty(y + h / 2.0)) - h / 2.0
        x = int(round(x)); y = int(round(y))
        x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, s.g.w), min(y + h, s.g.h)
        if x1 <= x0 or y1 <= y0:
            return
        c = np.array(col, np.float32) / 255.0
        d = s.b[y0:y1, x0:x1]
        d[..., :3] = d[..., :3] * (1 - a) + c * a
        d[..., 3] = d[..., 3] * (1 - a) + a

    def line(s, x0, y0, x1, y1, col, a=1.0):
        if s.g.q != 1.0:
            x0, x1 = float(s.g.tx(x0)), float(s.g.tx(x1)); y0, y1 = float(s.g.ty(y0)), float(s.g.ty(y1))
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        t = np.linspace(0, 1, n + 1)
        s._raw(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, col, a)

    def star(s, x, y, size, col=WHITE, col2=None):
        """Czteroramienna iskra: size 1..4."""
        if s.g.q != 1.0:
            x, y = float(s.g.tx(x)), float(s.g.ty(y))
        x = int(round(x)); y = int(round(y))
        if size <= 0:
            return
        col2 = col2 or col
        for d in range(size, 0, -1):
            c = col if d < size or size == 1 else col2
            s._raw([x + d, x - d, x, x], [y, y, y + d, y - d], c)
        s._raw([x], [y], col)
        if size >= 3:
            s._raw([x + 1, x - 1, x + 1, x - 1], [y + 1, y + 1, y - 1, y - 1], col2)

    def ring(s, cx, cy, r, w, col, a=1.0, dither=False, sq=1.0):
        d = np.sqrt((s.g.XX + 0.5 - cx) ** 2 + ((s.g.YY + 0.5 - cy) * sq) ** 2)
        m = np.abs(d - r) < max(w, 1.0 / s.g.q) / 2.0
        if dither:
            m &= s.g.CHECK
        s.mask(m, col, a)


def to_game(layer):
    """Layer -> RGBA uint8. Siatka LP: (GH, GW) filtrem BOX. Siatka HALF: (GH/2, GW/2) bez zmian (w grze x2 NEAREST)."""
    b = layer.b
    if layer.g.q == 1.0:
        box = (CX - AX / K, CY - AY / K, CX + (GW - AX) / K, CY + (GH - AY) / K)
        ch = []
        for c in range(4):
            im = Image.fromarray(np.ascontiguousarray(b[..., c]), 'F')
            ch.append(np.asarray(im.resize((GW, GH), Image.BOX, box=box)))
        p = np.dstack(ch)
    else:
        p = b
    a = np.clip(p[..., 3], 0, 1)
    a = np.where(a < 1.5 / 255, 0, a)
    rgb = np.where(a[..., None] > 1e-4, p[..., :3] / np.maximum(a[..., None], 1e-4), 0.0)
    out = np.dstack([np.clip(rgb, 0, 1) * 255.0, a * 255.0])
    out = np.clip(out + 0.5, 0, 255).astype(np.uint8)
    out[out[..., 3] == 0] = 0
    return out


def full(fr):
    """Klatka taśmy -> pełna rozdzielczość gry (HALF: x2 NEAREST)."""
    if fr.shape[0] == GH:
        return fr
    return np.repeat(np.repeat(fr, 2, 0), 2, 1)


def grade_rgb(rgb, sat=0.92, tint=(0.97, 0.94, 0.98)):
    """Ta sama korekta barw co grade() symboli (bez rozmycia)."""
    a = rgb.astype(np.float32)
    g = a.mean(-1, keepdims=True)
    a = (g + (a - g) * sat) * np.array(tint, np.float32)
    return np.clip(a + 0.5, 0, 255).astype(np.uint8)


def outline(rgb, a, shadow=True, col=VOID):
    """rgb uint8 (h,w,3), a bool -> RGBA uint8 z obrysem 1 lp i cieniem (jak Sym.finish, bez przycinania)."""
    A = a.astype(np.uint8)
    out = cv2.dilate(A, _k4) > 0
    res = np.zeros(a.shape + (4,), np.uint8)
    if shadow:
        sh = np.zeros_like(out); sh[1:, 1:] = out[:-1, :-1]
        res[sh] = (0x0d, 0x0c, 0x0f, 110)
    res[out] = tuple(col) + (255,)
    res[a, :3] = rgb[a]; res[a, 3] = 255
    return res


def hash01(*a):
    h = 1469598103934665603
    for v in a:
        h = ((h ^ (int(v) & 0xffffffff)) * 1099511628211) & 0xffffffffffffffff
    h ^= h >> 29; h = (h * 0xbf58476d1ce4e5b9) & 0xffffffffffffffff; h ^= h >> 32
    return (h & 0xffffff) / float(0x1000000)


# ------------------------------------------------------------------ monety / klejnoty (sprite'y lp)
def _mk(rows, pal):
    h = len(rows); w = max(len(r) for r in rows)
    a = np.zeros((h, w, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal:
                a[y, x] = tuple(pal[ch]) + (255,)
    return a


_CP = {'o': VOID, 'd': GOLDB[1], 'm': GOLDB[2], 'g': GOLDB[3], 'l': GOLDB[4], 'w': WHITE}
COINS = [_mk(r, _CP) for r in (
    ("  ooo  ", " ollgo ", "olgggmo", "olgdgmo", "ogggmdo", " ogmdo ", "  ooo  "),
    ("  ooo  ", "  olgo ", " olggmo", " olgdmo", " ogggdo", "  ogdo ", "  ooo  "),
    ("   o   ", "  olo  ", "  olmo ", "  olmo ", "  olmo ", "  ogo  ", "   o   "),
    ("   o   ", "   wo  ", "   lo  ", "   lo  ", "   lo  ", "   go  ", "   o   "),
    ("   o   ", "  olo  ", " omlo  ", " omlo  ", " omlo  ", "  ogo  ", "   o   "),
    ("  ooo  ", " oglo  ", "omgglo ", "omdglo ", "odgggo ", " odgo  ", "  ooo  "),
)]
COINS_S = [_mk(r, _CP) for r in (
    (" ooo ", "ogllo", "olgmo", "ogmdo", " ooo "),
    (" ooo ", " olgo", " olmo", " ogdo", " ooo "),
    ("  o  ", " owo ", " olo ", " ogo ", "  o  "),
    (" ooo ", "oglo ", "omlo ", "odgo ", " ooo "),
)]
_GP = {'o': VOID, 'd': BLOOD[1], 'm': BLOOD[2], 'r': BLOOD[3], 'l': BLOOD[4], 'w': hexc('f6c9c0')}
GEMS = [_mk(r, _GP) for r in (
    ("  ooo  ", " olllo ", "olwrrmo", "olrrmdo", " ormdo ", "  odo  ", "   o   "),
    ("  ooo  ", " ollro ", "olrrmdo", "orrmddo", " omddo ", "  odo  ", "   o   "),
    ("  ooo  ", " owwlo ", "owwlrmo", "ollrmdo", " ormdo ", "  odo  ", "   o   "),
)]
_BP = {'o': VOID, 'd': BONE[1], 'm': BONE[2], 'r': BONE[3], 'l': BONE[4], 'w': (255, 255, 255)}
DIAMS = [_mk(r, _BP) for r in (
    ("  o  ", " olo ", "olwmo", " omo ", "  o  "),
    ("  o  ", " owo ", "owwlo", " olo ", "  o  "),
)]


# ------------------------------------------------------------------ atlas (jak reels_win.pack)
def bbox(fr):
    ys, xs = np.where(fr[..., 3] > 0)
    if not len(xs):
        return None
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def pack(frames, max_w=2048):
    """Przycięte klatki w atlas półkowy -> (atlas RGBA, [(region, margin)] na klatkę). Jak art/anim_v3/reels_win.py."""
    uniq = {}; order = []
    for fr in frames:
        h = hash(fr.tobytes())
        if h not in uniq:
            uniq[h] = len(order); order.append(fr)
    items = []
    for fr in order:
        bb = bbox(fr)
        if bb is None:
            items.append(None); continue
        items.append((max(bb[0] - 1, 0), max(bb[1] - 1, 0), min(bb[2] + 1, fr.shape[1]), min(bb[3] + 1, fr.shape[0])))
    pos = [None] * len(order)
    x, y, row_h, W = 2, 0, 2, 2
    idx = sorted(range(len(order)), key=lambda i: -(items[i][3] - items[i][1]) if items[i] else 0)
    for i in idx:
        if items[i] is None:
            continue
        w = items[i][2] - items[i][0]; h = items[i][3] - items[i][1]
        if x + w > max_w:
            x, y, row_h = 0, y + row_h, 0
        pos[i] = (x, y)
        x += w; row_h = max(row_h, h); W = max(W, x)
    H = y + row_h
    atlas = np.zeros((H, W, 4), np.uint8)
    regions = []
    for i, fr in enumerate(order):
        if items[i] is None:
            regions.append(((0, 0, 2, 2), (0, 0, fr.shape[1] - 2, fr.shape[0] - 2))); continue
        x0, y0, x1, y1 = items[i]; px_, py_ = pos[i]
        atlas[py_:py_ + y1 - y0, px_:px_ + x1 - x0] = fr[y0:y1, x0:x1]
        regions.append(((int(px_), int(py_), int(x1 - x0), int(y1 - y0)), (int(x0), int(y0), int(fr.shape[1] - (x1 - x0)), int(fr.shape[0] - (y1 - y0)))))
    return atlas, [regions[uniq[hash(fr.tobytes())]] for fr in frames]


def merge_runs(frames):
    out = []
    for fr in frames:
        if out and np.array_equal(out[-1][0], fr):
            out[-1][1] += 1
        else:
            out.append([fr, 1])
    return [(f, d) for f, d in out]


def unpack(atlas, regions, durations):
    out = []
    for (reg, mar), d in zip(regions, durations):
        x, y, w, h = reg
        fr = np.zeros((h + mar[3], w + mar[2], 4), np.uint8)
        fr[mar[1]:mar[1] + h, mar[0]:mar[0] + w] = atlas[y:y + h, x:x + w]
        out += [fr] * d
    return out


def over_rgb(dst, src, x=0, y=0):
    """Nakłada RGBA uint8 na RGB uint8 (w miejscu) w (x, y) z przycięciem."""
    h, w = src.shape[:2]
    x0, y0 = max(x, 0), max(y, 0); x1, y1 = min(x + w, dst.shape[1]), min(y + h, dst.shape[0])
    if x1 <= x0 or y1 <= y0:
        return
    s = src[y0 - y:y1 - y, x0 - x:x1 - x].astype(np.float32)
    a = s[..., 3:4] / 255.0
    d = dst[y0:y1, x0:x1].astype(np.float32)
    dst[y0:y1, x0:x1] = (d * (1 - a) + s[..., :3] * a + 0.5).astype(np.uint8)
