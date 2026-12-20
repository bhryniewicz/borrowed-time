#!/usr/bin/env python3
"""Makiety HUD Piwnicy: miejsce na PRZEDMIOTY (Grafik, 20.12.2026) – tylko obraz, nic w grze się nie zmienia.

Perki zostają DOKŁADNIE jak w grze (rząd kamieni na dole – piksele klatki `with_strip.png`). Przedmioty żyją gdzie
indziej i działają inaczej: mają sztuki, używa się ich kliknięciem i zużywają się. Cztery propozycje, każda w trzech
stanach (zamknięty / otwarty / najechany przedmiot z opisem na niskim papirusie) + klatki otwierania I1.

Wejście (katalog <src>): `with_strip.png` – prawdziwa klatka gry 1920×1080 (perki + dymek demona + napis debug).
Przedmioty: ilustracje towarów Lady z data/assets.json (filtr liniowy jak w grze). UI pikselowe: tylko 21 tokenów
z assets/palette/tokens.json, bez gradientów i zaokrągleń, obrys `void`, twardy cień `ink`; dither zamiast alfy.
Fonty gry: BTSilkscreenPL 16/24, Pixelify 22 (bez antyaliasingu). Papirusy: `pause_parchment`, `tooltip_parchment`.

Uruchom: python3 art/v3/makiety/hud_przedmioty.py <src> <out>
Wynik: <out>/I1_zamkniety.png, I1_otwarty.png, I1_hover.png … I4_*, arkusz.png, otwieranie_klatki.png
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hud_perki_itemy as H  # noqa: E402  (paleta, fonty, NinePatch, ilustracje – te same co w makietach perków)

C, text, tw, nine, asset, fit, wrap = H.C, H.text, H.tw, H.nine, H.asset, H.fit, H.wrap
F16, F24, FB = H.F16, H.F24, H.FB
PAUSE, TIP = H.PAUSE, H.TIP

# strefy klatki (px ekranu) – nic w stanie zamkniętym nie może w nie wejść
DEBUG_Y = 1046            # napis debug TICK/SEED/FPS: y 1048…1068, x 8…280
PERK_X0 = 276             # pierwszy kamień perku
AVATAR = (352, 882, 410, 938)
BUBBLE = (352, 811, 1056, 952)
RINGS_Y = 440             # dół ofiar przy pierścieniach (x ≥ 270)
FIELD_W = 1401

SLOTS = 5                 # sloty na start; 6. z perku „Głębsze kieszenie” (icon_perk_deeper_pockets)
ITEMS = [
    {"icon": "counter_hour_vial", "name": "FIOLKA GODZINY", "n": 2, "kind": "JEDNORAZOWY · ×2",
     "desc": "Dolewa 1:00 piasku do szkła.", "verb": "KLIK – WYPIJ"},
    {"icon": "counter_frenzy", "name": "SZAŁ", "n": 1, "kind": "JEDNORAZOWY · WSKAŻ MASZYNĘ",
     "desc": "Wybrana Maszyna pracuje 2× szybciej przez 0:30.", "verb": "KLIK – WEŹ, KLIK NA MASZYNĘ – UŻYJ"},
    {"icon": "counter_ransom", "name": "OKUP", "n": 3, "kind": "JEDNORAZOWY · ×3",
     "desc": "Wykupuje ofiarę przy pierścieniu: odchodzi, dostajesz +2 Dusze.",
     "verb": "KLIK – WEŹ, KLIK NA OFIARĘ – UŻYJ"},
    {"icon": "counter_seal", "name": "PIECZĘĆ", "n": 1, "kind": "JEDNORAZOWY",
     "desc": "Zrywasz ją, a najbliższa fala Zsypu spada od razu.", "verb": "KLIK – ZERWIJ"},
]
HOVER = 0


# ------------------------------------------------------------------ prymitywy UI (tylko tokeny)
def rect(d, box, fill=None, outline=None, w=1):
    x0, y0, x1, y1 = box
    d.rectangle((x0, y0, x1 - 1, y1 - 1), fill=fill, outline=outline, width=w)


def shadow_box(im, box, sh=4):
    d = ImageDraw.Draw(im)
    rect(d, (box[0] + sh, box[1] + sh, box[2] + sh, box[3] + sh), fill=C("ink"))


def dither(im, box, tok="ink", phase=0):
    """Przyciemnienie ditherem 50 % (szachownica 2×2 px) – zamiast przezroczystości w UI."""
    a = np.asarray(im).copy()
    x0, y0, x1, y1 = box
    yy, xx = np.mgrid[y0:y1, x0:x1]
    m = (((xx // 2) + (yy // 2) + phase) % 2) == 0
    c = C(tok)
    sub = a[y0:y1, x0:x1]
    sub[m] = c
    a[y0:y1, x0:x1] = sub
    return Image.fromarray(a)


def stripes(im, box, a_tok="pause-stripe", b_tok="void-2", period=12):
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    rect(d, box, fill=C(b_tok))
    for k in range(-(y1 - y0), x1 - x0, period):
        for t in range(period // 2):
            d.line((x0 + k + t, y1 - 1, x0 + k + t + (y1 - y0) - 1, y0), fill=C(a_tok))
    # przytnij paski wychodzące poza pole
    return im


def count_badge(n, tok_bg="void-2", tok_fg="bone"):
    s = f"×{n}"
    w = max(34, tw(s, F16) + 12)
    im = Image.new("RGBA", (w + 3, 24 + 3))
    d = ImageDraw.Draw(im)
    rect(d, (3, 3, w + 3, 27), fill=C("ink"))
    rect(d, (0, 0, w, 24), fill=C("void"))
    rect(d, (2, 2, w - 2, 22), fill=C(tok_bg))
    text(im, (w // 2, 12), s, F16, C(tok_fg), anchor="mm")
    return im


def cell(it, size=88, hover=False, locked=False, empty=False, hover_tok="bone"):
    """Slot przedmiotu: wnętrze `void-2`, ramka wewn. `panel`, obrys `void` 2 (najechany `bone` 3), cień `ink` 4.
    Pusty slot – `void` z narożnikami `ash-light`; zablokowany – paski 45° + kłódka."""
    s = size
    im = Image.new("RGBA", (s + 4, s + 4))
    d = ImageDraw.Draw(im)
    rect(d, (4, 4, s + 4, s + 4), fill=C("ink"))
    rect(d, (0, 0, s, s), fill=C("void"))
    if hover:  # na papirusie `bone` ginie – tam ramka `scab`
        rect(d, (2, 2, s - 2, s - 2), fill=C(hover_tok))
    b = 5 if hover else 2
    if locked:
        stripes(im, (b, b, s - b, s - b))
        d = ImageDraw.Draw(im)
        lk = fit(asset("icon_lock_closed"), (s // 2 - 4, s // 2))
        im.alpha_composite(lk, ((s - lk.width) // 2, (s - lk.height) // 2))
        return im
    rect(d, (b, b, s - b, s - b), fill=C("void") if empty else C("void-2"))
    if empty:
        for (cx, cy, dx, dy) in ((8, 8, 1, 1), (s - 9, 8, -1, 1), (8, s - 9, 1, -1), (s - 9, s - 9, -1, -1)):
            rect(d, (min(cx, cx + 8 * dx), cy, max(cx, cx + 8 * dx) + 1, cy + 2), fill=C("ash-light"))
            rect(d, (cx, min(cy, cy + 8 * dy), cx + 2, max(cy, cy + 8 * dy) + 1), fill=C("ash-light"))
        return im
    rect(d, (b + 2, b + 2, s - b - 2, s - b - 2), outline=C("panel"), w=2)
    ic = fit(asset(it["icon"]), (s - 22, s - 22))
    im.alpha_composite(ic, ((s - ic.width) // 2, (s - ic.height) // 2))
    return im


def put_cell(im, it, x, y, size=88, hover=False, locked=False, empty=False, lift=6, hover_tok="bone"):
    dy = -lift if hover else 0
    im.alpha_composite(cell(it, size, hover, locked, empty, hover_tok), (x, y + dy))
    if it and not locked and not empty:
        bd = count_badge(it["n"])
        im.alpha_composite(bd, (x + size - bd.width + 8, y + dy + size - 16))
    return (x, y + dy, size, size)


def tooltip(it, w=700, verb=None):
    """Niski papirus opisu (`tooltip_parchment` ×2): ilustracja, nazwa 24, rodzaj 16 `flesh-dark`, opis Pixelify 22,
    na dole czasownik użycia 16 `scab` – „obejrzyj” = najechanie, „użyj” = klik (zawsze napisane jakim).
    Wąski papirus: rodzaj schodzi do drugiej linii, „PPM – ODŁÓŻ” znika."""
    tx = 56 + 72 + 22
    verb = verb or it["verb"]
    kind_inline = tx + tw(it["name"], F24) + 16 + tw(it["kind"], F16) <= w - 56
    lines = wrap(it["desc"], FB, w - tx - 60)
    top = 58 if kind_inline else 84
    h = top + 28 * len(lines) + 64
    im = Image.new("RGBA", (w + 6, h + 6))
    sh = nine(TIP, (w, h), (22, 16, 22, 16), 2)
    a = np.asarray(sh).copy()
    a[..., :3] = 0
    im.alpha_composite(Image.fromarray(a), (6, 6))
    im.alpha_composite(sh, (0, 0))
    ic = fit(asset(it["icon"]), (68, 68))
    im.alpha_composite(ic, (56 + (72 - ic.width) // 2, (h - ic.height) // 2))
    text(im, (tx, 22), it["name"], F24, C("void"))
    if kind_inline:
        text(im, (tx + tw(it["name"], F24) + 16, 28), it["kind"], F16, C("flesh-dark"))
    else:
        text(im, (tx, 54), it["kind"], F16, C("flesh-dark"))
    for k, ln in enumerate(lines):
        text(im, (tx, top + 28 * k), ln, FB, C("void-2"))
    vy = h - 42
    d = ImageDraw.Draw(im)
    # glif myszy: prostokąt 12×18, lewy klawisz zamalowany `scab`
    rect(d, (tx, vy, tx + 12, vy + 18), fill=C("void"))
    rect(d, (tx + 2, vy + 2, tx + 10, vy + 16), fill=C("bone-shade"))
    rect(d, (tx + 2, vy + 2, tx + 6, vy + 8), fill=C("scab"))
    text(im, (tx + 22, vy + 1), verb, F16, C("scab"))
    hint = "PPM – ODŁÓŻ"
    if tx + 22 + tw(verb, F16) + 32 + tw(hint, F16) <= w - 64:
        text(im, (w - 64 - tw(hint, F16), vy + 1), hint, F16, C("flesh-dark"))
    return im


# ------------------------------------------------------------------ pikselowe sprite'y (siatka ×4)
def outline(a, tok="void"):
    """Obrys 1 piksel siatki wokół kształtu (4-sąsiedztwo)."""
    m = a[..., 3] > 0
    n = np.zeros_like(m)
    n[1:] |= m[:-1]
    n[:-1] |= m[1:]
    n[:, 1:] |= m[:, :-1]
    n[:, :-1] |= m[:, 1:]
    o = n & ~m
    a[o] = C(tok)
    return a


def pouch(opened=False, full=False, scale=4):
    """Sakwa: skóra `scab-deep`→`scab-dark`→`scab`→`flesh-dark` (światło z lewej-góry), rzemień `bone-shade`,
    falbana `flesh-dark`/`flesh`; otwarta – szeroka szyja i `void-deep` w środku."""
    W, Hh = 26, 25
    a = np.zeros((Hh, W, 4), np.uint8)
    cx = 13
    neck = [3, 4, 4, 5] if not opened else [7, 7, 6, 5]
    body = [6, 8, 9, 10, 11, 11, 12, 12, 12, 12, 11, 11, 10, 9, 7, 4]
    y = 1
    for k, hw in enumerate(neck):  # falbana nad rzemieniem
        for x in range(cx - hw, cx + hw):
            t = "flesh" if (x - cx + hw) < hw * 0.7 else "flesh-dark"
            if opened and k < 2 and cx - hw + 2 <= x < cx + hw - 2:
                t = "void-deep"
            if not opened and k == 0 and (x % 2 == 0):
                t = "flesh-dark"
            a[y, x] = C(t)
        y += 1
    tie_y = y
    for x in range(cx - 5, cx + 5):  # rzemień
        a[y, x] = C("bone-shade") if x % 3 else C("flesh")
    y += 1
    top = y
    for k, hw in enumerate(body):
        for x in range(cx - hw, cx + hw):
            nx = (x + 0.5 - cx) / hw
            ny = (k - len(body) * 0.45) / (len(body) * 0.55)
            L = -0.65 * nx - 0.55 * ny + 0.05 * (k == 0)
            t = "flesh-dark" if L > 0.55 else "scab" if L > 0.05 else "scab-dark" if L > -0.55 else "scab-deep"
            a[y, x] = C(t)
        y += 1
    # szew i łata z wypalonym znakiem (klepsydra) – pozycja środka sakwy
    for yy in range(top + 2, y - 2, 2):
        a[yy, cx + 6] = C("scab-deep")
    py = top + 6
    for dx, dy, t in [(-3, 0, "bone-shade"), (-2, 0, "bone-shade"), (-1, 0, "bone-shade"), (0, 0, "bone-shade"),
                      (1, 0, "bone-shade"), (-2, 1, "bone-shade"), (0, 1, "bone-shade"), (-1, 2, "bone-shade"),
                      (-2, 3, "bone-shade"), (0, 3, "bone-shade"), (-3, 4, "bone-shade"), (-2, 4, "bone-shade"),
                      (-1, 4, "bone-shade"), (0, 4, "bone-shade"), (1, 4, "bone-shade"), (-1, 1, "scab"),
                      (-1, 3, "scab")]:
        a[py + dy, cx - 1 + dx] = C(t)
    # końce rzemienia zwisające w prawo
    for k in range(4):
        a[tie_y + 1 + k, cx + 5 + (k // 2)] = C("bone-shade")
    a = outline(a)
    im = Image.fromarray(a)
    return im.resize((W * scale, Hh * scale), Image.NEAREST)


def bag_badge(n, cap):
    s = f"{n}/{cap}"
    full = n >= cap
    w = tw(s, F16) + 14
    im = Image.new("RGBA", (w + 3, 24 + 3))
    d = ImageDraw.Draw(im)
    rect(d, (3, 3, w + 3, 27), fill=C("ink"))
    rect(d, (0, 0, w, 24), fill=C("void"))
    rect(d, (2, 2, w - 2, 22), fill=C("scab") if full else C("void-2"))
    text(im, (w // 2, 12), s, F16, C("bone"), anchor="mm")
    return im


# ------------------------------------------------------------------ I1 – Sakwa w lewym dolnym rogu
BAG_XY = (40, 920)


def i1_bag(im, opened=False, n=4, lift=False):
    p = pouch(opened)
    x, y = BAG_XY[0], BAG_XY[1] - (4 if lift else 0)
    sh = np.asarray(p).copy()
    sh[..., :3] = 0
    im.alpha_composite(Image.fromarray(sh), (x + 4, y + 4))
    im.alpha_composite(p, (x, y))
    b = bag_badge(n, SLOTS)
    im.alpha_composite(b, (x + p.width - 10, y + p.height - 30))
    return (x, y, p.width, p.height)


def i1_panel(im, reveal=1.0, hover=None):
    """Papirus `pause_parchment` (drążki góra/dół) rozwijany w górę znad sakwy; siatka 2×3 slotów 88 px."""
    cs, g, padx, pady = 88, 14, 22, 34
    pw = 2 * cs + g + 2 * padx + 8
    ph_full = 3 * cs + 2 * g + 2 * pady + 8
    ph = max(40, int(ph_full * reveal))
    x = BAG_XY[0] - 14
    y_bot = BAG_XY[1] - 6
    y = y_bot - ph
    pp = nine(PAUSE, (pw, ph), (18, 24, 18, 24))
    sh = np.asarray(pp).copy()
    sh[..., :3] = 0
    im.alpha_composite(Image.fromarray(sh), (x + 6, y + 6))
    layer = Image.new("RGBA", (pw, ph_full))
    rects = []
    for k in range(6):
        cx = padx + (k % 2) * (cs + g)
        cy = pady + (k // 2) * (cs + g)
        it = ITEMS[k] if k < len(ITEMS) else None
        r = put_cell(layer, it, cx, cy, cs, hover=(k == hover), locked=(k >= SLOTS), empty=(it is None and k < SLOTS),
                     hover_tok="scab")
        rects.append((x + r[0], y_bot - ph_full + r[1], r[2], r[3]))
    im.alpha_composite(pp, (x, y))
    if reveal >= 1.0:
        im.alpha_composite(layer, (x, y))
    else:  # zawartość odsłaniana od dołu (papirus rozwija się w górę)
        if ph > 52:
            vis = layer.crop((0, ph_full - ph + 24, pw, ph_full - 24))
            im.alpha_composite(vis, (x, y + 24))
        im.alpha_composite(nine(PAUSE, (pw, ph), (18, 24, 18, 24)).crop((0, 0, pw, 24)), (x, y))
    return rects, (x, y, pw, ph)


def i1(state):
    im = BASE.copy()
    if state == "zamkniety":
        i1_bag(im)
        return im, (0, 860, 420, 1080)
    hov = HOVER if state == "hover" else None
    rects, box = i1_panel(im, 1.0, hov)
    i1_bag(im, opened=True)
    if hov is not None:
        r = rects[hov]
        t = tooltip(ITEMS[hov])
        im.alpha_composite(t, (box[0] + box[2] + 14, r[1] + r[3] // 2 - t.height // 2))
    return im, (0, box[1] - 20, 980 if hov is not None else 420, 1080)


# ------------------------------------------------------------------ I2 – Pas kata z lewej krawędzi
BELT_X0 = 4


def buckle(scale=4):
    g = ["KKKKKKKK",
         "KbbbbbbK",
         "KbKKKKbK",
         "KbKmmKbK",
         "KbKmmKbK",
         "KbKKKKbK",
         "KbbbbbbK",
         "KKKKKKKK"]
    pal = {"K": "void", "b": "bone-shade", "m": "ash-light"}
    a = np.zeros((len(g), len(g[0]), 4), np.uint8)
    for y, row in enumerate(g):
        for x, ch in enumerate(row):
            if ch != ".":
                a[y, x] = C(pal[ch])
    return Image.fromarray(a).resize((len(g[0]) * scale, len(g) * scale), Image.NEAREST)


def strap(im, box, horizontal=False):
    """Skórzany pas: `scab-dark`, krawędzie `scab-deep` 4 px, ścieg `flesh-dark` 2×6 co 12 px, obrys `void`."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    rect(d, (x0 + 4, y0 + 4, x1 + 4, y1 + 4), fill=C("ink"))
    rect(d, box, fill=C("void"))
    rect(d, (x0 + 2, y0 + 2, x1 - 2, y1 - 2), fill=C("scab-deep"))
    rect(d, (x0 + 6, y0 + 6, x1 - 6, y1 - 6), fill=C("scab-dark"))
    if horizontal:
        for x in range(x0 + 10, x1 - 10, 12):
            rect(d, (x, y0 + 9, x + 6, y0 + 11), fill=C("flesh-dark"))
            rect(d, (x, y1 - 11, x + 6, y1 - 9), fill=C("flesh-dark"))
    else:
        for y in range(y0 + 10, y1 - 10, 12):
            rect(d, (x0 + 9, y, x0 + 11, y + 6), fill=C("flesh-dark"))
            rect(d, (x1 - 11, y, x1 - 9, y + 6), fill=C("flesh-dark"))


POCKET_LIP = 64   # od tej wysokości (px od góry kieszeni) zaczyna się skórzany przód kieszeni


def pocket(im, it, x, y, w=116, h=104, hover=False):
    """Kieszeń: ilustracja wystaje zza skórzanego przodu (widać ~2/3); najechana – wysunięta o 18 px, za nią
    tabliczka `void-2` z ramką `bone`. Liczba sztuk wyszyta na przodzie (plakietka)."""
    d = ImageDraw.Draw(im)
    lift = 18 if hover else 0
    lip = y + POCKET_LIP
    if hover:
        rect(d, (x + 6, y - lift - 4, x + w - 6, lip + 2), fill=C("void"))
        rect(d, (x + 8, y - lift - 2, x + w - 8, lip + 2), fill=C("bone"))
        rect(d, (x + 12, y - lift + 2, x + w - 12, lip + 2), fill=C("void-2"))
    if it:
        ic = fit(asset(it["icon"]), (w - 34, 80))
        icy = lip + 20 - ic.height - lift
        im.alpha_composite(ic.crop((0, 0, ic.width, lip - icy)), (x + (w - ic.width) // 2, icy))
    # przód kieszeni (zakrywa dół ilustracji)
    rect(d, (x + 4, lip + 4, x + w + 4, y + h + 4), fill=C("ink"))
    rect(d, (x, lip, x + w, y + h), fill=C("void"))
    rect(d, (x + 2, lip + 2, x + w - 2, y + h - 2), fill=C("scab"))          # przód jaśniejszy niż pas
    rect(d, (x + 2, lip + 2, x + w - 2, lip + 6), fill=C("flesh-dark"))      # blik krawędzi (światło z góry)
    rect(d, (x + 2, y + h - 8, x + w - 2, y + h - 2), fill=C("scab-dark"))
    rect(d, (x + w - 10, lip + 6, x + w - 2, y + h - 8), fill=C("scab-dark"))  # cień z prawej (światło z lewej)
    for xx in range(x + 8, x + w - 8, 10):                                    # ścieg
        rect(d, (xx, lip + 10, xx + 5, lip + 12), fill=C("scab-deep"))
    rect(d, (x + w // 2 - 5, lip - 2, x + w // 2 + 5, lip + 8), fill=C("void"))   # nit
    rect(d, (x + w // 2 - 3, lip, x + w // 2 + 3, lip + 6), fill=C("bone-shade"))
    if it:
        b = count_badge(it["n"])
        im.alpha_composite(b, (x + w - b.width - 4, y + h - 26))
    else:
        text(im, (x + w // 2, lip + 26), "PUSTO", F16, C("flesh-dark"), anchor="mm")
    return (x, y - lift, w, h)


def i2_handle(im, y=690, n=4):
    """Uchwyt stały: skórzany język 40×128 przy lewej krawędzi, klamra, liczba przedmiotów."""
    strap(im, (BELT_X0 - 8, y, BELT_X0 + 52, y + 156))
    b = buckle(4)
    im.alpha_composite(b, (BELT_X0 + 6, y + 14))
    bb = bag_badge(n, SLOTS)
    im.alpha_composite(bb, (BELT_X0 + 4, y + 118))
    d = ImageDraw.Draw(im)
    # strzałka „wysuń” `bone-shade` (schodki 2 px)
    for k in range(6):
        rect(d, (BELT_X0 + 16 + 2 * k, y + 60 + 2 * k, BELT_X0 + 18 + 2 * k, y + 86 - 2 * k), fill=C("bone-shade"))
    return (BELT_X0 - 8, y, 60, 156)


def i2(state, slide=1.0, hover=None, crop=True):
    im = BASE.copy()
    if state == "zamkniety":
        i2_handle(im)
        return im, (0, 620, 420, 880)
    hover = HOVER if state == "hover" else hover
    bw = 156
    x0 = BELT_X0 - 8 - int((1 - slide) * bw)
    y0, y1 = 452, 1040   # pas: od dołu ofiar do napisu debug; x < 170 – przed awatarem demona i perkami
    strap(im, (x0, y0, x0 + bw, y1))
    rects = []
    for k in range(SLOTS):
        it = ITEMS[k] if k < len(ITEMS) else None
        rects.append(pocket(im, it, x0 + 18, y0 + 14 + k * 114, hover=(k == hover)))
    if hover is not None:
        r = rects[hover]
        t = tooltip(ITEMS[hover], w=640)
        im.alpha_composite(t, (x0 + bw + 22, r[1] + 8))
    return im, (0, 430, 980 if hover is not None else 420, 1080)


# ------------------------------------------------------------------ I3 – Wnęka w ścianie z drzwiczkami
NICHE = (16, 820, 268, 1042)   # rama kamienna (x0, y0, x1, y1) – nad napisem debug, przed pierwszym perkiem


def stone_frame(im, box, t=16):
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    rect(d, (x0 + 4, y0 + 4, x1 + 4, y1 + 4), fill=C("ink"))
    rect(d, box, fill=C("void"))
    rect(d, (x0 + 2, y0 + 2, x1 - 2, y1 - 2), fill=C("panel"))
    # bloki: spoiny `wall-seam`, blik `ash-light` na górnych krawędziach
    for x in range(x0 + 2, x1 - 2, 36):
        rect(d, (x, y0 + 2, x + 2, y0 + t), fill=C("wall-seam"))
        rect(d, (x + 18, y1 - t, x + 20, y1 - 2), fill=C("wall-seam"))
    for y in range(y0 + t, y1 - t, 30):
        rect(d, (x0 + 2, y, x0 + t, y + 2), fill=C("wall-seam"))
        rect(d, (x1 - t, y + 15, x1 - 2, y + 17), fill=C("wall-seam"))
    rect(d, (x0 + 2, y0 + 2, x1 - 2, y0 + 4), fill=C("ash-light"))
    rect(d, (x0 + t - 2, y0 + t - 2, x1 - t + 2, y1 - t + 2), fill=C("void"))
    return (x0 + t, y0 + t, x1 - t, y1 - t)


def door_leaf(im, box, open_=False, side="l"):
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    rect(d, box, fill=C("void"))
    rect(d, (x0 + 2, y0 + 2, x1 - 2, y1 - 2), fill=C("ash-light") if not open_ else C("panel"))
    pw = 12 if not open_ else 4
    for x in range(x0 + 2, x1 - 2, pw):  # deski
        rect(d, (x, y0 + 2, x + 2, y1 - 2), fill=C("wall-seam"))
    for y in (y0 + 16, y1 - 22):  # okucia `iron-shadow` + nity `bone-shade`
        rect(d, (x0 + 2, y, x1 - 2, y + 6), fill=C("iron-shadow"))
        for x in range(x0 + 6, x1 - 4, 14 if not open_ else 8):
            rect(d, (x, y + 2, x + 2, y + 4), fill=C("bone-shade"))


def i3_niche(im, opened=False, hover=None, ajar=None):
    inner = stone_frame(im, NICHE)
    ix0, iy0, ix1, iy1 = inner
    d = ImageDraw.Draw(im)
    rect(d, (ix0 + 2, iy0 + 2, ix1 - 2, iy1 - 2), fill=C("void-deep"))
    rects = []
    if opened or ajar is not None:
        # półka z deski `scab-dark` + blik `flesh-dark`; 3 sloty 56 w rzędzie, 2 rzędy (5 + zablokowany)
        cs = 64
        gx = (ix1 - ix0 - 3 * cs) // 4
        for row in range(2):
            sy = iy0 + 14 + row * (cs + 30)
            rect(d, (ix0 + 2, sy + cs + 6, ix1 - 2, sy + cs + 14), fill=C("scab-dark"))
            rect(d, (ix0 + 2, sy + cs + 6, ix1 - 2, sy + cs + 8), fill=C("flesh-dark"))
            rect(d, (ix0 + 2, sy + cs + 14, ix1 - 2, sy + cs + 16), fill=C("void"))
            for c in range(3):
                k = row * 3 + c
                it = ITEMS[k] if k < len(ITEMS) else None
                x = ix0 + gx + c * (cs + gx)
                r = put_cell(im, it, x, sy, cs, hover=(k == hover), locked=(k >= SLOTS),
                             empty=(it is None and k < SLOTS), lift=4)
                rects.append(r)
                d = ImageDraw.Draw(im)
    if ajar is not None or opened:
        f = 1.0 if ajar is None else ajar
        half = (ix1 - ix0) // 2
        lw = max(8, int(half * (1 - f)))
        if f < 1.0:  # skrzydła jeszcze na wnęce (zwężają się – obrót)
            door_leaf(im, (ix0, iy0, ix0 + lw, iy1), True)
            door_leaf(im, (ix1 - lw, iy0, ix1, iy1), True)
        else:  # skrzydła otwarte na zewnątrz ramy – wąskie, na kamieniu
            # skrzydła otwarte – wąskie (widziane z boku), przykrywają kamienne boki ramy, nie wychodzą poza nią
            door_leaf(im, (NICHE[0] + 2, iy0 - 6, NICHE[0] + 18, iy1 + 6), True)
            door_leaf(im, (NICHE[2] - 18, iy0 - 6, NICHE[2] - 2, iy1 + 6), True)
    else:
        mid = (ix0 + ix1) // 2
        door_leaf(im, (ix0, iy0, mid, iy1))
        door_leaf(im, (mid, iy0, ix1, iy1))
        d = ImageDraw.Draw(im)
        # zamek + uchwyty pierścieniowe
        rect(d, (mid - 10, (iy0 + iy1) // 2 - 12, mid + 10, (iy0 + iy1) // 2 + 12), fill=C("void"))
        rect(d, (mid - 8, (iy0 + iy1) // 2 - 10, mid + 8, (iy0 + iy1) // 2 + 10), fill=C("bone-shade"))
        rect(d, (mid - 2, (iy0 + iy1) // 2 - 4, mid + 2, (iy0 + iy1) // 2 + 6), fill=C("void"))
        b = bag_badge(4, SLOTS)
        im.alpha_composite(b, (NICHE[2] - b.width - 4, NICHE[1] - 14))
    return rects


def i3(state):
    im = BASE.copy()
    if state == "zamkniety":
        i3_niche(im)
        return im, (0, 820, 420, 1080)
    hov = HOVER if state == "hover" else None
    rects = i3_niche(im, opened=True, hover=hov)
    if hov is not None:
        r = rects[hov]
        t = tooltip(ITEMS[hov])
        # nad wnęką, z lewej – nie wchodzi na dymek (x < 352 wiersz awatara przykryty? nie: papirus kończy się nad nim)
        im.alpha_composite(t, (16, NICHE[1] - t.height - 14))
    return im, (0, 640 if hov is not None else 820, 980 if hov is not None else 420, 1080)


# ------------------------------------------------------------------ I4 – Koło pod klawiszem [Q] przy kursorze
CUR = (640, 590)   # kursor gracza w chwili wciśnięcia Q (koło rysuje się wokół niego)


def keycap(im, x, y, s="Q"):
    d = ImageDraw.Draw(im)
    rect(d, (x + 4, y + 4, x + 40, y + 40), fill=C("ink"))
    rect(d, (x, y, x + 36, y + 36), fill=C("void"))
    rect(d, (x + 2, y + 2, x + 34, y + 34), fill=C("bone-shade"))
    rect(d, (x + 2, y + 28, x + 34, y + 34), fill=C("flesh"))
    text(im, (x + 18, y + 15), s, F24, C("void"), anchor="mm")


def i4_hint(im, n=4):
    """Stała podpowiedź: klawisz Q + mała sakwa ×2 + licznik – zajmuje 150×64 nad napisem debug."""
    x, y = 32, 968
    keycap(im, x, y + 8)
    p = pouch(scale=2)
    im.alpha_composite(p, (x + 48, y))
    b = bag_badge(n, SLOTS)
    im.alpha_composite(b, (x + 48 + p.width - 4, y + 22))


def cursor(im, x, y):
    """Kursor-strzałka gry (UI ×2): `bone` z obrysem `void`."""
    g = ["K.........", "KK........", "KbK.......", "KbbK......", "KbbbK.....", "KbbbbK....", "KbbbbbK...",
         "KbbbbbbK..", "KbbbbKKKK.", "KbbKbK....", "KbK.KbK...", "KK..KbK...", "K....KK..."]
    pal = {"K": "void", "b": "bone"}
    for yy, row in enumerate(g):
        for xx, ch in enumerate(row):
            if ch in pal:
                ImageDraw.Draw(im).rectangle((x + 2 * xx, y + 2 * yy, x + 2 * xx + 1, y + 2 * yy + 1), fill=C(pal[ch]))


def dither_oct(im, c, r):
    """Dither 50 % `ink` w ośmiokącie (ścięte rogi 45°, schodki 2 px) – tło koła bez przezroczystości."""
    a = np.asarray(im).copy()
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    dx, dy = np.abs(xx - c[0]) // 2 * 2, np.abs(yy - c[1]) // 2 * 2
    m = (np.maximum(dx, dy) < r) & (dx + dy < int(r * 1.42)) & ((((xx // 2) + (yy // 2)) % 2) == 0)
    a[m] = C("ink")
    return Image.fromarray(a)


def i4(state):
    im = BASE.copy()
    if state == "zamkniety":
        i4_hint(im)
        cursor(im, *CUR)
        return im, (0, 900, 420, 1080)
    hov = HOVER if state == "hover" else None
    R, cs = 136, 80
    rr = R + cs // 2 + 22
    box = (CUR[0] - rr, CUR[1] - rr, CUR[0] + rr, CUR[1] + rr)
    im = dither_oct(im, CUR, rr)
    d = ImageDraw.Draw(im)
    # sektory w sześciokącie: 0 = góra, dalej zgodnie z zegarem (kierunek ruchu myszy wybiera slot)
    ang = [(0, -1), (0.87, -0.5), (0.87, 0.5), (0, 1), (-0.87, 0.5), (-0.87, -0.5)]
    centers = [(CUR[0] + int(R * ax), CUR[1] + int(R * ay)) for ax, ay in ang]
    for k, (sx, sy) in enumerate(centers):  # szprychy: `void` 6 px + `ash-light` 2 px (wskazana: `bone`)
        d.line((CUR[0], CUR[1], sx, sy), fill=C("void"), width=6)
        d.line((CUR[0], CUR[1], sx, sy), fill=C("bone") if k == hov else C("ash-light"), width=2)
    rects = []
    for k, (sx, sy) in enumerate(centers):
        it = ITEMS[k] if k < len(ITEMS) else None
        r = put_cell(im, it, sx - cs // 2, sy - cs // 2, cs, hover=(k == hov), locked=(k >= SLOTS),
                     empty=(it is None and k < SLOTS), lift=0)
        rects.append(r)
    # środek: tabliczka `void-2` – „PUŚĆ Q = UŻYJ”, nad nią nazwa wskazanego
    d = ImageDraw.Draw(im)
    cw, ch = 132, 60
    rect(d, (CUR[0] - cw // 2 + 4, CUR[1] - ch // 2 + 4, CUR[0] + cw // 2 + 4, CUR[1] + ch // 2 + 4), fill=C("ink"))
    rect(d, (CUR[0] - cw // 2, CUR[1] - ch // 2, CUR[0] + cw // 2, CUR[1] + ch // 2), fill=C("void"))
    rect(d, (CUR[0] - cw // 2 + 2, CUR[1] - ch // 2 + 2, CUR[0] + cw // 2 - 2, CUR[1] + ch // 2 - 2),
         fill=C("void-2"))
    if hov is None:
        text(im, (CUR[0], CUR[1] - 10), "WSKAŻ", F16, C("bone-shade"), anchor="mm")
        text(im, (CUR[0], CUR[1] + 12), "PRZEDMIOT", F16, C("bone-shade"), anchor="mm")
    else:
        text(im, (CUR[0], CUR[1] - 10), "PUŚĆ Q", F16, C("bone"), anchor="mm")
        text(im, (CUR[0], CUR[1] + 12), "= UŻYJ", F16, C("bone"), anchor="mm")
    i4_hint(im)
    if hov is not None:
        t = tooltip(ITEMS[hov], w=540, verb="PUŚĆ Q – WYPIJ")
        im.alpha_composite(t, (box[2] + 12, centers[hov][1] - 20))
        sx, sy = centers[hov]
        cursor(im, CUR[0] + (sx - CUR[0]) // 3, CUR[1] + (sy - CUR[1]) // 3)
    else:
        cursor(im, *CUR)
    return im, (box[0] - 40, box[1] - 10, box[2] + 40, min(1080, box[3] + 200))


# ------------------------------------------------------------------ animacja otwierania I1 (4 klatki)
def i1_frames():
    """0,00 s najechanie: sakwa w górę o 4 px, falbana się rozchyla · 0,06 s: drążki papirusu wyskakują nad sakwę
    (zwinięty, 40 px) · 0,12 s: rozwinięty w połowie, sloty odsłaniane od dołu · 0,18 s: pełny (sloty wpadają
    na miejsce o 6 px w dół – „osiadają”). Zwijanie: odwrotnie, po 3 s bez kursora albo od razu po użyciu."""
    out = []
    im = BASE.copy()
    i1_bag(im, opened=False, lift=True)
    out.append(("1 · 0,00 s · najechanie", im))
    im = BASE.copy()
    i1_panel(im, 0.0)
    i1_bag(im, opened=True)
    out.append(("2 · 0,06 s · drążki", im))
    im = BASE.copy()
    i1_panel(im, 0.55)
    i1_bag(im, opened=True)
    out.append(("3 · 0,12 s · rozwijanie", im))
    im = BASE.copy()
    i1_panel(im, 1.0)
    i1_bag(im, opened=True)
    out.append(("4 · 0,18 s · otwarty", im))
    return out


def frames_sheet(out, frames, crop=(0, 440, 440, 1080)):
    cw, chh = crop[2] - crop[0], crop[3] - crop[1]
    S = Image.new("RGBA", (len(frames) * (cw + 24) + 24, chh + 120), C("void-deep"))
    text(S, (24, 16), "I1 SAKWA – OTWIERANIE (KLATKI 1:1, KROK 0,06 s)", F24, C("bone"))
    for k, (lab, im) in enumerate(frames):
        x = 24 + k * (cw + 24)
        S.alpha_composite(im.crop(crop), (x, 60))
        text(S, (x, 60 + chh + 14), lab, F16, C("bone-shade"))
    S.convert("RGB").save(os.path.join(out, "otwieranie_klatki.png"))


# ------------------------------------------------------------------ arkusz
PROPS = [
    ("I1", i1, "Sakwa w lewym dolnym rogu: klik/najechanie rozwija papirus 2×3 w górę, sam się zwija."),
    ("I2", i2, "Pas kata: skórzany uchwyt stale przy lewej krawędzi, pas z 5 kieszeniami wysuwa się po najechaniu."),
    ("I3", i3, "Wnęka w ścianie: kamienna nisza z okutymi drzwiczkami, w środku półki 3+3."),
    ("I4", i4, "Koło pod klawiszem Q: przytrzymaj – koło 6 slotów wokół kursora, wskaż, puść = użyj."),
]
STATES = ["zamkniety", "otwarty", "hover"]


ZOOM = {"I1": (0, 756), "I2": (0, 600), "I3": (0, 756), "I4": (0, 756)}


def sheet(out, shots):
    tw_, th_ = 576, 324
    zw, zh = 440, 324
    cw = 3 * (tw_ + 16) + zw + 16
    rh = th_ + 30 + 56
    S = Image.new("RGBA", (cw + 32, 72 + len(shots) * rh), C("void-deep"))
    text(S, (24, 18), "HUD PIWNICY – MIEJSCE NA PRZEDMIOTY · 4 PROPOZYCJE (perki bez zmian; makiety na klatce gry)",
         F24, C("bone"))
    for r, (name, desc, ims) in enumerate(shots):
        y = 72 + r * rh
        for c, (st, (im, box)) in enumerate(zip(STATES, ims)):
            x = 24 + c * (tw_ + 16)
            S.alpha_composite(im.resize((tw_, th_), Image.LANCZOS), (x, y))
            text(S, (x, y + th_ + 6), f"{name} · {st.upper()}", F16, C("bone-shade"))
        # zbliżenie 1:1 stanu zamkniętego (lewy dolny róg – sprawdzenie kolizji z perkami, dymkiem, debugiem)
        im, box = ims[0]
        bx, by = ZOOM[name]
        x = 24 + 3 * (tw_ + 16)
        S.alpha_composite(im.crop((bx, by, bx + zw, by + zh)), (x, y))
        text(S, (x, y + th_ + 6), "ZBLIŻENIE 1:1 (ZAMKNIĘTY)", F16, C("bone-shade"))
        text(S, (24, y + th_ + 30), desc, FB, C("bone"))
    S.convert("RGB").save(os.path.join(out, "arkusz.png"))


def main():
    global BASE
    src, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    BASE = Image.open(os.path.join(src, "with_strip.png")).convert("RGBA")
    shots = []
    for name, fn, desc in PROPS:
        ims = []
        for st in STATES:
            im, box = fn(st)
            im.convert("RGB").save(os.path.join(out, f"{name}_{st}.png"))
            ims.append((im, box))
        shots.append((name, desc, ims))
    sheet(out, shots)
    frames_sheet(out, i1_frames())


BASE = None

if __name__ == "__main__":
    main()
