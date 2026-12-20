"""Wspólne narzędzia wariantów v6 komunikatu „OSTATECZNA PRÓBA” (18.12.2026) – same podglądy, nic nie trafia do gry.

Kierunek (autor przez Reżysera): dynamika i kompozycja „Anime Card Clash” (odsłonięcie, punch napisu, promienie,
speed-lines, przelot światła), ale MROCZNIE – krew, żar, popiół, dym, pęknięcia, łańcuchy, kapanie; ciężkie uderzenia
zamiast cukierkowych odbić. Nowocześnie i gładko: antyaliasing, miękkie poświaty i przejścia DOZWOLONE, ale barwy
wyłącznie z gamy 21 tokenów (`assets/palette/tokens.json`) i ich mieszanin (bordo / krew / kość / czerń).

Rysunek: maski z antyaliasingiem (cv2 LINE_AA, PIL), sprite'y RGBA (premultiplied, float), transformacje afiniczne
(skala, obrót, squash & stretch) liczone w każdej klatce 60 fps, poświaty = rozmycie Gaussa maski zabarwione tokenem.
Tło = prawdziwa klatka gry z `komunikat_v5_gra.mp4` (t = 12,5 s: panel w trybie 3 bębnów, pole bez komunikatu).
"""
import json
import math
import os
import subprocess

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", "..", "..", ".."))
OUTDIR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki"
SRCVID = os.path.join(OUTDIR, "komunikat_v5_gra.mp4")
BGPNG = os.path.join(OUTDIR, "v6tmp", "bg.png")
W, H, FPS = 1920, 1080, 60
DUR = 4.0
FIELD_R = 1401           # prawa krawędź pola gry (dalej panel z wajchą)
CX, CY = 700, 470        # środek pola (C z kontraktu v4/v5)

_tok = json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))["color"]["tokens"]
P = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
     for t in _tok if t["value"].startswith("#")}

F_TITLE = "/usr/share/fonts/opentype/inter/InterDisplay-BlackItalic.otf"
F_SUB = "/usr/share/fonts/opentype/inter/InterDisplay-ExtraBoldItalic.otf"
F_SERIF = "/usr/share/fonts/truetype/crosextra/Caladea-Bold.ttf"
TEXT = {"pl": ("OSTATECZNA", "PRÓBA", "CIĄGNIJ WAJCHĘ"), "en": ("FINAL", "TRIAL", "PULL THE LEVER")}


def mix(a, b, u):
    return P[a] * (1 - u) + P[b] * u


# ---------------------------------------------------------------- easing
def cl(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def seg(t, t0, t1):
    return cl((t - t0) / (t1 - t0)) if t1 > t0 else float(t >= t0)


def o_cubic(u):
    return 1 - (1 - u) ** 3


def i_cubic(u):
    return u ** 3


def o_quint(u):
    return 1 - (1 - u) ** 5


def io_cubic(u):
    return 4 * u ** 3 if u < 0.5 else 1 - (-2 * u + 2) ** 3 / 2


def o_back(u, s=1.4):
    u -= 1
    return u * u * ((s + 1) * u + s) + 1


def i_back(u, s=1.6):
    return u * u * ((s + 1) * u - s)


def spring(t, freq=5.0, damp=9.0):
    """Ciężka sprężyna: 0 w chwili uderzenia, potem gaśnie (mało drgań = ciężar)."""
    if t < 0:
        return 0.0
    return math.exp(-damp * t) * math.cos(2 * math.pi * freq * t)


def smooth(e0, e1, x):
    u = np.clip((x - e0) / (e1 - e0), 0, 1)
    return u * u * (3 - 2 * u)


# ---------------------------------------------------------------- maski
def kern(r):
    r = max(1, int(round(r)))
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def grow(a, r):
    return cv2.dilate(a, kern(r)) if r > 0 else a


def shrink(a, r):
    return cv2.erode(a, kern(r)) if r > 0 else a


def shift(a, dx, dy):
    M = np.float32([[1, 0, dx], [0, 1, dy]])
    return cv2.warpAffine(a, M, (a.shape[1], a.shape[0]), flags=cv2.INTER_LINEAR)


def poly_mask(shape, pts, ox=0.0, oy=0.0):
    m = np.zeros(shape, np.uint8)
    p = np.round((np.asarray(pts, np.float64) + (ox, oy)) * 16).astype(np.int32)
    cv2.fillPoly(m, [p], 255, cv2.LINE_AA, 4)
    return m.astype(np.float32) / 255


def polyline_mask(shape, pts, th, ox=0.0, oy=0.0, closed=False):
    m = np.zeros(shape, np.uint8)
    p = np.round((np.asarray(pts, np.float64) + (ox, oy)) * 16).astype(np.int32)
    cv2.polylines(m, [p], closed, 255, max(1, int(round(th))), cv2.LINE_AA, 4)
    return m.astype(np.float32) / 255


def ell_pts(cx, cy, rx, ry, n=72, a0=0.0, a1=2 * math.pi, rot=0.0):
    out = []
    cr, sr = math.cos(rot), math.sin(rot)
    for i in range(n):
        a = a0 + (a1 - a0) * i / (n - 1 if a1 - a0 < 2 * math.pi - 1e-6 else n)
        x, y = rx * math.cos(a), ry * math.sin(a)
        out.append((cx + x * cr - y * sr, cy + x * sr + y * cr))
    return out


def text_mask(text, font, size, tracking=0.0):
    f = ImageFont.truetype(font, size)
    ws = [f.getlength(ch) for ch in text]
    asc, desc = f.getmetrics()
    pad = size
    im = Image.new("L", (int(sum(ws) + tracking * len(text)) + 2 * pad, asc + desc + 2 * pad), 0)
    d = ImageDraw.Draw(im)
    x = pad
    for ch, w in zip(text, ws):
        d.text((x, pad), ch, font=f, fill=255)
        x += w + tracking
    a = np.asarray(im, np.float32) / 255
    ys, xs = np.nonzero(a > 0.02)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def pad(a, p):
    return np.pad(a, p)


# ---------------------------------------------------------------- sprite
class Sprite:
    """RGBA premultiplied float; zaczep (ax, ay) w pikselach sprite'a."""

    def __init__(self, w, h, ax=None, ay=None):
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)
        self.ax = w / 2 if ax is None else ax
        self.ay = h / 2 if ay is None else ay
        self._rgba = None

    @property
    def w(self):
        return self.a.shape[1]

    @property
    def h(self):
        return self.a.shape[0]

    def over(self, alpha, color):
        alpha = np.clip(alpha, 0, 1)
        col = color if np.ndim(color) == 3 else np.asarray(color, np.float32)[None, None, :]
        self.rgb = col * alpha[..., None] + self.rgb * (1 - alpha[..., None])
        self.a = alpha + self.a * (1 - alpha)
        self._rgba = None

    def erase(self, alpha):
        k = 1 - np.clip(alpha, 0, 1)
        self.rgb *= k[..., None]
        self.a *= k
        self._rgba = None

    # kształty w układzie zaczepu
    def poly(self, pts, color):
        self.over(poly_mask(self.a.shape, pts, self.ax, self.ay), color)

    def line(self, pts, th, color, closed=False):
        self.over(polyline_mask(self.a.shape, pts, th, self.ax, self.ay, closed), color)

    def grad_y(self, c_top, c_bot, y0, y1, stops=None):
        """Pionowy gradient (H, W, 3) między tokenami (y w układzie zaczepu)."""
        ys = (np.arange(self.h, dtype=np.float32) - self.ay - y0) / max(1e-6, (y1 - y0))
        u = np.clip(ys, 0, 1)[:, None, None]
        g = P[c_top] * (1 - u) + P[c_bot] * u
        return np.broadcast_to(g, (self.h, self.w, 3)).copy()

    def rgba(self):
        if self._rgba is None:
            self._rgba = np.dstack([self.rgb, self.a]).astype(np.float32)
        return self._rgba

    def silhouette(self):
        return self.a


def ss_sprite(build, w, h, ax=None, ay=None, ss=2):
    """Buduje sprite w ss× i zmniejsza (gładkie krawędzie)."""
    s = Sprite(w * ss, h * ss, None if ax is None else ax * ss, None if ay is None else ay * ss)
    build(s, ss)
    out = Sprite(w, h, ax, ay)
    out.rgb = cv2.resize(s.rgb, (w, h), interpolation=cv2.INTER_AREA)
    out.a = cv2.resize(s.a, (w, h), interpolation=cv2.INTER_AREA)
    return out


# ---------------------------------------------------------------- elementy
def skull(spr, cx, cy, s, eyes=True, shade=True, crack=True, line=None):
    """Czaszka wektorowo (szer. ok. 100·s): kość, cel-shading kość-cień, oczodoły void-deep, żar w oczach."""
    sh = spr.a.shape
    ox, oy = spr.ax + cx, spr.ay + cy

    def P_(pts):
        return [(x * s, y * s) for x, y in pts]

    head = np.maximum(poly_mask(sh, P_(ell_pts(0, -12, 48, 46)), ox, oy),
                      poly_mask(sh, P_([(-45, -4), (-41, 22), (-31, 37), (-20, 41), (20, 41), (31, 37), (41, 22), (45, -4)]), ox, oy))
    jaw = poly_mask(sh, P_([(-26, 34), (-25, 55), (-16, 64), (16, 64), (25, 55), (26, 34)]), ox, oy)
    allm = np.maximum(head, jaw)
    lw = (line or 4.5) * s
    spr.over(grow(allm, lw), P["ink"])
    spr.over(allm, P["bone"])
    if shade:
        d = 9 * s
        sh_m = allm * (1 - shift(allm, -d, -d * 0.8))
        spr.over(np.clip(sh_m, 0, 1), P["bone-shade"])
        sh2 = allm * (1 - shift(allm, -d * 0.45, -d * 0.35))
        spr.over(np.clip(sh2, 0, 1) * 0.8, P["flesh"])
    for sg in (-1, 1):
        sock = [(sg * x, y) for x, y in [(-37, -1), (-31, -9), (-9, -3), (-6, 8), (-12, 19), (-27, 21), (-36, 13)]]
        spr.poly(P_([(x + cx / s, y + cy / s) for x, y in sock]), P["void-deep"])
    spr.poly(P_([(cx / s + x, cy / s + y) for x, y in [(0, 18), (-7, 32), (-1, 30), (0, 33), (1, 30), (7, 32)]]), P["void-deep"])
    spr.line(P_([(cx / s - 21, cy / s + 48), (cx / s + 21, cy / s + 48)]), 2.6 * s, P["void-deep"])
    for x in (-14, -7, 0, 7, 14):
        spr.line(P_([(cx / s + x, cy / s + 41), (cx / s + x * 1.05, cy / s + 61)]), 2.0 * s, P["void-deep"])
    if crack:
        spr.line(P_([(cx / s + 9, cy / s - 57), (cx / s + 14, cy / s - 42), (cx / s + 6, cy / s - 33), (cx / s + 15, cy / s - 21),
                     (cx / s + 11, cy / s - 12)]), 2.4 * s, P["void-deep"])
    if eyes:
        for sg in (-1, 1):
            m = poly_mask(sh, P_(ell_pts(cx / s + sg * 21, cy / s + 9, 7.5, 6.5)), spr.ax, spr.ay)
            spr.over(m, P["blood"])
            m = poly_mask(sh, P_(ell_pts(cx / s + sg * 21, cy / s + 9, 3.0, 3.0)), spr.ax, spr.ay)
            spr.over(m, P["bone"])


def skull_eyes(cx, cy, s):
    """Położenie oczu względem środka czaszki (do poświat w klatkach)."""
    return [(cx - 21 * s, cy + 9 * s), (cx + 21 * s, cy + 9 * s)]


def hourglass(spr, cx, cy, h, w, frame_c="bone-shade", glass_c="bone", sand_c="flesh", sand_top=0.55, lw=3.0):
    """Klepsydra: belki, szkło (obrys), piasek."""
    def prof(yn):  # yn w [-1, 1]
        a = abs(yn)
        if a < 0.7:
            return w * (0.07 + 0.93 * math.sin(math.pi / 2 * a / 0.7))
        return w * (1 - 0.35 * ((a - 0.7) / 0.3) ** 2)
    n = 40
    right = [(cx + prof(-1 + 2 * i / n), cy - h / 2 + h * i / n) for i in range(n + 1)]
    left = [(cx - prof(1 - 2 * i / n), cy + h / 2 - h * i / n) for i in range(n + 1)]
    glass = right + left
    sh = spr.a.shape
    gm = poly_mask(sh, glass, spr.ax, spr.ay)
    spr.over(gm * 0.55, P["void-deep"])
    # piasek: górna bańka od poziomu do szyjki, dolna kopczyk
    lv = cy - h * 0.06 - (h / 2 - h * 0.1) * sand_top
    top = [(x, y) for x, y in glass if y >= lv and y < cy]
    sm = gm * (np.arange(sh[0])[:, None] - spr.ay >= lv) * (np.arange(sh[0])[:, None] - spr.ay <= cy)
    spr.over(sm, P[sand_c])
    pile = poly_mask(sh, [(cx - w * 0.8, cy + h / 2 - 4), (cx, cy + h / 2 - h * 0.22), (cx + w * 0.8, cy + h / 2 - 4)], spr.ax, spr.ay)
    spr.over(pile * gm, P[sand_c])
    spr.line(glass, lw + 3, P["ink"], closed=True)
    spr.line(glass, lw, P[glass_c], closed=True)
    for yy in (cy - h / 2 - 6, cy + h / 2 + 6):
        bar = [(cx - w * 1.25, yy - 7), (cx + w * 1.25, yy - 7), (cx + w * 1.25, yy + 7), (cx - w * 1.25, yy + 7)]
        m = poly_mask(sh, bar, spr.ax, spr.ay)
        spr.over(grow(m, 3), P["ink"])
        spr.over(m, P[frame_c])
    for sg in (-1, 1):
        post = [(cx + sg * w * 1.05 - 4, cy - h / 2), (cx + sg * w * 1.05 + 4, cy - h / 2), (cx + sg * w * 1.05 + 4, cy + h / 2),
                (cx + sg * w * 1.05 - 4, cy + h / 2)]
        m = poly_mask(sh, post, spr.ax, spr.ay)
        spr.over(grow(m, 2), P["ink"])
        spr.over(m, P["flesh-dark"])


def title_sprite(text, size, face=("bone", "bone-shade", "flesh"), inner=("blood", 7), outer=("ink", 5),
                 extrude=("scab-deep", 12), font=F_TITLE, tracking=0.0, edge_hi=True):
    """Gruby komiksowy napis: lico z gradientem kości, obrys krwi, obrys czerni, ciężka wytłoczka w dół."""
    m = text_mask(text, font, size, tracking)
    p = inner[1] + outer[1] + extrude[1] + 8
    m = pad(m, p)
    sp = Sprite(m.shape[1], m.shape[0])
    o2 = grow(m, inner[1] + outer[1])
    o1 = grow(m, inner[1])
    if extrude[1] > 0:
        ex = o2.copy()
        for k in range(1, extrude[1] + 1):
            ex = np.maximum(ex, shift(o2, k * 0.35, k))
        sp.over(ex, P["ink"])
        sp.over(np.clip(ex - o2, 0, 1) * shrink(ex, 2), P[extrude[0]])
    sp.over(o2, P[outer[0]])
    ys = np.nonzero(m.max(1) > 0.5)[0]
    y0, y1 = ys.min() - sp.ay, ys.max() - sp.ay
    sp.over(o1, sp.grad_y(inner[0], "scab", y0, y1))
    hgt = y1 - y0
    g = np.zeros((sp.h, sp.w, 3), np.float32)
    yy = (np.arange(sp.h) - sp.ay - y0) / hgt
    u1 = smooth(0.44, 0.52, yy)[:, None]
    u2 = smooth(0.66, 1.0, yy)[:, None]
    col = P[face[0]] * (1 - u1[..., None]) + P[face[1]] * u1[..., None]
    col = col * (1 - u2[..., None]) + P[face[2]] * u2[..., None]
    g[:] = col
    sp.over(m, g)
    if edge_hi:   # cień wewnętrzny z prawej-dołu (światło z lewej-góry)
        d = max(2, size * 0.035)
        sp.over(np.clip(m - shift(m, -d, -d), 0, 1) * 0.9, P[face[2]])
    sp.face = m
    return sp


def plaque_sprite(text, size=30, w_pad=34, h=58):
    """Tabliczka podpisu: ukośny klin czerni z krawędzią krwi, tekst kość + strzałki osobno."""
    m = text_mask(text, F_SUB, size)
    tw, th = m.shape[1], m.shape[0]
    Wd = tw + 2 * w_pad + 30
    sp = Sprite(Wd + 40, h + 30)
    hw, hh = Wd / 2, h / 2
    sk = 16
    shape = [(-hw + sk, -hh), (hw + sk, -hh), (hw - sk, hh), (-hw - sk, hh)]
    sp.poly([(x + 5, y + 7) for x, y in shape], P["ink"])
    m0 = poly_mask(sp.a.shape, shape, sp.ax, sp.ay)
    sp.over(grow(m0, 4), P["ink"])
    sp.over(grow(m0, 2), P["blood"])
    sp.over(m0, sp.grad_y("scab-dark", "void-deep", -hh, hh))
    sp.line([(-hw + sk + 4, -hh + 4), (hw + sk - 4, -hh + 4)], 2, P["scab"])
    tm = np.zeros_like(sp.a)
    x0 = int(sp.ax - tw / 2 - 10)
    y0 = int(sp.ay - th / 2)
    tm[y0:y0 + th, x0:x0 + tw] = m
    sp.over(shift(grow(tm, 3), 2, 3), P["ink"])
    sp.over(tm, P["bone"])
    sp.chev_x = hw + 30
    return sp


def chevron_sprite(sz=22):
    sp = Sprite(sz * 2 + 12, sz * 2 + 12)
    pts = [(-sz * 0.6, -sz), (0, -sz), (sz * 0.8, 0), (0, sz), (-sz * 0.6, sz), (sz * 0.2, 0)]
    m = poly_mask(sp.a.shape, pts, sp.ax, sp.ay)
    sp.over(grow(m, 3), P["ink"])
    sp.over(m, sp.grad_y("bone", "blood", -sz, sz))
    return sp


# ---------------------------------------------------------------- klatka
_NOISE = None


def noise_tex():
    global _NOISE
    if _NOISE is None:
        rng = np.random.default_rng(7)
        acc = np.zeros((512, 512), np.float32)
        for k, amp in ((8, 1.0), (16, 0.55), (32, 0.3), (64, 0.15)):
            n = rng.random((k, k)).astype(np.float32)
            n = np.tile(n, (2, 2))
            n = cv2.resize(n, (1024, 1024), interpolation=cv2.INTER_CUBIC)[256:768, 256:768]
            acc += amp * n
        acc = (acc - acc.min()) / (acc.max() - acc.min())
        _NOISE = np.tile(acc, (2, 2))
    return _NOISE


class Frame:
    def __init__(self, bg, dim=0.0, vignette=None):
        self.rgb = bg.copy()
        if dim > 0:
            f = self.rgb[:, :FIELD_R]
            f *= (1 - dim)
            f += P["void"] * dim
        if vignette:   # (cx, cy, r, siła) – przyciemnienie wokół kompozycji, „czas zwalnia”
            cx, cy, r, k = vignette
            yy, xx = np.mgrid[0:H, 0:FIELD_R]
            d = np.sqrt(((xx - cx) / 1.25) ** 2 + (yy - cy) ** 2) / r
            v = np.clip(d - 0.55, 0, 1) * k
            f = self.rgb[:, :FIELD_R]
            f *= (1 - v[..., None])
            f += P["void-deep"] * v[..., None]

    # --- sprite'y
    def place(self, spr, cx, cy, sx=1.0, sy=1.0, rot=0.0, op=1.0, tint=None, tint_k=1.0, add=False):
        if op <= 0.003 or abs(sx) < 0.004 or abs(sy) < 0.004:
            return None
        th = math.radians(rot)
        c, s = math.cos(th), math.sin(th)
        A = np.array([[c * sx, -s * sy], [s * sx, c * sy]])
        t = np.array([cx, cy]) - A @ np.array([spr.ax, spr.ay])
        cs = np.array([[0, 0], [spr.w, 0], [0, spr.h], [spr.w, spr.h]], np.float64) @ A.T + t
        x0, y0 = max(0, int(math.floor(cs[:, 0].min())) - 1), max(0, int(math.floor(cs[:, 1].min())) - 1)
        x1, y1 = min(W, int(math.ceil(cs[:, 0].max())) + 1), min(H, int(math.ceil(cs[:, 1].max())) + 1)
        if x1 <= x0 or y1 <= y0:
            return None
        M = np.hstack([A, (t - [x0, y0])[:, None]]).astype(np.float32)
        out = cv2.warpAffine(spr.rgba(), M, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
        rgb, a = out[..., :3] * op, out[..., 3] * op
        if tint is not None:
            col = P[tint] if isinstance(tint, str) else tint
            rgb = rgb * (1 - tint_k) + col * a[..., None] * tint_k
        reg = self.rgb[y0:y1, x0:x1]
        if add:
            reg += rgb
        else:
            reg *= (1 - a[..., None])
            reg += rgb
        return (x0, y0, a)

    def glow(self, placed, color, sigma, k=1.0):
        """Miękka poświata (addytywna) z maski umieszczonego sprite'a."""
        if placed is None or k <= 0:
            return
        x0, y0, a = placed
        p = int(sigma * 3)
        big = np.pad(a, p)
        b = cv2.GaussianBlur(big, (0, 0), sigma) * (1 - np.clip(big, 0, 1))   # tylko na zewnątrz kształtu
        self.add_mask(b, x0 - p, y0 - p, color, k)

    def add_mask(self, m, x0, y0, color, k=1.0, over=False):
        col = P[color] if isinstance(color, str) else color
        h, w = m.shape
        sx0, sy0 = max(0, -x0), max(0, -y0)
        dx0, dy0 = max(0, x0), max(0, y0)
        dx1, dy1 = min(W, x0 + w), min(H, y0 + h)
        if dx1 <= dx0 or dy1 <= dy0:
            return
        mm = m[sy0:sy0 + dy1 - dy0, sx0:sx0 + dx1 - dx0] * k
        reg = self.rgb[dy0:dy1, dx0:dx1]
        if over:
            mm = np.clip(mm, 0, 1)
            reg *= (1 - mm[..., None])
            reg += col * mm[..., None]
        else:
            reg += col * mm[..., None]

    # --- tła efektów
    def _grid(self, cx, cy, r):
        x0, y0 = max(0, int(cx - r)), max(0, int(cy - r))
        x1, y1 = min(W, int(cx + r) + 1), min(H, int(cy + r) + 1)
        if x1 <= x0 or y1 <= y0:
            return None
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        return x0, y0, xx - cx, yy - cy

    def rays(self, cx, cy, n, r0, r1, rot, color, k, width=0.45, add=False, squash=1.0, var=0.0, seed=1):
        g = self._grid(cx, cy, r1)
        if g is None or k <= 0:
            return
        x0, y0, dx, dy = g
        dy = dy / squash
        r = np.sqrt(dx * dx + dy * dy) + 1e-3
        ang = np.arctan2(dy, dx) - math.radians(rot)
        f = (ang / (2 * math.pi) * n) % 1.0
        idx = np.floor((ang / (2 * math.pi) * n) % n).astype(np.int32)
        rng = np.random.default_rng(seed)
        lens = 1 - var * rng.random(n).astype(np.float32)
        ray = smooth(width * 0.5, width * 0.5 - 0.06, np.abs(f - 0.5) * 1.0) if False else smooth(0.0, 0.08, (width / 2) - np.abs(f - 0.5))
        rl = r1 * lens[np.clip(idx, 0, n - 1)]
        fall = np.clip(1 - (r - r0) / np.maximum(rl - r0, 1), 0, 1) ** 1.3 * smooth(r0 * 0.5, r0, r)
        self.add_mask(ray * fall, x0, y0, color, k, over=not add)

    def ring(self, cx, cy, R, th, color, k, add=False, squash=1.0):
        g = self._grid(cx, cy, R + th * 2 + 2)
        if g is None or k <= 0:
            return
        x0, y0, dx, dy = g
        r = np.sqrt(dx * dx + (dy / squash) ** 2)
        m = np.clip(1 - np.abs(r - R) / max(th, 0.5), 0, 1) ** 0.8
        self.add_mask(m, x0, y0, color, k, over=not add)

    def radial(self, cx, cy, R, color, k, add=True, power=1.6, squash=1.0):
        g = self._grid(cx, cy, R)
        if g is None or k <= 0:
            return
        x0, y0, dx, dy = g
        r = np.sqrt(dx * dx + (dy / squash) ** 2) / R
        m = np.clip(1 - r, 0, 1) ** power
        self.add_mask(m, x0, y0, color, k, over=not add)

    def smoke(self, cx, cy, rx, ry, t, color, k, speed=(18, -10), seed=0):
        """Dym: dwie przewijane warstwy szumu × elipsa."""
        if k <= 0:
            return
        n = noise_tex()
        w, h = int(2 * rx), int(2 * ry)
        sc = 0.55
        ox = int((seed * 97 + t * speed[0]) * sc) % 512
        oy = int((seed * 53 + t * speed[1]) * sc) % 512
        a = n[oy:oy + 256, ox:ox + 256]
        ox2 = int((seed * 31 - t * speed[0] * 0.6) * sc) % 512
        oy2 = int((seed * 71 - t * speed[1] * 1.4) * sc) % 512
        b = n[oy2:oy2 + 256, ox2:ox2 + 256]
        m = cv2.resize(a * b, (w, h), interpolation=cv2.INTER_CUBIC)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        e = np.clip(1 - np.sqrt(((xx - rx) / rx) ** 2 + ((yy - ry) / ry) ** 2), 0, 1)
        m = smooth(0.18, 0.62, m) * e ** 0.7
        self.add_mask(m, int(cx - rx), int(cy - ry), color, k, over=True)

    def mask_over(self, m, color, k=1.0):
        self.add_mask(m, 0, 0, color, k, over=True)

    def out(self, shake=(0, 0)):
        img = np.clip(self.rgb * 255 + 0.5, 0, 255).astype(np.uint8)
        dx, dy = int(round(shake[0])), int(round(shake[1]))
        if dx or dy:
            img = np.roll(img, (dy, dx), (0, 1))
        return img


def full_mask():
    return np.zeros((H, W), np.uint8)


def to_f(m):
    return m.astype(np.float32) / 255


# ---------------------------------------------------------------- cząstki
class Particles:
    """Cząstki z zapisem analitycznym (deterministyczne): p = p0 + v·t + ½·g·t², gaśnięcie na końcu życia."""

    def __init__(self):
        self.items = []

    def burst(self, rng, t0, x, y, n, speed, life, kind, color, size, g=900.0, spread=(0, 360), drag=0.0, up=0.0,
              jitter=8.0, glow=None):
        for _ in range(n):
            a = math.radians(rng.uniform(*spread))
            sp = speed * rng.uniform(0.35, 1.0)
            self.items.append(dict(t0=t0 + rng.uniform(0, 0.03), x=x + rng.uniform(-jitter, jitter), y=y + rng.uniform(-jitter, jitter),
                                   vx=math.cos(a) * sp, vy=math.sin(a) * sp - up, life=life * rng.uniform(0.6, 1.0),
                                   kind=kind, color=color, size=size * rng.uniform(0.6, 1.2), g=g, drag=drag,
                                   rot=rng.uniform(0, 6.28), vr=rng.uniform(-12, 12), glow=glow))

    def add(self, **kw):
        self.items.append(kw)

    def draw(self, F, t):
        layers = {}
        glows = {}
        for p in self.items:
            u = t - p["t0"]
            if u < 0 or u > p["life"]:
                continue
            dr = p.get("drag", 0.0)
            if dr > 0:
                k = (1 - math.exp(-dr * u)) / dr
            else:
                k = u
            x = p["x"] + p["vx"] * k
            y = p["y"] + p["vy"] * k + 0.5 * p["g"] * u * u
            fade = 1 - seg(u, p["life"] * 0.55, p["life"])
            key = p["color"]
            if key not in layers:
                layers[key] = full_mask()
            m = layers[key]
            sz = p["size"] * (0.5 + 0.5 * fade) if p["kind"] != "ash" else p["size"]
            col = int(255 * (fade if p["kind"] in ("ember", "ash", "smoke") else 1.0))
            if p["kind"] != "ember" and fade < 1:
                col = int(255 * fade)
            if p["kind"] in ("dot", "ember"):
                cv2.circle(m, (int(x * 16), int(y * 16)), max(1, int(sz * 16)), col, -1, cv2.LINE_AA, 4)
            elif p["kind"] == "drop":
                vx = p["vx"] * (math.exp(-dr * u) if dr else 1)
                vy = p["vy"] * (math.exp(-dr * u) if dr else 1) + p["g"] * u
                sp = math.hypot(vx, vy) + 1e-3
                L = min(sz * 5, 2 + sp * 0.025)
                tx, ty = x - vx / sp * L, y - vy / sp * L
                cv2.circle(m, (int(x * 16), int(y * 16)), max(1, int(sz * 16)), col, -1, cv2.LINE_AA, 4)
                cv2.line(m, (int(x * 16), int(y * 16)), (int(tx * 16), int(ty * 16)), col, max(1, int(sz * 1.1)), cv2.LINE_AA, 4)
            elif p["kind"] in ("chip", "ash"):
                r = p["rot"] + p["vr"] * u
                pts = []
                for i, (a, rr) in enumerate(((0, 1.0), (2.1, 0.55), (3.3, 0.9), (4.6, 0.5))):
                    pts.append((x + math.cos(a + r) * sz * rr, y + math.sin(a + r) * sz * rr * (0.5 if p["kind"] == "ash" else 1)))
                cv2.fillPoly(m, [np.round(np.array(pts) * 16).astype(np.int32)], col, cv2.LINE_AA, 4)
            if p.get("glow"):
                gk = p["glow"]
                if gk not in glows:
                    glows[gk] = full_mask()
                cv2.circle(glows[gk], (int(x * 16), int(y * 16)), max(1, int(sz * 3 * 16)), int(160 * fade), -1, cv2.LINE_AA, 4)
        for gk, m in glows.items():
            small = cv2.resize(to_f(m), (W // 4, H // 4), interpolation=cv2.INTER_AREA)
            small = cv2.GaussianBlur(small, (0, 0), 2.0)
            F.add_mask(cv2.resize(small, (W, H), interpolation=cv2.INTER_LINEAR), 0, 0, gk, 0.7)
        for key, m in layers.items():
            F.mask_over(to_f(m), key)


# ---------------------------------------------------------------- pęknięcia i łańcuchy
def crack_paths(rng, cx, cy, n, r0, r1, branches=2):
    paths = []
    for i in range(n):
        a = 2 * math.pi * i / n + rng.uniform(-0.25, 0.25)
        L = rng.uniform(r0, r1)
        pts = []
        steps = 7
        for k in range(steps + 1):
            rr = L * k / steps
            aa = a + rng.uniform(-0.12, 0.12)
            pts.append((cx + math.cos(aa) * (rr + 6), cy + math.sin(aa) * (rr + 6)))
        paths.append(pts)
        for _ in range(branches if rng.random() < 0.7 else 0):
            k0 = rng.integers(2, steps - 1)
            b0 = pts[k0]
            ba = a + rng.choice([-1, 1]) * rng.uniform(0.4, 0.9)
            bl = L * rng.uniform(0.2, 0.4)
            paths.append([b0, (b0[0] + math.cos(ba) * bl * 0.5, b0[1] + math.sin(ba) * bl * 0.5),
                          (b0[0] + math.cos(ba + 0.2) * bl, b0[1] + math.sin(ba + 0.2) * bl)])
    return paths


def draw_cracks(F, paths, grow_u, k=1.0, glow_k=0.0):
    if grow_u <= 0 or k <= 0:
        return
    m_ink = full_mask()
    m_hi = full_mask()
    for pts in paths:
        n = len(pts)
        lim = grow_u * (n - 1)
        q = [pts[0]]
        for i in range(1, n):
            if i <= lim:
                q.append(pts[i])
            else:
                f = lim - (i - 1)
                if f > 0:
                    q.append((pts[i - 1][0] + (pts[i][0] - pts[i - 1][0]) * f, pts[i - 1][1] + (pts[i][1] - pts[i - 1][1]) * f))
                break
        if len(q) < 2:
            continue
        arr = np.round(np.array(q) * 16).astype(np.int32)
        cv2.polylines(m_ink, [arr], False, 255, 5, cv2.LINE_AA, 4)
        cv2.polylines(m_hi, [arr + np.array([-16, -16])], False, 255, 1, cv2.LINE_AA, 4)
    F.mask_over(to_f(m_ink), "void-deep", k)
    F.mask_over(to_f(m_hi), "flesh-dark", k * 0.9)
    if glow_k > 0:
        g = cv2.GaussianBlur(cv2.resize(to_f(m_ink), (W // 2, H // 2), interpolation=cv2.INTER_AREA), (0, 0), 4)
        F.add_mask(cv2.resize(g, (W, H)), 0, 0, "blood", glow_k)


def chain(F, p0, p1, link=26, th=7, phase=0.0, k=1.0, broken=None):
    """Łańcuch z ogniw (naprzemiennie owal i krawędź), żelazo: ink → ash-light → bone-shade blik."""
    x0, y0 = p0
    x1, y1 = p1
    L = math.hypot(x1 - x0, y1 - y0)
    if L < 1:
        return
    ang = math.atan2(y1 - y0, x1 - x0)
    step = link * 0.78
    n = int(L / step) + 1
    m_ink, m_ir, m_hi = full_mask(), full_mask(), full_mask()
    for i in range(n):
        if broken is not None and i in broken:
            continue
        d = i * step + (phase % 1.0) * step * 2 * 0
        cx, cy = x0 + math.cos(ang) * d, y0 + math.sin(ang) * d
        if not (-50 < cx < W + 50 and -50 < cy < H + 50):
            continue
        flat = i % 2 == 1
        ax = (int(link * 0.55 * 16), int((link * (0.12 if flat else 0.32)) * 16))
        c16 = (int(cx * 16), int(cy * 16))
        deg = math.degrees(ang)
        cv2.ellipse(m_ink, c16, ax, deg, 0, 360, 255, th + 5, cv2.LINE_AA, 4)
        cv2.ellipse(m_ir, c16, ax, deg, 0, 360, 255, th, cv2.LINE_AA, 4)
        if not flat:
            cv2.ellipse(m_hi, c16, ax, deg, 200, 290, 255, max(2, th // 3), cv2.LINE_AA, 4)
    F.mask_over(to_f(m_ink), "ink", k)
    F.mask_over(to_f(m_ir), "ash-light", k)
    F.mask_over(to_f(m_hi), "bone-shade", k)


def link_sprite(link=26, th=7):
    sp = Sprite(int(link * 1.6), int(link * 1.6))
    m1 = np.zeros(sp.a.shape, np.uint8)
    c = (int(sp.ax * 16), int(sp.ay * 16))
    ax = (int(link * 0.55 * 16), int(link * 0.32 * 16))
    cv2.ellipse(m1, c, ax, 0, 0, 360, 255, th + 5, cv2.LINE_AA, 4)
    sp.over(to_f(m1), P["ink"])
    m2 = np.zeros(sp.a.shape, np.uint8)
    cv2.ellipse(m2, c, ax, 0, 0, 360, 255, th, cv2.LINE_AA, 4)
    sp.over(to_f(m2), P["ash-light"])
    return sp


# ---------------------------------------------------------------- efekty napisu
def swept(spr, u, width=0.12, k=0.85, slope=0.45, color="bone"):
    """Przelot światła po licu napisu (u 0..1 = pozycja pasa od lewej do prawej)."""
    if u <= 0 or u >= 1 or not hasattr(spr, "face"):
        return spr
    out = Sprite(spr.w, spr.h, spr.ax, spr.ay)
    yy, xx = np.mgrid[0:spr.h, 0:spr.w].astype(np.float32)
    span = spr.w + spr.h * slope
    pos = -spr.h * slope + u * (span + spr.h * slope)
    d = (xx - yy * slope) - pos
    band = np.clip(1 - np.abs(d) / (width * spr.w), 0, 1) ** 1.5
    m = band * np.maximum(spr.face, 0) + 0.45 * band * np.clip(spr.a - spr.face, 0, 1)
    out.rgb = spr.rgb + P[color] * (m * k)[..., None]
    out.rgb = np.minimum(out.rgb, spr.a[..., None])
    out.a = spr.a
    out.face = spr.face
    return out


def drip(F, x, y0, u, width=9, fall=False, color="blood"):
    """Kropla krwi: rośnie z krawędzi (u 0..0.7), odrywa się i spada (0.7..1)."""
    m = full_mask()
    if u < 0.7:
        g = u / 0.7
        L = 6 + 34 * g ** 1.6
        r = width * (0.55 + 0.45 * g)
        pts = [(x - width, y0 - 2), (x + width, y0 - 2), (x + r * 0.55, y0 + L - r), (x - r * 0.55, y0 + L - r)]
        cv2.fillPoly(m, [np.round(np.array(pts) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        cv2.circle(m, (int(x * 16), int((y0 + L - r * 0.6) * 16)), int(r * 0.85 * 16), 255, -1, cv2.LINE_AA, 4)
    else:
        g = (u - 0.7) / 0.3
        stub = 10 * (1 - g)
        pts = [(x - width, y0 - 2), (x + width, y0 - 2), (x + 2, y0 + stub + 4), (x - 2, y0 + stub + 4)]
        cv2.fillPoly(m, [np.round(np.array(pts) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        yy = y0 + 40 + 260 * g * g
        r = width * 0.8
        cv2.ellipse(m, (int(x * 16), int(yy * 16)), (int(r * 0.8 * 16), int(r * 1.4 * 16)), 0, 0, 360, int(255 * (1 - g * 0.8)), -1, cv2.LINE_AA, 4)
    mf = to_f(m)
    F.mask_over(grow(mf, 2), "scab-deep")
    F.mask_over(mf, color)
    hi = shift(mf, 2, 2) * mf
    F.mask_over(np.clip(mf - hi, 0, 1) * 0.0 + hi * 0.0, color)


def speed_lines(F, cx, cy, t, n, r_in, r_out, color, k, seed=0, th=(1, 3)):
    """Radialne linie pędu (anime), losowane co 2 klatki, zbiegające do środka."""
    if k <= 0:
        return
    rng = np.random.default_rng(seed * 1000 + int(t * FPS) // 2)
    m = full_mask()
    for _ in range(n):
        a = rng.uniform(0, 2 * math.pi)
        r0 = rng.uniform(r_in, r_in * 1.4)
        r1 = rng.uniform(r_out * 0.8, r_out)
        w = rng.uniform(*th)
        pa = (cx + math.cos(a) * r0, cy + math.sin(a) * r0)
        pb1 = (cx + math.cos(a - w / r1) * r1, cy + math.sin(a - w / r1) * r1)
        pb2 = (cx + math.cos(a + w / r1) * r1, cy + math.sin(a + w / r1) * r1)
        cv2.fillPoly(m, [np.round(np.array([pa, pb1, pb2]) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
    F.mask_over(to_f(m), color, k)


def title_tint(t, t_hit, u):
    """Napis przed uderzeniem = ciemna sylwetka pędząca w kamerę; w chwili uderzenia błysk kości."""
    if t < t_hit:
        return dict(op=cl(u * 4), tint="scab-dark", tint_k=0.75 * (1 - u * 0.5))
    return dict(op=1.0, tint="bone", tint_k=0.9 * (1 - seg(t, t_hit, t_hit + 0.07)))


def xform(cx, cy, sx, sy, rot, lx, ly):
    th = math.radians(rot)
    c, s = math.cos(th), math.sin(th)
    return (cx + c * sx * lx - s * sy * ly, cy + s * sx * lx + c * sy * ly)


# ---------------------------------------------------------------- wyjście
def load_bg():
    if not os.path.exists(BGPNG):
        os.makedirs(os.path.dirname(BGPNG), exist_ok=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "12.5", "-i", SRCVID, "-frames:v", "1", BGPNG], check=True)
    return np.asarray(Image.open(BGPNG).convert("RGB"), np.float32) / 255


def run(render, name, peak_t, langs=("pl",), en_peak=True):
    """render(t, lang, bg) -> (uint8 HxWx3). Zapisuje mp4 (PL) + kadr PNG kulminacji PL i EN."""
    bg = load_bg()
    mp4 = os.path.join(OUTDIR, f"proba_wariant_{name}.mp4")
    cmd = ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
           "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart", mp4]
    pr = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    nfr = int(DUR * FPS)
    for f in range(nfr):
        img = render(f / FPS, "pl", bg)
        pr.stdin.write(img.tobytes())
        if f == int(round(peak_t * FPS)):
            Image.fromarray(img).save(os.path.join(OUTDIR, f"proba_wariant_{name}.png"))
    pr.stdin.close()
    pr.wait()
    if en_peak:
        img = render(peak_t, "en", bg)
        Image.fromarray(img).save(os.path.join(OUTDIR, f"proba_wariant_{name}_en.png"))
    print("ok", mp4)
