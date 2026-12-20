#!/usr/bin/env python3
"""Makieta „klatka” (Grafik, 20.12.2026): duże wydarzenia automatu jako obraz w ramie stojącej prosto.

Autor woli kadr niż scenę na całe pole, ale obecny (przechylony obrazek + napis pod nim) jest za słaby. Trzy
podkręcone warianty Ostatecznej Próby + Schemat w szkielecie najlepszego. Krój napisów: wyłącznie Grenze Gotisch
Black (art/v3/src/fonty_proba/GrenzeGotisch[wght].ttf, oś wght = 900); warstwy liter (lico, obwódka, wytłoczka)
z `glyph_layers` generatora art/v3/gen_big_event.py – tylko z innym krojem, generator bez zmian.

  K1 „Okno na łańcuchach” – rama prosto, wisi na dwóch łańcuchach; szczyt tronu z kapturem wychodzi ponad ramę;
     OSTATECZNA na dolnej listwie, PRÓBA wielka pod ramą (łuk), zachodzi na listwę.
  K2 „Żelazna klatka”    – kute żelazo: grot-sztachety, gotycki szczyt, narożne okucia z kolcami, zęby brony
     u góry otworu; bordowa tabliczka przykuta do dolnej belki, PRÓBA wystaje poza jej obrys.
  K3 „Herb”              – rama z klejnotem (klepsydra w medalionie), bordowa wstęga z OSTATECZNA, PRÓBA łukiem
     na wierzchu; całość symetryczna na osi.

Elementy ramy rysowane proceduralnie (maski 2× → AA, rampa tokenów, faza z lewej-góry, ziarno, obrys ink) –
robocze. Barwy tylko z assets/palette/tokens.json. Nic z gry nie jest zmieniane.

Uruchom: python3 art/v3/makiety/uklad_klatka.py <katalog_wejścia> <katalog_wyjścia>
Wejście: tlo_bonus_czyste.png, teraz_proba.png, teraz_schemat.png.
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "art", "v3"))
sys.path.insert(0, HERE)
import gen_big_event as gbe  # noqa: E402
import uklad_a as UA  # noqa: E402  (tło, światło, cień, zwój)

P = gbe.P
FIELD_W = UA.FIELD_W
CX = UA.CX
W, H = 1920, 1080
GRENZE = os.path.join(REPO, "art", "v3", "src", "fonty_proba", "GrenzeGotisch[wght].ttf")
SS = 2  # nadpróbkowanie masek


def grenze(size):
    f = ImageFont.truetype(GRENZE, size)
    f.set_variation_by_axes([900])
    return f


# ================================================================ maski i bryły
class Mask:
    """Maska rysowana w 2× (PIL), oddawana jako float 1920×1080 z AA."""

    def __init__(self):
        self.im = Image.new("L", (W * SS, H * SS), 0)
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        return [(x * SS, y * SS) for x, y in pts]

    def rect(self, x0, y0, x1, y1, v=255):
        self.d.rectangle([x0 * SS, y0 * SS, x1 * SS - 1, y1 * SS - 1], fill=v)

    def poly(self, pts, v=255):
        self.d.polygon(self._p(pts), fill=v)

    def ellipse(self, cx, cy, rx, ry, v=255):
        self.d.ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=v)

    def ring(self, cx, cy, rx, ry, w):
        self.ellipse(cx, cy, rx, ry)
        self.ellipse(cx, cy, rx - w, ry - w, 0)

    def line(self, pts, w, v=255):
        self.d.line(self._p(pts), fill=v, width=int(w * SS), joint="curve")
        for x, y in (pts[0], pts[-1]):
            self.ellipse(x, y, w / 2, w / 2, v)

    def paste(self, small, x, y):
        """small: L w skali 2× – maksimum z istniejącą maską."""
        reg = self.im.crop((int(x * SS), int(y * SS), int(x * SS) + small.size[0], int(y * SS) + small.size[1]))
        self.im.paste(Image.fromarray(np.maximum(np.asarray(reg), np.asarray(small))), (int(x * SS), int(y * SS)))

    def get(self):
        return np.asarray(self.im.resize((W, H), Image.BOX), np.float32) / 255


def shift(a, dx, dy):
    return cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (a.shape[1], a.shape[0]), flags=cv2.INTER_LINEAR)


def bbox(m, pad=24):
    ys, xs = np.nonzero(m > 0.002)
    if len(xs) == 0:
        return None
    pad = int(math.ceil(pad))
    return (int(max(0, xs.min() - pad)), int(max(0, ys.min() - pad)), int(min(W, xs.max() + pad + 1)),
            int(min(H, ys.max() + pad + 1)))


def ramp(h, y0, y1, toks):
    u = (np.arange(h, dtype=np.float32) - y0) / max(1e-6, y1 - y0)
    pos = np.linspace(0, 1, len(toks)).astype(np.float32)
    cols = np.stack([P[t] for t in toks])
    return np.stack([np.interp(u, pos, cols[:, c]) for c in range(3)], -1)[:, None, :]


def solid(mask, toks, y0, y1, bevel=3, hi=("ash-light", 0.85), lo=("ink", 0.65), outline=3, grain=0.10, seed=1,
          spec=None, horiz=None):
    """Bryła: rampa pionowa tokenów, faza jasna z lewej-góry i ciemna z prawej-dołu, ziarno, obrys ink.

    spec = (token, alfa) – cienki blik na samej krawędzi lewej-górnej (kute żelazo); horiz = (x0, x1, toks) – rampa
    pozioma mnożona (np. wstęga). Zwraca RGBA PIL 1920×1080."""
    b = bbox(mask, outline + bevel + 6)
    out = np.zeros((H, W, 4), np.uint8)
    if b is None:
        return Image.fromarray(out)
    x0, yA, x1, yB = b
    m = mask[yA:yB, x0:x1]
    hh, ww = m.shape
    rgb = np.broadcast_to(ramp(H, y0, y1, toks)[yA:yB], (hh, ww, 3)).copy()
    if horiz is not None:
        u = (np.arange(x0, x1, dtype=np.float32) - horiz[0]) / (horiz[1] - horiz[0])
        pos = np.linspace(0, 1, len(horiz[2])).astype(np.float32)
        cols = np.stack([P[t] for t in horiz[2]])
        hr = np.stack([np.interp(u, pos, cols[:, c]) for c in range(3)], -1)[None, :, :]
        rgb = rgb * 0.5 + hr * 0.5
    hm = np.clip(m - shift(m, bevel, bevel), 0, 1)
    lm = np.clip(m - shift(m, -bevel, -bevel), 0, 1)
    rgb = rgb * (1 - hm[..., None] * hi[1]) + P[hi[0]] * hm[..., None] * hi[1]
    rgb = rgb * (1 - lm[..., None] * lo[1]) + P[lo[0]] * lm[..., None] * lo[1]
    if spec is not None:
        sm = np.clip(m - shift(m, 1.2, 1.2), 0, 1)
        rgb = rgb * (1 - sm[..., None] * spec[1]) + P[spec[0]] * sm[..., None] * spec[1]
    if grain:
        rng = np.random.default_rng(seed)
        n = cv2.GaussianBlur(rng.standard_normal((hh, ww)).astype(np.float32), (0, 0), 1.3)
        n2 = cv2.GaussianBlur(rng.standard_normal((hh, ww)).astype(np.float32), (0, 0), 6)
        rgb = rgb * (1 + grain * (1.6 * n + 2.5 * n2)[..., None])
    rgb = np.clip(rgb, 0, 1)
    o = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * outline + 1, 2 * outline + 1))) if outline else m
    o = np.maximum(o, m)
    col = (rgb * m[..., None] + P["ink"] * (o - m)[..., None]) / np.maximum(o[..., None], 1e-4)
    sub = np.dstack([np.clip(col, 0, 1), np.clip(o, 0, 1)])
    out[yA:yB, x0:x1] = (sub * 255 + 0.5).astype(np.uint8)
    return Image.fromarray(out)


IRON = ("ash-light", "panel", "void-2", "iron-shadow", "void-deep")
IRON_D = ("panel", "void-2", "iron-shadow", "void-deep")
BORDO = ("blood", "scab", "scab-dark", "scab-deep")
BORDO_L = ("blood", "blood", "scab", "scab-dark")


def rivet(m, x, y, r):
    m.ellipse(x, y, r, r)


def rivets_layer(pts, r, seed=3):
    m = Mask()
    for x, y in pts:
        rivet(m, x, y, r)
    mm = m.get()
    # rampa per nit: liczona w lokalnym y – przybliżenie: jasna faza mocna, ziarno małe
    return solid(mm, ("ash-light", "void-2"), 0, 1080, bevel=max(1, r * 0.45), hi=("bone-shade", 0.55),
                 lo=("void-deep", 0.8), outline=2, grain=0.03, seed=seed)


def shadow_of(canvas, layer, off=(0, 16), blur=18, alpha=0.8):
    UA.drop_shadow(canvas, layer, (0, 0), off=off, blur=blur, alpha=alpha)


# ================================================================ łańcuch
def chain_layers(p0, p1, link=40, w=8, seed=5):
    """Łańcuch od p0 do p1: ogniwa naprzemiennie „przodem” (owal) i „bokiem” (belka). Zwraca (bok, przód)."""
    L = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
    ang = math.atan2(p1[1] - p0[1], p1[0] - p0[0])
    step = link - w * 1.6
    n = int(L / step) + 1
    mf, me = Mask(), Mask()
    for i in range(n):
        t = i * step + link / 2
        cx = p0[0] + math.cos(ang) * t
        cy = p0[1] + math.sin(ang) * t
        S = int((link + 2 * w) * SS * 1.5)
        im = Image.new("L", (S, S), 0)
        d = ImageDraw.Draw(im)
        c = S / 2
        if i % 2 == 0:
            rx, ry = link / 2 * SS, link * 0.34 * SS
            d.ellipse([c - rx, c - ry, c + rx, c + ry], fill=255)
            d.ellipse([c - rx + w * SS, c - ry + w * SS, c + rx - w * SS, c + ry - w * SS], fill=0)
        else:
            rx, ry = link / 2 * SS, w * 0.75 * SS
            d.rounded_rectangle([c - rx, c - ry, c + rx, c + ry], radius=ry, fill=255)
        im = im.rotate(-math.degrees(ang), Image.BICUBIC)
        (mf if i % 2 == 0 else me).paste(im, cx - S / SS / 2, cy - S / SS / 2)
    e = solid(me.get(), IRON, min(p0[1], p1[1]) - 200, max(p0[1], p1[1]) + 200, bevel=2, hi=("flesh-dark", 0.7), outline=2,
              grain=0.05, seed=seed)
    f = solid(mf.get(), IRON, min(p0[1], p1[1]) - 200, max(p0[1], p1[1]) + 200, bevel=2.5, hi=("flesh-dark", 0.8),
              outline=2, grain=0.05, seed=seed + 1, spec=("bone-shade", 0.35))
    return e, f


# ================================================================ napisy (Grenze)
def style(base, size, **over):
    st = UA.scaled_style(base, size)
    st.update(over)
    return st


def glyph_line(text, st, center, radius, arc="smile", track=None):
    """Warstwy (back, inner, face) napisu Grenze Gotisch Black na łuku (jak uklad_a.arc_line, inny krój)."""
    size = st["size"]
    font = grenze(size)
    asc, _ = font.getmetrics()
    cap = float(-font.getbbox("H", anchor="ls")[1])
    tr = st.get("track", 0) if track is None else track
    total = font.getlength(text) + tr * (len(text) - 1)
    out = [Image.new("RGBA", (W, H), (0, 0, 0, 0)) for _ in range(3)]
    for i, ch in enumerate(text):
        if ch == " ":
            continue
        adv = font.getlength(ch)
        pen = font.getlength(text[:i]) + tr * i
        ls, off = gbe.glyph_layers(ch, st, font, cap, asc)
        if ls is None:
            continue
        s = pen + adv / 2 - total / 2
        th = s / radius
        x = center[0] + radius * math.sin(th)
        dy = radius * (1 - math.cos(th))
        y = center[1] - dy if arc == "smile" else center[1] + dy
        deg = math.degrees(th) * (1 if arc == "smile" else -1)
        ax = adv / 2
        h, w = ls[0].shape[:2]
        rr = int(math.ceil(max(math.hypot(off[0] - ax, off[1]), math.hypot(off[0] + w - ax, off[1]),
                               math.hypot(off[0] - ax, off[1] + h), math.hypot(off[0] + w - ax, off[1] + h)))) + 4
        S = 2 * rr
        for k in range(3):
            c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            c.paste(Image.fromarray(ls[k]), (int(rr + off[0] - ax), int(rr + off[1])))
            if abs(deg) > 0.05:
                c = c.rotate(deg, Image.BICUBIC)
            out[k].alpha_composite(c, (int(round(x - rr)), int(round(y - rr))))
    return out, total, cap


def put(canvas, layers):
    for l in layers:
        canvas.alpha_composite(l)


def glow_under(canvas, layers, color, blur=34, k=0.5):
    return UA.title_glow(canvas, layers, color, blur, k).convert("RGBA")


def ink_halo(canvas, layers, blur=10, k=0.85):
    """Ciemna aureola pod napisem (czytelność na jasnych promieniach / bieli)."""
    a = np.asarray(layers[0], np.float32)[..., 3] / 255
    m = np.clip(cv2.GaussianBlur(cv2.dilate(a, np.ones((9, 9), np.uint8)), (0, 0), blur) * k, 0, 1)
    sh = np.zeros((H, W, 4), np.uint8)
    sh[..., :3] = (P["void-deep"] * 255).astype(np.uint8)
    sh[..., 3] = (m * 255).astype(np.uint8)
    canvas.alpha_composite(Image.fromarray(sh))


# ================================================================ ilustracja
ART_CROP = (2, 0, 586, 334)  # bez resztek starego napisu (y > 334) i szarej krawędzi z prawej


def art_in_opening(canvas, op, y_top_art, extra=None):
    """Wkleja panel_trial w otwór op=(x0,y0,x1,y1): góra otworu = wiersz y_top_art ilustracji, szerokość wycentrowana.
    extra = maska wieloboku (w px ilustracji) pokazana także ponad otworem. Zwraca (warstwa_extra|None, skala, rect)."""
    art = UA.res("assets/sprites/reels_bonus/panel_trial.png").crop(ART_CROP)
    ox0, oy0, ox1, oy1 = op
    ah = ART_CROP[3] - ART_CROP[1]
    s = max((oy1 - oy0) / (ah - y_top_art), (ox1 - ox0) / art.size[0])
    aw2, ah2 = int(round(art.size[0] * s)), int(round(ah * s))
    big = art.resize((aw2, ah2), Image.LANCZOS)
    ax = int(round((ox0 + ox1) / 2 - aw2 / 2))
    ay = int(round(oy0 - y_top_art * s))
    full = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    full.paste(big, (ax, ay))
    clip = Image.new("L", (W, H), 0)
    ImageDraw.Draw(clip).rectangle([ox0, oy0, ox1 - 1, oy1 - 1], fill=255)
    inside = full.copy()
    inside.putalpha(clip)
    canvas.alpha_composite(inside)
    pop = None
    if extra is not None:
        m = Mask()
        m.poly([(ax + (x - ART_CROP[0]) * s, ay + y * s) for x, y in extra])
        mm = m.get()
        mm[oy0:, :] = 0  # tylko część ponad otworem
        a = np.asarray(full, np.float32)
        lay = a.copy()
        lay[..., 3] = mm * 255
        # obrys ink wokół wystającej sylwetki
        o = cv2.dilate(mm, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
        o[oy0 + 3:, :] = 0
        ol = np.zeros((H, W, 4), np.float32)
        ol[..., 3] = o * 255
        base = Image.fromarray(ol.astype(np.uint8))
        base.alpha_composite(Image.fromarray(np.clip(lay, 0, 255).astype(np.uint8)))
        pop = base
    return pop, s, (ax, ay, aw2, ah2)


THRONE = [(234, 134), (234, 46), (239, 21), (245, 38), (250, 37), (270, 11), (275, 11), (300, 34), (305, 36),
          (310, 22), (316, 40), (322, 46), (322, 134)]


def art_vignette(canvas, op, k=0.55):
    """Przyciemnienie brzegów otworu (głębia ramy) – ink, miękko."""
    x0, y0, x1, y1 = op
    m = np.zeros((H, W), np.float32)
    m[y0:y1, x0:x1] = 1
    inner = cv2.erode(m, np.ones((3, 3), np.uint8), iterations=1)
    d = cv2.distanceTransform((inner > 0).astype(np.uint8), cv2.DIST_L2, 5)
    a = np.clip(1 - d / 46, 0, 1) ** 1.6 * k * inner
    sh = np.zeros((H, W, 4), np.uint8)
    sh[..., :3] = 0
    sh[..., 3] = (a * 255).astype(np.uint8)
    canvas.alpha_composite(Image.fromarray(sh))


# ================================================================ rama bazowa (listwy)
def moulding(fr, op, seed=10, bordo_w=8, lip=6):
    """Rama prostokątna: zewnętrzne żelazo, bordowy wpust, wewnętrzna wardzga. fr/op = (x0,y0,x1,y1)."""
    layers = []
    m = Mask()
    m.rect(*fr)
    m.rect(op[0] - lip - bordo_w, op[1] - lip - bordo_w, op[2] + lip + bordo_w, op[3] + lip + bordo_w, 0)
    layers.append(solid(m.get(), IRON, fr[1], fr[3], bevel=4, hi=("flesh-dark", 0.75), outline=3, seed=seed,
                        spec=("bone-shade", 0.45)))
    m = Mask()
    m.rect(op[0] - lip - bordo_w, op[1] - lip - bordo_w, op[2] + lip + bordo_w, op[3] + lip + bordo_w)
    m.rect(op[0] - lip, op[1] - lip, op[2] + lip, op[3] + lip, 0)
    layers.append(solid(m.get(), BORDO, op[1] - 20, op[3] + 20, bevel=2, hi=("alarm", 0.35), lo=("void-deep", 0.7),
                        outline=2, seed=seed + 1, grain=0.06))
    m = Mask()
    m.rect(op[0] - lip, op[1] - lip, op[2] + lip, op[3] + lip)
    m.rect(*op, 0)
    layers.append(solid(m.get(), IRON_D, op[1], op[3], bevel=2, hi=("ash-light", 0.7), outline=2, seed=seed + 2))
    return layers


# ================================================================ tło sceny
def stage_trial(bg, L=(CX, 360)):
    c = UA.field_base(bg, edge=0.08, center=0.34, bottom=0.03)
    g = UA.res("assets/ui/big_event/glow.png")
    c = UA.add_light(c, g, P["scab"], L, (2300, 1700), 1.0)
    c = UA.add_light(c, g, P["blood"], L, (1700, 1250), 0.95)
    c = UA.add_light(c, g, P["alarm"], L, (1100, 820), 0.55)
    c = UA.add_light(c, UA.res("assets/ui/big_event/rays_dense.png"), P["alarm"], L, (2300, 2300), 0.85)
    c = UA.add_light(c, UA.res("assets/ui/big_event/rays.png"), P["blood"], L, (2000, 2000), 0.75)
    c = UA.add_light(c, UA.res("assets/ui/big_event/rays.png"), P["alarm"], L, (1300, 1300), 0.35)
    c = UA.embers(c, P["alarm"], 80, 3, (60, 40, 1340, 980))
    return c.convert("RGBA")


def stage_schem(bg, L=(CX, 380)):
    c = UA.field_base(bg, edge=0.10, center=0.34, bottom=0.04)
    g = UA.res("assets/ui/big_event/glow.png")
    c = UA.add_light(c, g, P["bone"], L, (1350, 1050), 0.60)
    c = UA.add_light(c, g, P["bone"], L, (760, 600), 0.35)
    c = UA.add_light(c, UA.res("assets/ui/big_event/rays_focus.png"), P["bone"], L, (1900, 1900), 0.95)
    c = UA.add_light(c, UA.res("assets/ui/big_event/rays.png"), P["bone-shade"], L, (1450, 1450), 0.40)
    c = UA.embers(c, P["bone"], 80, 5, (60, 30, 1340, 980), 2.6)
    return c.convert("RGBA")


def front_embers(canvas, color, n, seed, box):
    """Kilka iskier przed ramą (głębia)."""
    return UA.embers(canvas.convert("RGB"), color, n, seed, box, 3.6).convert("RGBA")


def BIG(size):
    """Styl „big” w Grenze: obwódka i wytłoczka przycięte (przy liniowym skalowaniu robiły ciężką plamę)."""
    k = size / 112
    return style("big", size, track=size * 0.03, inner=("blood", int(round(5.5 * k))), outer=("ink", int(round(3.6 * k))),
                 extrude=("scab-deep", int(round(5.8 * k))))
def WHITE(size):
    """Styl „white” w Grenze z przyciętym rantem (liniowo skalowany zlewał litery)."""
    k = size / 84
    return style("white", size, track=size * 0.03, inner=("void", int(round(3.2 * k)), "void"),
                 outer=("bone", int(round(2.8 * k))), edge=("ink", int(round(2.0 * k))), extrude=("void-2", int(round(4.5 * k))))


SMALL = lambda size: style("small", size, track=size * 0.06)  # noqa: E731


# ================================================================ K1 – okno na łańcuchach
K1_BIG, K1_DY, K1_R = 228, 204, 1000

def k1(bg):
    c = stage_trial(bg, (CX, 360))
    fr = (CX - 420, 146, CX + 420, 630)  # 840 × 484
    bar_b = 74
    op = (fr[0] + 34, fr[1] + 34, fr[2] - 34, fr[3] - bar_b)
    # łańcuchy (za ramą): od ucha w górnym narożniku do górnej krawędzi pola, lekko rozchylone
    eyes = [(fr[0] + 70, fr[1] - 2), (fr[2] - 70, fr[1] - 2)]
    chains = []
    for i, (ex, ey) in enumerate(eyes):
        top = (ex - 70 if i == 0 else ex + 70, -30)
        chains.append(chain_layers((top[0], top[1]), (ex, ey - 18), link=42, w=8, seed=20 + i))
    for e, f in chains:
        shadow_of(c, f, off=(10, 14), blur=10, alpha=0.6)
        c.alpha_composite(e)
        c.alpha_composite(f)
    # ucha (pierścienie na górnej listwie)
    m = Mask()
    for ex, ey in eyes:
        m.ring(ex, ey - 16, 16, 18, 7)
    eyes_l = solid(m.get(), IRON, fr[1] - 40, fr[1] + 4, bevel=2.5, hi=("flesh-dark", 0.8), outline=2,
                   spec=("bone-shade", 0.4))
    # cień ramy
    fm = Mask()
    fm.rect(*fr)
    fl = solid(fm.get(), ("void",), 0, 1, outline=0, grain=0)
    shadow_of(c, fl, off=(0, 26), blur=26, alpha=0.95)
    pop, s, arect = art_in_opening(c, op, 66, THRONE)
    art_vignette(c, op, 0.6)
    for l in moulding(fr, op, seed=11):
        c.alpha_composite(l)
    # dolna listwa: kartusz pod OSTATECZNA (płyta wpuszczona, bordo) + narożne rozety
    m = Mask()
    pw = 300
    m.poly([(CX - pw, op[3] + 14), (CX + pw, op[3] + 14), (CX + pw + 18, op[3] + 37), (CX + pw, op[3] + 60),
            (CX - pw, op[3] + 60), (CX - pw - 18, op[3] + 37)])
    c.alpha_composite(solid(m.get(), BORDO, op[3] + 14, op[3] + 60, bevel=2, hi=("blood", 0.6),
                            lo=("void-deep", 0.7), outline=3, seed=14, grain=0.05))
    m = Mask()
    for x, y in ((fr[0] + 17, fr[1] + 17), (fr[2] - 17, fr[1] + 17), (fr[0] + 17, fr[3] - 37), (fr[2] - 17, fr[3] - 37)):
        m.ellipse(x, y, 22, 22)
    c.alpha_composite(solid(m.get(), BORDO_L, fr[1] - 10, fr[3] + 10, bevel=3, hi=("alarm", 0.4), outline=3, seed=15))
    m = Mask()
    for x, y in ((fr[0] + 17, fr[1] + 17), (fr[2] - 17, fr[1] + 17), (fr[0] + 17, fr[3] - 37), (fr[2] - 17, fr[3] - 37)):
        m.ellipse(x, y, 10, 10)
    c.alpha_composite(solid(m.get(), IRON, fr[1], fr[3], bevel=2, hi=("bone-shade", 0.6), outline=2, seed=16))
    pts = []
    for t in np.linspace(fr[0] + 70, fr[2] - 70, 9):
        pts += [(t, fr[1] + 17)]
    for t in (fr[0] + 17, fr[2] - 17):
        for y in np.linspace(fr[1] + 70, op[3] - 30, 5):
            pts.append((t, y))
    c.alpha_composite(rivets_layer(pts, 4.5))
    c.alpha_composite(eyes_l)
    # szczyt tronu z kapturem ponad ramą
    shadow_of(c, pop, off=(6, 10), blur=8, alpha=0.7)
    c.alpha_composite(pop)
    # OSTATECZNA na listwie
    sm, sw, scap = glyph_line("OSTATECZNA", SMALL(54), (CX, op[3] + 37 + 15), 1e6)
    put(c, sm)
    # PRÓBA pod ramą, łukiem (końce w górę – P i A zachodzą na listwę, Ó niżej pod kartuszem)
    big_l, bw, bcap = glyph_line("PRÓBA", BIG(K1_BIG), (CX, fr[3] + K1_DY), K1_R)
    c = glow_under(c, big_l, P["alarm"], 40, 0.55)
    ink_halo(c, big_l, 12, 0.6)
    put(c, big_l)
    c = front_embers(c, P["alarm"], 14, 41, (200, 80, 1200, 900))
    info = dict(frame=fr, opening=op, art_scale=round(s, 3), pop_top=int(np.nonzero(np.asarray(pop)[..., 3].max(1))[0][0]),
                chains=[[e[0] - 70 if i == 0 else e[0] + 70, 0, e[0], e[1]] for i, e in enumerate(eyes)],
                small=dict(size=54, width=round(sw), baseline=op[3] + 52),
                big=dict(size=K1_BIG, width=round(bw), cap=round(bcap), baseline_center=fr[3] + K1_DY, radius=K1_R))
    return c, info


# ================================================================ K2 – żelazna klatka
def spear(m, x, y_base, h, w):
    """Grot sztachety: trzon + romb + dwa wąsy (lilia uproszczona)."""
    m.rect(x - w * 0.18, y_base - h * 0.55, x + w * 0.18, y_base)
    m.poly([(x, y_base - h), (x + w * 0.5, y_base - h * 0.62), (x, y_base - h * 0.42), (x - w * 0.5, y_base - h * 0.62)])
    m.poly([(x - w * 0.18, y_base - h * 0.48), (x - w * 0.75, y_base - h * 0.72), (x - w * 0.55, y_base - h * 0.42),
            (x - w * 0.18, y_base - h * 0.32)])
    m.poly([(x + w * 0.18, y_base - h * 0.48), (x + w * 0.75, y_base - h * 0.72), (x + w * 0.55, y_base - h * 0.42),
            (x + w * 0.18, y_base - h * 0.32)])
    m.ellipse(x, y_base - h * 0.30, w * 0.28, w * 0.2)


def k2(bg):
    c = stage_trial(bg, (CX, 330))
    fr = (CX - 420, 150, CX + 420, 600)
    t = 40
    op = (fr[0] + t, fr[1] + t, fr[2] - t, fr[3] - 46)
    # --- tył: grot-sztachety nad górną belką + gotycki szczyt
    m = Mask()
    for x in np.linspace(fr[0] + 60, fr[2] - 60, 11):
        if abs(x - CX) < 120:
            continue
        spear(m, x, fr[1] + 6, 62, 30)
    gm = Mask()
    gw, gh = 130, 100
    gm.poly([(CX - gw, fr[1] + 10), (CX - gw, fr[1] - 18), (CX, fr[1] - gh), (CX + gw, fr[1] - 18), (CX + gw, fr[1] + 10)])
    # żabki (czołganki) na połaciach szczytu
    for k in range(1, 4):
        u = k / 4
        for sgn in (-1, 1):
            px = CX + sgn * gw * (1 - u)
            py = fr[1] - 18 - (gh - 18) * u
            gm.poly([(px, py), (px + sgn * 18, py - 14), (px + sgn * 4, py + 10)])
    # krzyż-finiał
    gm.rect(CX - 6, fr[1] - gh - 40, CX + 6, fr[1] - gh + 8)
    gm.rect(CX - 20, fr[1] - gh - 28, CX + 20, fr[1] - gh - 18)
    gm.ellipse(CX, fr[1] - gh - 40, 7, 7)
    # kolce narożne (ukośne)
    km = Mask()
    for (x, y, sx, sy) in ((fr[0], fr[1], -1, -1), (fr[2], fr[1], 1, -1), (fr[0], fr[3], -1, 1), (fr[2], fr[3], 1, 1)):
        km.poly([(x + sx * 10, y + sy * 34), (x + sx * 66, y + sy * 66), (x + sx * 34, y + sy * 10), (x, y)])
    back = Mask()
    back.im = Image.fromarray(np.maximum(np.maximum(np.asarray(m.im), np.asarray(gm.im)), np.asarray(km.im)))
    bl = solid(back.get(), IRON, fr[1] - 180, fr[1] + 40, bevel=3, hi=("flesh-dark", 0.8), outline=3, seed=31,
               spec=("bone-shade", 0.5))
    shadow_of(c, bl, off=(0, 18), blur=16, alpha=0.8)
    fm = Mask()
    fm.rect(fr[0], fr[1], fr[2], fr[3] + 160)
    shadow_of(c, solid(fm.get(), ("void",), 0, 1, outline=0, grain=0), off=(0, 26), blur=28, alpha=0.95)
    c.alpha_composite(bl)
    # okno szczytu: maswerk (czwórliść) bordo
    m = Mask()
    for dx, dy in ((0, -14), (0, 14), (-14, 0), (14, 0)):
        m.ellipse(CX + dx, fr[1] - 52 + dy, 15, 15)
    c.alpha_composite(solid(m.get(), BORDO_L, fr[1] - 80, fr[1] - 24, bevel=2, hi=("alarm", 0.5), outline=3, seed=32))
    # --- ilustracja
    pop, s, arect = art_in_opening(c, op, 40, None)
    art_vignette(c, op, 0.65)
    # zęby podniesionej brony u góry otworu
    m = Mask()
    m.rect(op[0], op[1] + 10, op[2], op[1] + 22)
    for x in np.arange(op[0] + 22, op[2] - 10, 44):
        m.rect(x - 5, op[1], x + 5, op[1] + 42)
        m.poly([(x - 7, op[1] + 40), (x + 7, op[1] + 40), (x, op[1] + 64)])
    for x in np.arange(op[0] + 44, op[2] - 10, 44):
        m.rect(x - 2.5, op[1], x + 2.5, op[1] + 14)
    pl = solid(m.get(), IRON_D, op[1], op[1] + 64, bevel=2, hi=("ash-light", 0.8), outline=2, seed=33,
               spec=("flesh-dark", 0.5))
    shadow_of(c, pl, off=(4, 10), blur=6, alpha=0.8)
    c.alpha_composite(pl)
    # --- rama: kute belki z wpustem bordo
    for l in moulding(fr, op, seed=34, bordo_w=7, lip=5):
        c.alpha_composite(l)
    # rowek na belkach (kucie): ciemna linia w środku belki
    m = Mask()
    m.rect(fr[0] + 14, fr[1] + 14, fr[2] - 14, fr[1] + 18)
    m.rect(fr[0] + 14, fr[3] - 20, fr[2] - 14, fr[3] - 16)
    m.rect(fr[0] + 14, fr[1] + 14, fr[0] + 18, fr[3] - 16)
    m.rect(fr[2] - 18, fr[1] + 14, fr[2] - 14, fr[3] - 16)
    mm = m.get()
    sh = np.zeros((H, W, 4), np.uint8)
    sh[..., 3] = (mm * 200).astype(np.uint8)
    c.alpha_composite(Image.fromarray(sh))
    # narożne okucia: kwadratowa płyta + czwórliść + 4 nity
    m = Mask()
    cs = 40
    for x, y in ((fr[0], fr[1]), (fr[2], fr[1]), (fr[0], fr[3]), (fr[2], fr[3])):
        m.poly([(x - cs, y), (x, y - cs), (x + cs, y), (x, y + cs)])
    c.alpha_composite(solid(m.get(), IRON, fr[1] - cs, fr[3] + cs, bevel=4, hi=("flesh-dark", 0.85), outline=3, seed=35,
                            spec=("bone-shade", 0.5)))
    m = Mask()
    for x, y in ((fr[0], fr[1]), (fr[2], fr[1]), (fr[0], fr[3]), (fr[2], fr[3])):
        for dx, dy in ((0, -9), (0, 9), (-9, 0), (9, 0)):
            m.ellipse(x + dx, y + dy, 9, 9)
    c.alpha_composite(solid(m.get(), BORDO_L, fr[1] - 20, fr[3] + 20, bevel=2, hi=("alarm", 0.45), outline=2, seed=36))
    pts = []
    for x, y in ((fr[0], fr[1]), (fr[2], fr[1]), (fr[0], fr[3]), (fr[2], fr[3])):
        pts += [(x - 26, y), (x + 26, y), (x, y - 26), (x, y + 26)]
    for xx in np.linspace(fr[0] + 80, fr[2] - 80, 10):
        pts += [(xx, fr[1] + 28), (xx, fr[3] - 30)]
    for yy in np.linspace(fr[1] + 80, fr[3] - 80, 5):
        pts += [(fr[0] + 20, yy), (fr[2] - 20, yy)]
    c.alpha_composite(rivets_layer(pts, 4.2, 37))
    # --- tabliczka przykuta do dolnej belki
    pw, ph = 300, 150
    py0 = fr[3] - 26
    plq = (CX - pw, py0, CX + pw, py0 + ph)
    m = Mask()
    n = 20
    m.poly([(plq[0] + n, plq[1]), (plq[2] - n, plq[1]), (plq[2], plq[1] + n), (plq[2], plq[3] - n), (plq[2] - n, plq[3]),
            (plq[0] + n, plq[3]), (plq[0], plq[3] - n), (plq[0], plq[1] + n)])
    rim = solid(m.get(), IRON, plq[1], plq[3], bevel=3, hi=("flesh-dark", 0.8), outline=3, seed=41, spec=("bone-shade", 0.45))
    shadow_of(c, rim, off=(0, 16), blur=14, alpha=0.85)
    c.alpha_composite(rim)
    m = Mask()
    i_ = 12
    m.poly([(plq[0] + n + i_ - 4, plq[1] + i_), (plq[2] - n - i_ + 4, plq[1] + i_), (plq[2] - i_, plq[1] + n + i_ - 4),
            (plq[2] - i_, plq[3] - n - i_ + 4), (plq[2] - n - i_ + 4, plq[3] - i_), (plq[0] + n + i_ - 4, plq[3] - i_),
            (plq[0] + i_, plq[3] - n - i_ + 4), (plq[0] + i_, plq[1] + n + i_ - 4)])
    c.alpha_composite(solid(m.get(), BORDO, plq[1], plq[3], bevel=3, hi=("blood", 0.7), lo=("void-deep", 0.7), outline=2,
                            seed=42, grain=0.07))
    c.alpha_composite(rivets_layer([(plq[0] + 22, plq[3] - 22), (plq[2] - 22, plq[3] - 22)], 5, 43))
    # kute klamry: tabliczka przykuta do belki (opaski przez krawędź)
    m = Mask()
    for x in (plq[0] + 46, plq[2] - 46):
        m.rect(x - 17, fr[3] - 44, x + 17, plq[1] + 46)
        m.poly([(x - 17, plq[1] + 46), (x + 17, plq[1] + 46), (x, plq[1] + 64)])
    cl = solid(m.get(), IRON, fr[3] - 44, plq[1] + 64, bevel=3, hi=("flesh-dark", 0.85), outline=3, seed=45,
               spec=("bone-shade", 0.5))
    shadow_of(c, cl, off=(3, 8), blur=5, alpha=0.8)
    c.alpha_composite(cl)
    c.alpha_composite(rivets_layer([(x, y) for x in (plq[0] + 46, plq[2] - 46) for y in (fr[3] - 30, plq[1] + 34)], 5, 46))
    # napis: OSTATECZNA u góry tabliczki, PRÓBA wielka – szersza od tabliczki, wystaje dołem
    sm, sw, scap = glyph_line("OSTATECZNA", SMALL(50), (CX, plq[1] + 50), 1e6)
    put(c, sm)
    big_size = 206
    big_base = plq[1] + 50 + 10 + int(0.835 * big_size)
    big_l, bw, bcap = glyph_line("PRÓBA", BIG(big_size), (CX, big_base), 1e6)
    c = glow_under(c, big_l, P["alarm"], 40, 0.5)
    ink_halo(c, big_l, 12, 0.55)
    put(c, big_l)
    c = front_embers(c, P["alarm"], 14, 44, (200, 80, 1200, 900))
    info = dict(frame=fr, opening=op, art_scale=round(s, 3), plaque=plq, gable_top=fr[1] - gh - 66,
                small=dict(size=50, width=round(sw), baseline=plq[1] + 50),
                big=dict(size=big_size, width=round(bw), cap=round(bcap), baseline=big_base))
    return c, info


# ================================================================ K3 – herb
def ribbon_masks(cx, cy, L, h, R, tail=120, drop=34):
    """Wstęga na łuku (smile, promień R, środek linii środkowej (cx, cy)): (pas, ogony, zagięcia)."""
    def pt(s, off):
        th = s / R
        x = cx + R * math.sin(th)
        y = cy - R * (1 - math.cos(th))
        nx, ny = -math.sin(th), math.cos(th)  # normalna w dół
        return x + nx * off, y + ny * off
    band = Mask()
    N = 80
    top = [pt(s, -h / 2) for s in np.linspace(-L / 2, L / 2, N)]
    bot = [pt(s, h / 2) for s in np.linspace(L / 2, -L / 2, N)]
    band.poly(top + bot)
    tails, folds = Mask(), Mask()
    for sgn in (-1, 1):
        ex, ey_t = pt(sgn * L / 2, -h / 2)
        _, ey_b = pt(sgn * L / 2, h / 2)
        ix = ex - sgn * 46  # ogon zaczyna się pod pasem
        ox = ex + sgn * tail
        tails.poly([(ix, ey_t + drop), (ox, ey_t + drop - 10), (ox - sgn * 34, (ey_t + ey_b) / 2 + drop - 4),
                    (ox, ey_b + drop + 2), (ix, ey_b + drop)])
        folds.poly([(ex, ey_t), (ex, ey_b), (ex - sgn * 46, ey_b + drop), (ex - sgn * 46, ey_t + drop)])
    return band.get(), tails.get(), folds.get()


def hourglass_mask(m, cx, cy, s):
    m.rect(cx - s * 0.62, cy - s, cx + s * 0.62, cy - s * 0.84)
    m.rect(cx - s * 0.62, cy + s * 0.84, cx + s * 0.62, cy + s)
    m.poly([(cx - s * 0.5, cy - s * 0.84), (cx + s * 0.5, cy - s * 0.84), (cx + s * 0.08, cy), (cx + s * 0.5, cy + s * 0.84),
            (cx - s * 0.5, cy + s * 0.84), (cx - s * 0.08, cy)])


def k3(bg):
    c = stage_trial(bg, (CX, 340))
    fr = (CX - 380, 122, CX + 380, 552)  # 760 × 430 + klejnot
    t = 36
    op = (fr[0] + t, fr[1] + t, fr[2] - t, fr[3] - t)
    # klejnot: gotycki szczyt z medalionem (klepsydra) – za ramą
    gm = Mask()
    gw, gh = 170, 104
    gm.poly([(CX - gw, fr[1] + 20), (CX - gw + 30, fr[1] - 20), (CX, fr[1] - gh), (CX + gw - 30, fr[1] - 20),
             (CX + gw, fr[1] + 20)])
    gm.ellipse(CX, fr[1] - 52, 62, 62)
    # sterczyny boczne ramy
    for x in (fr[0] - 6, fr[2] + 6):
        gm.rect(x - 16, fr[1] - 30, x + 16, fr[3] + 20)
        gm.poly([(x - 20, fr[1] - 28), (x, fr[1] - 96), (x + 20, fr[1] - 28)])
        gm.ellipse(x, fr[1] - 96, 7, 7)
    fm = Mask()
    fm.rect(fr[0] - 20, fr[1] - 60, fr[2] + 20, fr[3] + 40)
    shadow_of(c, solid(fm.get(), ("void",), 0, 1, outline=0, grain=0), off=(0, 26), blur=28, alpha=0.95)
    gl = solid(gm.get(), IRON, fr[1] - gh, fr[3], bevel=3, hi=("flesh-dark", 0.85), outline=3, seed=51,
               spec=("bone-shade", 0.5))
    c.alpha_composite(gl)
    m = Mask()
    m.ellipse(CX, fr[1] - 52, 48, 48)
    c.alpha_composite(solid(m.get(), BORDO, fr[1] - 100, fr[1] - 4, bevel=3, hi=("alarm", 0.4), lo=("void-deep", 0.7),
                            outline=3, seed=52))
    m = Mask()
    hourglass_mask(m, CX, fr[1] - 52, 32)
    c.alpha_composite(solid(m.get(), ("bone", "bone-shade", "flesh"), fr[1] - 86, fr[1] - 18, bevel=2,
                            hi=("bone", 0.5), lo=("flesh-dark", 0.6), outline=2, seed=53, grain=0.03))
    pop, s, arect = art_in_opening(c, op, 30, None)
    art_vignette(c, op, 0.6)
    for l in moulding(fr, op, seed=54, bordo_w=8, lip=5):
        c.alpha_composite(l)
    c.alpha_composite(rivets_layer([(x, fr[1] + 16) for x in np.linspace(fr[0] + 40, fr[2] - 40, 12)]
                                   + [(x, fr[3] - 16) for x in np.linspace(fr[0] + 40, fr[2] - 40, 12)]
                                   + [(fr[0] + 16, y) for y in np.linspace(fr[1] + 50, fr[3] - 50, 6)]
                                   + [(fr[2] - 16, y) for y in np.linspace(fr[1] + 50, fr[3] - 50, 6)], 4, 55))
    # wstęga z OSTATECZNA (łuk smile), zachodzi na dolną belkę
    R = 1500
    rcy, rL, rh = fr[3] + 10, 700, 74
    band, tails, folds = ribbon_masks(CX, rcy, rL, rh, R, tail=130, drop=30)
    tl = solid(tails, ("scab", "scab-dark", "scab-deep"), rcy - 60, rcy + 80, bevel=3, hi=("blood", 0.55),
               lo=("void-deep", 0.7), outline=3, seed=56, grain=0.06)
    fl = solid(folds, ("scab-deep", "void-deep"), rcy - 40, rcy + 80, bevel=1, hi=("scab-dark", 0.5), outline=3, seed=57,
               grain=0.03)
    bl = solid(band, BORDO_L, rcy - 60, rcy + 50, bevel=3, hi=("alarm", 0.45), lo=("void-deep", 0.6), outline=3, seed=58,
               grain=0.07, horiz=(CX - rL / 2, CX + rL / 2, ("scab", "blood", "blood", "scab")))
    shadow_of(c, bl, off=(0, 16), blur=14, alpha=0.8)
    c.alpha_composite(tl)
    c.alpha_composite(fl)
    c.alpha_composite(bl)
    # obszycie wstęgi: dwie cienkie linie kości tuż przy brzegach
    for off in (-rh / 2 + 7, rh / 2 - 7):
        m = Mask()
        pts = []
        for sv in np.linspace(-rL / 2 + 14, rL / 2 - 14, 60):
            th = sv / R
            pts.append((CX + (R - 0) * math.sin(th) - math.sin(th) * off,
                        rcy - R * (1 - math.cos(th)) + math.cos(th) * off))
        m.line(pts, 1.6)
        sh = np.zeros((H, W, 4), np.uint8)
        sh[..., :3] = (P["flesh-dark"] * 255).astype(np.uint8)
        sh[..., 3] = (m.get() * 200).astype(np.uint8)
        c.alpha_composite(Image.fromarray(sh))
    rib_st = style("small", 52, face=("bone", "bone-shade", "flesh"), inner=("ink", 3, "ink"), outer=("ink", 2),
                   extrude=("scab-deep", 4), track=52 * 0.10)
    sm, sw, scap = glyph_line("OSTATECZNA", rib_st, (CX, rcy + 17), R)
    put(c, sm)
    big_size = 236
    big_dy = 17 + 30 + int(0.835 * big_size)
    big_l, bw, bcap = glyph_line("PRÓBA", BIG(big_size), (CX, rcy + big_dy), R - 400)
    c = glow_under(c, big_l, P["alarm"], 40, 0.55)
    ink_halo(c, big_l, 12, 0.6)
    put(c, big_l)
    c = front_embers(c, P["alarm"], 14, 59, (200, 80, 1200, 900))
    info = dict(frame=fr, opening=op, art_scale=round(s, 3), crest_top=fr[1] - gh - 10,
                ribbon=dict(center=(CX, rcy), length=rL, height=rh, radius=R, tails=130),
                small=dict(size=52, width=round(sw)), big=dict(size=big_size, width=round(bw), cap=round(bcap),
                                                               baseline_center=rcy + big_dy, radius=R - 400))
    return c, info


# ================================================================ Schemat (szkielet K1: łańcuchy)
def schem(bg, ink_id="clock_collar"):
    c = stage_schem(bg, (CX, 360))
    S = 2.05
    scroll = UA.load_scroll()
    sw_, sh_ = int(360 * S), int(300 * S)
    scroll = scroll.resize((sw_, sh_), Image.LANCZOS)
    sx, sy = CX - sw_ // 2, 40
    a = np.asarray(scroll)[..., 3]
    ys, xs = np.nonzero(a > 40)
    top_y = sy + ys.min()
    # łańcuchy do końców górnego wałka
    rows = np.nonzero(a[ys.min() + 4] > 40)[0]
    lx, rx = sx + rows.min() + 14, sx + rows.max() - 14
    for i, (ex, ey) in enumerate(((lx, top_y + 6), (rx, top_y + 6))):
        top = (ex - 60 if i == 0 else ex + 60, -30)
        e, f = chain_layers(top, (ex, ey), link=40, w=8, seed=70 + i)
        UA.drop_shadow(c, f, (0, 0), off=(8, 12), blur=10, alpha=0.4)
        c.alpha_composite(e)
        c.alpha_composite(f)
    UA.drop_shadow(c, scroll, (sx, sy), off=(0, 22), blur=22, alpha=0.8)
    c.alpha_composite(scroll, (sx, sy))
    ink = UA.res("assets/sprites/v3/workshop/schematics/schem_ink_%s.png" % ink_id)
    ih = 280
    ink = ink.resize((ih, ih), Image.LANCZOS)
    c.alpha_composite(ink, (CX - ih // 2 - 10, sy + int(78 * S)))
    paper_bottom = sy + ys.max()
    wst = WHITE(60)
    wst["track"] = 60 * 0.10
    sm, sw, _ = glyph_line("ZDOBYTO", wst, (CX, paper_bottom + 52), 1e6)
    big_l, bw, bcap = glyph_line("SCHEMAT!", WHITE(186), (CX, paper_bottom + 222), 1700)
    c = glow_under(c, big_l, P["bone"], 40, 0.3)
    ink_halo(c, sm, 10, 0.7)
    put(c, sm)
    put(c, big_l)
    info = dict(scroll=(sx, sy, sw_, sh_), paper_bottom=int(paper_bottom),
                small=dict(size=60, width=round(sw), baseline=int(paper_bottom + 52)),
                big=dict(size=186, width=round(bw), cap=round(bcap), baseline_center=int(paper_bottom + 222), radius=1700))
    return c, info


def schem_herb(bg, ink_id="clock_collar"):
    """Schemat w szkielecie K3: zwój + biała wstęga z ZDOBYTO, SCHEMAT! łukiem."""
    c = stage_schem(bg, (CX, 340))
    S = 2.0
    scroll = UA.load_scroll()
    sw_, sh_ = int(360 * S), int(300 * S)
    scroll = scroll.resize((sw_, sh_), Image.LANCZOS)
    sx, sy = CX - sw_ // 2, 34
    a = np.asarray(scroll)[..., 3]
    ys, _ = np.nonzero(a > 40)
    UA.drop_shadow(c, scroll, (sx, sy), off=(0, 22), blur=22, alpha=0.8)
    c.alpha_composite(scroll, (sx, sy))
    ink = UA.res("assets/sprites/v3/workshop/schematics/schem_ink_%s.png" % ink_id).resize((270, 270), Image.LANCZOS)
    c.alpha_composite(ink, (CX - 145, sy + int(76 * S)))
    paper_bottom = sy + ys.max()
    R = 1500
    rcy, rL, rh = paper_bottom - 6, 600, 70
    band, tails, folds = ribbon_masks(CX, rcy, rL, rh, R, tail=120, drop=28)
    c.alpha_composite(solid(tails, ("bone-shade", "flesh", "flesh-dark"), rcy - 60, rcy + 80, bevel=3, hi=("bone", 0.6),
                            lo=("flesh-dark", 0.6), outline=3, seed=81, grain=0.05))
    c.alpha_composite(solid(folds, ("flesh-dark", "void-2"), rcy - 40, rcy + 80, bevel=1, hi=("flesh", 0.4), outline=3,
                            seed=82, grain=0.03))
    bl = solid(band, ("bone", "bone", "bone-shade", "flesh"), rcy - 50, rcy + 50, bevel=3, hi=("bone", 0.7),
               lo=("flesh-dark", 0.6), outline=3, seed=83, grain=0.04)
    UA.drop_shadow(c, bl, (0, 0), off=(0, 14), blur=14, alpha=0.7)
    c.alpha_composite(bl)
    rib = style("small", 50, face=("void-2", "void", "ink"), inner=("bone", 2, "bone"), outer=("ink", 2),
                extrude=("flesh-dark", 0), track=50 * 0.12)
    rib["extrude"] = ("flesh-dark", 0)
    sm, sw, _ = glyph_line("ZDOBYTO", rib, (CX, rcy + 16), R)
    put(c, sm)
    big_l, bw, bcap = glyph_line("SCHEMAT!", WHITE(186), (CX, rcy + 196), R + 200)
    c = glow_under(c, big_l, P["bone"], 40, 0.3)
    put(c, big_l)
    return c, dict(scroll=(sx, sy, sw_, sh_), ribbon=dict(center=(CX, rcy), length=rL), big=dict(size=186, width=round(bw)))


# ================================================================ arkusz
def sheet(items, out):
    hw, hh = 960, 540
    lab = 44
    font = ImageFont.truetype(os.path.join(REPO, "assets/fonts/BTSilkscreenPL.ttf"), 32)
    cols = 2
    rows = (len(items) + 1) // 2
    sh = Image.new("RGB", (hw * cols + 12, (hh + lab) * rows + 12 * (rows - 1)), UA.tok("void")[:3])
    d = ImageDraw.Draw(sh)
    for i, (name, im) in enumerate(items):
        x, y = (i % cols) * (hw + 12), (i // cols) * (hh + lab + 12)
        d.text((x + 10, y + 6), name, font=font, fill=UA.tok("bone")[:3])
        sh.paste(im.convert("RGB").resize((hw, hh), Image.LANCZOS), (x, y + lab))
    sh.save(out)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else src
    os.makedirs(out, exist_ok=True)
    only = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    bg = Image.open(os.path.join(src, "tlo_bonus_czyste.png")).convert("RGB")
    info = {}
    res = {}
    for name, fn in (("K1_proba", k1), ("K2_proba", k2), ("K3_proba", k3), ("K_schemat", schem),
                     ("K_schemat_herb", schem_herb)):
        if only and name not in only:
            continue
        im, inf = fn(bg)
        im.convert("RGB").save(os.path.join(out, name + ".png"))
        res[name] = im
        info[name] = inf
    if not only:
        now = Image.open(os.path.join(src, "teraz_proba.png"))
        sheet([("TERAZ", now), ("K1 OKNO NA ŁAŃCUCHACH", res["K1_proba"]), ("K2 ŻELAZNA KLATKA", res["K2_proba"]),
               ("K3 HERB", res["K3_proba"])], os.path.join(out, "K_arkusz.png"))
        sheet([("TERAZ", Image.open(os.path.join(src, "teraz_schemat.png"))), ("SCHEMAT – ŁAŃCUCHY (K1)", res["K_schemat"]),
               ("SCHEMAT – HERB (K3)", res["K_schemat_herb"])], os.path.join(out, "K_arkusz_schemat.png"))
    print(json.dumps(info, ensure_ascii=False, indent=1, default=lambda v: v.item() if hasattr(v, "item") else str(v)))


if __name__ == "__main__":
    main()
