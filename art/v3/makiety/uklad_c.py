#!/usr/bin/env python3
"""Makieta układu C (Grafik, 20.12.2026) – „obraz prosto, napis po własnej krzywej, przecina obraz”.

Autor: przechylenie kadru działa średnio; „napis może iść inną krzywą niż sam obraz, obraz nie musi być obrócony,
może trochę ten napis być na nim”. Wzór: plansze bonusu / big win z automatów (scenka + wielki napis).

  C1 – kadr Próby prosto (0°), tytuł po wznoszącej się prostej (−8°) z perspektywą liter (rosną w prawo,
       jak napis lecący do widza), „PRÓBA” zachodzi na dolny prawy róg kadru i wychodzi poza niego,
       „OSTATECZNA” mniejsza, zaczepiona nad lewym początkiem „PRÓBA”.
  C2 – kadr −1,5°, tytuł po łuku (styczna −3° → −15°) na ciemnej wstędze-szarfie w barwach sztandaru.
  C  schemat – zwój prosto, „ZDOBYTO” + „SCHEMAT!” stylem `white` po tej samej przekątnej co C1.

Tylko makieta (statyczny obraz) – niczego w grze nie zmienia. Litery renderowane funkcją glyph_layers
z art/v3/gen_big_event.py (ten sam krój i warstwy co atlas BigEventFx), w rozmiarze każdej litery osobno.
Uruchom: python3 art/v3/makiety/uklad_c.py <katalog_wyjścia z tlo_bonus_czyste.png i teraz_*.png>
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "art", "v3"))
import gen_big_event as G  # noqa: E402

P = G.P
if "--font" in sys.argv:  # krój tytułów (inter | grenze | plik); domyślnie jak w grze
    _i = sys.argv.index("--font")
    G.set_title_font(sys.argv[_i + 1])
    del sys.argv[_i:_i + 2]
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
W, H = 1920, 1080
FIELD_W = 1401  # pole gry; prawy panel nietknięty


def A(p):
    return os.path.join(REPO, p)


def load_rgba(path):
    return np.asarray(Image.open(path).convert("RGBA"), np.float32) / 255


def premul(rgba):
    out = rgba.copy()
    out[..., :3] *= out[..., 3:4]
    return out


# ---------- kompozycja (premultiplied float) ----------

def over(base, pm, x=0, y=0):
    """base: H×W×3; pm: h×w×4 premultiplied, wklejone w (x, y) z przycięciem."""
    h, w = pm.shape[:2]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
    if x0 >= x1 or y0 >= y1:
        return
    s = pm[y0 - y:y1 - y, x0 - x:x1 - x]
    base[y0:y1, x0:x1] = s[..., :3] + base[y0:y1, x0:x1] * (1 - s[..., 3:4])


def add(base, mask, color, k=1.0, x=0, y=0, clip_field=True):
    h, w = mask.shape[:2]
    x0, y0, x1, y1 = max(0, x), max(0, y), min(FIELD_W if clip_field else W, x + w), min(H, y + h)
    if x0 >= x1 or y0 >= y1:
        return
    m = mask[y0 - y:y1 - y, x0 - x:x1 - x]
    base[y0:y1, x0:x1] += m[..., None] * np.asarray(color, np.float32) * k


def warp_full(pm, M):
    return cv2.warpAffine(pm, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def place_rot(pm, cx, cy, deg, scale=1.0):
    """Obraca/skaluje obraz wokół jego środka i stawia środek w (cx, cy) – pełna klatka premultiplied."""
    h, w = pm.shape[:2]
    M = cv2.getRotationMatrix2D((w / 2, h / 2), deg, scale)
    M[0, 2] += cx - w / 2
    M[1, 2] += cy - h / 2
    out = warp_full(pm, M)
    out[..., 3] = np.clip(out[..., 3], 0, 1)
    out[..., :3] = np.clip(out[..., :3], 0, out[..., 3:4])
    return out


# ---------- tło ----------

def background(kind):
    bg = np.asarray(Image.open(os.path.join(OUT, "tlo_bonus_czyste.png")).convert("RGB"), np.float32) / 255
    bg = bg.copy()
    # dymek demona (x 340…1052, y 862…948) – zamalowany posadzką z wierszy wyżej, z miękkim szwem
    y0, y1, x0, x1, dy = 856, 952, 336, 1060, 104
    patch = bg[y0 - dy:y1 - dy, x0:x1].copy()
    m = np.ones((y1 - y0, x1 - x0), np.float32)
    m = cv2.GaussianBlur(np.pad(m, 14)[:, :], (0, 0), 6)[14:-14, 14:-14]
    m = np.clip(m * 1.6, 0, 1)[..., None]
    bg[y0:y1, x0:x1] = patch * m + bg[y0:y1, x0:x1] * (1 - m)
    # przyciemnienie pola (panel bez zmian) + winieta
    f = bg[:, :FIELD_W]
    yy, xx = np.mgrid[0:H, 0:FIELD_W].astype(np.float32)
    r = np.hypot((xx - 700) / 900, (yy - 420) / 640)
    vig = np.clip(1 - 0.55 * np.clip(r - 0.35, 0, 1) ** 1.2, 0.35, 1)[..., None]
    if kind == "trial":
        f = f * 0.36 + P["scab-deep"] * 0.22
    else:
        f = f * 0.34 + P["void-deep"] * 0.18
    bg[:, :FIELD_W] = f * vig
    return bg


def light(base, kind, cx, cy):
    def mask(name, size, rot=0.0):
        a = load_rgba(A("assets/ui/big_event/" + name))[..., 3]
        a = cv2.resize(a, (size, size), interpolation=cv2.INTER_CUBIC)
        if rot:
            a = cv2.warpAffine(a, cv2.getRotationMatrix2D((size / 2, size / 2), rot, 1), (size, size))
        return np.clip(a, 0, 1)

    if kind == "trial":
        g = mask("glow.png", 1500)
        add(base, g, P["blood"], 0.55, cx - 750, cy - 750)
        r = mask("rays.png", 1900, 8)
        add(base, r, P["scab"], 0.9, cx - 950, cy - 950)
        r = mask("rays_dense.png", 1700, 3)
        add(base, r, P["blood"], 0.85, cx - 850, cy - 850)
        add(base, r, P["alarm"], 0.35, cx - 850, cy - 850)
        g = mask("glow.png", 700)
        add(base, g, P["alarm"], 0.55, cx - 350, cy - 350)
        g = mask("glow.png", 300)
        add(base, g, P["bone"], 0.35, cx - 150, cy - 150)
    else:
        g = mask("glow.png", 1300)
        add(base, g, P["bone-shade"], 0.28, cx - 650, cy - 650)
        r = mask("rays_focus.png", 1800, 5)
        add(base, r, P["bone"], 0.75, cx - 900, cy - 900)
        g = mask("glow.png", 640)
        add(base, g, P["bone"], 0.45, cx - 320, cy - 320)
    np.clip(base, 0, 1, out=base)


def sparks(base, kind, seed, n=70):
    rng = np.random.default_rng(seed)
    blob = load_rgba(A("assets/ui/big_event/glow.png"))[..., 3]
    for _ in range(n):
        x, y = rng.uniform(40, FIELD_W - 40), rng.uniform(40, 900)
        s = int(rng.choice([6, 8, 10, 14, 22]))
        b = cv2.resize(blob, (s, s))
        col = (P["alarm"] if rng.random() < 0.6 else P["bone"]) if kind == "trial" else P["bone"]
        add(base, b, col, rng.uniform(0.4, 1.0), int(x), int(y))
    np.clip(base, 0, 1, out=base)


# ---------- obraz (kadr Próby / zwój) ----------

def trial_card():
    frame = load_rgba(A("assets/sprites/reels_bonus/panel_frame.png"))
    pic = load_rgba(A("assets/sprites/reels_bonus/panel_trial.png"))
    card = np.zeros_like(frame)
    card[26:26 + 350, 26:26 + 590] = pic
    pf, pc = premul(frame), premul(card)
    return pf + pc * (1 - pf[..., 3:4])


def scroll_card(machine="clock_collar"):
    sc = np.asarray(Image.open(A("assets/anim/reels_prize_v2/static_schematic.png")).convert("RGBA"))
    sc = sc.copy()
    a = sc[..., 3]
    # kratkowa mgiełka taśmy (w grze odfiltrowywana shaderem scroll_dedither): zostaw tylko spójny zwój
    solid = cv2.morphologyEx((a > 200).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(solid)
    keep = np.zeros_like(solid)
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] > 400:
            keep[lab == i] = 1
    keep = cv2.dilate(keep, np.ones((3, 3), np.uint8))
    sc[..., 3] = np.where(keep > 0, a, 0)
    big = np.asarray(Image.fromarray(sc, "RGBA").resize((720, 600), Image.NEAREST), np.float32) / 255
    # Maszyna tuszem mnożona w pergamin (jak schem_ink_reveal), środek nieco pod środkiem zwoju
    ink = load_rgba(A("assets/sprites/v3/workshop/schematics/schem_ink_%s.png" % machine))
    ih = 300
    ink = cv2.resize(ink, (ih, ih), interpolation=cv2.INTER_CUBIC)
    cx, cy = 360, 300 + 14
    x0, y0 = cx - ih // 2, cy - ih // 2
    reg = big[y0:y0 + ih, x0:x0 + ih]
    # cień tuszu
    sh = cv2.GaussianBlur(ink[..., 3], (0, 0), 6)
    reg[..., :3] *= (1 - 0.16 * sh[..., None])
    ia = ink[..., 3:4]
    reg[..., :3] = reg[..., :3] * (1 - ia) + reg[..., :3] * ink[..., :3] * ia
    return premul(big)


def drop_shadow(base, card_full, dx, dy, blur, k):
    a = cv2.GaussianBlur(card_full[..., 3], (0, 0), blur)
    M = np.float32([[1, 0, dx], [0, 1, dy]])
    a = cv2.warpAffine(a, M, (W, H))
    base *= (1 - k * a[..., None])


# ---------- napis po krzywej ----------

_GCACHE = {}


def glyph(ch, style, size):
    key = (ch, style, size)
    if key in _GCACHE:
        return _GCACHE[key]
    st0 = G.STYLES[style]
    f = size / st0["size"]
    st = dict(st0)
    st["size"] = size
    st["inner"] = (st0["inner"][0], max(1, round(st0["inner"][1] * f))) + tuple(st0["inner"][2:])
    st["outer"] = (st0["outer"][0], max(1, round(st0["outer"][1] * f)))
    st["extrude"] = (st0["extrude"][0], max(1, round(st0["extrude"][1] * f)))
    if "edge" in st0:
        st["edge"] = (st0["edge"][0], max(1, round(st0["edge"][1] * f)))
    font = G.title_font(size)
    asc, _ = font.getmetrics()
    cap = float(-font.getbbox("H", anchor="ls")[1])
    layers, off = G.glyph_layers(ch, st, font, cap, asc)
    res = ([premul(l.astype(np.float32) / 255) for l in layers], off, font, cap)
    _GCACHE[key] = res
    return res


class Path:
    """Krzywa jako gęsta łamana: pozycja i kąt stycznej po długości łuku."""

    def __init__(self, pts):
        pts = np.asarray(pts, np.float64)
        d = np.hypot(*np.diff(pts, axis=0).T)
        self.s = np.concatenate([[0], np.cumsum(d)])
        self.pts = pts
        self.L = self.s[-1]

    def at(self, s):
        x = np.interp(s, self.s, self.pts[:, 0])
        y = np.interp(s, self.s, self.pts[:, 1])
        e = 2.0
        x1, y1 = np.interp(s + e, self.s, self.pts[:, 0]), np.interp(s + e, self.s, self.pts[:, 1])
        x0, y0 = np.interp(s - e, self.s, self.pts[:, 0]), np.interp(s - e, self.s, self.pts[:, 1])
        return x, y, math.atan2(y1 - y0, x1 - x0)


def line_path(x0, y0, deg, length=2000):
    t = np.linspace(-200, length, 800)
    a = math.radians(deg)
    return Path(np.stack([x0 + t * math.cos(a), y0 + t * math.sin(a)], 1)), 200.0


def bezier_path(p0, p1, p2, p3, ext=200):
    t = np.linspace(0, 1, 1200)[:, None]
    p0, p1, p2, p3 = (np.asarray(p, np.float64) for p in (p0, p1, p2, p3))
    pts = (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3
    # przedłużenia po stycznych (dla wstęgi i podpisu przed początkiem)
    d0 = (pts[1] - pts[0]) / np.linalg.norm(pts[1] - pts[0])
    d1 = (pts[-1] - pts[-2]) / np.linalg.norm(pts[-1] - pts[-2])
    pre = pts[0] - d0 * np.linspace(ext, 1, 100)[:, None]
    post = pts[-1] + d1 * np.linspace(1, ext, 100)[:, None]
    return Path(np.concatenate([pre, pts, post])), float(ext)


def layout(text, style, path, s0, size0, size1, track=0.0, normal_off=0.0):
    """Pozycje liter: (ch, size, x, y, kąt). Rozmiar rośnie liniowo od size0 do size1 (perspektywa)."""
    n = len(text)
    out = []
    s = s0
    prev = None
    for i, ch in enumerate(text):
        size = int(round(size0 + (size1 - size0) * (i / max(1, n - 1))))
        layers, off, font, cap = glyph(ch, style, size)
        if prev is not None:
            s += font.getlength(prev + ch) - font.getlength(prev) - font.getlength(ch)
        adv = font.getlength(ch)
        x, y, ang = path.at(s)
        _, _, ang_c = path.at(s + adv / 2)
        nx, ny = math.sin(ang_c), -math.cos(ang_c)  # normalna „w górę”
        out.append((ch, size, x + nx * normal_off, y + ny * normal_off, ang_c))
        s += adv + track * size / G.STYLES[style]["size"]
        prev = ch
    return out, s


def text_layers(items, style):
    """3 warstwy całego napisu (pełne klatki premultiplied): back, inner, face."""
    outs = [np.zeros((H, W, 4), np.float32) for _ in range(3)]
    for ch, size, x, y, ang in items:
        if ch == " ":
            continue
        layers, off, _, _ = glyph(ch, style, size)
        c, s_ = math.cos(ang), math.sin(ang)
        R = np.array([[c, -s_], [s_, c]])
        t = R @ np.array(off, np.float64) + np.array([x, y])
        M = np.float32(np.hstack([R, t[:, None]]))
        for k in range(3):
            g = warp_full(layers[k], M)
            g[..., 3] = np.clip(g[..., 3], 0, 1)
            outs[k] = g + outs[k] * (1 - g[..., 3:4])
    return outs


def draw_text(base, words, shadow=(P["ink"], 0.65, 14, (10, 16)), glow=None):
    """words: lista (items, style) w kolejności rysowania; cień i poświata pod całością."""
    all_layers = [text_layers(it, st) for it, st in words]
    alpha = np.zeros((H, W), np.float32)
    for ls in all_layers:
        alpha = np.maximum(alpha, ls[0][..., 3])
    if glow is not None:
        col, k, blur = glow
        g = cv2.GaussianBlur(alpha, (0, 0), blur)
        add(base, g, col, k, clip_field=False)
        np.clip(base, 0, 1, out=base)
    if shadow is not None:
        col, k, blur, (dx, dy) = shadow
        a = cv2.GaussianBlur(alpha, (0, 0), blur)
        a = cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (W, H))
        base[:] = base * (1 - k * a[..., None]) + np.asarray(col) * k * a[..., None]
    for ls in all_layers:  # słowo po słowie (późniejsze słowo nad wcześniejszym), w słowie 3 przejścia
        for l in ls:
            over(base, l)


# ---------- wstęga (C2) ----------

def ribbon(base, path, s_a, s_b, h_a, h_b, center_off_a, center_off_b):
    """Szarfa-sztandar wzdłuż krzywej od s_a do s_b: półwysokość i środek (wzdłuż normalnej) rosną liniowo
    (perspektywa jak litery), końce wcięte w jaskółczy ogon, za końcami krótkie zagięcia (ciemniejszy spód)."""
    SS = 3
    n = 160
    ss = np.linspace(s_a, s_b, n)

    def frame_at(i, s=None):
        s = ss[i] if s is None else s
        u = np.clip((s - s_a) / (s_b - s_a), 0, 1)
        x, y, a = path.at(s)
        nx, ny = math.sin(a), -math.cos(a)
        h = h_a + (h_b - h_a) * u
        co = center_off_a + (center_off_b - center_off_a) * u
        return x + nx * co, y + ny * co, nx, ny, math.cos(a), math.sin(a), h

    def strip(k0, k1):
        """Pas między ułamkami półwysokości k0…k1 (−1 = dół, 1 = góra) – wielokąt."""
        up, dn = [], []
        for i in range(n):
            cx_, cy_, nx, ny, _, _, h = frame_at(i)
            up.append((cx_ + nx * h * k1, cy_ + ny * h * k1))
            dn.append((cx_ + nx * h * k0, cy_ + ny * h * k0))
        return up + dn[::-1]

    def swallow(i, sign):
        cx_, cy_, nx, ny, tx, ty, h = frame_at(i)
        d = h * 0.7
        return [(cx_ + nx * h, cy_ + ny * h), (cx_ + sign * tx * d * 0.05, cy_ + sign * ty * d * 0.05),
                (cx_ - sign * tx * d, cy_ - sign * ty * d), (cx_ - nx * h, cy_ - ny * h)]

    body = strip(-1, 1)
    # wycięcia jaskółczego ogona na końcach
    notch_l = swallow(0, -1)
    notch_r = swallow(n - 1, 1)
    # zagięcia: krótkie kawałki za końcami, przesunięte w dół (widać spód materiału)
    folds = []
    for i, sign in ((0, -1), (n - 1, 1)):
        cx_, cy_, nx, ny, tx, ty, h = frame_at(i)
        L = h * 1.1
        ox, oy = -nx * h * 0.35, -ny * h * 0.35
        folds.append([(cx_ + ox + nx * h * 0.9, cy_ + oy + ny * h * 0.9),
                      (cx_ + ox + sign * tx * L + nx * h * 0.9, cy_ + oy + sign * ty * L + ny * h * 0.9),
                      (cx_ + ox + sign * tx * L * 0.55, cy_ + oy + sign * ty * L * 0.55),
                      (cx_ + ox + sign * tx * L - nx * h * 0.9, cy_ + oy + sign * ty * L - ny * h * 0.9),
                      (cx_ + ox - nx * h * 0.9, cy_ + oy - ny * h * 0.9)])

    def poly_mask(polys, holes=()):
        im = Image.new("L", (W * SS, H * SS), 0)
        d = ImageDraw.Draw(im)
        for pl in polys:
            d.polygon([(px * SS, py * SS) for px, py in pl], fill=255)
        for pl in holes:
            d.polygon([(px * SS, py * SS) for px, py in pl], fill=0)
        return np.asarray(im.resize((W, H), Image.BOX), np.float32) / 255

    def paint(mask, col, k=1.0):
        base[:] = base * (1 - k * mask[..., None]) + np.asarray(col) * k * mask[..., None]

    mf = poly_mask(folds)
    mb = poly_mask([body], [notch_l, notch_r])
    sh = cv2.GaussianBlur(np.maximum(mf, mb), (0, 0), 14)
    sh = cv2.warpAffine(sh, np.float32([[1, 0, 10], [0, 1, 16]]), (W, H))
    paint(sh, P["ink"], 0.65)
    paint(np.clip(cv2.dilate(mf, G.kern(4)), 0, 1), P["ink"])
    paint(mf, P["scab-deep"])
    paint(np.clip(cv2.dilate(mb, G.kern(5)), 0, 1), P["ink"])
    paint(mb, P["scab-dark"])
    paint(poly_mask([strip(-0.62, 0.78)]) * mb, P["scab"])  # środek materiału jaśniejszy, dół w cieniu
    paint(poly_mask([strip(0.50, 0.66)]) * mb, P["blood"], 0.55)  # połysk pod górną lamówką
    paint(poly_mask([strip(0.80, 0.87), strip(-0.87, -0.80)]) * mb, P["flesh-dark"], 0.95)  # lamówki

# ---------- warianty ----------

def compose_trial(variant):
    base = background("trial")
    cx, cy = 700, 330
    light(base, "trial", cx, cy - 10)
    sparks(base, "trial", 3)
    card = trial_card()
    k = 1.08
    deg = 0.0 if variant == "C1" else 1.5  # cv2: dodatni = przeciwnie do wskazówek (lewa krawędź niżej → „−1,5°”)
    full = place_rot(card, cx, cy, deg, k)
    drop_shadow(base, full, 12, 18, 16, 0.75)
    over(base, full)
    if variant == "C1":
        path, s0 = line_path(372, 704, -8.0)
        big, s_end = layout("PRÓBA", "big", path, s0, 150, 206, track=4)
        small, _ = layout("OSTATECZNA", "small", path, s0 - 6, 66, 78, track=3, normal_off=184)
        draw_text(base, [(small, "small"), (big, "big")], glow=(P["blood"], 0.9, 26))
    else:
        path, s0 = bezier_path((330, 716), (560, 712), (820, 660), (1120, 572), ext=260)
        big, s_end = layout("PRÓBA", "big", path, s0 + 20, 150, 200, track=4)
        sz0, sz1 = 150, 200
        ribbon(base, path, s0 - 60, s_end + 50, sz0 * 0.50, sz1 * 0.50, sz0 * 0.34, sz1 * 0.34)
        small, _ = layout("OSTATECZNA", "small", path, s0 + 6, 64, 74, track=3, normal_off=190)
        draw_text(base, [(small, "small"), (big, "big")], glow=(P["blood"], 0.6, 22))
    base[:, FIELD_W:] = background_panel()
    return base


_PANEL = None


def background_panel():
    global _PANEL
    if _PANEL is None:
        bg = np.asarray(Image.open(os.path.join(OUT, "tlo_bonus_czyste.png")).convert("RGB"), np.float32) / 255
        _PANEL = bg[:, FIELD_W:].copy()
    return _PANEL


def compose_schematic():
    base = background("schem")
    cx, cy = 700, 330
    light(base, "schem", cx, cy)
    sparks(base, "schem", 5, 55)
    card = scroll_card()
    full = place_rot(card, cx, cy, 0.0, 0.95)
    drop_shadow(base, full, 10, 16, 14, 0.7)
    over(base, full)
    path, s0 = line_path(372, 676, -8.0)
    big, _ = layout("SCHEMAT!", "white", path, s0, 112, 150, track=7)
    small, _ = layout("ZDOBYTO", "white", path, s0 + 2, 60, 70, track=6, normal_off=124)
    draw_text(base, [(small, "white"), (big, "white")], shadow=(P["ink"], 0.75, 12, (8, 14)),
              glow=(P["bone"], 0.25, 30))
    base[:, FIELD_W:] = background_panel()
    return base


def save(base, name):
    im = Image.fromarray((np.clip(base, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")
    im.save(os.path.join(OUT, name))
    print("zapisano", os.path.join(OUT, name))
    return im


def main():
    c1 = save(compose_trial("C1"), "C1_proba.png")
    c2 = save(compose_trial("C2"), "C2_proba.png")
    save(compose_schematic(), "C_schemat.png")
    now = Image.open(os.path.join(OUT, "teraz_proba.png")).convert("RGB")
    # porównanie: kadr pola gry (bez panelu), 3 obok siebie
    crop = (0, 40, 1400, 1000)
    tiles = [im.crop(crop).resize((700, 480), Image.LANCZOS) for im in (now, c1, c2)]
    cmp_ = Image.new("RGB", (2100 + 40, 540), tuple(int(v * 255) for v in P["void"]))
    d = ImageDraw.Draw(cmp_)
    fnt = ImageFont.truetype(G.F_TITLE, 30)
    for i, (t, lab) in enumerate(zip(tiles, ("TERAZ", "C1 · PRZEKĄTNA + PERSPEKTYWA", "C2 · ŁUK + SZARFA"))):
        cmp_.paste(t, (10 + i * 710, 50))
        d.text((14 + i * 710, 8), lab, font=fnt, fill=tuple(int(v * 255) for v in P["bone"]))
    cmp_.save(os.path.join(OUT, "C_porownanie.png"))
    print("zapisano", os.path.join(OUT, "C_porownanie.png"))


if __name__ == "__main__":
    main()
