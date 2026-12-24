#!/usr/bin/env python3
"""Ekran MASZYNY v2 (26.12.2026, wytyczne autora) – kamienie i ikony kategorii, pixel art w tokenach (ROBOCZE).

Kamień = ten sam co tabliczki Alembiku i perków (wycinki `reel_*` ramy prawego panelu), ułożony na większą płytę
w siatce 2 px; wgłębienia jak w ramce Sklepu (okno na rysunek, pole ceny). Wyjście (assets/ui/machines/build/):
  slot_{a,b}.png          płyta Maszyny: układ A (rząd 4) i B (siatka 2×2), wnęka ze światłem (też bez schematu)
  slot_{a,b}_dark.png     to samo, wnęka ciemna (nie stać)
  tab_{a,b}.png           tabliczka kategorii
  family_{verdict,trial,penance}.png   ikony kategorii (czaszka, waga, ułaskawienie)
  lock.png                duża kłódka na Maszynie bez schematu
  build-slot.json         geometria pól (czyta MachineBuildSlot)
`--propozycje <plik>` – plansza trzech ikon Pokuty. Użycie: python3 art/v3/gen_machine_build_slots.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixelize_palette import ROOT, _palette  # noqa: E402

OUT = os.path.join(ROOT, "assets/ui/machines/build")
_n, _c, _r = _palette()
PAL = dict(zip(_n, (tuple(int(v) for v in c) for c in _c)))
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
K = 2  # px pliku na piksel rysunku

GEO = {
    "a": {"size": [326, 700], "window": [22, 22, 282, 380], "machine": 3, "name": [16, 414, 294, 32],
          "tier": [163, 460], "cost": [22, 482, 282, 104], "build": [22, 602, 282, 76]},
    "b": {"size": [524, 492], "window": [20, 20, 376, 384], "machine": 4, "name": [18, 414, 272, 30],
          "tier": [18, 460], "cost": [408, 20, 96, 384], "build": [296, 416, 208, 58]},
}
TABS = {"a": [214, 188], "b": [262, 290]}


# --- kamień -----------------------------------------------------------------------------------------------------------

def stone(w, h, seed):
    """Lico kamienia w×h (piksele rysunku): łaty z kamieni bębna zszyte miękkim brzegiem, na tokeny."""
    src = np.asarray(Image.open(os.path.join(ROOT, "assets/ui/side_panel/v6/side-panel-top.png")).convert("RGB"),
                     np.float32)
    slots = json.load(open(os.path.join(ROOT, "assets/ui/side_panel/v6/side-panel-slots.json")))
    faces = []
    for i in range(9):
        x, y, sw, sh = slots[f"reel_{i}"]
        f = src[y + 12:y + sh - 12, x + 12:x + sw - 12].mean(axis=2)
        faces.append(f - f.mean())
    rng = np.random.default_rng(seed)
    acc, wgt = np.zeros((h, w)), np.full((h, w), 1e-4)
    for cy in range(-20, h, 34):
        for cx in range(-20, w, 30):
            f = faces[rng.integers(9)]
            f = f[::rng.choice([-1, 1]), ::rng.choice([-1, 1])]
            y, x = cy + rng.integers(-6, 7), cx + rng.integers(-6, 7)
            yy, xx = np.mgrid[0:f.shape[0], 0:f.shape[1]]
            m = np.clip(np.minimum.reduce([yy, xx, f.shape[0] - 1 - yy, f.shape[1] - 1 - xx]) / 9.0, 0, 1)
            y0, x0, y1, x1 = max(0, y), max(0, x), min(h, y + f.shape[0]), min(w, x + f.shape[1])
            if y1 <= y0 or x1 <= x0:
                continue
            part = (slice(y0 - y, y1 - y), slice(x0 - x, x1 - x))
            acc[y0:y1, x0:x1] += f[part] * m[part]
            wgt[y0:y1, x0:x1] += m[part]
    g = acc / wgt
    g = g / (g.std() + 1e-6)
    g += np.linspace(0.35, -0.55, h)[:, None]  # światło z góry
    out = np.zeros((h, w, 4), np.uint8)
    out[...] = (*PAL["panel"], 255)
    out[g < -1.25] = (*PAL["wall-seam"], 255)
    out[g < -2.7] = (*PAL["void-2"], 255)
    return out


class Slab:
    def __init__(self, size, seed):
        self.w, self.h = size[0] // K, size[1] // K
        self.rng = np.random.default_rng(seed)
        self.a = stone(self.w, self.h, seed)
        self._edge()

    def p(self, x, y, tok):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*PAL[tok], 255)

    def _run(self, n, gap):
        """Krawędź przerywana (jak na kamieniach bębna)."""
        on, out = True, []
        while len(out) < n:
            out += [on] * int(self.rng.integers(*((14, 46) if on else gap)))
            on = not on
        return out[:n]

    def _edge(self, cut=6):
        w, h = self.w, self.h
        yy, xx = np.mgrid[0:h, 0:w]
        d = np.minimum(xx, w - 1 - xx) + np.minimum(yy, h - 1 - yy)
        near = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy])
        top = (yy < 6) | (xx < 6)
        for k, (hi, lo) in enumerate((("void", "void"), ("wall-seam", "void-2"), ("panel", "wall-seam"))):
            ring = ((near == k) & (d >= cut + k)) | ((d == cut + k) & (near >= k))
            self.a[ring & top] = (*PAL[hi], 255)
            self.a[ring & ~top] = (*PAL[lo], 255)
        for i, on in enumerate(self._run(w - 16, (3, 12))):  # blik na górnej krawędzi
            if on:
                self.p(8 + i, 2, "ash-light")
        for i, on in enumerate(self._run(h - 16, (6, 26))):
            if on:
                self.p(2, 8 + i, "ash-light")
        for i in range(5):  # ścięte rogi
            self.p(3 + i, 7 - i, "ash-light")
            self.p(w - 4 - i, 7 - i, "ash-light")
        for _ in range(max(3, (w + h) // 34)):  # wyszczerbienia
            side, n = self.rng.integers(4), int(self.rng.integers(2, 5))
            x = int(self.rng.integers(10, w - 14)) if side < 2 else (1 if side == 2 else w - 2)
            y = int(self.rng.integers(10, h - 14)) if side > 1 else (1 if side == 0 else h - 2)
            for i in range(n):
                self.p(x + (i if side < 2 else 0), y + (0 if side < 2 else i), "void")
        self.a[d < cut] = 0

    def recess(self, r, lit=None, cut=4):
        """Wgłębienie: cień u góry i z lewej, światło na dolnym i prawym rancie; `lit` – światło w środku ditherem."""
        x, y, w, h = (v // K for v in r)
        for j in range(-2, h + 2):
            for i in range(-2, w + 2):
                c = min(i, w - 1 - i) + min(j, h - 1 - j)
                e = min(i, w - 1 - i, j, h - 1 - j)
                if c < cut - 2:
                    continue
                if e == -2 or c == cut - 2:
                    low = j > h // 2 or i > w - 6
                    self.p(x + i, y + j, "ash-light" if low and (i + j) % 11 > 1 else "void-2")
                    continue
                if e == -1 or c == cut - 1:
                    self.p(x + i, y + j, "ink")
                    continue
                v = 0.0
                if lit is not None:
                    half = w * 0.24 + j * 0.16
                    v = np.clip(1.2 - abs(i - (w - 1) / 2.0) / half, 0, 1) * (0.45 + 0.55 * j / h) * lit
                    v *= min(1.0, j / 5.0)
                lvl = int(np.clip(np.floor(v + BAYER[(y + j) % 4, (x + i) % 4] * 0.999), 0, 3))
                self.p(x + i, y + j, ("void-deep", "void", "void-2", "wall-seam")[lvl])

    def image(self):
        return Image.fromarray(self.a, "RGBA")


def save(im, name, k=K):
    os.makedirs(OUT, exist_ok=True)
    im.resize((im.width * k, im.height * k), Image.NEAREST).save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, im.width * k, im.height * k)


# --- ikony ------------------------------------------------------------------------------------------------------------

SS = 8


class Ink:
    """Kształty rysowane w dużej skali, sprowadzone do siatki pikseli bez wygładzania; na końcu obrys `void`."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    def _put(self, fn, tok, clip):
        m = Image.new("L", (self.w * SS, self.h * SS), 0)
        fn(ImageDraw.Draw(m))
        small = np.asarray(m.resize((self.w, self.h), Image.BOX)) > 127
        a = np.asarray(self.im).copy()
        if clip is not None:
            small = small & clip
        a[small] = 0 if tok is None else (*PAL[tok], 255)
        self.im = Image.fromarray(a, "RGBA")
        return small

    def poly(self, pts, tok, clip=None):
        return self._put(lambda d: d.polygon([(x * SS, y * SS) for x, y in pts], fill=255), tok, clip)

    def oval(self, x0, y0, x1, y1, tok, clip=None):
        return self._put(lambda d: d.ellipse([v * SS for v in (x0, y0, x1, y1)], fill=255), tok, clip)

    def ring(self, x0, y0, x1, y1, w, tok, a0=0, a1=360, clip=None):
        return self._put(lambda d: d.arc([v * SS for v in (x0, y0, x1, y1)], a0, a1, fill=255, width=int(w * SS)),
                         tok, clip)

    def line(self, pts, w, tok, clip=None):
        return self._put(lambda d: d.line([(x * SS, y * SS) for x, y in pts], fill=255, width=int(w * SS),
                                          joint="curve"), tok, clip)

    def rect(self, x, y, w, h, tok, clip=None):
        return self.poly([(x, y), (x + w - 0.1, y), (x + w - 0.1, y + h - 0.1), (x, y + h - 0.1)], tok, clip)

    def done(self):
        return outlined(self.im)


def outlined(im):
    a = np.asarray(im).copy()
    solid = a[..., 3] > 127
    a[~solid] = 0
    a[solid, 3] = 255
    p = np.pad(solid, 1)
    near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    a[near & ~solid] = (*PAL["void"], 255)
    return Image.fromarray(a, "RGBA")


def quant(im):
    a = np.asarray(im.convert("RGBA")).astype(int)
    toks = np.array([PAL[t] for t in ("void", "void-2", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone")])
    d = ((a[..., None, :3] - toks[None, None]) ** 2).sum(-1).argmin(-1)
    out = np.zeros(a.shape, np.uint8)
    out[..., :3] = toks[d]
    out[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    return Image.fromarray(out, "RGBA")


def skull():
    """Czaszka z druków firmy (icon_charge_skull) sprowadzona do tokenów."""
    im = Image.open(os.path.join(ROOT, "assets/ui/form/icon_charge_skull.png")).convert("RGBA")
    return quant(im.crop(im.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox()))


def on(im, w, h, dy=0):
    c = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    c.alpha_composite(im, ((w - im.width) // 2, (h - im.height) // 2 + dy))
    return c


def verdict():
    return outlined(on(skull(), 64, 64))


def trial():
    """Waga: na jednej szali kropla krwi, na drugiej dusza."""
    g = Ink(64, 64)
    g.poly([(18, 60), (46, 60), (43, 55), (21, 55)], "flesh")
    g.rect(18, 59, 28, 2.6, "flesh-dark")
    g.rect(21, 55, 20, 1.2, "bone-shade")
    g.poly([(26, 55), (38, 55), (34.5, 48), (29.5, 48)], "flesh")
    g.rect(30, 12, 4, 38, "bone-shade")
    g.rect(30, 12, 1.2, 38, "bone")
    g.rect(33, 12, 1.2, 38, "flesh-dark")
    g.oval(28, 29, 36, 35, "flesh")
    g.oval(29, 30, 33, 33, "bone")
    lx, ly, rx, ry = 11, 20.5, 53, 13.5
    g.line([(lx, ly), (32, 15), (rx, ry)], 3.4, "bone-shade")
    g.line([(lx, ly - 1), (32, 14), (rx, ry - 1)], 1.2, "bone")
    g.oval(28, 10, 36, 19, "flesh")
    g.oval(29, 11, 34, 16, "bone")
    g.poly([(32, 2), (34.5, 7), (32, 11), (29.5, 7)], "bone-shade")
    for cx, cy, drop in ((lx, ly, True), (rx, ry, False)):
        foot = cy + 23
        for s in (-9, 9):
            g.line([(cx, cy + 1), (cx + s, foot)], 1.2, "flesh")
        g.oval(cx - 2.2, cy - 2.2, cx + 2.2, cy + 2.2, "bone")
        if drop:
            g.poly([(cx, foot - 14), (cx + 4.4, foot - 5), (cx - 4.4, foot - 5)], "blood")
            g.oval(cx - 4.8, foot - 9, cx + 4.8, foot + 0.5, "blood")
            g.oval(cx - 3, foot - 6.4, cx - 0.8, foot - 3, "alarm")
        else:
            g.oval(cx - 5, foot - 15, cx + 5, foot - 5, "grace")
            g.rect(cx - 5, foot - 10, 10, 7, "grace")
            g.poly([(cx - 5, foot - 4), (cx + 5, foot - 4), (cx + 2.5, foot + 1), (cx - 4, foot + 1)], "grace")
            g.rect(cx - 5, foot - 5, 1.6, 5, "grace-dark")
            g.rect(cx - 3, foot - 11.5, 2, 3, "void")
            g.rect(cx + 1, foot - 11.5, 2, 3, "void")
        pan = g.poly([(cx - 10.5, foot), (cx + 10.5, foot), (cx + 6, foot + 6.5), (cx - 6, foot + 6.5)], "flesh")
        g.rect(cx - 10.5, foot, 21, 1.4, "bone")
        g.poly([(cx - 6, foot + 6.5), (cx + 6, foot + 6.5), (cx + 8, foot + 3.4), (cx - 8, foot + 3.4)],
               "flesh-dark", pan)
    return g.done()


def penance_halo():
    """A: ta sama czaszka co w Wyroku, w zielonej aureoli – skazaniec ułaskawiony."""
    g = Ink(64, 64)
    g.oval(2, 1, 62, 61, "grace-dark")
    g.oval(4.5, 3.5, 59.5, 58.5, "grace")
    g.oval(8.5, 7.5, 55.5, 54.5, "grace-dark")
    g.oval(10.5, 9.5, 53.5, 52.5, None)
    im = outlined(g.im)
    im.alpha_composite(outlined(on(skull(), 64, 64, 2)))
    return im


def penance_shackles():
    """B: rozkute kajdany – łańcuch zerwany, obręcze otwarte."""
    g = Ink(64, 64)
    for cx, s, e in ((17, 305, 590), (47, 310, 595)):
        if cx > 32:
            s, e = 180 - 590, 180 - 305
        for w, r, t in ((6.5, 14, "flesh-dark"), (4.6, 13.2, "flesh"), (1.6, 13, "bone")):
            g.ring(cx - r, 44 - r, cx + r, 44 + r, w, t, s, e)
    for x in (17, 47):
        g.rect(x - 4, 24, 8, 9, "bone-shade")
        g.rect(x - 4, 24, 8, 1.4, "bone")
        g.rect(x - 1, 27, 2, 4, "void")
    for mx, my in ((18, 19), (23, 12), (46, 19), (41, 12)):
        g.ring(mx - 4.4, my - 4.4, mx + 4.4, my + 4.4, 2.2, "flesh")
        g.ring(mx - 4.2, my - 4.2, mx + 4.2, my + 4.2, 1.1, "bone", 180, 300)
    for a, b in (((32, 1), (32, 7)), ((27, 3), (29, 8)), ((37, 3), (35, 8))):
        g.line([a, b], 1.6, "grace")
    return g.done()


def penance_hands():
    """C: dłonie złożone do modlitwy, za nimi zielona aureola z promieniami."""
    g = Ink(64, 64)
    for i in range(9):
        an = np.pi * (1.0 + i / 8.0)
        c, s = np.cos(an), np.sin(an)
        g.line([(32 + 25 * c, 30 + 25 * s), (32 + 30 * c, 30 + 30 * s)], 2.2, "grace")
    g.oval(10, 8, 54, 52, "grace-dark")
    g.oval(12, 10, 52, 50, "grace")
    g.oval(15.5, 13.5, 48.5, 46.5, "grace-dark")
    g.oval(17, 15, 47, 45, None)
    im = outlined(g.im)
    h = Ink(64, 64)
    left = [(31.5, 7), (29.5, 6.5), (27.8, 9), (25.5, 18), (23, 27), (20.5, 33), (20, 40), (22, 45), (17, 52), (24, 60),
            (31.5, 50)]
    lm = h.poly(left, "bone-shade")
    h.poly([(31.5, 7), (29.5, 6.5), (27.8, 9), (25.5, 18), (23, 27), (20.5, 33), (22.5, 34), (26, 26), (28.5, 16),
            (31.5, 9)], "bone", lm)
    h.poly([(31.5, 40), (31.5, 52), (24, 60), (21, 56), (27, 49)], "flesh", lm)
    rm = h.poly([(64 - x, y) for x, y in left], "flesh")
    h.poly([(32.5, 7), (34.5, 6.5), (36, 10), (38, 19), (40, 27), (37.5, 28), (35, 20), (32.5, 12)], "bone-shade", rm)
    h.poly([(43.5, 33), (44, 40), (42, 45), (47, 52), (40, 60), (37, 56), (41, 50), (38.5, 44), (41, 38)],
           "flesh-dark", rm)
    h.line([(32, 7), (32, 50)], 1.2, "void")
    for s in (-1, 1):  # palce, kciuki, mankiety habitu
        t = "flesh-dark" if s < 0 else "void-2"
        h.line([(32 + s * 3.0, 17), (32 + s * 4.6, 32)], 1.1, t)
        h.line([(32 + s * 5.6, 20), (32 + s * 7.8, 33)], 1.1, t)
        h.poly([(32 + s * 0.8, 29), (32 + s * 3.2, 31), (32 + s * 7.5, 41), (32 + s * 5.4, 44), (32 + s * 0.8, 38)],
               "bone" if s < 0 else "bone-shade")
        h.line([(32 + s * 3.4, 30.5), (32 + s * 8, 41), (32 + s * 5.6, 44.4)], 1.1, t)
        cuff = [(32 + s * 15.5, 51), (32 + s * 8, 61), (32 + s * 11, 63), (32 + s * 18.5, 53)]
        h.poly(cuff, "scab" if s < 0 else "scab-dark")
        h.line(cuff[:2], 1.4, "blood" if s < 0 else "scab")
    im.alpha_composite(outlined(h.im))
    return im


PENANCE = {"a": penance_halo, "b": penance_shackles, "c": penance_hands}
PENANCE_PICK = "c"


def lock():
    g = Ink(44, 54)
    for w, t, d in ((8, "flesh-dark", 0), (5.4, "flesh", 0.8), (1.6, "bone-shade", 1.2)):
        g.ring(9 + d, 3 + d, 35 - d, 33 - d, w, t, 180, 360)
    for x in (9, 27):
        g.rect(x, 17, 8, 12, "flesh-dark")
        g.rect(x + 1, 17, 5, 12, "flesh")
        g.rect(x + 1, 17, 1, 12, "bone-shade")
    g.rect(3, 26, 38, 26, "flesh")
    g.rect(3, 26, 2, 26, "bone-shade")
    g.rect(3, 26, 38, 2, "bone")
    g.rect(3, 48, 38, 4, "flesh-dark")
    g.rect(38, 28, 3, 24, "flesh-dark")
    g.rect(3, 31, 35, 1, "flesh-dark")
    for x, y in ((6, 28), (35, 28), (6, 45), (35, 45)):
        g.rect(x, y, 2, 2, "void-2")
    g.oval(18, 34, 26, 42, "void")
    g.poly([(20.6, 40), (23.4, 40), (25, 47), (19, 47)], "void")
    return g.done()


def proposals(path):
    c = Image.new("RGB", (1200, 560), PAL["void"])
    d = ImageDraw.Draw(c)
    row = [("WYROK", verdict(), ""), ("PROBA", trial(), ""), ("POKUTA A - aureola", penance_halo(), "a"),
           ("POKUTA B - rozkute kajdany", penance_shackles(), "b"), ("POKUTA C - dlonie", penance_hands(), "c")]
    for i, (name, im, key) in enumerate(row):
        t = Slab(TABS["a"], 3 + i).image()
        t = t.resize((t.width * 2, t.height * 2), Image.NEAREST)
        x = 20 + i * 234
        c.paste(t, (x, 330), t)
        big = im.resize((192, 192), Image.NEAREST)
        c.paste(big, (x + 11, 90), big)
        sm = im.resize((128, 128), Image.NEAREST)
        c.paste(sm, (x + 43, 360), sm)
        d.text((x + 20, 30), name, fill=PAL["bone"])
        if key == PENANCE_PICK:
            d.text((x + 20, 48), "WSTAWIONA", fill=PAL["grace"])
    c.save(path)


def main():
    if "--propozycje" in sys.argv:
        proposals(sys.argv[sys.argv.index("--propozycje") + 1])
        return
    for i, (k, g) in enumerate(GEO.items()):
        for name, lit in ((f"slot_{k}", 4.0), (f"slot_{k}_dark", 1.9)):
            s = Slab(g["size"], 40 + i)
            s.recess(g["window"], lit)
            s.recess(g["cost"])
            save(s.image(), name)
    for i, (k, size) in enumerate(TABS.items()):
        save(Slab(size, 60 + i).image(), f"tab_{k}")
    save(verdict(), "family_verdict")
    save(trial(), "family_trial")
    save(PENANCE[PENANCE_PICK](), "family_penance")
    save(lock(), "lock")
    with open(os.path.join(OUT, "build-slot.json"), "w") as f:
        json.dump({"_note": "art/v3/gen_machine_build_slots.py – pola [x, y, w, h] w px płyty; machine = skala rysunku",
                   **GEO}, f, ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main()
