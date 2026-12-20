#!/usr/bin/env python3
"""Makiety HUD Piwnicy: posiadane PERKI i PRZEDMIOTY (Grafik, 20.12.2026). Tylko obraz – nic w grze się nie zmienia.

Wejście (katalog <src>): trzy klatki prawdziwej gry 1920×1080 z tej samej chwili –
  with_strip.png (dziś: rząd 10 kamiennych płytek perków + dymek demona),
  no_strip.png   (bez paska perków, z dymkiem),
  clean.png      (bez paska i bez dymka).
Płytki perków są wycięte z with_strip.png (maska = różnica z no_strip.png), dymek demona z no_strip.png (różnica
z clean.png) – więc to piksele gry, nie rysunek. Przedmioty: ilustracje towarów Lady z data/assets.json (filtr liniowy,
jak w grze), mini-papirus `pause_parchment` (NinePatch ×1), opis na `tooltip_parchment` (NinePatch ×2), fonty gry
(BTSilkscreenPL 16/24, Pixelify 22) bez antyaliasingu. UI tylko tokenami z assets/palette/tokens.json.

Uruchom: python3 art/v3/makiety/hud_perki_itemy.py <src> <out>
Wynik: <out>/P1.png, P1_hover.png … P4.png, P4_hover.png, arkusz.png
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
FIELD_W = 1401          # pole gry (ekran − rama prawego panelu)
CX = FIELD_W // 2
# pasek perków dziś (PerkStrip): płytka 72×80 + obrys 2 → 76×84, odstęp 10, cień 4, kropki pod spodem
TILE_W, TILE_H, GAP, SHADOW = 76, 84, 10, 4
ROW_Y = 964             # górna krawędź płytek (1080 − 14 − 18 − 84)
CROP_W, CROP_H = 80, 102  # płytka + cień + kropki
TODAY_X0 = 276
BUBBLE = (352, 811, 1056, 952)  # dymek demona + awatar (px ekranu, z cieniem)

# ------------------------------------------------------------------ paleta / fonty
_tok = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))["color"]["tokens"]}


def C(name, a=255):
    v = _tok[name].lstrip("#")
    return (int(v[0:2], 16), int(v[2:4], 16), int(v[4:6], 16), a)


SILK = os.path.join(REPO, "assets/fonts/BTSilkscreenPL.ttf")
BODY = os.path.join(REPO, "assets/fonts/PixelifySans-Variable.ttf")
F16 = ImageFont.truetype(SILK, 16)
F24 = ImageFont.truetype(SILK, 24)
FB = ImageFont.truetype(BODY, 22)


def text(im, xy, s, font, fill, shadow=None, anchor="la"):
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    if shadow is not None:
        d.text((xy[0] + 2, xy[1] + 2), s, font=font, fill=shadow, anchor=anchor)
    d.text(xy, s, font=font, fill=fill, anchor=anchor)


def tw(s, font):
    return int(ImageDraw.Draw(Image.new("L", (1, 1))).textlength(s, font=font))


# ------------------------------------------------------------------ zasoby gry
_assets = {a["id"]: a for a in json.load(open(os.path.join(REPO, "data/assets.json")))["assets"]}


def asset(aid):
    a = _assets[aid]
    while not a.get("file") and a.get("alias_of"):
        a = _assets[a["alias_of"]]
    return Image.open(os.path.join(REPO, a["file"])).convert("RGBA")


def fit(im, box):
    """Ilustracja wpisana w pole (filtr liniowy jak `filter: linear` w grze), przycięta do treści."""
    bb = im.getbbox()
    if bb:
        im = im.crop(bb)
    k = min(box[0] / im.width, box[1] / im.height)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def nine(src, size, m, scale=1):
    """NinePatch (marginesy m = (l, t, r, b) w px źródła), środek rozciągnięty, ×scale Nearest."""
    w, h = size[0] // scale, size[1] // scale
    l, t, r, b = m
    sw, sh = src.size
    out = Image.new("RGBA", (w, h))
    xs = [(0, l, 0, l), (l, sw - r, l, w - r), (sw - r, sw, w - r, w)]
    ys = [(0, t, 0, t), (t, sh - b, t, h - b), (sh - b, sh, h - b, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if dx1 > dx0 and dy1 > dy0:
                out.paste(src.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.NEAREST), (dx0, dy0))
    return out.resize((w * scale, h * scale), Image.NEAREST) if scale > 1 else out


PAUSE = asset("pause_parchment")
TIP = asset("tooltip_parchment")

# przykładowa zawartość: 4 przedmioty (ikony towarów Lady) – nazwy z locale, stan i opisy przykładowe
ITEMS = [
    {"icon": "counter_hour_vial", "name": "FIOLKA GODZINY", "badge": "×2", "kind": "PRZEDMIOT · ŁADUNKI 2/3",
     "desc": "Dolewa 1:00 piasku do szkła. Klik – wypij; następna ×1,5 Krwi."},
    {"icon": "counter_frenzy", "name": "SZAŁ", "badge": "0:42", "kind": "PRZEDMIOT · DZIAŁA JESZCZE 0:42",
     "desc": "Jedna Maszyna pracuje 50% szybciej przez 1:30."},
    {"icon": "counter_last_chance", "name": "OSTATNIA SZANSA", "badge": "×1", "kind": "PRZEDMIOT · RAZ NA ŻYCIE",
     "desc": "Gdy piasek się skończy, wracasz z 0:30."},
    {"icon": "counter_seal", "name": "PIECZĘĆ", "badge": "", "kind": "PRZEDMIOT · CZEKA NA KAJDANY",
     "desc": "Blokuje najbliższe Kajdany; gdy przyjdą dwie pary, wybierasz jedną."},
]
HOVER_ITEM = 0


# ------------------------------------------------------------------ elementy
def load_base(src):
    ws = Image.open(os.path.join(src, "with_strip.png")).convert("RGBA")
    ns = Image.open(os.path.join(src, "no_strip.png")).convert("RGBA")
    cl = Image.open(os.path.join(src, "clean.png")).convert("RGBA")

    def cut(a, b, box, thr):
        aa = np.asarray(a.crop(box)).astype(int)
        bb = np.asarray(b.crop(box)).astype(int)
        m = (np.abs(aa - bb)[..., :3].sum(2) > thr)
        out = np.asarray(a.crop(box)).copy()
        out[..., 3] = np.where(m, 255, 0)
        return Image.fromarray(out.astype(np.uint8))

    tiles = [cut(ws, ns, (TODAY_X0 + i * (TILE_W + GAP), ROW_Y, TODAY_X0 + i * (TILE_W + GAP) + CROP_W, ROW_Y + CROP_H), 6)
             for i in range(10)]
    bubble = cut(ns, cl, BUBBLE, 6)
    return cl, tiles, bubble


def badge(s):
    """Plakietka pod przedmiotem (zamiast kropek poziomu): `void-2`, obrys `void`, cień `ink`, liczba `bone`."""
    w = max(36, tw(s, F16) + 14)
    im = Image.new("RGBA", (w + 2, 22 + 2))
    d = ImageDraw.Draw(im)
    d.rectangle((2, 2, w + 1, 23), fill=C("ink"))
    d.rectangle((0, 0, w - 1, 21), fill=C("void"))
    d.rectangle((2, 2, w - 3, 19), fill=C("void-2"))
    text(im, (w // 2, 11), s, F16, C("bone"), anchor="mm")
    return im


def tag(it, hover=False, w=TILE_W, h=TILE_H):
    """Mini-papirus przedmiotu: `pause_parchment` ×1 (drążki góra/dół), obrys `void` 2 (najechanie: `bone`),
    twardy cień `ink` 4, ilustracja towaru w środku."""
    im = Image.new("RGBA", (w + SHADOW, h + SHADOW))
    d = ImageDraw.Draw(im)
    d.rectangle((SHADOW, SHADOW, w + SHADOW - 1, h + SHADOW - 1), fill=C("ink"))
    d.rectangle((0, 0, w - 1, h - 1), fill=C("bone") if hover else C("void"))
    p = nine(PAUSE, (w - 4, h - 4), (18, 24, 18, 24))
    bg = Image.new("RGBA", p.size, C("void-2"))
    im.alpha_composite(Image.alpha_composite(bg, p), (2, 2))
    ic = fit(asset(it["icon"]), (w - 16, h - 24))
    im.alpha_composite(ic, ((w - ic.width) // 2, (h - ic.height) // 2 + 1))
    return im


def wrap(s, font, width):
    lines, cur = [], ""
    for word in s.split():
        t = (cur + " " + word).strip()
        if tw(t, font) <= width or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = word
    return lines + ([cur] if cur else [])


def tooltip(it, w=780, h=None):
    """Szeroki niski papirus opisu (`tooltip_parchment` NinePatch ×2: boki 22, góra/dół 16 px źródła); opis
    zawijany, papirus rośnie w dół o 28 px na każdą linię ponad pierwszą."""
    tx = 56 + 72 + 22
    lines = wrap(it["desc"], FB, w - tx - 60)
    if h is None:
        h = 124 + 28 * (len(lines) - 1)
    im = Image.new("RGBA", (w + 6, h + 6))
    sh = nine(TIP, (w, h), (22, 16, 22, 16), 2)
    a = np.asarray(sh).copy()
    a[..., :3] = 0  # twardy cień `ink` w kształcie papirusu
    im.alpha_composite(Image.fromarray(a), (6, 6))
    im.alpha_composite(sh, (0, 0))
    ic = fit(asset(it["icon"]), (68, 68))
    ix = 56
    im.alpha_composite(ic, (ix + (72 - ic.width) // 2, (h - ic.height) // 2))
    text(im, (tx, 22), it["name"], F24, C("void"))
    text(im, (tx + tw(it["name"], F24) + 16, 28), it["kind"], F16, C("flesh-dark"))
    for k, ln in enumerate(lines):
        text(im, (tx, 60 + 28 * k), ln, FB, C("void-2"))
    return im


def label(im, xy, s, anchor="la"):
    text(im, xy, s, F16, C("bone-shade"), shadow=C("ink"), anchor=anchor)


def perk_row(im, tiles, x0, idx=range(6)):
    for k, i in enumerate(idx):
        im.alpha_composite(tiles[i], (x0 + k * (TILE_W + GAP), ROW_Y))
    return x0 + len(idx) * (TILE_W + GAP) - GAP


def item_tags(im, x, y, hover_i=None, pitch=TILE_W + GAP, vertical=False, lift=(0, -8), badge_gap=6):
    """Zawieszki przedmiotów z plakietkami liczby/czasu pod spodem; zwraca prostokąty (x, y, w, h)."""
    rects = []
    for i, it in enumerate(ITEMS):
        hx = i == hover_i
        px, py = (x, y + i * pitch) if vertical else (x + i * pitch, y)
        dx, dy = lift if hx else (0, 0)
        im.alpha_composite(tag(it, hx), (px + dx, py + dy))
        if it["badge"]:
            b = badge(it["badge"])
            im.alpha_composite(b, (px + (TILE_W - b.width + 2) // 2, py + TILE_H + badge_gap))
        rects.append((px + dx, py + dy, TILE_W, TILE_H))
    return rects


def clamp_x(x, w, lo=12, hi=FIELD_W - 12):
    return max(lo, min(hi - w, x))


# ------------------------------------------------------------------ propozycje
def p1(base, tiles, bubble, hover):
    """Jeden rząd, dwie grupy: kamienie perków | odstęp | mini-papirusy przedmiotów; etykiety grup z lewej."""
    im = base.copy()
    lab_p, lab_i = "PERKI", "PRZEDMIOTY"
    gap_groups = 56
    w_perks = 6 * (TILE_W + GAP) - GAP
    w_items = 4 * (TILE_W + GAP) - GAP
    lw_p, lw_i = tw(lab_p, F16) + 14, tw(lab_i, F16) + 14
    total = lw_p + w_perks + gap_groups + lw_i + w_items
    x = CX - total // 2
    ly = ROW_Y + TILE_H // 2 - 8
    label(im, (x, ly), lab_p)
    perk_row(im, tiles, x + lw_p)
    xs = x + lw_p + w_perks + gap_groups // 2
    d = ImageDraw.Draw(im)  # separator: pionowa kreska `ink` + `ash-light`
    d.rectangle((xs - 2, ROW_Y + 6, xs + 1, ROW_Y + TILE_H + 14), fill=C("ink"))
    d.rectangle((xs - 1, ROW_Y + 8, xs, ROW_Y + TILE_H + 12), fill=C("ash-light"))
    xi = x + lw_p + w_perks + gap_groups
    label(im, (xi, ly), lab_i)
    rects = item_tags(im, xi + lw_i, ROW_Y, HOVER_ITEM if hover else None)
    if hover:
        t = tooltip(ITEMS[HOVER_ITEM])
        r = rects[HOVER_ITEM]
        im.alpha_composite(t, (clamp_x(r[0] + r[2] // 2 - t.width // 2, t.width), BUBBLE[3] - t.height - 2))
    else:
        im.alpha_composite(bubble, BUBBLE[:2])
    return im, (x - 12, ROW_Y - 20, x + total + 12, 1076)


def p2(base, tiles, bubble, hover):
    """Dwa piętra: kamienie perków na dole, nad nimi jeden pas papirusu z przedmiotami; dymek demona wyżej."""
    im = base.copy()
    w_perks = 6 * (TILE_W + GAP) - GAP
    x0 = CX - w_perks // 2
    perk_row(im, tiles, x0)
    # pas papirusu: ikony 56 px, plakietki w prawym dolnym rogu ikony
    cell, gapi, pad = 72, 14, 48
    bw = 4 * cell + 3 * gapi + 2 * pad
    bh = 92
    by = ROW_Y - 12 - bh
    bx = CX - bw // 2
    sh = nine(TIP, (bw, bh), (22, 16, 22, 16), 2)
    a = np.asarray(sh).copy()
    a[..., :3] = 0
    im.alpha_composite(Image.fromarray(a), (bx + 4, by + 4))
    im.alpha_composite(sh, (bx, by))
    d = ImageDraw.Draw(im)
    rects = []
    for i, it in enumerate(ITEMS):
        cx = bx + pad + i * (cell + gapi)
        cy = by + (bh - cell) // 2
        if hover and i == HOVER_ITEM:
            d.rectangle((cx - 4, cy - 4, cx + cell + 3, cy + cell + 3), fill=C("bone"), outline=C("void"), width=3)
        ic = fit(asset(it["icon"]), (cell - 8, cell - 8))
        im.alpha_composite(ic, (cx + (cell - ic.width) // 2, cy + (cell - ic.height) // 2))
        if it["badge"]:
            b = badge(it["badge"])
            im.alpha_composite(b, (cx + cell - b.width + 10, cy + cell - 14))
        rects.append((cx, cy, cell, cell))
    label(im, (bx - 14, by + bh // 2 - 8), "PRZEDMIOTY", anchor="ra")
    label(im, (x0 - 14, ROW_Y + TILE_H // 2 - 8), "PERKI", anchor="ra")
    if hover:
        t = tooltip(ITEMS[HOVER_ITEM])
        im.alpha_composite(t, (clamp_x(CX - t.width // 2, t.width), by - t.height - 10))
    else:
        im.alpha_composite(bubble, (BUBBLE[0], BUBBLE[1] - (ROW_Y - by) - 4))
    return im, (bx - 170, by - 10, bx + bw + 60, 1076)


def p3(base, tiles, bubble, hover):
    """Perki na dole; przedmioty w pionowej kolumnie zawieszek przy prawej krawędzi pola (obok automatu)."""
    im = base.copy()
    w_perks = 6 * (TILE_W + GAP) - GAP
    perk_row(im, tiles, CX - w_perks // 2)
    pitch = TILE_H + 6 + 22 + 10
    x = FIELD_W - 16 - TILE_W - SHADOW
    y = ROW_Y + TILE_H + 28 - 4 * pitch + 10
    d = ImageDraw.Draw(im)
    for i in range(4):  # gwóźdź nad każdą zawieszką
        d.rectangle((x + TILE_W // 2 - 3, y + i * pitch - 8, x + TILE_W // 2 + 2, y + i * pitch - 3), fill=C("void"))
        d.rectangle((x + TILE_W // 2 - 1, y + i * pitch - 7, x + TILE_W // 2, y + i * pitch - 6), fill=C("flesh-dark"))
    rects = item_tags(im, x, y, HOVER_ITEM if hover else None, pitch=pitch, vertical=True, lift=(-8, 0))
    if hover:
        t = tooltip(ITEMS[HOVER_ITEM], w=700)
        r = rects[HOVER_ITEM]
        im.alpha_composite(t, (r[0] - t.width - 14, r[1] + r[3] // 2 - t.height // 2))
    else:
        im.alpha_composite(bubble, BUBBLE[:2])
    return im, (FIELD_W - 300, y - 30, FIELD_W, ROW_Y + 116)


def p4(base, tiles, bubble, hover):
    """Perki na dole; przedmioty to zawieszki na sznurkach spod górnej krawędzi pola (prawy górny róg ściany)."""
    im = base.copy()
    w_perks = 6 * (TILE_W + GAP) - GAP
    perk_row(im, tiles, CX - w_perks // 2)
    pitch = TILE_W + 16
    x0 = FIELD_W - 26 - 4 * pitch + 16
    ty = 44
    d = ImageDraw.Draw(im)
    for i, it in enumerate(ITEMS):
        hx = hover and i == HOVER_ITEM
        sx = x0 + i * pitch + TILE_W // 2
        drop = 8 if hx else 0
        d.rectangle((sx - 2, 0, sx + 1, ty + drop + 6), fill=C("void"))
        d.rectangle((sx - 1, 0, sx, ty + drop + 6), fill=C("flesh-dark"))
    rects = []
    for i, it in enumerate(ITEMS):
        hx = hover and i == HOVER_ITEM
        px, py = x0 + i * pitch, ty + (8 if hx else 0)
        im.alpha_composite(tag(it, hx), (px, py))
        if it["badge"]:
            b = badge(it["badge"])
            im.alpha_composite(b, (px + (TILE_W - b.width + 2) // 2, ty + TILE_H + 6))
        rects.append((px, py, TILE_W, TILE_H))
    if hover:
        t = tooltip(ITEMS[HOVER_ITEM], w=760)  # na lewo od zawieszek, w pasie ściany nad tabliczkami ofiar
        im.alpha_composite(t, (x0 - 18 - t.width, ty - 16))
    else:
        im.alpha_composite(bubble, BUBBLE[:2])
    return im, (x0 - 60, 0, FIELD_W, 150)


PROPS = [
    ("P1", p1, "Jeden rząd, dwie grupy: kamienie perków | mini-papirusy przedmiotów, liczba/czas pod spodem."),
    ("P2", p2, "Dwa piętra: pas papirusu z przedmiotami nad kamieniami perków (+100 px pola, dymek wyżej)."),
    ("P3", p3, "Perki na dole, przedmioty w pionowej kolumnie zawieszek przy prawej krawędzi pola."),
    ("P4", p4, "Perki na dole, przedmioty na sznurkach spod górnej krawędzi (prawy górny róg ściany)."),
]


ZOOM = {"P1": (800, 950, 1248, 1078), "P2": (470, 856, 918, 1036), "P3": (1100, 700, 1401, 880),
        "P4": (953, 0, 1401, 180)}  # fragment HUD-u ×2 pod miniaturą (≤ 448×180 px ekranu)


def sheet(out, shots):
    tw_, th_ = 896, 504
    zh = 360
    cw, ch = tw_ + 24, th_ + 12 + zh + 12 + 64 + 24
    S = Image.new("RGBA", (2 * cw + 24, 2 * ch + 72), C("void-deep"))
    text(S, (24, 18), "HUD PIWNICY – PERKI I PRZEDMIOTY · PROPOZYCJE (makiety na klatce gry)", F24, C("bone"))
    for k, (name, im, box, desc) in enumerate(shots):
        cx, cy = 24 + (k % 2) * cw, 72 + (k // 2) * ch
        S.alpha_composite(im.resize((tw_, th_), Image.LANCZOS), (cx, cy))
        d = ImageDraw.Draw(S)
        sx, sy = tw_ / 1920, th_ / 1080
        zb = ZOOM[name]
        d.rectangle((cx + zb[0] * sx, cy + zb[1] * sy, cx + zb[2] * sx, cy + zb[3] * sy), outline=C("bone"), width=2)
        crop = im.crop(zb)
        z = crop.resize((crop.width * 2, crop.height * 2), Image.NEAREST)
        S.alpha_composite(z, (cx + (tw_ - z.width) // 2, cy + th_ + 12))
        ty = cy + th_ + 12 + zh + 12
        text(S, (cx, ty), name, F24, C("bone"))
        for n, ln in enumerate(wrap(desc, FB, tw_ - 60)):
            text(S, (cx + 56, ty + 2 + 28 * n), ln, FB, C("bone-shade"))
    S.convert("RGB").save(os.path.join(out, "arkusz.png"))


def main():
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    base, tiles, bubble = load_base(src)
    shots = []
    for name, fn, desc in PROPS:
        im, box = fn(base, tiles, bubble, False)
        im.convert("RGB").save(os.path.join(out, name + ".png"))
        imh, _ = fn(base, tiles, bubble, True)
        imh.convert("RGB").save(os.path.join(out, name + "_hover.png"))
        shots.append((name, im, box, desc))
    sheet(out, shots)


if __name__ == "__main__":
    main()
