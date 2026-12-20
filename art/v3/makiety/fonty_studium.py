#!/usr/bin/env python3
"""Studium krojów tytułów „dużych wydarzeń” (Grafik, 20.12.2026) – MAKIETA, nie wdrożenie.

Każdy kandydat dostaje te same efekty co atlas gen_big_event.py (wytłoczka, obwódka, obrys, lico z rampą i cieniem
wewnętrznym), ale składane od razu dla całego słowa. Układ dwuwierszowy: mały nadtytuł + wielkie słowo.
  Próba   – „OSTATECZNA” styl small, „PRÓBA” styl big (czerwono-biały),
  Schemat – „ZDOBYTO” white-small, „SCHEMAT!” white (biały, czarno-biały rant).
Rozmiar kroju dobierany tak, by wysokość wersalika była równa Inter Display Black Italic w tym samym stylu.
Kolory: tylko tokeny assets/palette/tokens.json (przez gen_big_event.P).

Uruchom: python3 art/v3/makiety/fonty_studium.py <katalog_wyników>
Wyniki: fonty_arkusz.png, fonty_w_grze_1.png, fonty_w_grze_2.png (+ zbliżenia PL znaków).
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import gen_big_event as G  # noqa: E402

P = G.P
FD = os.path.join(os.path.dirname(HERE), "src", "fonty_proba")

# (nazwa, plik, licencja, oś wght lub None, pochylenie [shear x], rozstaw liter w em)
FONTS = [
    ("Inter Display Black Italic (obecny)", G.F_TITLE, "OFL", None, 0.0, 0.0),
    ("Anton", "Anton-Regular.ttf", "OFL", None, 0.16, 0.02),
    ("Bangers", "Bangers-Regular.ttf", "OFL", None, 0.0, 0.03),
    ("Luckiest Guy", "LuckiestGuy-Regular.ttf", "Apache 2.0", None, 0.08, 0.0),
    ("Grenze Gotisch Black", "GrenzeGotisch[wght].ttf", "OFL", 900, 0.0, 0.0),
    ("Pirata One", "PirataOne-Regular.ttf", "OFL", None, 0.0, 0.02),
    ("Eater", "Eater-Regular.ttf", "OFL", None, 0.0, 0.0),
]

STY = dict(G.STYLES)
STY["white_small"] = dict(size=52, face=("bone", "bone", "bone-shade"), inner=("void", 4, "void"), outer=("bone", 4),
                          edge=("ink", 3), extrude=("void-2", 6))


def load(fn, size, wght):
    path = fn if os.path.isabs(fn) else os.path.join(FD, fn)
    f = ImageFont.truetype(path, size)
    if wght is not None:
        try:
            f.set_variation_by_axes([wght])
        except Exception as e:  # noqa: BLE001
            print("wght:", e)
    return f


def cap_of(f):
    return float(-f.getbbox("H", anchor="ls")[1])


def fit_font(spec, style_size):
    """Krój w rozmiarze dającym tę samą wysokość wersalika co Inter w danym stylu."""
    _, fn, _, wght, _, _ = spec
    target = cap_of(ImageFont.truetype(G.F_TITLE, style_size))
    f = load(fn, 100, wght)
    size = int(round(100 * target / cap_of(f)))
    return load(fn, size, wght), size


def word_mask(text, f, size, shear, track, pad):
    adv = [f.getlength(c) for c in text]
    W = int(sum(adv) + track * size * len(text) + size) + 2 * pad
    H = int(size * 1.8) + 2 * pad
    base = pad + int(size * 1.15)
    im = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(im)
    if track == 0:
        d.text((pad, base), text, font=f, fill=255, anchor="ls")
    else:
        x = pad
        for i, c in enumerate(text):
            if i:
                x += f.getlength(text[i - 1] + c) - f.getlength(text[i - 1]) - f.getlength(c)
            d.text((x, base), c, font=f, fill=255, anchor="ls")
            x += f.getlength(c) + track * size
    m = np.asarray(im, np.float32) / 255
    if shear:
        M = np.float32([[1, -shear, shear * base], [0, 1, 0]])
        m = cv2.warpAffine(m, M, (W, H), flags=cv2.INTER_LINEAR)
    return m, base


def render_word(text, spec, style):
    """Słowo w stylu atlasu (te same warstwy co G.glyph_layers, złożone back→inner→face) → RGBA PIL przycięty."""
    st = STY[style]
    f, size = fit_font(spec, st["size"])
    ir, orr, er = st["inner"][1], st["outer"][1], st["extrude"][1]
    pad = ir + orr + er + st.get("edge", ("", 0))[1] + 12
    m, base = word_mask(text, f, size, spec[4], spec[5], pad)
    H, W = m.shape
    cap = cap_of(f)
    o1 = G.grow(m, ir)
    out = G.Layer(H, W)
    if "edge" in st:
        o2 = G.grow(m, ir + orr + st["edge"][1])
        out.over(o2, P[st["edge"][0]])
        o2r = G.grow(m, ir + orr)
    else:
        o2 = o2r = G.grow(m, ir + orr)
    if er > 0:
        ex = o2.copy()
        for k in range(1, er + 1):
            ex = np.maximum(ex, G.shift(o2, k * 0.35, k))
        out.over(ex, P["ink"])
        out.over(np.clip(ex - o2, 0, 1) * G.shrink(ex, 2), P[st["extrude"][0]])
    out.over(o2r, P[st["outer"][0]])
    y0, y1 = base - cap, base
    out.over(o1, G.ramp_y(H, W, y0, y1, [(0.0, st["inner"][0]),
                                         (1.0, st["inner"][2] if len(st["inner"]) > 2 else "scab")]))
    yy = (np.arange(H, dtype=np.float32) - y0) / (y1 - y0)
    u1 = G.smooth(0.44, 0.52, yy)[:, None, None]
    u2 = G.smooth(0.66, 1.0, yy)[:, None, None]
    f0, f1, f2 = (P[n] for n in st["face"])
    col = f0 * (1 - u1) + f1 * u1
    col = np.broadcast_to(col * (1 - u2) + f2 * u2, (H, W, 3)).copy()
    out.over(m, col)
    dd = max(2, st["size"] * 0.035)
    out.over(np.clip(m - G.shift(m, -dd, -dd), 0, 1) * 0.9, f2)
    img = Image.fromarray(out.straight(), "RGBA")
    return img.crop(img.getbbox())


def title(spec, kind):
    """Dwuwierszowy tytuł: mały nadtytuł zachodzi lekko na wielkie słowo (jak w grze)."""
    if kind == "proba":
        a, b = render_word("OSTATECZNA", spec, "small"), render_word("PRÓBA", spec, "big")
    else:
        a, b = render_word("ZDOBYTO", spec, "white_small"), render_word("SCHEMAT!", spec, "white")
    ov = int(a.size[1] * 0.12)
    W = max(a.size[0], b.size[0])
    H = a.size[1] + b.size[1] - ov
    cv = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cv.alpha_composite(b, ((W - b.size[0]) // 2, a.size[1] - ov))
    cv.alpha_composite(a, ((W - a.size[0]) // 2, 0))
    return cv


def label_font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", G.F_TITLE):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


def tok(n, a=255):
    return tuple(int(v * 255 + 0.5) for v in P[n]) + (a,)


def sheet(out):
    rows = [(s, title(s, "proba"), title(s, "schemat")) for s in FONTS]
    CW, LW, PADY = 820, 300, 24
    bg_dark = tok("void")
    total_h = sum(max(r[1].size[1], r[2].size[1]) + 2 * PADY for r in rows)
    sh = Image.new("RGBA", (LW + 2 * CW, total_h + 60), bg_dark)
    d = ImageDraw.Draw(sh)
    lf, sf = label_font(24), label_font(16)
    d.text((LW + CW // 2, 18), "OSTATECZNA PRÓBA", font=lf, fill=tok("bone-shade"), anchor="mt")
    d.text((LW + CW + CW // 2, 18), "ZDOBYTO SCHEMAT!", font=lf, fill=tok("bone-shade"), anchor="mt")
    y = 60
    for i, (s, a, b) in enumerate(rows):
        h = max(a.size[1], b.size[1]) + 2 * PADY
        # tło komórek: Próba na scab-dark (czerwone światło), schemat na panel (szare światło)
        d.rectangle([LW, y, LW + CW - 1, y + h - 1], fill=tok("scab-dark"))
        d.rectangle([LW + CW, y, LW + 2 * CW - 1, y + h - 1], fill=tok("panel"))
        d.line([0, y, LW + 2 * CW, y], fill=tok("ash-light"), width=2)
        d.text((16, y + h // 2 - 14), "%d. %s" % (i, s[0]) if i else s[0], font=lf if i else sf, fill=tok("bone"),
               anchor="lm")
        d.text((16, y + h // 2 + 18), s[2] + ("" if i == 0 else " · google/fonts"), font=sf, fill=tok("flesh"),
               anchor="lm")
        for k, im in enumerate((a, b)):
            if im.size[0] > CW - 20:
                r = (CW - 20) / im.size[0]
                im = im.resize((int(im.size[0] * r), int(im.size[1] * r)), Image.LANCZOS)
            sh.alpha_composite(im, (LW + k * CW + (CW - im.size[0]) // 2, y + (h - im.size[1]) // 2))
        y += h
    sh.convert("RGB").save(out)
    print("arkusz:", out, sh.size)


# --- wklejenie w klatkę gry (teraz_proba.png) ---
ROT = 4.3  # stopnie (CCW), zmierzone z klatki
OLD_BOX = (432, 528, 1000, 806)  # stary napis (OSTATECZNA + PRÓBA) z marginesem
OLD_CENTER = (712, 668)


def old_mask(shape):
    """Maska starego napisu: dwa pochylone pasy."""
    m = np.zeros(shape[:2], np.uint8)
    for cx, cy, w, h in ((700, 576, 450, 80), (712, 702, 570, 200)):
        box = cv2.boxPoints(((cx, cy), (w, h), -ROT))
        cv2.fillPoly(m, [box.astype(np.int32)], 255)
    return m


def in_game(spec, frame, out, target_w=560, target_h=262):
    fr = cv2.cvtColor(np.asarray(Image.open(frame).convert("RGB")), cv2.COLOR_RGB2BGR)
    m = old_mask(fr.shape)
    clean = cv2.inpaint(fr, m, 9, cv2.INPAINT_TELEA)
    # wygładzenie smug inpaintu w obszarze maski
    blur = cv2.GaussianBlur(clean, (0, 0), 10)
    mm = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 4)[..., None]
    clean = (clean * (1 - mm) + blur * mm).astype(np.uint8)
    base = Image.fromarray(cv2.cvtColor(clean, cv2.COLOR_BGR2RGB)).convert("RGBA")
    t = title(spec, "proba")
    r = min(target_w / t.size[0], target_h / t.size[1])
    t = t.resize((int(t.size[0] * r), int(t.size[1] * r)), Image.LANCZOS).rotate(ROT, Image.BICUBIC, expand=True)
    base.alpha_composite(t, (OLD_CENTER[0] - t.size[0] // 2, OLD_CENTER[1] - t.size[1] // 2))
    base.convert("RGB").save(out)
    # zbliżenie PL znaków (Ó) 2×
    x0, y0 = OLD_CENTER[0] - 320, OLD_CENTER[1] - 160
    base.crop((x0, y0, x0 + 640, y0 + 320)).resize((1280, 640), Image.LANCZOS).convert("RGB").save(
        out.replace(".png", "_zoom.png"))
    print("w grze:", out)


def pl_strip(out):
    """Kontrola Ó, Ż, Ź, Ś, Ć, Ł, Ą, Ę, Ń w stylu big – dla każdego kroju."""
    ims = [render_word("ÓŻŹŚĆŁĄĘŃ", s, "big") for s in FONTS]
    W = max(i.size[0] for i in ims) + 20
    sh = Image.new("RGBA", (W, sum(i.size[1] + 10 for i in ims) + 10), tok("scab-dark"))
    y = 10
    for i in ims:
        sh.alpha_composite(i, (10, y))
        y += i.size[1] + 10
    sh.convert("RGB").save(out)


def main():
    od = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "out")
    os.makedirs(od, exist_ok=True)
    sheet(os.path.join(od, "fonty_arkusz.png"))
    pl_strip(os.path.join(od, "fonty_pl_znaki.png"))
    frame = os.path.join(od, "teraz_proba.png")
    picks = [int(x) for x in os.environ.get("PICKS", "1,4").split(",")]
    for n, k in enumerate(picks, 1):
        in_game(FONTS[k], frame, os.path.join(od, "fonty_w_grze_%d.png" % n))


if __name__ == "__main__":
    main()
