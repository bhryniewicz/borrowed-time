#!/usr/bin/env python3
"""Makiety firmowej PIECZĄTKI „UNDEVIL” (Grafik, 21.12.2026) – tylko obraz, w grze nic się nie zmienia.

Pieczątka firmy-instytucji „UNDEVIL INCORPORATED” – ma stać wszędzie, gdzie gra ma pieczęcie (schematy, papirusy,
umowy) i być bardzo widoczna. 4 propozycje:
  P1 – okrągły odcisk tuszu: podwójny otok „UNDEVIL † INCORPORATED †”, w środku rogata czaszka pod znakiem zakazu
  P2 – prostokątny stempel urzędowy: „UNDEVIL” wersalikami w podwójnej ramce, pod spodem „INCORPORATED”
  P3 – lak: monogram „U” z odpiłowanymi rogami, otok „UNDEVIL INCORPORATED †”
  P4 – okrągły odcisk z banderolą: „UNDEVIL” wybity na pasie przez środek, łuki „INCORPORATED” / „EST. MDCLXVI”
Każda: duża (na pergaminie), mała (128/64/48/32 px na pergaminie i na ciemnym), przyłożona na zrzucie schematu
i na papirusie sklepu (zrzuty gry w <katalog_zrzutów>: schem.png = klatka „ZDOBYTO SCHEMAT” (Żelazna Dziewica), hover.png, nohover.png).
Narzędzia (maski, otoki, wosk) z logo_undevil.py.

Uruchom: python3 art/v3/makiety/pieczatka_undevil.py <katalog_wyjścia> <katalog_zrzutów>
"""
import math
import os
import sys

import numpy as np
from PIL import Image

OUT = sys.argv[1]
SHOTS = sys.argv[2]
sys.argv = [sys.argv[0], OUT]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import logo_undevil as L  # noqa: E402

C, SS = L.C, L.SS
N = 560  # płótno pieczątki (px 1x)


def ink_out(cv, m, seed, wear_thr=0.22):
    """Odcisk tuszu: RGBA (kolor tuszu + alfa z przetarciem)."""
    wear, n1, n2 = L.worn(cv, seed, coarse=22, fine=3, thr=wear_thr)
    a = np.clip(m * wear, 0, 1) * 0.96
    col = np.where((n2 > 0.55)[..., None], L.mix("blood", "alarm", 0.35), L.mix("blood", "scab", 0.25))
    cv.paint(a, col)
    return cv


def frame_ring(cv, cx, cy, r_out, w):
    return L.ring_mask(cv, cx, cy, r_out, r_out - w)


def skull_emblem(cv, cx, cy, r):
    """Rogata czaszka pod znakiem zakazu (koło + ukośna kreska, z przerwą wokół kreski)."""
    m = L.ellipse_mask(cv, cx, cy - r * 0.08, r * 0.36, r * 0.33)
    m = np.maximum(m, L.poly_mask(cv, [(cx - r * 0.24, cy + r * 0.1), (cx + r * 0.24, cy + r * 0.1),
                                       (cx + r * 0.2, cy + r * 0.42), (cx - r * 0.2, cy + r * 0.42)]))
    for sx in (-1, 1):
        pts = L.horn_pts((cx + sx * r * 0.24, cy - r * 0.26), (cx + sx * r * 0.62, cy - r * 0.62), (sx * r * 0.2, r * 0.12))
        m = np.maximum(m, L.stroke_mask(cv, [tuple(p) for p in pts], r * 0.2, r * 0.04))
        m = np.clip(m - L.ellipse_mask(cv, cx + sx * r * 0.14, cy - r * 0.04, r * 0.1, r * 0.09), 0, 1)
    m = np.clip(m - L.poly_mask(cv, [(cx, cy + r * 0.09), (cx - r * 0.05, cy + r * 0.19), (cx + r * 0.05, cy + r * 0.19)]), 0, 1)
    for x in (-0.1, 0, 0.1):
        m = np.clip(m - L.poly_mask(cv, [(cx + r * x - r * 0.015, cy + r * 0.3), (cx + r * x + r * 0.015, cy + r * 0.3),
                                         (cx + r * x + r * 0.015, cy + r * 0.43), (cx + r * x - r * 0.015, cy + r * 0.43)]), 0, 1)
    ring = L.ring_mask(cv, cx, cy, r * 0.9, r * 0.76)
    a = math.radians(45)
    dx, dy = math.cos(a) * r * 0.82, math.sin(a) * r * 0.82
    sl = L.stroke_mask(cv, [(cx - dx, cy - dy), (cx + dx, cy + dy)], r * 0.13, r * 0.13, True)
    m = np.clip(m - L.grow(sl, max(1.5, r * 0.05)), 0, 1)
    return np.maximum(np.maximum(m, ring), sl)


def full_spread(path, size, txt, R, fill=0.98):
    f = L.font(path, size * SS)
    w = sum(f.getlength(ch) for ch in txt) / SS
    return 2 * math.pi * R * fill / w


def top_start(path, size, txt, word, spread, R):
    """Kąt środka napisu tak, by słowo `word` (na początku txt) stało na górze otoku."""
    f = L.font(path, size * SS)
    total = sum(f.getlength(ch) for ch in txt) / SS * spread
    wc = sum(f.getlength(ch) for ch in word) / SS * spread / 2
    return -90 + math.degrees((total / 2 - wc) / R)


def P1(seed=61):
    cv = L.Canvas(N, N)
    c = N / 2
    R = 260
    m = np.maximum(frame_ring(cv, c, c, R, 14), frame_ring(cv, c, c, R - 22, 4))
    m = np.maximum(m, frame_ring(cv, c, c, R * 0.62, 5))
    txt = "UNDEVIL † INCORPORATED † "
    sp = full_spread(L.F_SERIF, 50, txt, R * 0.79)
    m = np.maximum(m, L.ring_text(cv, txt, L.F_SERIF, 50, None, c, c, R * 0.79,
                                  top_start(L.F_SERIF, 50, txt, "UNDEVIL", sp, R * 0.79), sp))
    m = np.maximum(m, skull_emblem(cv, c, c + 2, R * 0.56))
    return ink_out(cv, m, seed)


def P2(seed=62):
    cv = L.Canvas(N, N)
    t, _ = L.text_small("UNDEVIL", L.F_STAMP, 92, tracking=3)
    s, _ = L.text_small("† INCORPORATED †", L.F_SERIF, 34, tracking=5)
    th, tw = t.shape
    sh, sw = s.shape
    pw = int(30 * SS)
    lw, gap, lw2 = int(11 * SS), int(6 * SS), int(4 * SS)
    W = tw + pw * 2
    H = th + sh + int(80 * SS)
    box = np.zeros((H, W), np.float32)
    box[:lw], box[-lw:], box[:, :lw], box[:, -lw:] = 1, 1, 1, 1
    i0, i1 = lw + gap, lw + gap + lw2
    box[i0:i1, i0:W - i0] = 1
    box[H - i1:H - i0, i0:W - i0] = 1
    box[i0:H - i0, i0:i1] = 1
    box[i0:H - i0, W - i1:W - i0] = 1
    y = i1 + int(16 * SS)
    box[y:y + th, pw:pw + tw] = np.maximum(box[y:y + th, pw:pw + tw], t)
    ly = y + th + int(10 * SS)
    box[ly:ly + lw2, pw:W - pw] = 1
    sy = ly + lw2 + int(8 * SS)
    sx = (W - sw) // 2
    box[sy:sy + sh, sx:sx + sw] = np.maximum(box[sy:sy + sh, sx:sx + sw], s)
    m, _ = L.place(cv, box, N / 2, N / 2, 8)
    return ink_out(cv, m, seed)


def monogram(cv, cx, cy, r):
    """„U” z odpiłowanymi rogami (maska do wosku)."""
    t, _ = L.text_small("U", L.F_SERIF, r * 1.55)
    m, _ = L.place(cv, t, cx, cy + r * 0.14)
    l, top, rr, bot = L.bbox_y(m)
    for sx, x in ((-1, l + r * 0.2), (1, rr - r * 0.2)):
        pts = L.horn_pts((x + sx * r * 0.08, top + r * 0.12), (x + sx * r * 0.85, top - r * 0.55), (sx * r * 0.1, r * 0.1))
        seg = pts[:int(len(pts) * 0.42)]
        h = L.stroke_mask(cv, [tuple(p) for p in seg], r * 0.3, r * 0.22, cap_end=False)
        m = np.maximum(m, h)
    return m


def P3(seed=63):
    cv = L.Canvas(N, N)
    c = N / 2
    R = 235
    txt = "UNDEVIL † INCORPORATED † "
    L.wax_seal(cv, c, c - 6, R, seed, txt=txt, txt_size=40, center=monogram(cv, c, c - 10, R * 0.42),
               font_path=L.F_SERIF, wght=None, spread=full_spread(L.F_SERIF, 40, txt, R * 0.675),
               start=top_start(L.F_SERIF, 40, txt, "UNDEVIL", full_spread(L.F_SERIF, 40, txt, R * 0.675), R * 0.675))
    return cv


def P4(seed=64):
    cv = L.Canvas(N, N)
    c = N / 2
    R = 235
    m = np.maximum(frame_ring(cv, c, c, R, 12), frame_ring(cv, c, c, R - 20, 4))
    m = np.maximum(m, L.ring_text(cv, "INCORPORATED", L.F_SERIF, 40, None, c, c, R * 0.74, -90, 1.06))
    m = np.maximum(m, L.ring_text(cv, "EST. MDCLXVI", L.F_SERIF, 36, None, c, c, R * 0.74, 90, 1.06, inward=True))
    # banderola przez środek, szersza niż koło
    bh = 116
    band = L.poly_mask(cv, [(c - R - 34, c - bh / 2), (c + R + 34, c - bh / 2), (c + R + 10, c), (c + R + 34, c + bh / 2),
                            (c - R - 34, c + bh / 2), (c - R - 10, c)])
    t, _ = L.text_small("UNDEVIL", L.F_STAMP, 84, tracking=2)
    tm, _ = L.place(cv, t, c, c + 2)
    m = np.clip(m - L.grow(band, 6), 0, 1)
    inner = L.shrink(band, 7)
    m = np.maximum(m, np.clip(band - inner, 0, 1))
    m = np.maximum(m, np.clip(inner - L.grow(tm, 0.5), 0, 1))
    # krzyżyki po bokach łuków
    for sx in (-1, 1):
        cr = L.text_small("†", L.F_SERIF, 34)[0]
        cm, _ = L.place(cv, cr, c + sx * R * 0.78, c - bh / 2 - 26)
        m = np.maximum(m, cm)
    return ink_out(cv, m, seed)


# ---------------------------------------------------------------- tła i przyłożenie
def paper(w, h):
    p = Image.open(os.path.join(L.ROOT, "assets/sprites/v3/workshop/schematics/schem_parchment.png")).convert("RGBA")
    return p.crop((180, 60, 1000, 880)).resize((w, h), Image.LANCZOS)


def apply_ink(base, stamp, x, y, size, angle=0.0, wax=False):
    """Przykłada pieczątkę (RGBA) na tło: tusz – mnożenie, lak – zwykłe nałożenie."""
    st = stamp.resize((size, size), Image.LANCZOS)
    if angle:
        st = st.rotate(angle, resample=Image.BICUBIC, expand=True)
    x0, y0 = int(x - st.width / 2), int(y - st.height / 2)
    base = base.copy()
    if wax:
        base.alpha_composite(st, (x0, y0))
        return base
    reg = np.asarray(base.crop((x0, y0, x0 + st.width, y0 + st.height)), np.float32) / 255
    s = np.asarray(st, np.float32) / 255
    a = s[..., 3:4]
    mul = reg[..., :3] * s[..., :3]
    out = reg.copy()
    out[..., :3] = reg[..., :3] * (1 - a) + mul * a
    base.paste(Image.fromarray((out * 255).astype(np.uint8), "RGBA"), (x0, y0))
    return base


def shop_clean():
    """Papirus sklepu bez starej pieczęci (łata z sąsiedniego papieru i z kadru bez papirusu)."""
    hov = Image.open(os.path.join(SHOTS, "hover.png")).convert("RGBA")
    noh = Image.open(os.path.join(SHOTS, "nohover.png")).convert("RGBA")
    hov.paste(hov.crop((1010, 975, 1100, 1018)), (1115, 975))
    hov.paste(noh.crop((1115, 1018, 1205, 1080)), (1115, 1018))
    return hov


def main():
    os.makedirs(OUT, exist_ok=True)
    stamps = {}
    for name, fn, wax in (("P1", P1, False), ("P2", P2, False), ("P3", P3, True), ("P4", P4, False)):
        cv = fn()
        stamps[name] = (cv.image(), wax)
        print(name)
    schem = Image.open(os.path.join(SHOTS, "schem.png")).convert("RGBA")
    schem.paste(schem.crop((520, 430, 607, 515)), (845, 595))  # stara pieczęć schematu zakryta papierem
    shop = shop_clean()
    dark = tuple(int(v) for v in L._rgb8("void-deep")) + (255,)
    rows = []
    for name, (st, wax) in stamps.items():
        big = apply_ink(paper(800, 800), st, 400, 400, 640, 0, wax)
        big.convert("RGB").save(os.path.join(OUT, f"{name}_duzy.png"))
        small = Image.new("RGBA", (560, 300), dark)
        small.paste(paper(560, 150), (0, 0))
        x = 16
        for s in (128, 64, 48, 32):
            small = apply_ink(small, st, x + s / 2, 75, s, 0, wax)
            small.alpha_composite(st.resize((s, s), Image.LANCZOS), (int(x), int(225 - s / 2)))
            x += s + 40
        small.convert("RGB").save(os.path.join(OUT, f"{name}_maly.png"))
        sc = apply_ink(schem, st, 862, 612, 168, -12, wax) if not wax else apply_ink(schem, st, 878, 622, 132, 0, wax)
        sc.convert("RGB").save(os.path.join(OUT, f"{name}_schemat.png"))
        sh = apply_ink(shop, st, 1150, 965 if not wax else 985, 118 if not wax else 104, -10 if not wax else 0, wax)
        sh.convert("RGB").save(os.path.join(OUT, f"{name}_sklep.png"))
        rows.append((name, big, small, sc, sh))
    # arkusz
    W, RH = 2420, 560
    sheet = Image.new("RGBA", (W, 90 + RH * 4), dark)
    L.label(sheet, "UNDEVIL - PIECZĄTKA FIRMOWA, 4 PROPOZYCJE (MAKIETA)   duża | mała 128/64/48/32 | schemat | papirus sklepu",
            (30, 30), 24, "bone")
    for i, (name, big, small, sc, sh) in enumerate(rows):
        y = 90 + i * RH
        sheet.alpha_composite(big.resize((520, 520), Image.LANCZOS), (30, y))
        L.label(sheet, name, (40, y + 8), 24, "void")
        sheet.alpha_composite(small, (570, y))
        sheet.alpha_composite(sc.crop((400, 290, 1040, 778)), (1150, y))
        sheet.alpha_composite(sh.crop((700, 860, 1300, 1080)).resize((600, 220), Image.LANCZOS), (570, y + 310))
        sheet.alpha_composite(sh.crop((1050, 900, 1260, 1075)).resize((420, 350), Image.LANCZOS), (1800, y + 40))
    sheet.convert("RGB").save(os.path.join(OUT, "pieczatki_arkusz.png"))


if __name__ == "__main__":
    main()
