#!/usr/bin/env python3
"""Makiety dużych wydarzeń w kroju Grenze Gotisch Black (Grafik, 20.12.2026).

Autor wybrał krój Grenze Gotisch Black i motyw KADRU (obraz w ramie, nie scena na cały ekran). Tu te same układy co
uklad_a.py / uklad_c.py, tylko gotykiem, z rozmiarami, rozstawem, obrysami i wytłoczką dobranymi na nowo:
  A   – kadr prosto, tytuł na łuku „uśmiech” (R 1200); „OSTATECZNA” zsunięta na dolną listwę ramy (nie zasłania
        środka ilustracji), „PRÓBA” pod ramą.            → A_proba, A_schemat, A_pochylony_proba (shear)
  A2  – jak A, mocniejszy łuk (R 900) i większa „PRÓBA”. → A2_proba
  C1  – kadr prosto, tytuł po przekątnej −8° z perspektywą (litery rosną w prawo). → C1_proba, C1_schemat
  T   – obecny układ gry (kadr przechylony ~6°, tytuł −4,3°), podmieniony tylko krój. → T_proba, T_schemat
Kompozytor (tło, światło, kadr, zwój, warstwy liter) z uklad_c.py; litery z gen_big_event.glyph_layers.
Tylko obraz – w grze nic się nie zmienia.

Uruchom: python3 art/v3/makiety/uklad_grenze.py <katalog_z_klatkami> <katalog_wyjścia>
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

SRC = sys.argv[1]
OUT_DIR = sys.argv[2]
sys.argv = [sys.argv[0], SRC]  # uklad_c czyta katalog klatek z argv[1]
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import uklad_c as C  # noqa: E402

G = C.G
P = G.P
G.set_title_font("grenze")
CAP = 0.63  # wysokość wersalika Grenze w em (H: 63 przy 100)

# Style dla gotyku (wartości przy rozmiarze 100, skalowane z rozmiarem litery w C.glyph).
# Gotyk ma cienkie włoskowe kreski i ciasne światła liter: obwódka krwi cieńsza niż w Interze (inaczej zalewa
# światła B/O/A), obrys czerni równy, wytłoczka nieco płytsza (litera jest wyższa i węższa).
BIG = dict(size=100, face=("bone", "bone-shade", "blood"), inner=("blood", 4), outer=("ink", 4),
           extrude=("scab-deep", 10))
SMALL = dict(size=100, face=("bone-shade", "flesh", "flesh-dark"), inner=("blood", 4), outer=("ink", 5),
             extrude=("scab-deep", 8))
WHITE = dict(size=100, face=("bone", "bone", "bone-shade"), inner=("void", 4, "void"), outer=("bone", 4),
             edge=("ink", 3), extrude=("void-2", 8))
SHEAR = math.tan(math.radians(8))
for name, st in (("g_big", BIG), ("g_small", SMALL), ("g_white", WHITE)):
    G.STYLES[name] = st
    G.STYLES[name + "_sh"] = dict(st, shear=SHEAR)

# ręczny kerning gotyku (w px przy rozmiarze 100; ujemne = ciaśniej) – pary, które Grenze zostawia luźne
KERN = {"PR": -1.5, "RÓ": -3.0, "ÓB": -1.0, "BA": -5.0, "TA": -4.0, "AT": -4.0, "ST": -1.0, "TE": -1.0,
        "CZ": -1.0, "ZN": -0.5, "NA": -1.5, "OS": -1.0, "TO": -2.0, "YT": -3.0, "BY": -1.0, "AM": -0.5,
        "SC": -5.0, "CH": -2.0, "HE": -1.0, "T!": -1.0, "DO": -0.5, "OB": -0.5}


def size_for_cap(cap):
    return int(round(cap / CAP))


# ---------------------------------------------------------------- ścieżki
def arc_path(cx, by, R):
    """Łuk „uśmiech” (końce w górę): dolny łuk okręgu o środku (cx, by − R); s_środka = R·1,3."""
    th = np.linspace(-1.3, 1.3, 2400)
    pts = np.stack([cx + R * np.sin(th), by - R + R * np.cos(th)], 1)
    return C.Path(pts), R * 1.3


def line_path(cx, cy, deg, ext=1600):
    a = math.radians(deg)
    t = np.linspace(-ext, ext, 1600)
    return C.Path(np.stack([cx + t * math.cos(a), cy + t * math.sin(a)], 1)), float(ext)


def layout(text, style, path, s_anchor, sizes, track=0.0, normal_off=0.0, anchor="center"):
    """Litery po ścieżce. sizes: liczba albo (od, do) – perspektywa. track w px przy rozmiarze 100.
    anchor="center": s_anchor = środek napisu; "left": s_anchor = początek."""
    n = len(text)
    if isinstance(sizes, (int, float)):
        sizes = (sizes, sizes)
    szs = [int(round(sizes[0] + (sizes[1] - sizes[0]) * (i / max(1, n - 1)))) for i in range(n)]
    adv, pre = [], []
    for i, ch in enumerate(text):
        _, _, font, _ = C.glyph(ch, style, szs[i]) if ch != " " else C.glyph("I", style, szs[i])
        k = 0.0
        if i:
            pair = text[i - 1] + ch
            k = font.getlength(pair) - font.getlength(text[i - 1]) - font.getlength(ch)
            k += KERN.get(pair, 0.0) * szs[i] / 100
        pre.append(k)
        adv.append(font.getlength(ch) + track * szs[i] / 100)
    total = sum(adv) + sum(pre) - track * szs[-1] / 100
    s = s_anchor - total / 2 if anchor == "center" else s_anchor
    out = []
    for i, ch in enumerate(text):
        s += pre[i]
        x, y, _ = path.at(s)
        _, _, ang = path.at(s + adv[i] / 2)
        nx, ny = math.sin(ang), -math.cos(ang)
        out.append((ch, szs[i], x + nx * normal_off, y + ny * normal_off, ang))
        s += adv[i]
    return out, total


# ---------------------------------------------------------------- elementy
def finish(base):
    base[:, C.FIELD_W:] = C.background_panel()
    return base


def put_card(base, card, cx, cy, deg=0.0, k=1.0, shadow=(12, 18, 16, 0.75)):
    full = C.place_rot(card, cx, cy, deg, k)
    C.drop_shadow(base, full, *shadow)
    C.over(base, full)
    return full


def shade_under(base, x0, y0, x1, y1, k=0.55):
    """Przygaszenie dolnego pasa obrazu pod nadtytułem (ink, narasta w dół) – czytelność bez zasłaniania środka."""
    h = y1 - y0
    u = G.smooth(0.0, 1.0, np.arange(h, dtype=np.float32) / h)[:, None, None] * k
    base[y0:y1, x0:x1] = base[y0:y1, x0:x1] * (1 - u) + P["ink"] * u


def trial_bg():
    base = C.background("trial")
    return base


# ---------------------------------------------------------------- Próba
DY = 34  # zsunięcie całej kompozycji A w dół (środek ciężaru bliżej środka pola)


def proba_A(R=1200, cap_big=168, cap_small=44, shear=False, by_big=800):
    base = trial_bg()
    cx = 700
    by_big += DY
    C.light(base, "trial", cx, 300 + DY)
    C.sparks(base, "trial", 3)
    k = 1.16
    fw, fh = 642 * k, 402 * k
    cy = 290 + DY
    put_card(base, C.trial_card(), cx, cy, 0.0, k)
    fy1 = cy + fh / 2  # dolna krawędź ramy
    rail = fy1 - 14 * k  # środek dolnej listwy
    sfx = "_sh" if shear else ""
    # nadtytuł na listwie: środek wersalika na środku listwy, łuk współśrodkowy z wielkim słowem
    by_small = rail + cap_small / 2
    pb, sb = arc_path(cx, by_big, R)
    ps, ss = arc_path(cx, by_small, R - (by_big - by_small))
    big, _ = layout("PRÓBA", "g_big" + sfx, pb, sb, size_for_cap(cap_big), track=2)
    small, _ = layout("OSTATECZNA", "g_small" + sfx, ps, ss, size_for_cap(cap_small), track=7)
    C.draw_text(base, [(small, "g_small" + sfx), (big, "g_big" + sfx)], shadow=(P["ink"], 0.55, 12, (6, 12)), glow=(P["blood"], 0.85, 26))
    return finish(base), dict(frame=(int(cx - fw / 2), int(cy - fh / 2), int(fw), int(fh)), rail_y=int(rail),
                              small=dict(cap=cap_small, size=size_for_cap(cap_small), baseline=int(by_small)),
                              big=dict(cap=cap_big, size=size_for_cap(cap_big), baseline=by_big, radius=R))


def proba_C1():
    base = trial_bg()
    cx, cy = 700, 330
    C.light(base, "trial", cx, cy - 10)
    C.sparks(base, "trial", 3)
    put_card(base, C.trial_card(), cx, cy, 0.0, 1.08)
    path, s0 = line_path(372, 712, -8.0)
    big, tb = layout("PRÓBA", "g_big", path, s0, (size_for_cap(112), size_for_cap(158)), track=3, anchor="left")
    small, _ = layout("OSTATECZNA", "g_small", path, s0 + 4, (size_for_cap(42), size_for_cap(50)), track=7,
                      normal_off=196, anchor="left")
    C.draw_text(base, [(small, "g_small"), (big, "g_big")], glow=(P["blood"], 0.9, 26))
    return finish(base)


def proba_T():
    """Układ jak w grze dziś (teraz_proba.png): kadr obrócony ~6° w lewo, tytuł −4,3°."""
    base = trial_bg()
    C.light(base, "trial", 705, 360)
    C.sparks(base, "trial", 3)
    put_card(base, C.trial_card(), 705, 380, 6.0, 1.0)
    p1, s1 = line_path(705, 594, -4.3)
    p2, s2 = line_path(712, 800, -4.3)
    small, _ = layout("OSTATECZNA", "g_small", p1, s1, size_for_cap(54), track=6)
    big, _ = layout("PRÓBA", "g_big", p2, s2, size_for_cap(132), track=2)
    C.draw_text(base, [(small, "g_small"), (big, "g_big")], glow=(P["blood"], 0.8, 24))
    return finish(base)


# ---------------------------------------------------------------- Schemat
def schem_bg(cx, cy):
    base = C.background("schem")
    C.light(base, "schem", cx, cy)
    # jaśniejsze serce światła za zwojem (jak w grze: biały rozbłysk zza pergaminu)
    g = C.load_rgba(C.A("assets/ui/big_event/glow.png"))[..., 3]
    g = C.cv2.resize(g, (1000, 1000), interpolation=C.cv2.INTER_CUBIC)
    C.add(base, g, P["bone"], 0.32, cx - 500, cy - 500)
    np.clip(base, 0, 1, out=base)
    C.sparks(base, "schem", 5, 55)
    return base


def schemat_A(R=1200, cap_big=118, cap_small=40):
    cx, cy = 700, 300 + DY
    base = schem_bg(cx, cy)
    k = 1.06
    put_card(base, C.scroll_card(), cx, cy, 0.0, k, shadow=(10, 16, 14, 0.7))
    paper_bottom = cy + (484 - 300) * k
    by_small = paper_bottom + cap_small / 2 - 2
    by_big = by_small + 52 + cap_big
    pb, sb = arc_path(cx, by_big, R)
    ps, ss = arc_path(cx, by_small, R - (by_big - by_small))
    big, _ = layout("SCHEMAT!", "g_white", pb, sb, size_for_cap(cap_big), track=4)
    small, _ = layout("ZDOBYTO", "g_white", ps, ss, size_for_cap(cap_small), track=9)
    C.draw_text(base, [(small, "g_white"), (big, "g_white")], shadow=(P["ink"], 0.75, 12, (8, 14)),
                glow=(P["bone"], 0.22, 30))
    return finish(base), dict(paper_bottom=int(paper_bottom), small=dict(cap=cap_small, baseline=int(by_small)),
                              big=dict(cap=cap_big, size=size_for_cap(cap_big), baseline=int(by_big), radius=R))


def schemat_C1():
    cx, cy = 700, 330
    base = schem_bg(cx, cy)
    put_card(base, C.scroll_card(), cx, cy, 0.0, 0.95, shadow=(10, 16, 14, 0.7))
    path, s0 = line_path(372, 690, -8.0)
    big, _ = layout("SCHEMAT!", "g_white", path, s0, (size_for_cap(88), size_for_cap(118)), track=4, anchor="left")
    small, _ = layout("ZDOBYTO", "g_white", path, s0 + 4, (size_for_cap(40), size_for_cap(46)), track=9,
                      normal_off=140, anchor="left")
    C.draw_text(base, [(small, "g_white"), (big, "g_white")], shadow=(P["ink"], 0.75, 12, (8, 14)),
                glow=(P["bone"], 0.22, 30))
    return finish(base)


def schemat_T():
    """Jak w grze dziś (teraz_schemat.png): zwój prosto, jednowierszowy napis na dolnej krawędzi."""
    cx, cy = 700, 512
    base = schem_bg(cx, cy)
    put_card(base, C.scroll_card(), cx, cy, 0.0, 1.0, shadow=(10, 16, 14, 0.7))
    p, s = line_path(700, 752, 0.0)
    t, _ = layout("ZDOBYTO SCHEMAT!", "g_white", p, s, size_for_cap(50), track=5)
    C.draw_text(base, [(t, "g_white")], shadow=(P["ink"], 0.75, 10, (6, 10)), glow=(P["bone"], 0.2, 24))
    return finish(base)


# ---------------------------------------------------------------- zapis i arkusze
def save(base, name):
    im = Image.fromarray((np.clip(base, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")
    im.save(os.path.join(OUT_DIR, name))
    print("zapisano", os.path.join(OUT_DIR, name))
    return im


def sheet(items, name, cols):
    """items: [(obraz, podpis)] – kadr pola gry (bez prawego panelu), połowa rozdzielczości."""
    tw, th = 700, 540
    lab = 44
    rows = math.ceil(len(items) / cols)
    void = tuple(int(v * 255 + 0.5) for v in P["void"])
    bone = tuple(int(v * 255 + 0.5) for v in P["bone"])
    sh = Image.new("RGB", (cols * (tw + 16) + 16, rows * (th + lab + 16) + 16), void)
    d = ImageDraw.Draw(sh)
    lf = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 24)
    for i, (im, cap) in enumerate(items):
        x = 16 + (i % cols) * (tw + 16)
        y = 16 + (i // cols) * (th + lab + 16)
        d.text((x + 2, y + 8), cap, font=lf, fill=bone)
        sh.paste(im.convert("RGB").crop((0, 0, 1400, 1080)).resize((tw, th), Image.LANCZOS), (x, y + lab))
    sh.save(os.path.join(OUT_DIR, name))
    print("arkusz", os.path.join(OUT_DIR, name), sh.size)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    C.OUT = SRC
    a, ia = proba_A()
    a_sh, _ = proba_A(shear=True)
    a2, ia2 = proba_A(R=900, cap_big=196, by_big=866)
    pa = save(a, "A_proba.png")
    pash = save(a_sh, "A_pochylony_proba.png")
    pa2 = save(a2, "A2_proba.png")
    pc1 = save(proba_C1(), "C1_proba.png")
    pt = save(proba_T(), "T_proba.png")
    sa, isa = schemat_A()
    ssa = save(sa, "A_schemat.png")
    sc1 = save(schemat_C1(), "C1_schemat.png")
    st = save(schemat_T(), "T_schemat.png")
    now_p = Image.open(os.path.join(SRC, "teraz_proba.png"))
    now_s = Image.open(os.path.join(SRC, "teraz_schemat.png"))
    sheet([(pa, "A · łuk R1200, prosto"), (pash, "A · łuk R1200, pochylenie 8°"), (pa2, "A2 · łuk R900, większa"),
           (pc1, "C1 · przekątna −8° + perspektywa"), (pt, "T · układ gry, krój Grenze"),
           (now_p, "dziś w grze (Inter)")], "arkusz_proba.png", 3)
    sheet([(ssa, "A · łuk R1200"), (sc1, "C1 · przekątna −8° + perspektywa"), (st, "T · układ gry, krój Grenze"),
           (now_s, "dziś w grze (Inter)")], "arkusz_schemat.png", 2)
    import json
    print(json.dumps(dict(A=ia, A2=ia2, A_schemat=isa), ensure_ascii=False, indent=1, default=float))


if __name__ == "__main__":
    main()
