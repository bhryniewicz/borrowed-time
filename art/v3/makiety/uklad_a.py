#!/usr/bin/env python3
"""Makieta układu A (Grafik, 20.12.2026): „prosty kadr, napis łukiem na obrazie”.

Duże wydarzenia automatu bez przechylania kadru: ilustracja / zwój stoi prosto (0°), większy niż dziś, w środku pola
gry; dwuwierszowy tytuł (mały nadtytuł + wielkie słowo) ułożony na łuku zachodzi na dolną 1/3 obrazu, wielkie słowo
szersze od kadru. Litery tym samym stylem co atlas BigEventFx (art/v3/gen_big_event.py `glyph_layers`), tylko
wyrenderowane w większym rozmiarze; każda litera obrócona wzdłuż łuku wokół swojego punktu na linii bazowej.
To tylko obraz – nic z gry nie jest zmieniane.

Uruchom: python3 art/v3/makiety/uklad_a.py <katalog_wyjścia>   (oczekuje tam tlo_bonus_czyste.png, teraz_*.png)
"""
import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "art", "v3"))
import gen_big_event as gbe  # noqa: E402

P = gbe.P
FIELD_W = 1401  # pole gry; prawy panel nietknięty
CX = 700  # środek pola


def tok(name, a=1.0):
    return tuple(int(v * 255 + 0.5) for v in P[name]) + (int(a * 255),)


def res(path):
    return Image.open(os.path.join(REPO, path)).convert("RGBA")


# ---------------------------------------------------------------- tło
def field_base(bg, edge=0.10, center=0.42, bottom=0.08):
    """Przyciemnione pole: środek ~center, brzegi edge, dół (dymek demona, pasek) prawie czarny."""
    a = np.asarray(bg, np.float32) / 255
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:FIELD_W].astype(np.float32)
    r = np.hypot((xx - CX) / 760, (yy - 470) / 560)
    k = edge + (center - edge) * np.clip(1 - r, 0, 1) ** 1.2
    k *= 1 - (1 - bottom / max(center, 1e-3)) * gbe.smooth(0.70, 0.80, yy / h)  # zamalowany dymek
    # dymek demona (x 350…1050, y 865…945) i pasek narzędzi – dodatkowo wygaszone miękką plamą
    hole = np.zeros((h, FIELD_W), np.float32)
    hole[850:960, 330:1070] = 1
    hole[960:1075, 270:1140] = 1
    k *= 1 - 0.85 * cv2.GaussianBlur(hole, (0, 0), 18)
    tint = P["void"]
    f = a[:, :FIELD_W]
    a[:, :FIELD_W] = f * k[..., None] + tint * (1 - k[..., None]) * 0.6
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).convert("RGBA")


def add_light(canvas, mask_img, color, center, size, strength=1.0):
    """Blend add białej maski (rays/glow) barwionej tokenem; przycięte do pola gry."""
    m = mask_img.resize((int(size[0]), int(size[1])), Image.BICUBIC)
    am = np.asarray(m, np.float32)[..., 3] / 255 * strength
    base = np.asarray(canvas, np.float32) / 255
    x0, y0 = int(center[0] - size[0] / 2), int(center[1] - size[1] / 2)
    H, W = base.shape[:2]
    sx0, sy0 = max(0, -x0), max(0, -y0)
    dx0, dy0 = max(0, x0), max(0, y0)
    dx1, dy1 = min(FIELD_W, x0 + am.shape[1]), min(H, y0 + am.shape[0])
    if dx1 <= dx0 or dy1 <= dy0:
        return canvas
    sub = am[sy0:sy0 + dy1 - dy0, sx0:sx0 + dx1 - dx0]
    base[dy0:dy1, dx0:dx1, :3] = np.clip(base[dy0:dy1, dx0:dx1, :3] + sub[..., None] * np.asarray(color, np.float32), 0, 1)
    return Image.fromarray((base * 255 + 0.5).astype(np.uint8))


def embers(canvas, color, n, seed, box, rmax=3.2):
    rng = np.random.default_rng(seed)
    g = res("assets/ui/big_event/glow.png")
    for _ in range(n):
        x = rng.uniform(box[0], box[2])
        y = rng.uniform(box[1], box[3])
        r = rng.uniform(1.2, rmax)
        canvas = add_light(canvas, g, color, (x, y), (r * 6, r * 6), rng.uniform(0.5, 1.0))
    return canvas


def drop_shadow(canvas, sprite, pos, off=(0, 18), blur=26, alpha=0.75):
    a = np.asarray(sprite, np.float32)[..., 3] / 255
    pad = blur * 3
    m = np.pad(a, pad)
    m = cv2.GaussianBlur(m, (0, 0), blur) * alpha
    sh = np.zeros(m.shape + (4,), np.uint8)
    sh[..., :3] = (P["ink"] * 255).astype(np.uint8)
    sh[..., 3] = (np.clip(m, 0, 1) * 255).astype(np.uint8)
    canvas.alpha_composite(Image.fromarray(sh), (pos[0] - pad + off[0], pos[1] - pad + off[1]))


# ---------------------------------------------------------------- napis na łuku
def scaled_style(base, size):
    st = dict(gbe.STYLES[base])
    k = size / st["size"]
    st["size"] = size
    for key in ("inner", "outer", "extrude", "edge"):
        if key in st:
            v = list(st[key])
            v[1] = max(1, int(round(v[1] * k)))
            st[key] = tuple(v)
    st["track"] = st.get("track", 0) * k
    return st


def arc_line(text, base, size, arc, center, radius, track=None):
    """Warstwy (back, inner, face) napisu jako 3 obrazy RGBA 1920×1080.

    arc = "smile" (końce w górę) albo "sign" (szyld: środek w górę); center = punkt linii bazowej środka napisu.
    Litera: punkt środka jej szerokości na linii bazowej leży na okręgu, obrót = styczna.
    """
    st = scaled_style(base, size)
    font = gbe.title_font(size)
    asc, _ = font.getmetrics()
    cap = float(-font.getbbox("H", anchor="ls")[1])
    tr = st["track"] if track is None else track
    total = font.getlength(text) + tr * (len(text) - 1)
    out = [Image.new("RGBA", (1920, 1080), (0, 0, 0, 0)) for _ in range(3)]
    for i, ch in enumerate(text):
        adv = font.getlength(ch)
        pen = font.getlength(text[:i]) + tr * i  # kerning z par w prefiksie
        if ch == " ":
            continue
        ls, off = gbe.glyph_layers(ch, st, font, cap, asc)
        if ls is None:
            continue
        s = pen + adv / 2 - total / 2  # odległość po łuku od środka
        th = s / radius
        x = center[0] + radius * math.sin(th)
        dy = radius * (1 - math.cos(th))
        y = center[1] - dy if arc == "smile" else center[1] + dy
        deg = math.degrees(th) * (1 if arc == "smile" else -1)  # PIL: przeciwnie do wskazówek
        ax, ay = adv / 2, 0.0  # kotwica: środek szerokości na linii bazowej
        h, w = ls[0].shape[:2]
        rr = int(math.ceil(max(math.hypot(off[0] - ax, off[1]), math.hypot(off[0] + w - ax, off[1]),
                               math.hypot(off[0] - ax, off[1] + h), math.hypot(off[0] + w - ax, off[1] + h)))) + 4
        S = 2 * rr
        for k in range(3):
            c = Image.new("RGBA", (S, S), (0, 0, 0, 0))
            c.paste(Image.fromarray(ls[k]), (int(rr + off[0] - ax), int(rr + off[1] - ay)))
            c = c.rotate(deg, Image.BICUBIC)
            out[k].alpha_composite(c, (int(round(x - rr)), int(round(y - rr))))
    return out, total, cap


def draw_title(canvas, lines):
    """lines = [(warstwy, ...)] – kolejność: najpierw tył wszystkich linii? Nie: każda linia osobno (mała na wierzchu)."""
    for layers in lines:
        for l in layers:
            canvas.alpha_composite(l)
    return canvas


def title_glow(canvas, layers, color, blur=30, strength=0.55):
    a = np.asarray(layers[0], np.float32)[..., 3] / 255
    m = cv2.GaussianBlur(a, (0, 0), blur) * strength
    base = np.asarray(canvas, np.float32) / 255
    base[..., :3] = np.clip(base[..., :3] + m[..., None] * np.asarray(color, np.float32), 0, 1)
    return Image.fromarray((base * 255 + 0.5).astype(np.uint8))


# ---------------------------------------------------------------- ekrany
def two_lines(c, arc, small, big, base_y, gap, r_big, glow_col, glow_k):
    """Dwuwierszowy tytuł na koncentrycznych łukach: big = (tekst, styl, rozmiar), small nad nim o `gap` px.
    Kolejność: mały, potem wielki na wierzchu (akcenty wielkiego zachodzą na mały)."""
    r_sm = r_big - gap if arc == "smile" else r_big + gap
    big_l, bw, bcap = arc_line(big[0], big[1], big[2], arc, (CX, base_y), r_big)
    sm_l, sw, scap = arc_line(small[0], small[1], small[2], arc, (CX, base_y - gap), r_sm)
    c = title_glow(c, big_l, glow_col, 40, glow_k)
    c = draw_title(c, [sm_l, big_l])
    return c, dict(arc=arc, big=dict(text=big[0], size=big[2], baseline=(CX, base_y), width=round(bw), cap=bcap, radius=r_big),
                   small=dict(text=small[0], size=small[2], baseline=(CX, base_y - gap), width=round(sw), cap=scap,
                              radius=r_sm))


def screen_trial(bg, arc="smile"):
    c = field_base(bg, edge=0.07, center=0.30, bottom=0.03)
    # czerwień skupiona za kadrem
    L = (CX, 380)
    c = add_light(c, res("assets/ui/big_event/glow.png"), P["blood"], L, (1500, 1100), 0.85)
    c = add_light(c, res("assets/ui/big_event/glow.png"), P["alarm"], L, (900, 700), 0.55)
    c = add_light(c, res("assets/ui/big_event/rays_dense.png"), P["alarm"], L, (1700, 1700), 0.55)
    c = add_light(c, res("assets/ui/big_event/rays.png"), P["blood"], L, (1500, 1500), 0.45)
    c = embers(c, P["alarm"], 60, 3, (120, 60, 1300, 980))
    c = c.convert("RGBA")
    # kadr: rama 642×402 ×S; ilustracja 590×350 w otworze (26, 26) ramy
    S = 1.20
    fw, fh = int(642 * S), int(402 * S)
    fx, fy = CX - fw // 2, 130
    frame = res("assets/sprites/reels_bonus/panel_frame.png").resize((fw, fh), Image.BICUBIC)
    art = res("assets/sprites/reels_bonus/panel_trial.png").resize((int(590 * S), int(350 * S)), Image.BICUBIC)
    drop_shadow(c, frame, (fx, fy), off=(0, 22), blur=24, alpha=0.9)
    ax, ay = fx + int(26 * S), fy + int(26 * S)
    c.alpha_composite(art, (ax, ay))
    # dolna 1/3 obrazu przygaszona pod napisem (czytelność): ink, alfa 0 → 0.67 od 55% do 95% wysokości
    ah, aw = art.size[1], art.size[0]
    sh = np.zeros((ah, aw, 4), np.uint8)
    sh[..., :3] = (P["ink"] * 255).astype(np.uint8)
    sh[..., 3] = (gbe.smooth(0.55, 0.95, np.arange(ah, dtype=np.float32) / ah) * 170).astype(np.uint8)[:, None]
    c.alpha_composite(Image.fromarray(sh), (ax, ay))
    c.alpha_composite(frame, (fx, fy))
    c, ti = two_lines(c, arc, ("OSTATECZNA", "small", 92), ("PRÓBA", "big", 240), fy + fh + 136, 240, 1200,
                      P["alarm"], 0.5)
    return c, dict(frame=(fx, fy, fw, fh), art=(ax, ay, aw, ah), title=ti)


def screen_schematic(bg, arc="smile", ink_id="clock_collar"):
    c = field_base(bg, edge=0.10, center=0.34, bottom=0.04)
    L = (CX, 400)
    c = add_light(c, res("assets/ui/big_event/glow.png"), P["bone"], L, (1300, 1000), 0.60)
    c = add_light(c, res("assets/ui/big_event/glow.png"), P["bone"], L, (700, 560), 0.35)
    c = add_light(c, res("assets/ui/big_event/rays_focus.png"), P["bone"], L, (1800, 1800), 0.95)
    c = add_light(c, res("assets/ui/big_event/rays.png"), P["bone-shade"], L, (1400, 1400), 0.40)
    c = embers(c, P["bone"], 70, 5, (120, 40, 1300, 980), 2.6)
    c = c.convert("RGBA")
    # zwój: klatka 0 pętli v2 (360×300) ×S; pergamin w klatce ≈ y 58…242
    S = 2.2
    scroll = load_scroll()
    sw_, sh_ = int(360 * S), int(300 * S)
    scroll = scroll.resize((sw_, sh_), Image.BICUBIC)
    sx, sy = CX - sw_ // 2, 46
    drop_shadow(c, scroll, (sx, sy), off=(0, 20), blur=22, alpha=0.8)
    c.alpha_composite(scroll, (sx, sy))
    ink = res("assets/sprites/v3/workshop/schematics/schem_ink_%s.png" % ink_id)
    ih = 300
    ink = ink.resize((ih, ih), Image.BICUBIC)
    ix, iy = CX - ih // 2 - 10, sy + int(62 * S)
    c.alpha_composite(ink, (ix, iy))
    paper_bottom = sy + int(242 * S)
    c, ti = two_lines(c, arc, ("ZDOBYTO", "white", 80), ("SCHEMAT!", "white", 150), paper_bottom + 112, 168, 1200,
                      P["bone"], 0.30)
    return c, dict(scroll=(sx, sy, sw_, sh_), paper_bottom=paper_bottom, ink=(ix, iy, ih, ih), title=ti)


def load_scroll():
    """Klatka 0 animacji reel_prize_v2_icon_schematic_loop (360×300) wycięta z atlasu SpriteFrames."""
    import re
    t = open(os.path.join(REPO, "assets/anim/reels_prize_v2/reels_prize_v2_schematic.tres")).read()
    i = t.find('"icon_loop"')
    seg = t[:i]
    first = re.search(r'SubResource\("([^"]+)"\)', seg[seg.rfind('"frames": [{'):]).group(1)
    m = re.search(r'\[sub_resource type="AtlasTexture" id="%s"\]\s*atlas = ExtResource\("(\d+)"\)\s*region = '
                  r'Rect2\(([^)]*)\)\s*(?:margin = Rect2\(([^)]*)\))?' % first, t)
    ext = re.search(r'path="res://([^"]+)" id="%s"' % m.group(1), t).group(1)
    x, y, w, h = [int(float(v)) for v in m.group(2).split(",")]
    mx, my, mw, mh = [int(float(v)) for v in (m.group(3) or "0,0,0,0").split(",")]
    src = Image.open(os.path.join(REPO, ext)).convert("RGBA").crop((x, y, x + w, y + h))
    fr = Image.new("RGBA", (w + mw, h + mh), (0, 0, 0, 0))
    fr.paste(src, (mx, my))
    # bez ditherowej aureoli (w grze zdejmuje ją shader scroll_dedither): tylko piksele o pełnej alfie + domknięcie
    a = np.asarray(fr)[..., 3]
    body = cv2.morphologyEx((a > 0).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(body)
    keep = np.zeros_like(body)
    for k in range(1, n):
        if stats[k, cv2.CC_STAT_AREA] > 2000:
            keep[lab == k] = 1
    arr = np.asarray(fr).copy()
    arr[..., 3] = np.where(keep > 0, arr[..., 3], 0)
    return Image.fromarray(arr)


def main():
    if "--font" in sys.argv:  # krój tytułów (inter | grenze | plik); domyślnie jak w grze
        i = sys.argv.index("--font")
        gbe.set_title_font(sys.argv[i + 1])
        del sys.argv[i:i + 2]
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    bg = Image.open(os.path.join(out, "tlo_bonus_czyste.png")).convert("RGB")
    p_s, ip = screen_trial(bg, "smile")
    p_a, _ = screen_trial(bg, "sign")
    s_s, is_ = screen_schematic(bg, "smile")
    s_a, _ = screen_schematic(bg, "sign")
    p_s.convert("RGB").save(os.path.join(out, "A_proba.png"))
    p_a.convert("RGB").save(os.path.join(out, "A_proba_szyld.png"))
    s_s.convert("RGB").save(os.path.join(out, "A_schemat.png"))
    s_a.convert("RGB").save(os.path.join(out, "A_schemat_szyld.png"))
    # porównanie: teraz | A, dla obu ekranów (połowa rozdzielczości)
    hw, hh = 960, 540
    cmp_ = Image.new("RGB", (hw * 2 + 12, hh * 2 + 12), tok("void")[:3])
    for r, (now, new) in enumerate((("teraz_proba.png", p_s), ("teraz_schemat.png", s_s))):
        cmp_.paste(Image.open(os.path.join(out, now)).convert("RGB").resize((hw, hh), Image.LANCZOS), (0, r * (hh + 12)))
        cmp_.paste(new.convert("RGB").resize((hw, hh), Image.LANCZOS), (hw + 12, r * (hh + 12)))
    cmp_.save(os.path.join(out, "A_porownanie.png"))
    import json
    print(json.dumps(dict(proba=ip, schemat=is_), ensure_ascii=False, indent=1, default=float))


if __name__ == "__main__":
    main()
