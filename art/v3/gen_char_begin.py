#!/usr/bin/env python3
"""Przycisk startu na wyborze postaci – próbki do wyboru autora (Grafik, 22.12.2026, ROBOCZE) + poświata kamienia.

Pixel art ×2 (Nearest), tylko tokeny palety, światło z lewej-góry, dither Bayera zamiast gradientów. Napisy rysuje gra.
  1 karta zegarowa: begin_card.png (kartonik), begin_clock.png (czytnik ze szczeliną), *_off – zablokowane
  2 identyfikator:  begin_badge.png, begin_badge_off.png (plakietka z klipsem, okienko na glif postaci)
  3 pieczęć lakowa: begin_seal.png, begin_seal_hover.png, begin_seal_off.png (monogram „U” z rogami)
Poświata wybranego kamienia: stone_halo.png – ten sam przepis co aureola towaru w sklepie (gen_shop_slot_halo.py).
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


def card(off):
    w, h = 196, 66
    p = Px(w, h)
    m = p.box(0, 0, w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    m &= (w - 1 - xx) + yy >= 11  # ścięty róg karty perforowanej
    m &= ~((xx + yy == 0) | (w - 1 - xx + h - 1 - yy == 0) | (xx + h - 1 - yy == 0))
    paper(p, m, 11, off)
    edge = m & ~ndimage.binary_erosion(m, border_value=0)
    band = p.box(5, 4, w - 21, 12) & m
    p.shade(band, 0.35 + 0.6 * noise(w, h, 2, 5), RED[off])
    line = "ash-light" if off else "flesh"
    dark = "iron-shadow" if off else "void-deep"
    p.rect(5, 18, w - 10, 1, line)
    # kratki odbić: dwa rzędy, część przebita
    punched = {0, 1, 2, 4, 5, 7}
    for i in range(14):
        x = 8 + i * 13
        p.frame(x, 46, 10, 7, line)
        if i in punched:
            p.rect(x + 2, 48, 6, 3, dark)
            p.rect(x + 2, 51, 6, 1, "panel" if off else "bone")
    p.mask(edge, "void")
    # światło: górna krawędź
    top = m & ~edge & np.roll(edge, 1, 0) & (yy < 14)
    p.mask(top, "ash-light" if off else "bone")
    p.save("begin_card%s.png" % ("_off" if off else ""))


def rivet(p, x, y):
    p.rect(x, y, 3, 3, "void-deep")
    p.rect(x, y, 2, 2, "flesh-dark")
    p.rect(x, y, 1, 1, "bone-shade")


def lamp(p, x, y, state):
    yy, xx = np.mgrid[0:p.h, 0:p.w]
    d = np.hypot(xx - x, yy - y)
    p.mask(d <= 7.2, "void-deep")
    p.mask((d <= 6.2), "ash-light")
    p.mask((d <= 6.2) & (xx + yy > x + y + 1), "iron-shadow")
    p.mask(d <= 4.6, "void-deep")
    c = {"off": ("scab-dark", "scab-deep", "scab"), "on": ("blood", "scab", "alarm"), "hover": ("alarm", "blood", "bone")}[state]
    p.mask(d <= 3.8, c[0])
    p.mask((d <= 3.8) & (xx + yy > x + y + 2), c[1])
    p.rect(x - 2, y - 2, 2, 1, c[2])


def clock(state):
    w, h = 220, 34
    p = Px(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    m = p.box(0, 0, w, h)
    n = noise(w, h, 3, 21)
    p.shade(m, 0.2 + 0.5 * n + 0.35 * (1 - yy / h), ["wall-seam", "panel", "panel", "ash-light"])
    rust = noise(w, h, 2.2, 8)
    p.shade(m & (rust > 0.7) & ((yy > h - 9) | (xx < 12) | (xx > w - 14)), (rust - 0.7) * 3, ["scab-deep", "scab-dark", "scab"])
    p.rect(1, 6, w - 2, 1, "ash-light")
    p.rect(1, 7, w - 2, 1, "flesh-dark" if state == "hover" else "ash-light")
    p.rect(1, h - 3, w - 2, 2, "iron-shadow")
    # warga szczeliny – karta wchodzi za nią
    p.rect(0, 0, w, 6, "void-2")
    p.rect(6, 0, w - 12, 3, "void-deep")
    p.rect(1, 4, w - 2, 1, "panel")
    p.frame(0, 0, w, h, "void")
    p.rect(6, 0, w - 12, 1, "void-deep")
    for x in (5, w - 8):
        rivet(p, x, 11)
        rivet(p, x, h - 9)
    lamp(p, w - 24, 20, state)
    p.save("begin_clock%s.png" % ("" if state == "on" else "_" + state))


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


def monogram(n):
    """„U” z rogami i zadziorami – maska n×n."""
    k = 8
    im = Image.new("L", (n * k, n * k), 0)
    d = ImageDraw.Draw(im)
    q = lambda pts: [(x * n * k, y * n * k) for x, y in pts]
    # ramiona i łuk
    d.polygon(q([(.26, .30), (.42, .30), (.42, .60), (.26, .60)]), fill=255)
    d.polygon(q([(.58, .30), (.74, .30), (.74, .60), (.58, .60)]), fill=255)
    d.pieslice([.26 * n * k, .40 * n * k, .74 * n * k, .84 * n * k], 0, 180, fill=255)
    d.pieslice([.42 * n * k, .50 * n * k, .58 * n * k, .71 * n * k], 0, 180, fill=0)
    d.rectangle([.42 * n * k, .3 * n * k, .58 * n * k, .605 * n * k], fill=0)
    # rogi
    d.polygon(q([(.26, .36), (.21, .27), (.20, .15), (.29, .245), (.42, .29), (.42, .34)]), fill=255)
    d.polygon(q([(.74, .36), (.79, .27), (.80, .15), (.71, .245), (.58, .29), (.58, .34)]), fill=255)
    # ostrze u dołu
    d.polygon(q([(.43, .80), (.57, .80), (.50, .93)]), fill=255)
    return np.asarray(im.resize((n, n), Image.BOX)) > 127


def seal(state):
    n = 78
    p = Px(n, n)
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    c = (n - 1) / 2
    dx, dy = xx - c, yy - c
    d = np.hypot(dx, dy)
    a = np.arctan2(dy, dx)
    r = 34.5 + 1.8 * np.sin(3 * a + .7) + 1.3 * np.sin(5 * a + 2.1) + .9 * np.sin(9 * a)
    m = d <= r
    ramp = {"on": ["scab-deep", "scab-dark", "scab", "blood", "blood", "alarm"],
            "hover": ["scab-dark", "scab", "blood", "blood", "alarm", "alarm"],
            "off": ["void-deep", "iron-shadow", "void-2", "panel", "ash-light", "ash-light"]}[state]
    # wysokość: wałek przy brzegu, płaskie dno, wypukły pierścień i monogram → światło z lewej-góry
    hgt = np.where(d > 27, 3.2 * np.sqrt(np.clip(1 - ((d - (r + 27) / 2) / ((r - 27) / 2 + .01)) ** 2, 0, 1)), 0)
    hgt = hgt + np.where(np.abs(d - 24.5) < 1.2, 1.2, 0)
    mono = np.zeros((n, n), bool)
    mm = monogram(46)
    o = (n - 46) // 2
    mono[o:o + 46, o:o + 46] = mm
    hgt = hgt + np.where(mono, 2.0, 0)
    hgt = ndimage.gaussian_filter(hgt, .7) + .35 * noise(n, n, 3, 4)
    gy, gx = np.gradient(hgt)
    val = 0.44 + 0.34 * (gx + gy) + np.where(mono, .2, 0) - .04
    p.shade(m, val, ramp)
    edge = m & ~ndimage.binary_erosion(m, border_value=0)
    p.mask(edge, "void")
    out = ndimage.binary_dilation(mono) & ~mono
    p.mask(out & (xx + yy > 0) & (np.roll(mono, (1, 1), (0, 1))), ramp[0])
    if state != "off":  # blik na wałku
        for ang in np.linspace(math.radians(208), math.radians(238), 26):
            x, y = int(round(c + 30.5 * math.cos(ang))), int(round(c + 30.5 * math.sin(ang)))
            p.a[y, x] = (*rgb("bone" if state == "hover" else "bone-shade"), 255)
    p.save("begin_seal%s.png" % ("" if state == "on" else "_" + state))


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
    for o in (False, True):
        card(o)
    for s in ("on", "hover", "off"):
        clock(s)
        badge(s)
        seal(s)
    halo()
