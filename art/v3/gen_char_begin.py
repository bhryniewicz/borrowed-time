#!/usr/bin/env python3
"""Przycisk startu na wyborze postaci – próbki do wyboru autora (Grafik, 22.12.2026, ROBOCZE) + poświata kamienia.

Pixel art ×2 (Nearest), tylko tokeny palety, światło z lewej-góry, dither Bayera zamiast gradientów. Napisy rysuje gra.
  1 kołatka:        begin_knocker.png (deska, okucie, rogaty łeb), begin_ring.png (pierścień – osobno, rusza się)
  2 szyld:          begin_sign.png (tablica z łańcuchami), begin_sign_bar.png (wysięgnik, stoi)
  3 rygiel:         begin_door.png (wrota), begin_bar.png (sztaba), begin_staple.png (skobel)
  4 identyfikator:  begin_badge.png (plakietka z klipsem, okienko na glif postaci) – z poprzedniej tury, do porównania
Każda część (poza wysięgnikiem) ma stan *_hover i *_off.
Poświata wybranego kamienia: stone_halo.png – ten sam przepis co aureola towaru w sklepie (gen_shop_slot_halo.py).
Używane też przez gen_summary_art.py (Px, paper, noise, rivet, RED).
Użycie: python3 art/v3/gen_char_begin.py
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(REPO, "assets/ui/char_select")
T = {t["name"]: t["value"] for t in json.load(open(os.path.join(REPO, "assets/palette/tokens.json")))["color"]["tokens"]}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
S = 2


def rgb(name):
    v = T[name]
    return tuple(int(v[i:i + 2], 16) for i in (1, 3, 5))


def noise(w, h, sig, seed):
    n = ndimage.gaussian_filter(np.random.default_rng(seed).random((h, w)), sig, mode="wrap")
    return (n - n.min()) / (n.max() - n.min())


class Px:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def rect(self, x, y, w, h, c):
        self.a[max(0, y):y + h, max(0, x):x + w] = (*rgb(c), 255)

    def frame(self, x, y, w, h, c):
        for r in ((x, y, w, 1), (x, y + h - 1, w, 1), (x, y, 1, h), (x + w - 1, y, 1, h)):
            self.rect(*r, c)

    def mask(self, m, c):
        self.a[m] = (*rgb(c), 255)

    def shade(self, m, val, ramp):
        """val 0..1 → odcień z rampy, między odcieniami dither Bayera."""
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        k = np.clip(val, 0, 0.9999) * (len(ramp) - 1)
        i = np.floor(k).astype(int) + ((k % 1.0) > BAYER[yy % 4, xx % 4] * 0.7 + 0.15)
        for n, c in enumerate(ramp):
            self.mask(m & (i == n), c)

    def box(self, x, y, w, h):
        m = np.zeros((self.h, self.w), bool)
        m[y:y + h, x:x + w] = True
        return m

    def clear(self, m):
        self.a[m] = 0

    def save(self, name):
        im = Image.fromarray(self.a, "RGBA").resize((self.w * S, self.h * S), Image.NEAREST)
        im.save(os.path.join(OUT, name))
        print(name, im.size)


PAPER = {False: ["flesh", "bone-shade", "bone-shade", "bone-shade", "bone"], True: ["iron-shadow", "panel", "ash-light", "ash-light"]}
RED = {False: ["scab", "blood", "blood"], True: ["void-2", "panel"]}


def paper(p, m, seed, off):
    p.shade(m, 0.25 + 0.75 * noise(p.w, p.h, 5, seed), PAPER[off])


def rivet(p, x, y):
    p.rect(x, y, 3, 3, "void-deep")
    p.rect(x, y, 2, 2, "flesh-dark")
    p.rect(x, y, 1, 1, "bone-shade")


def badge(state):
    off = state == "off"
    w, h, y0 = 214, 94, 20
    p = Px(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    m = p.box(0, y0, w, h - y0)
    for cx, cy in ((0, y0), (w - 1, y0), (0, h - 1), (w - 1, h - 1)):  # ścięte rogi oprawy
        m &= np.abs(xx - cx) + np.abs(yy - cy) >= 4
    p.mask(m, "panel")
    e1 = m & ~ndimage.binary_erosion(m, border_value=0)
    in1 = ndimage.binary_erosion(m, border_value=0)
    lit = in1 & ~ndimage.binary_erosion(in1, border_value=0)
    p.mask(lit, "iron-shadow")
    p.mask(lit & ((yy < y0 + 2) | (xx < 2)), {"on": "flesh-dark", "hover": "bone-shade", "off": "ash-light"}[state])
    # otwór pod klips
    p.rect(w // 2 - 17, y0 + 4, 34, 6, "void")
    p.rect(w // 2 - 16, y0 + 5, 32, 4, "void-deep")
    p.rect(w // 2 - 16, y0 + 10, 32, 1, "ash-light")
    # wkładka
    ix, iy, iw, ih = 5, y0 + 13, w - 10, h - y0 - 18
    pm = p.box(ix, iy, iw, ih)
    paper(p, pm, 31, off)
    p.frame(ix, iy, iw, ih, "void")
    band = p.box(ix + 1, iy + 1, iw - 2, 11)
    p.shade(band, 0.3 + 0.65 * noise(w, h, 2, 6), ["blood", "blood", "alarm"] if state == "hover" else RED[off])
    p.rect(ix + 1, iy + 12, iw - 2, 1, "void")
    # okienko „zdjęcia” na glif postaci
    p.rect(ix + 5, iy + 16, 44, 36, "void")
    p.shade(p.box(ix + 6, iy + 17, 42, 34), 0.15 + 0.6 * noise(w, h, 4, 3), ["void-deep", "void-2", "panel"])
    # kod kreskowy
    rng = np.random.default_rng(66)
    x = ix + 58
    dark = "void-2" if off else "void-deep"
    while x < ix + iw - 10:
        b = int(rng.integers(1, 4))
        p.rect(x, iy + ih - 13, b, 8, dark)
        x += b + int(rng.integers(1, 4))
    p.mask(e1, "void")
    # klips: taśma + metalowe szczęki
    cx = w // 2
    p.rect(cx - 9, 13, 18, 16, "void")
    p.rect(cx - 8, 14, 16, 14, "ash-light" if off else "flesh-dark")
    p.rect(cx - 8, 14, 3, 14, "ash-light" if off else "flesh")
    p.rect(cx + 5, 14, 3, 14, "iron-shadow")
    p.rect(cx - 13, 0, 26, 15, "void")
    p.rect(cx - 12, 1, 24, 13, "ash-light")
    p.rect(cx - 12, 1, 24, 2, "flesh" if not off else "ash-light")
    p.rect(cx - 12, 1, 2, 12, "flesh-dark")
    p.rect(cx - 12, 11, 24, 3, "panel")
    p.rect(cx + 9, 2, 3, 12, "iron-shadow")
    for i in range(5):
        p.rect(cx - 8 + i * 4, 5, 1, 5, "void-2")
    p.save("begin_badge%s.png" % ("" if state == "on" else "_" + state))


# --- warianty średniowieczne (22.12.2026): relief = mapa wysokości, światło z lewej-góry, rampa z ditherem ---

IRON = {"on": ["iron-shadow", "void-2", "panel", "panel", "ash-light", "flesh-dark"],
        "hover": ["void-2", "panel", "panel", "ash-light", "flesh-dark", "bone-shade"],
        "off": ["void-deep", "iron-shadow", "iron-shadow", "void-2", "panel", "panel"]}
BRASS = {"on": ["scab-deep", "scab-dark", "flesh-dark", "flesh-dark", "flesh", "bone-shade"],
         "hover": ["scab-deep", "flesh-dark", "flesh-dark", "flesh", "bone-shade", "bone"],
         "off": ["void-deep", "iron-shadow", "void-2", "panel", "panel", "ash-light"]}
WOOD = {"on": ["void-deep", "scab-deep", "scab-deep", "scab-dark", "scab-dark"],
        "hover": ["iron-shadow", "scab-deep", "scab-dark", "scab-dark", "scab-dark"],
        "off": ["void-deep", "iron-shadow", "iron-shadow", "void-2", "void-2"]}
K = 8  # nadpróbkowanie kształtów


def poly(p, *shapes):
    """Maska z wielokątów / elips ("e", x0, y0, x1, y1) w px grafiki, próbkowana z K×."""
    im = Image.new("L", (p.w * K, p.h * K), 0)
    d = ImageDraw.Draw(im)
    for s in shapes:
        if s[0] == "e":
            d.ellipse([v * K for v in s[1:]], fill=255)
        else:
            d.polygon([(x * K, y * K) for x, y in s], fill=255)
    return np.asarray(im.resize((p.w, p.h), Image.BOX)) > 127


def dome(m, r, h):
    """Wypukłość: od brzegu maski łuk o promieniu `r` do wysokości `h`."""
    d = np.clip(ndimage.distance_transform_edt(m) / r, 0, 1)
    return h * np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)) * m


def relief(p, m, hgt, ramp, base=0.42, k=0.3, rough=0.25, seed=1, outline="void-deep"):
    """Cieniowanie wysokości na masce `m` + obrys 1 px do środka."""
    hgt = hgt + rough * noise(p.w, p.h, 1.2, seed) + rough * 2 * noise(p.w, p.h, 4, seed + 1)
    gy, gx = np.gradient(ndimage.gaussian_filter(hgt, 0.5))
    p.shade(m, base + k * (gx + gy), ramp)
    if outline:
        p.mask(m & ~ndimage.binary_erosion(m, border_value=0), outline)


def stud(p, cx, cy, r, ramp, seed=1):
    m = poly(p, ("e", cx - r, cy - r, cx + r, cy + r))
    p.mask(ndimage.binary_dilation(m), "void-deep")
    relief(p, m, dome(m, r, r * 0.9), ramp, 0.5, 0.32, 0.05, seed, None)


def planks(p, x0, y0, x1, y1, n, st, seed, vertical=False):
    """Deski z słojami, szpary `void-deep`."""
    m = p.box(x0, y0, x1 - x0, y1 - y0)
    g = np.random.default_rng(seed).random((p.h, p.w))
    g = ndimage.gaussian_filter(g, (6, 0.7) if vertical else (0.7, 9), mode="wrap")
    g = (g - g.min()) / (g.max() - g.min())
    step = ((x1 - x0) if vertical else (y1 - y0)) / n
    axis = (np.mgrid[0:p.h, 0:p.w][1] - x0) if vertical else (np.mgrid[0:p.h, 0:p.w][0] - y0)
    tone = np.random.default_rng(seed + 1).random(n)[np.clip((axis / step).astype(int), 0, n - 1)]
    f = (axis % step) / step
    p.shade(m, 0.08 + 0.55 * g + 0.25 * tone + np.where(f < 0.12, 0.18, 0) - np.where(f > 0.86, 0.25, 0), WOOD[st])
    p.mask(m & (axis % step < 1) & (axis > 1), "void-deep")
    p.mask(m & ~ndimage.binary_erosion(m, border_value=0), "ink")
    return m


def ring_m(p, cx, cy, r, w):
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    d = np.hypot(xx + 0.5 - cx, yy + 0.5 - cy)
    return np.abs(d - r) <= w / 2


def knocker(st):
    """Kołatka: rogaty łeb z kutego żelaza na dębowej desce, w paszczy pierścień; okucie zakończone lilią = pole napisu."""
    w, h = 226, 104
    p = Px(w, h)
    planks(p, 0, 14, w, h - 8, 3, st, 41)
    # okucie (zawias pasowy) z grotem lilii
    m = poly(p, [(40, 38), (176, 38), (186, 30), (190, 37), (197, 37), (208, 43), (218, 55), (208, 67), (197, 73),
                 (190, 73), (186, 80), (176, 72), (40, 72)])
    p.mask(np.roll(m, (3, 2), (0, 1)) & (p.a[..., 3] > 0), "void-deep")
    relief(p, m, dome(m, 3, 1.6), IRON[st], 0.44, 0.34, 0.5, 5)
    inner = ndimage.binary_erosion(m, iterations=4, border_value=0)
    p.mask(inner & ~ndimage.binary_erosion(inner, border_value=0) & ~p.box(0, 0, 84, h), IRON[st][1])
    for x, y in ((203, 55), (90, 43), (90, 67)):
        stud(p, x, y, 2.6, BRASS[st])
    # talerz pod łbem
    cx, cy = 46, 50
    disc = poly(p, ("e", cx - 40, cy - 40, cx + 40, cy + 40))
    scallop = [("e", cx + 38 * math.cos(a) - 6, cy + 38 * math.sin(a) - 6, cx + 38 * math.cos(a) + 6, cy + 38 * math.sin(a) + 6)
               for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    plate = disc | poly(p, *scallop)
    p.mask(np.roll(plate, (3, 2), (0, 1)) & (p.a[..., 3] > 0), "void-deep")
    relief(p, plate, dome(plate, 4, 2.0), IRON[st], 0.36, 0.34, 0.5, 9)
    for a in np.linspace(0, 2 * math.pi, 12, endpoint=False):
        stud(p, cx + 38 * math.cos(a), cy + 38 * math.sin(a), 2.0, BRASS[st])
    # łeb: rogi, czoło, uszy, policzki, żuchwa
    def sym(pts):
        return [pts, [(2 * cx - x, y) for x, y in pts]]
    horns = poly(p, *sym([(cx - 9, 30), (cx - 17, 27), (cx - 26, 18), (cx - 28, 4), (cx - 21, 14), (cx - 12, 20), (cx - 4, 23)]))
    relief(p, horns, dome(horns, 4, 4.0), BRASS[st], 0.46, 0.26, 0.4, 12)
    ears = poly(p, *sym([(cx - 16, 38), (cx - 33, 33), (cx - 29, 43), (cx - 17, 49)]))
    relief(p, ears, dome(ears, 4, 3.0), IRON[st], 0.5, 0.3, 0.3, 13)
    face = poly(p, [(cx - 11, 23), (cx + 11, 23), (cx + 20, 33), (cx + 21, 46), (cx + 17, 60), (cx + 9, 71), (cx, 76),
                    (cx - 9, 71), (cx - 17, 60), (cx - 21, 46), (cx - 20, 33)])
    hgt = dome(face, 13, 9.0)
    brow = poly(p, *sym([(cx - 2, 40), (cx - 8, 33), (cx - 19, 32), (cx - 20, 37), (cx - 9, 39), (cx - 3, 45)]))
    hgt += dome(brow, 3, 3.2)
    nose = poly(p, [(cx - 3, 40), (cx + 3, 40), (cx + 6, 52), (cx + 3, 55), (cx - 3, 55), (cx - 6, 52)])
    hgt += dome(nose, 3, 3.6)
    cheek = poly(p, *[("e", cx + s * 12 - 6, 46, cx + s * 12 + 6, 58) for s in (-1, 1)])
    hgt += dome(cheek, 5, 2.4)
    p.mask(ndimage.binary_dilation(face) & ~face, "void-deep")
    relief(p, face, hgt, IRON[st], 0.52, 0.2, 0.3, 14)
    eyes = poly(p, *sym([(cx - 4, 45), (cx - 9, 41), (cx - 16, 40), (cx - 14, 45), (cx - 8, 47)]))
    p.mask(eyes, "void-deep")
    glow = {"on": "blood", "hover": "alarm", "off": "panel"}[st]
    for s in (-1, 1):
        x = cx - 11 if s < 0 else cx + 9
        p.rect(x, 42, 2, 3, glow)
        if st == "hover":
            p.rect(x - 1, 43, 4, 1, glow)
    for s in (-4, 2):
        p.rect(cx + s, 53, 2, 2, "void-deep")
    mouth = poly(p, [(cx - 13, 58), (cx - 6, 59), (cx, 57), (cx + 6, 59), (cx + 13, 58), (cx + 9, 67), (cx, 70), (cx - 9, 67)])
    p.mask(mouth, "void-deep")
    fang = "ash-light" if st == "off" else "bone-shade"
    for x, l in ((-11, 6), (-6, 3), (4, 3), (9, 6)):
        for i in range(l):
            p.rect(cx + x + (i + 1) // 3, 59 + i, max(1, 3 - (i + 1) // 2), 1, fang)
    p.save("begin_knocker%s.png" % ("" if st == "on" else "_" + st))
    # pierścień osobno (rusza się): zaczepiony w paszczy
    q = Px(60, 52)
    rm = ring_m(q, 30, 24, 19, 6.5)
    q.mask(np.roll(rm, (2, 2), (0, 1)), "void-deep")
    relief(q, rm, dome(rm, 3.2, 3.4), BRASS[st], 0.46, 0.3, 0.2, 15)
    bead = poly(q, ("e", 24, 37, 36, 48))
    q.mask(ndimage.binary_dilation(bead), "void-deep")
    relief(q, bead, dome(bead, 5, 4.5), BRASS[st], 0.5, 0.28, 0.1, 16)
    yy, xx = np.mgrid[0:52, 0:60]
    q.clear((yy < 9) & (np.abs(xx - 30) < 9))  # górą wchodzi w paszczę
    q.save("begin_ring%s.png" % ("" if st == "on" else "_" + st))


def link(p, cx, y, side, st):
    if side:  # ogniwo bokiem
        p.rect(cx - 1, y, 3, 9, "void-deep")
        p.rect(cx, y + 1, 1, 7, IRON[st][5])
        return
    m = poly(p, ("e", cx - 3.5, y, cx + 4.5, y + 11)) & ~poly(p, ("e", cx - 1, y + 3, cx + 2, y + 8))
    p.mask(ndimage.binary_dilation(m) & ~poly(p, ("e", cx - 1, y + 3, cx + 2, y + 8)), "void-deep")
    relief(p, m, dome(m, 2, 1.5), IRON[st], 0.6, 0.4, 0.1, 3, None)


def sign(st):
    """Szyld: kuta tablica na dwóch łańcuchach; klepsydra w tarczce u góry."""
    w, h = 226, 106
    p = Px(w, h)
    for cx in (40, 185):
        for i in range(5):
            link(p, cx, i * 8 - 2, i % 2 == 1, st)
    # tablica: wklęsłe rogi, dolny grot
    x0, y0, x1, y1, c = 4, 38, w - 5, 94, 9
    m = poly(p, [(x0, y0), (x1, y0), (x1, y1), (128, y1), (113, 103), (98, y1), (x0, y1)],)
    m &= ~poly(p, *[("e", x - c, y - c, x + c, y + c) for x in (x0, x1) for y in (y0, y1)])
    crest = poly(p, [(89, 40), (94, 34), (94, 23), (103, 24), (113, 19), (123, 24), (132, 23), (132, 34), (137, 40)])
    m |= crest
    p.mask(m, "void-deep")
    relief(p, m, dome(m, 4, 2.6), IRON[st], 0.46, 0.34, 0.3, 21)
    inn = ndimage.binary_erosion(m & ~p.box(0, 0, w, 40), iterations=6, border_value=0)
    relief(p, inn, -dome(inn, 2, 1.4), IRON[st], 0.3, 0.3, 0.7, 23)  # zagłębione pole
    red = inn & ~ndimage.binary_erosion(inn, border_value=0)
    p.mask(red, {"on": "scab", "hover": "blood", "off": "void-2"}[st])
    for x in (15, w - 17):
        for y in (54, 78):
            stud(p, x - (5 if x < 99 else -6), y, 2.2, BRASS[st])
    # ucha na łańcuch
    for cx in (40, 185):
        stud(p, cx + 0.5, 41, 3.4, BRASS[st])
    # klepsydra w tarczce
    cx, cy = 113, 33
    g = poly(p, [(cx - 6, cy - 7), (cx + 6, cy - 7), (cx + 1, cy), (cx + 6, cy + 7), (cx - 6, cy + 7), (cx - 1, cy)])
    p.mask(ndimage.binary_dilation(g, iterations=1), "void-deep")
    p.mask(g, BRASS[st][4])
    p.rect(cx - 4, cy - 4, 8, 2, "void-deep")
    p.rect(cx - 3, cy + 3, 6, 3, {"on": "blood", "hover": "alarm", "off": "panel"}[st])
    for y in (cy - 9, cy + 7):
        p.rect(cx - 8, y, 16, 3, "void-deep")
        p.rect(cx - 7, y, 14, 2, BRASS[st][4])
        p.rect(cx - 7, y + 1, 14, 1, BRASS[st][2])
    p.save("begin_sign%s.png" % ("" if st == "on" else "_" + st))


def sign_bar():
    """Kuty wysięgnik nad szyldem (stoi w miejscu)."""
    w, h = 226, 20
    p = Px(w, h)
    m = p.box(8, 6, w - 16, 7)
    m |= poly(p, [(0, 9.5), (9, 3), (9, 16)], [(w, 9.5), (w - 9, 3), (w - 9, 16)])
    p.mask(np.roll(m, (2, 2), (0, 1)), "ink")
    relief(p, m, dome(m, 3.5, 3.0), IRON["on"], 0.44, 0.3, 0.3, 31)
    for cx in (40, 185):
        b = p.box(cx - 5, 3, 11, 13)
        relief(p, b, dome(b, 3, 2.6), BRASS["on"], 0.44, 0.3, 0.2, 33)
    p.save("begin_sign_bar.png")


def bolt(st):
    """Rygiel wrót: `door` – deski, okucie i gniazdo, `bar` – sztaba z uchwytem (jedzie w prawo), `staple` – skoble."""
    w, h = 226, 84
    suf = "" if st == "on" else "_" + st
    p = Px(w, h)
    planks(p, 0, 0, w, h - 4, 7, st, 51, True)
    for x0, x1 in ((0, 30), (196, w)):  # pionowe okucia po bokach
        m = p.box(x0, 0, x1 - x0, h - 4)
        relief(p, m, dome(m, 3, 1.8), IRON[st], 0.36, 0.3, 0.6, 53)
        for y in (9, h - 15):
            stud(p, (x0 + x1) / 2, y, 3.2, IRON[st])
    slot = p.box(2, 21, 222, 38)  # koryto sztaby – pod nią ciemność i żar
    p.mask(slot, "void-deep")
    p.shade(p.box(3, 30, 60, 20), np.clip(1 - np.mgrid[0:h, 0:w][1] / 60.0, 0, 1) * 0.9,
            ["void-deep", "scab-deep", "scab-dark", "scab", "blood"] if st != "off" else ["void-deep", "iron-shadow"])
    p.save("begin_door%s.png" % suf)
    q = Px(214, 34)
    m = poly(q, [(5, 1), (209, 1), (213, 5), (213, 29), (209, 33), (5, 33), (1, 29), (1, 5)])
    relief(q, m, dome(m, 5, 4.0), IRON[st], 0.48, 0.3, 0.35, 55)
    q.rect(4, 5, 206, 1, IRON[st][4])
    q.rect(4, 28, 206, 1, IRON[st][1])
    stud(q, 197, 17, 8, BRASS[st])  # gałka do przesuwania
    q.save("begin_bar%s.png" % suf)
    s = Px(18, 46)
    m = poly(s, [(3, 0), (15, 0), (17, 3), (17, 42), (15, 45), (3, 45), (1, 42), (1, 3)])
    relief(s, m, dome(m, 6, 5.0), BRASS[st], 0.42, 0.28, 0.3, 57)
    for y in (6, 39):
        stud(s, 9, y, 2.4, IRON[st])
    s.save("begin_staple%s.png" % suf)


def halo():
    """Kamień 108×136 (ścięte rogi 14) + PAD; parametry jak aureola slotu sklepu."""
    pad, w, h, cut = 44, 108, 136, 14
    im = Image.new("L", (w + 2 * pad, h + 2 * pad), 0)
    a, b = pad, pad
    e, f = pad + w - 1, pad + h - 1
    ImageDraw.Draw(im).polygon([(a + cut, b), (e - cut, b), (e, b + cut), (e, f - cut), (e - cut, f), (a + cut, f),
                                (a, f - cut), (a, b + cut)], fill=255)
    m = np.asarray(im) > 127
    d = ndimage.distance_transform_edt(~m)
    g = ndimage.gaussian_filter(np.clip(.18 * np.exp(-d / 4.5) + .5 * np.exp(-d / 17.0), 0, 1), 2.5)
    fade = np.clip((pad - d) / 14.0, 0, 1)  # do zera przed krawędzią pliku
    g = np.where(m, 1.0, g * fade)
    k = np.clip(d / 20.0, 0, 1)[:, :, None]
    out = np.zeros(m.shape + (4,), np.uint8)
    near, far = np.array(rgb("flesh-dark"), float), np.array(rgb("ash-light"), float)
    out[:, :, :3] = (near * (1 - k) + far * k).astype(np.uint8)
    out[:, :, 3] = np.clip(g * 255, 0, 255).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(os.path.join(OUT, "stone_halo.png"))
    print("stone_halo.png", out.shape[1], out.shape[0])


if __name__ == "__main__":
    for state in ("on", "hover", "off"):
        badge(state)
        knocker(state)
        sign(state)
        bolt(state)
    sign_bar()
    halo()
