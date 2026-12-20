#!/usr/bin/env python3
"""Wzorzec „duże wydarzenie” (Grafik, 19.12.2026) – części do BigEventFx (scripts/ui/big_event_fx.gd).

Autor: „jeżeli zdobywamy schemat, napis musi być taki jak przy Ostatecznej Próbie – wow, dopingowo; przy większych
eventach takie coś się dzieje; fancy font + światło jak przy Ostatecznej Próbie”.

Krój i styl 1:1 z tytułu „OSTATECZNA PRÓBA” (komunikat v6, art/anim_v3/reels_bonus_src/komunikat/warianty_v6/
common.py `title_sprite`): InterDisplay Black Italic, lico kość → cień kości → akcent, obwódka krwi, obrys czerni,
ciężka wytłoczka w dół-prawo. Tu jako ATLAS GLIFÓW (dowolny tekst – nazwy Maszyn, przyszłe eventy) w dwóch stylach:
  big   – jak „PRÓBA” (tytuł wydarzenia),
  small – jak „OSTATECZNA” (podpis, np. nazwa Maszyny).
Każdy glif ma 3 warstwy w jednym pudełku: back (wytłoczka + obrys czerni), inner (obwódka krwi, rampa blood→scab),
face (lico z rampą i cieniem wewnętrznym). Kod składa napis w 3 przejściach (wszystkie back, potem inner, potem
face) – nakładanie jak w sumie masek całego słowa. Rampa pionowa liczona od wysokości wersalika (stała dla glifów).
Do tego miękkie maski światła (białe, barwione tokenami w kodzie, blend add): promienie i poświata.

Barwy: tylko tokeny assets/palette/tokens.json i przejścia między nimi (ilustracja `linear` – jak części v6).
Wynik: assets/ui/big_event/{glyphs_big,glyphs_small,rays,glow}.png + glyphs.json.
Uruchom: python3 art/v3/gen_big_event.py [--sheet <png>] [--font inter|grenze|<plik.ttf>]
"""
import json
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(REPO, "assets", "ui", "big_event")
F_TITLE = "/usr/share/fonts/opentype/inter/InterDisplay-BlackItalic.otf"
# Kroje do wyboru (--font <klucz>); domyślnie Inter (jak w grze). Grenze Gotisch Black – próba autora 20.12.2026.
TITLE_FONTS = {
    "inter": (F_TITLE, None),
    "grenze": (os.path.join(HERE, "src", "fonty_proba", "GrenzeGotisch[wght].ttf"), 900),
}
_title_font = TITLE_FONTS["inter"]


def set_title_font(key_or_path, wght=None):
    """Ustawia krój tytułów: klucz z TITLE_FONTS albo ścieżka do pliku (+ oś wght dla krojów zmiennych)."""
    global _title_font
    _title_font = TITLE_FONTS[key_or_path] if key_or_path in TITLE_FONTS else (key_or_path, wght)


def title_font(size):
    f = ImageFont.truetype(_title_font[0], size)
    if _title_font[1] is not None:
        f.set_variation_by_axes([_title_font[1]])
    return f

_tok = json.load(open(os.path.join(REPO, "assets", "palette", "tokens.json")))["color"]["tokens"]
P = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
     for t in _tok if t["value"].startswith("#")}

CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZĄĆĘŁŃÓŚŹŻ0123456789!?.,-'·:&/()+×"
# style jak title_sprite v6: rozmiar, lico (góra, środek, dół), obwódka (token, px), obrys, wytłoczka
STYLES = {
    "big": dict(size=112, face=("bone", "bone-shade", "blood"), inner=("blood", 7), outer=("ink", 5),
                extrude=("scab-deep", 12)),
    "small": dict(size=60, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 5), outer=("ink", 4),
                  extrude=("scab-deep", 7)),
    # 20.12.2026 (autor: „napis cały biały, ramka czarno-biała” – schemat): lico kość, czarna obwódka, biały rant,
    # zewnętrzny obrys ink (czytelny na białym świetle), wytłoczka void-2; bez czerwieni
    "white": dict(size=84, face=("bone", "bone", "bone-shade"), inner=("void", 5, "void"), outer=("bone", 5),
                  edge=("ink", 3), extrude=("void-2", 8), track=7),
}
ATLAS_W = 2048
GAP = 2


def kern(r):
    r = max(1, int(round(r)))
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def grow(a, r):
    return cv2.dilate(a, kern(r)) if r > 0 else a


def shrink(a, r):
    return cv2.erode(a, kern(r)) if r > 0 else a


def shift(a, dx, dy):
    return cv2.warpAffine(a, np.float32([[1, 0, dx], [0, 1, dy]]), (a.shape[1], a.shape[0]), flags=cv2.INTER_LINEAR)


def smooth(e0, e1, x):
    u = np.clip((x - e0) / (e1 - e0), 0, 1)
    return u * u * (3 - 2 * u)


class Layer:
    """RGBA premultiplied float."""

    def __init__(self, h, w):
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)

    def over(self, alpha, color):
        alpha = np.clip(alpha, 0, 1)
        col = color if np.ndim(color) == 3 else np.asarray(color, np.float32)[None, None, :]
        self.rgb = col * alpha[..., None] + self.rgb * (1 - alpha[..., None])
        self.a = alpha + self.a * (1 - alpha)

    def straight(self):
        a = np.clip(self.a, 0, 1)
        rgb = np.where(a[..., None] > 1e-4, self.rgb / np.maximum(a[..., None], 1e-4), 0)
        img = (np.dstack([np.clip(rgb, 0, 1), a]) * 255 + 0.5).astype(np.uint8)
        img[img[..., 3] == 0, :3] = 0
        return img


def ramp_y(h, w, y0, y1, stops):
    """Pionowa rampa (h, w, 3): stops = [(u, token), ...] w układzie u = (y − y0) / (y1 − y0)."""
    u = (np.arange(h, dtype=np.float32) - y0) / max(1e-6, y1 - y0)
    pos = np.array([s[0] for s in stops], np.float32)
    cols = np.stack([P[s[1]] for s in stops])
    out = np.stack([np.interp(u, pos, cols[:, c]) for c in range(3)], -1)
    return np.broadcast_to(out[:, None, :], (h, w, 3)).copy()


def glyph_layers(ch, st, font, cap, asc):
    """3 warstwy glifu (back, inner, face) jako RGBA uint8 w jednym pudełku + przesunięcie względem pióra (linia bazowa)."""
    ir, orr, er = st["inner"][1], st["outer"][1], st["extrude"][1]
    pad = ir + orr + er + st.get("edge", ("", 0))[1] + 10
    size = st["size"]
    W = int(font.getlength(ch) + size * 0.6) + 2 * pad
    H = int(size * 1.6) + 2 * pad
    base = pad + int(asc)
    im = Image.new("L", (W, H), 0)
    ImageDraw.Draw(im).text((pad, base), ch, font=font, fill=255, anchor="ls")
    m = np.asarray(im, np.float32) / 255
    sh = st.get("shear", 0.0)  # pochylenie (tan kąta) wokół linii bazowej – dla krojów prostych
    if sh:
        m = cv2.warpAffine(m, np.float32([[1, -sh, sh * base], [0, 1, 0]]), (W, H), flags=cv2.INTER_LINEAR)
    o2 = grow(m, ir + orr)
    o1 = grow(m, ir)
    back = Layer(H, W)
    if "edge" in st:  # obrys poza rantem (rant jasny – inaczej ginie na białym świetle)
        o2 = grow(m, ir + orr + st["edge"][1])
        back.over(o2, P[st["edge"][0]])
        o2r = grow(m, ir + orr)
    else:
        o2r = o2
    if er > 0:
        ex = o2.copy()
        for k in range(1, er + 1):
            ex = np.maximum(ex, shift(o2, k * 0.35, k))
        back.over(ex, P["ink"])
        back.over(np.clip(ex - o2, 0, 1) * shrink(ex, 2), P[st["extrude"][0]])
    back.over(o2r, P[st["outer"][0]])
    y0, y1 = base - cap, base
    inner = Layer(H, W)
    inner.over(o1, ramp_y(H, W, y0, y1, [(0.0, st["inner"][0]), (1.0, st["inner"][2] if len(st["inner"]) > 2 else "scab")]))
    face = Layer(H, W)
    yy = (np.arange(H, dtype=np.float32) - y0) / (y1 - y0)
    u1 = smooth(0.44, 0.52, yy)[:, None, None]
    u2 = smooth(0.66, 1.0, yy)[:, None, None]
    f0, f1, f2 = (P[n] for n in st["face"])
    col = f0 * (1 - u1) + f1 * u1
    col = np.broadcast_to(col * (1 - u2) + f2 * u2, (H, W, 3)).copy()
    face.over(m, col)
    d = max(2, size * 0.035)  # cień wewnętrzny z prawej-dołu (światło z lewej-góry)
    face.over(np.clip(m - shift(m, -d, -d), 0, 1) * 0.9, f2)
    layers = [back.straight(), inner.straight(), face.straight()]
    al = layers[0][..., 3]
    ys, xs = np.nonzero(al > 0)
    if len(xs) == 0:
        return None, (0, 0)
    x0, x1, y0b, y1b = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    return [l[y0b:y1b, x0:x1] for l in layers], (int(x0 - pad), int(y0b - base))


def build_atlas(name, st):
    font = title_font(st["size"])
    asc, desc = font.getmetrics()
    hb = font.getbbox("H", anchor="ls")
    cap = float(-hb[1])
    glyphs = {}
    items = []
    for ch in CHARS:
        ls, off = glyph_layers(ch, st, font, cap, asc)
        if ls is not None:
            items.append((ch, ls, off))
    # półki: każdy glif = 3 warstwy obok siebie
    x = y = 0
    row_h = 0
    places = []
    for ch, ls, off in items:
        h, w = ls[0].shape[:2]
        cw = 3 * (w + GAP)
        if x + cw > ATLAS_W:
            x = 0
            y += row_h + GAP
            row_h = 0
        places.append((ch, ls, off, x, y))
        x += cw
        row_h = max(row_h, h)
    H = y + row_h
    H += (-H) % 4
    atlas = np.zeros((H, ATLAS_W, 4), np.uint8)
    for ch, ls, off, x, y in places:
        h, w = ls[0].shape[:2]
        for k, l in enumerate(ls):
            xx = x + k * (w + GAP)
            atlas[y:y + h, xx:xx + w] = l
        glyphs[ch] = {"rect": [x, y, w, h], "step": w + GAP, "off": list(off), "adv": round(float(font.getlength(ch)), 2)}
    glyphs[" "] = {"rect": [0, 0, 0, 0], "step": 0, "off": [0, 0], "adv": round(float(font.getlength(" ")), 2)}
    # kerning par (np. „AT”, „AV”): getlength(para) − suma pojedynczych
    kern_t = {}
    for a in CHARS + " ":
        for b in CHARS + " ":
            k = font.getlength(a + b) - font.getlength(a) - font.getlength(b)
            if abs(k) >= 0.5:
                kern_t[a + b] = round(float(k), 1)
    fn = "glyphs_%s.png" % name
    Image.fromarray(atlas, "RGBA").save(os.path.join(OUT, fn), optimize=True)
    meta = {"file": fn, "size": [ATLAS_W, H], "font_size": st["size"], "cap": round(cap, 1),
            "ascent": asc, "descent": desc, "track": st.get("track", 0), "layers": ["back", "inner", "face"], "glyphs": glyphs,
            "kern": kern_t}
    print("%s: %d glifów, atlas %dx%d" % (name, len(glyphs), ATLAS_W, H))
    return meta


def rays_png(fn="rays.png", n=512, count=22, wd=(0.035, 0.11), ln=(0.62, 1.0), hole=(0.06, 0.26), blur=1.6, seed=7,
             fall_pow=1.3):
    """Promienie: białe, miękkie kliny od środka (różne szerokości i długości), zanik promieniowy, pusty środek."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) + 0.5
    c = n / 2
    dx, dy = xx - c, yy - c
    r = np.hypot(dx, dy) / c
    ang = np.arctan2(dy, dx)
    acc = np.zeros((n, n), np.float32)
    for i in range(count):
        a0 = (i + rng.uniform(-0.35, 0.35)) * 2 * math.pi / count
        w = rng.uniform(*wd)
        L = rng.uniform(*ln)
        d = np.abs((ang - a0 + math.pi) % (2 * math.pi) - math.pi)
        wedge = np.clip(1 - d / w, 0, 1) ** 1.6
        fall = np.clip(1 - r / L, 0, 1) ** fall_pow
        acc = np.maximum(acc, wedge * fall * rng.uniform(0.55, 1.0))
    acc *= smooth(hole[0], hole[1], r)
    acc = cv2.GaussianBlur(acc, (0, 0), blur)
    img = np.zeros((n, n, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (np.clip(acc, 0, 1) * 255 + 0.5).astype(np.uint8)
    img[img[..., 3] == 0, :3] = 0
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, fn), optimize=True)


def glow_png(n=256, power=1.7):
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) + 0.5
    r = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
    a = np.clip(1 - r, 0, 1) ** power
    img = np.zeros((n, n, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255 + 0.5).astype(np.uint8)
    img[img[..., 3] == 0, :3] = 0
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, "glow.png"), optimize=True)


def compose(meta, atlas, text, track=0.0):
    """Podgląd składania (ten sam algorytm co BigEventTitle): 3 przejścia."""
    gl = meta["glyphs"]
    w = int(sum(gl.get(c, gl[" "])["adv"] for c in text) + meta["font_size"] * 1.2)
    h = int(meta["font_size"] * 2.2)
    cv = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for k in range(3):
        pen = meta["font_size"] * 0.3
        for i, c in enumerate(text):
            g = gl.get(c)
            if g is None:
                continue
            if i > 0:
                pen += meta["kern"].get(text[i - 1] + c, 0.0)
            x, y, gw, gh = g["rect"]
            if gw > 0:
                part = atlas.crop((x + k * g["step"], y, x + k * g["step"] + gw, y + gh))
                cv.alpha_composite(part, (int(round(pen + g["off"][0])), int(round(h * 0.68 + g["off"][1]))))
            pen += g["adv"] + track
    return cv


def main():
    if "--font" in sys.argv:
        set_title_font(sys.argv[sys.argv.index("--font") + 1])
    os.makedirs(OUT, exist_ok=True)
    meta = {k: build_atlas(k, st) for k, st in STYLES.items()}
    json.dump(meta, open(os.path.join(OUT, "glyphs.json"), "w"), ensure_ascii=False, indent=1)
    rays_png()
    # gęste, ostre promienie (makieta Ostatecznej Próby 19.12.2026: mocne światło z jasnym środkiem)
    rays_png("rays_dense.png", n=768, count=64, wd=(0.008, 0.035), ln=(0.55, 1.0), hole=(0.0, 0.12), blur=1.0, seed=11)
    # skupione (schemat 20.12.2026: „jasny środek, promienie różnej długości szybko gasnące”)
    rays_png("rays_focus.png", n=768, count=56, wd=(0.006, 0.03), ln=(0.3, 1.0), hole=(0.0, 0.05), blur=0.9, seed=23,
             fall_pow=1.8)
    glow_png()
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        bg = Image.new("RGBA", (1500, 1060), tuple(int(v * 255) for v in P["void"]) + (255,))
        y = 10
        for st, txt in (("big", "ZDOBYTO SCHEMAT!"), ("big", "SCHEMATIC FOUND!"), ("small", "KWASOWA KADŹ · ŻELAZNA PANNA"),
                        ("small", "OBROŻA Z ZEGAREM"), ("white", "ZDOBYTO SCHEMAT!"), ("white", "SCHEMATIC FOUND!")):
            at = Image.open(os.path.join(OUT, meta[st]["file"]))
            im = compose(meta[st], at, txt, meta[st]["track"])
            bg.alpha_composite(im, (10, y))
            y += im.size[1] - (40 if st != "small" else 10)
        r = Image.open(os.path.join(OUT, "rays.png"))
        bg.alpha_composite(r.resize((256, 256)), (1230, 10))
        bg.save(out)
        print("arkusz:", out)


if __name__ == "__main__":
    main()
