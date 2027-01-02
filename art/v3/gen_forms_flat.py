#!/usr/bin/env python3
"""Papier WSZYSTKICH druków gry w wersji „C: pośrednia” (decyzja autora 02.01.2027): płaski matowy papier w dwóch tonach,
cienki ciemny kontur, góra i boki proste, dół odcięty w duże, proste zęby. Nadruk (pasek, linie, pola pieczątki) bez zmian.

Źródło = poprzednie pliki z rwanymi brzegami: art/v3/archiwum_druki_rwane/assets/… (rysowały je gen_*.py przez
`gen_level_orders.torn_ends`). Z nich zdejmowany jest sam nadruk, a papier i krawędź powstają od nowa. Rozmiary, okna na
zdjęcia i marginesy 9-patch te same. Po ponownym przebiegu starego generatora: jego wynik skopiować do archiwum i
uruchomić ten plik.
Użycie: python3 art/v3/gen_forms_flat.py [--out <katalog zamiast repo>] [część nazwy …]
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art/v3/archiwum_druki_rwane"
SS = 4
LIGHT = np.array([228, 214, 206.])
TONE = np.array([208, 193, 187.])
RIM = np.array([244, 234, 226.])
LOW = np.array([178, 160, 157.])
INK = np.array([20, 18, 24.])
NAVY, FIRE = (39, 82, 144), (134, 34, 36)
E, OUTLINE = 3, 2.0
UI, ROJ = "assets/ui/", "assets/sprites/v3/roj/"
# plik → opcje: big – głębokość zębów (1 = do 22 px), slim – drugi ton tylko wąskim paskiem przy prawym brzegu (papier
# skracany w grze albo 9-patch), window – okno na zdjęcie, tail – ile px u dołu czyścić z resztek nadruku
FORMS = {
    UI + "form/form_worker_card.png": {"cut": True, "slim": True},
    UI + "form/form_report.png": {}, UI + "form/form_report_fail.png": {},
    UI + "form/form_level_1.png": {}, UI + "form/form_level_2.png": {}, UI + "form/form_level_3.png": {},
    UI + "form/form_level_tag.png": {"big": .5}, UI + "form/form_abandon.png": {}, UI + "form/form_credit_warning.png": {},
    UI + "form/choice_sheet_1.png": {"window": (28, 72, 414, 386)}, UI + "form/choice_sheet_2.png": {"window": (28, 72, 414, 386)},
    UI + "form/choice_sheet_3.png": {"window": (28, 72, 414, 386)},
    **{UI + f"machines/build/permit_{k}.png": {"window": (24, 52, 278, 212), "big": .8} for k in (1, 2, 3, 4)},
    **{UI + f"form/machine_sheet_{f}.png": {"photo": (34, 76, 218, 258)} for f in ("verdict", "trial", "penance")},
    UI + "form/controller_form.png": {"window": (34, 76, 292, 342)},
    UI + "form/form_tutorial.png": {"slim": True, "big": .7}, UI + "form/form_tutorial_slim.png": {"slim": True, "big": .7},
    UI + "shop/shop_note_wide.png": {"big": .75}, UI + "shop/shop_note_tall.png": {"big": .75},
    UI + "share_track/share_board.png": {}, UI + "share_track/share_card.png": {"big": .8},
    UI + "share_track/share_quote.png": {"big": .6}, UI + "share_track/share_grid.png": {"kind": "grid"},
    **{UI + f"share_track/share_slip_{k}.png": {"big": .5} for k in (1, 2, 3)},
    UI + "journal/sheet_1.png": {}, UI + "journal/sheet_2.png": {},
    **{UI + f"journal/card_{k}.png": {"big": .5} for k in (1, 2, 3)},
    **{UI + f"menu/btn/slip_{k}.png": {"kind": "ticket", "dots": (54, 70)} for k in (1, 2, 3, 4, "large")},
    "assets/sprites/v3/boss_splash/boss_splash_note.png": {"kind": "ticket", "dots": (58, 66)},
    ROJ + "deal_heaven_paper.png": {"firm": "heaven"}, ROJ + "deal_hell_paper.png": {"firm": "hell"},
}


def teeth(rng, w, n, lo, hi):
    xs = np.linspace(0, w, 2 * n + 1)
    xs[1:-1] += rng.uniform(-.3, .3, 2 * n - 1) * w / (2 * n)
    return [(x, rng.uniform(lo, lo + 2) if i % 2 == 0 else rng.uniform(lo + (hi - lo) * .45, hi)) for i, x in enumerate(xs)]


def teeth_cut(rng):
    """Dół `form_worker_card`: gra skleja prawy brzeg papieru 340 i 560 px z brzegiem pliku 600 px (EncounterBits._shorten),
    więc na odcinkach 290–320, 510–540 i 550–580 ząb jest ten sam – inaczej zostaje podwójny kontur."""
    r = rng.uniform
    left = [(0, 4), (26, 15), (58, 4), (92, 13), (124, 4.5), (150, 18), (176, 4), (214, 12), (246, 4), (272, 17)]
    mid = [(345, 4), (376, 15), (408, 4.5), (440, 19), (470, 4)]
    same = [(0, 13), (15, 4), (30, 13)]
    at = lambda x0: [(x0 + x, d) for x, d in same]
    return left + at(290) + mid + [(494, 9)] + at(510) + [(545, 18)] + at(550) + [(590, 17), (600, 4)]


def mask(w, h, poly):
    im = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(im).polygon([(x * SS, y * SS) for x, y in poly], fill=255)
    return np.array(im)


def down(a, w, h):
    return cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)


def dist(m):
    return cv2.distanceTransform(m, cv2.DIST_L2, 5) / SS


def shift(m, d):
    return cv2.warpAffine(m, np.float32([[1, 0, d], [0, 1, d]]), (m.shape[1], m.shape[0]))


def outline(w, h, rng, o):
    if o.get("kind") == "ticket":  # bilet: prosty, perforacja tylko przy prawym brzegu
        right = []
        for k, y in enumerate(np.arange(E + 3, h - E - 3, 5.0)):
            right.append((w - E - (4.5 if k % 2 else 0), y))
        return [(E, E), (w - E, E)] + right + [(w - E, h - E), (E, h - E)]
    n = max(4 if w < 260 else 6, min(20, round(w / 62) if w <= 620 else round(w / 78)))
    big = o.get("big", 1.0)
    low = teeth_cut(rng) if o.get("cut") else teeth(rng, w - 2 * E, n, E, E + 19 * big)
    low = [(min(max(x + (0 if o.get("cut") else E), E), w - E), d) for x, d in low]
    if o.get("firm") == "hell":  # nadpalony prawy dolny róg
        low = [(x, d) for x, d in low if x < w - 48] + [(w - 40, 5), (w - 36, 15), (w - 27, 20), (w - 21, 31), (w - 9, 35), (w - E, 42)]
    return [(E, E), (w - E, E)] + [(x, h - d) for x, d in reversed(low)]


def paper(w, h, rng, o):
    """→ kolor, alfa, gdzie wolno kłaść nadruk"""
    light, tone = LIGHT, LIGHT * .4 + TONE * .6
    if o.get("firm") == "heaven":
        light, tone = light * (.965, .99, 1.01), tone * (.955, .985, 1.01)
    m = mask(w, h, outline(w, h, rng, o))
    col = np.empty((h * SS, w * SS, 3), np.float32)
    col[:] = light
    yy, xx = np.mgrid[0:h * SS, 0:w * SS].astype(np.float32) / SS
    u = min(w, 620)  # bardzo szerokie druki: plamy drugiego tonu nie rosną dalej
    g = cv2.resize(rng.random((6, max(6, round(w / u * 6)))).astype(np.float32), (w * SS, h * SS), interpolation=cv2.INTER_CUBIC)
    if o.get("slim"):
        dark = (w - xx < 13 + 7 * (g - .5)) | (xx < 9 * (g - .35))
    elif o.get("kind") == "ticket":
        dark = h - yy < h * (.20 + .5 * (g - .5))
    else:
        u = min(u, h * 1.6)
        edge = np.minimum(w - xx, (h - yy) * .9)
        dark = edge < u * (.03 + .20 * np.clip((xx / w + yy / h) / 2 - .35, 0, 1) + .16 * (g - .35))
        dark |= np.minimum(xx, yy) < u * .10 * (g - .45)
    col[dark] = tone
    d = dist(m)
    win = o.get("window") or o.get("photo")
    if win:
        x0, y0, x1, y1 = win
        ww, hh = x1 - x0, y1 - y0
        low = teeth(rng, ww, 6 if ww > 200 else 4, 4, 14 if ww > 200 else 10)
        hole = mask(w, h, [(x0 + 4, y0 + 4), (x1 - 4, y0 + 4)]
                    + [(min(max(x0 + x, x0 + 4), x1 - 4), y1 - t) for x, t in reversed(low)])
        d = np.minimum(d, dist(255 - hole))
        m = np.where(hole > 0, 0, m).astype(np.uint8)
    col[(shift(m, -3 * SS) == 0) & (d < OUTLINE + 4)] = LOW * .5 + TONE * .5
    col[(shift(m, int(3 * SS * .7)) == 0) & (d < OUTLINE + 3)] = RIM
    if o.get("firm") == "hell":
        rim = np.hypot(np.maximum(w - 42 - xx, 0), np.maximum(h - 44 - yy, 0)) < 9
        col[rim & (d < 9)] = (92, 52, 46)
        col[rim & (d < 5)] = (46, 28, 30)
        col[rim & (d < 3.2) & (d >= 2)] = (196, 62, 34)
    col[d < OUTLINE] = INK
    a = down(m.astype(np.float32) / 255, w, h)
    c = down(col * (m > 0)[..., None], w, h) / np.maximum(a, 1e-3)[..., None]
    return np.clip(c, 0, 255), a, down((d > 3.5).astype(np.float32), w, h)


def ink_of(src, o):
    """Sam nadruk ze starego pliku → (kolor, krycie)"""
    p = np.asarray(src.convert("RGBA")).astype(np.float32)
    on = p[..., 3] > 200
    w, h = src.size
    if o.get("firm") == "heaven":
        m = np.clip((p[..., 2] - p[..., 0] - 4) / 34, 0, 1)
        m[:, :26] *= (np.arange(h) < 40)[:, None]
        # pasek nagłówka 12 px → 24 px (y 14–37), żeby objął napis gry (side_deal_bits.gd BANDS: y 16–36)
        bp, bm = p[20:32].copy(), m[20:32].copy()
        m[:40] = 0
        p[14:38] = cv2.resize(bp, (w, 24), interpolation=cv2.INTER_LINEAR)
        m[14:38] = cv2.resize(bm, (w, 24), interpolation=cv2.INTER_LINEAR)
        for x in (12, 15):  # linie marginesu
            p[6:h - 24, x, :3], m[6:h - 24, x] = (132, 116, 150), .6
    else:
        lo = 24 if o.get("firm") == "hell" else 30
        rg = p[..., 0] - p[..., 1]
        m = np.clip((rg - lo) / 22, 0, 1)
    m = m * on
    bar = np.where((m[:h // 3] > .5).mean(1) > .6)[0]
    top = int(bar[0]) if len(bar) and o.get("kind") != "ticket" else 0
    win = o.get("window") or o.get("photo")
    if win:
        m[win[1] - 3:win[3] + 3, win[0] - 4:win[2] + 4] = 0
    m[:, :6] = 0
    m[:, w - 5:] = 0
    if o.get("firm") == "hell":
        m[h - 52:, w - 56:] = 0
        m[110:385, 30:] = 0
        for y in (175, 247, 319):  # blade linie działów
            p[y, 16:404, :3], m[y, 16:404] = (186, 120, 118), .75
    if o.get("kind") == "ticket":
        m[:5] = 0
        m[h - 4:] = 0
        x0, x1 = o["dots"]  # czarne dziurki perforacji odcinka
        m[:h - 18, x0:] = 0  # plamy papieru
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        hole = np.clip(2.4 - np.hypot(xx - 61.5, (yy - 6) % 7 - 3), 0, 1) * (yy > 5) * (yy < 6 + (h - 11) // 7 * 7)
        m = np.maximum(m, hole)
        p[hole > 0, :3] = INK
    elif top and o.get("firm") != "heaven":  # dwie linie marginesu dociągnięte do nowych krawędzi
        left = 27
        mid = m[top + 40:h - 50, :left] if h > 160 else m[top + 34:h - 24, :left]
        src_rows = p[top + 40:h - 50, :left, :3] if h > 160 else p[top + 34:h - 24, :left, :3]
        row = mid.mean(0)
        rc = (src_rows * mid[..., None]).sum(0) / np.maximum(mid.sum(0), 1)[:, None]
        row = np.where(row > .2, row, 0)
        row[max(0, int(np.argmax((m[top + 8] > .5))) - 1):] = 0  # bez początku kresek
        m[:top - 4] = 0
        m[h - 22:] = 0
        for y in [*range(0, top - 4), *range(h - 22, h)]:
            m[y, :left], p[y, :left, :3] = row, rc
    elif o.get("firm") != "heaven":
        m[:5] = 0
        m[h - 16:] = 0
    return p[..., :3], m


def watermark(firm, w, h):
    im = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(im)
    s = lambda *v: [q * SS for q in v]
    if firm == "heaven":  # = three/roj_25_12/deal_heaven/paper.py sign(250)
        k, cx, cy = 250 / 2.2, 210, 150 + 250 * .5
        el = lambda x, y, r, f=255: d.ellipse(s(cx + (x - r) * k, cy - (y + r) * k, cx + (x + r) * k, cy - (y - r) * k), fill=f)
        bx = lambda x, y, a, b, f=255: d.rectangle(s(cx + (x - a) * k, cy - (y + b) * k, cx + (x + a) * k, cy - (y - b) * k), fill=f)
        for q in ((-.50, .38, .27), (-.24, .62, .32), (.16, .72, .36), (.50, .46, .29), (0, .40, .34)):
            el(*q)
        for q in ((0, .25, .55, .13), (0, -.40, .085, .62), (0, .02, .19, .06), (.22, -.90, .19, .08), (.18, -.64, .15, .07)):
            bx(*q)
        el(0, .52, .12, 0)
        bx(0, .36, .05, .12, 0)
    else:
        c = (210, 261)
        d.ellipse(s(166, 184, 254, 272), fill=255)
        d.ellipse(s(180, 170, 240, 258), fill=0)
        d.rectangle(s(166, 160, 254, 226), fill=0)
        for r, t in ((113, 1), (108, 3)):
            d.ellipse(s(c[0] - r, c[1] - r, c[0] + r, c[1] + r), outline=255, width=t * SS)
        d.polygon(s(166, 228, 181, 183, 182, 228), fill=255)
        d.polygon(s(254, 228, 239, 183, 238, 228), fill=255)
        d.rectangle(s(203, 266, 217, 312), fill=255)
        d.ellipse(s(189, 309, 231, 351), fill=255)
        d.ellipse(s(201, 321, 219, 339), fill=0)
    return down(np.asarray(im).astype(np.float32) / 255, w, h)


def grid(w, h):
    """Papier milimetrowy: kafel bez szwu, linie co 4 i 40 px."""
    a = np.empty((h, w, 3), np.float32)
    a[:] = LIGHT
    for step, col, k in ((4, (200, 160, 158), .30), (40, (186, 118, 120), .62)):
        for s in (np.s_[::step], np.s_[:, ::step]):
            a[s] = a[s] * (1 - k) + np.array(col) * k
    return np.dstack([a, np.full((h, w), 255.)])


def inner_photo(src, win):
    """Zdjęcie hali spod okna: stare poszarpane brzegi zamalowane sąsiednim kolorem."""
    x0, y0, x1, y1 = win
    p = np.asarray(src.convert("RGB"))[y0:y1, x0:x1].copy()
    bad = (cv2.GaussianBlur(p.astype(np.float32).mean(-1), (0, 0), 1) > 112).astype(np.uint8)
    edge = np.ones_like(bad)
    edge[26:-26, 26:-26] = 0
    bad = cv2.dilate(bad * edge, np.ones((7, 7), np.uint8))
    return cv2.inpaint(p, bad, 5, cv2.INPAINT_TELEA)


def make(rel, o, out):
    src = Image.open(SRC / rel).convert("RGBA")
    w, h = src.size
    if o.get("kind") == "grid":
        res = grid(w, h)
    else:
        rng = np.random.default_rng(int.from_bytes(Path(rel).stem.encode(), "big") % 99991)
        c, a, room = paper(w, h, rng, o)
        if o.get("firm"):
            k = watermark(o["firm"], w, h)[..., None] * (.10 if o["firm"] == "heaven" else .11)
            c = c * (1 - k) + np.array(NAVY if o["firm"] == "heaven" else FIRE) * k
        ink, m = ink_of(src, o)
        m = (m * room)[..., None]
        c = c * (1 - m) + ink * m
        if o.get("photo"):
            x0, y0, x1, y1 = o["photo"]
            full = np.zeros((h, w, 3), np.float32)
            full[y0:y1, x0:x1] = inner_photo(src, o["photo"])
            box = np.zeros((h, w), np.float32)
            box[y0:y1, x0:x1] = 1
            under = box * (1 - a)
            c = c * (1 - under[..., None]) + full * under[..., None]
            a = np.maximum(a, box)
        res = np.dstack([c, a * 255])
    dst = Path(out) / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    img = Image.fromarray(res.round().clip(0, 255).astype(np.uint8), "RGBA")
    if Image.open(SRC / rel).mode == "RGB":
        img = img.convert("RGB")
    img.save(dst, optimize=True)
    print(rel)


if __name__ == "__main__":
    args = sys.argv[1:]
    dest = ROOT
    if "--out" in args:
        i = args.index("--out")
        dest = Path(args[i + 1])
        del args[i:i + 2]
    for name, opts in FORMS.items():
        if not args or any(a in name for a in args):
            make(name, opts, dest)
