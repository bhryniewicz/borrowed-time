#!/usr/bin/env python3
"""python3 pack_sheets.py → assets/sprites/v3/roj/trap_sheets_{mech,tesla,ecto,seal}.png (540×1030)

Ten sam papier, pasek, kreski i wydarte zdjęcie co dzisiejsza karta (funkcje z art/v3/gen_machine_sheet.py – tylko
importowane, niczego tam nie zapisują). Nowe: znak rodziny i wzór pod paskiem, stempel rodziny, barwa hali na zdjęciu."""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "art/v3"))
import gen_level_orders as lo  # noqa: E402
import gen_machine_sheet as ms  # noqa: E402
import gen_work_form as wf  # noqa: E402

TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
C = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in TOK.items() if v[0] == "#"}
OUT = ROOT / "assets/sprites/v3/roj"
K = 8                                                  # nadpróbkowanie kresek
# rodzina: ziarno papieru, światło hali na zdjęciu, tusz stempla
FAM = {"mech": (640, (112, 88, 62), "ash-light"), "tesla": (655, (52, 92, 134), "volt"),
       "ecto": (670, (66, 106, 68), "grace-dark"), "seal": (610, (118, 40, 44), "blood")}
SEAL_AT = (236, 43)                                    # środek znaku na pasku
STAMP = (452, 616, 116, 86, 7)                         # środek, rozmiar, obrót (° w lewo)


class Ink:
    """Maska kresek w jednostkach −1…1 wokół środka."""

    def __init__(self, w, h):
        self.im = Image.new("L", (w * K, h * K), 0)
        self.d, self.w, self.h = ImageDraw.Draw(self.im), w, h

    def at(self, cx, cy, r):
        self.cx, self.cy, self.r = cx, cy, r
        return self

    def p(self, x, y):
        return ((self.cx + x * self.r) * K, (self.cy + y * self.r) * K)

    def poly(self, pts, v=255):
        self.d.polygon([self.p(*q) for q in pts], fill=v)

    def disc(self, x, y, q, v=255, qy=None):
        a, b = self.p(x - q, y - (qy or q)), self.p(x + q, y + (qy or q))
        self.d.ellipse([*a, *b], fill=v)

    def line(self, pts, w, v=255):
        self.d.line([self.p(*q) for q in pts], fill=v, width=round(w * self.r * K), joint="curve")
        for q in pts:
            self.disc(*q, w / 2, v)

    def mask(self):
        return np.asarray(self.im.resize((self.w, self.h), Image.LANCZOS)) / 255.0


def emblem(i, fam):
    """Znak rodziny w kole o promieniu 1 (te same motywy co kamienie wyboru rodziny)."""
    if fam == "mech":
        n = 8
        pts = []
        for k in range(n):
            for t, q in ((-.29, .70), (-.19, 1.0), (.19, 1.0), (.29, .70)):
                a = (k + t) / n * math.tau - math.pi / 2
                pts.append((math.cos(a) * q, math.sin(a) * q))
        i.poly(pts)
        i.disc(0, 0, .36, 0)
        i.disc(0, 0, .15)
    elif fam == "tesla":
        i.poly([(.22, -1.05), (-.62, .14), (-.08, .14), (-.36, 1.05), (.64, -.30), (.08, -.30), (.52, -1.05)])
    elif fam == "ecto":
        top = [(math.cos(a) * .60, -.34 + math.sin(a) * .62) for a in np.linspace(math.pi, math.tau, 24)]
        i.poly(top + [(.62, .05), (1.0, .22), (.86, .44), (.62, .40), (.66, .98), (.36, .72), (.14, 1.04), (-.10, .74),
                      (-.34, 1.0), (-.48, .70), (-.72, .92), (-.62, .40), (-.86, .44), (-1.0, .22), (-.62, .05)])
        i.disc(-.23, -.34, .13, 0, .18)
        i.disc(.23, -.34, .13, 0, .18)
        i.disc(0, .10, .11, 0, .16)
    else:
        i.disc(0, 0, 1.0)
        i.disc(0, 0, .83, 0)
        t = [(math.cos(a) * .78, math.sin(a) * .78) for a in (math.pi / 2, math.pi * 7 / 6, math.pi * 11 / 6)]
        i.line(t + t[:1], .15)
        i.disc(0, -.10, .29)
        i.disc(0, -.10, .13, 0)
    return i


def lay(img, mask, rgb, a, seed, wear=.5):
    """Tusz na papierze: mnożenie (faktura papieru prześwituje) i nierówne krycie."""
    h, w = mask.shape
    m = mask * a * np.clip(1 - wear * .5 + wear * (lo.noise(w, h, 2, seed) * .6 + lo.noise(w, h, 9, seed + 1) * .5), 0, 1)
    src = np.asarray(img.convert("RGB")).astype(float)
    ink = np.array(rgb, float) * (.45 + .55 * src / 255)
    out = src * (1 - m[..., None]) + ink * m[..., None]
    res = Image.fromarray(np.clip(out + .5, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    res.putalpha(img.getchannel("A"))
    return res


def stamp(fam, seed):
    """Prostokąt z podwójną ramką i dwiema kreskami – jak dzisiejsze stemple gry (stamp_*)."""
    cx, cy, w, h, deg = STAMP
    i = Ink(w, h).at(w / 2, h / 2, 1)
    x, y = w / 2 - 2, h / 2 - 2
    for q, v in ((0, 255), (4, 0), (6.5, 255), (8, 0)):
        i.poly([(-x + q, -y + q), (x - q, -y + q), (x - q, y - q), (-x + q, y - q)], v)
    for y0, t in ((y - 15.5, 3.2), (y - 10.6, 1.4)):
        i.poly([(-x + 13, y0), (x - 13, y0), (x - 13, y0 + t), (-x + 13, y0 + t)])
    emblem(i.at(w / 2, h / 2 - 7, 24), fam)
    # poszarpany brzeg gumy i ubytki
    m = np.asarray(i.im).astype(float) / 255
    hh, ww = m.shape
    jit = np.stack([lo.noise(w, h, 5, seed + 2), lo.noise(w, h, 5, seed + 3)], -1) - .5
    jit = np.stack([np.asarray(Image.fromarray(jit[..., k].astype(np.float32)).resize((ww, hh), Image.BICUBIC)) for k in (0, 1)], -1) * 1.0 * K
    yy, xx = np.mgrid[0:hh, 0:ww]
    m = m[np.clip(yy + jit[..., 1], 0, hh - 1).astype(int), np.clip(xx + jit[..., 0], 0, ww - 1).astype(int)]
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)) / 255.0
    gone = np.clip((lo.noise(w, h, 3, seed + 4) * .6 + lo.noise(w, h, 14, seed + 5) * .5 - .70) * 7, 0, .7)
    full = Image.new("L", (ms.W, ms.H), 0)
    full.paste(Image.fromarray((m * (1 - gone) * 255).astype(np.uint8)), (round(cx - w / 2), round(cy - h / 2)))
    return np.asarray(full.rotate(deg, Image.BICUBIC, center=(cx, cy))) / 255.0


def trim(fam):
    """Wzór rodziny w miejscu cienkiej kreski pod paskiem (wiersze 58–66), po bokach znaku."""
    i = Ink(ms.W, ms.H).at(0, 0, 1)
    x0, x1, y = 28, ms.W - 22, 59.0
    if fam == "mech":                                   # listwa zębata
        i.poly([(x0, y), (x1, y), (x1, y + 2), (x0, y + 2)])
        for x in range(x0 + 4, x1 - 6, 12):
            i.poly([(x, y + 2), (x + 6, y + 2), (x + 5, y + 6), (x + 1, y + 6)])
    elif fam == "tesla":                                # iskra
        pts = [(x0 + k * 7, y + (6 if k % 2 else 0) + (1 if k % 4 == 1 else 0)) for k in range((x1 - x0) // 7 + 1)]
        i.line(pts, 1.7)
    elif fam == "ecto":                                 # sople ektoplazmy
        i.poly([(x0, y), (x1, y), (x1, y + 2), (x0, y + 2)])
        for k, x in enumerate(range(x0 + 8, x1 - 6, 13)):
            n = (2, 5, 3, 6, 2, 4)[k % 6]
            i.poly([(x - 3, y + 2), (x + 3, y + 2), (x + 1.4, y + 1 + n), (x - 1.4, y + 1 + n)])
            i.disc(x, y + 1 + n, 1.5)
    else:                                               # sznur pieczęci
        for x in range(x0, x1 - 6, 9):
            i.line([(x + 1, y + 4.5), (x + 7, y + 1)], 2.2)
    return i.mask()


def medal(fam):
    """Okrągła plakietka na pasku: otok w bordo druku, środek papieru, znak rodziny."""
    f, k, g = (Ink(ms.W, ms.H).at(*SEAL_AT, 1) for _ in range(3))
    f.disc(0, 0, 25)
    k.disc(0, 0, 21.5)
    emblem(g.at(*SEAL_AT, 15.5 if fam != "seal" else 16.5), fam)
    return f.mask(), k.mask(), g.mask()


def main():
    wf.XM = 22
    for fam, (seed, tint, ink) in FAM.items():
        base = ms.Sheet(seed, ms.H).paper(ms.H)

        def marks(d):
            for y in ms.RULES:
                d.rectangle([wf.XM + 6, y, ms.W - 22, y + 1], fill=wf.PRINT + (210,))

        clean = base.crop((40, 300, 90, 350)).resize((1, 1), Image.BOX).getpixel((0, 0))[:3]
        ms.worn(base, marks, seed + 9)
        # cienka kreska pod paskiem ustępuje wzorowi rodziny: papier z wierszy tuż pod nią
        a = np.asarray(base).copy()
        a[57:62, 28:ms.W - 21] = a[63:68, 28:ms.W - 21][::-1]
        base = Image.fromarray(a, "RGBA")
        base = lay(base, trim(fam), wf.PRINT, .9, seed + 40)
        f, k, g = medal(fam)
        a = np.asarray(base).astype(float).copy()
        paper = np.array(clean, float) * (.97 + .06 * lo.noise(ms.W, ms.H, 2, seed + 41))[..., None]
        a[..., :3] = a[..., :3] * (1 - f[..., None]) + paper * f[..., None]
        base = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
        base = lay(base, f - k, wf.PRINT, .95, seed + 42, .4)
        base = lay(base, g, {"mech": wf.PRINT, "tesla": C["volt-dark"], "ecto": C["grace-dark"], "seal": C["blood"]}[fam], .95, seed + 43, .35)
        if fam == "tesla":                              # rozjaśniony środek błyskawicy
            i = emblem(Ink(ms.W, ms.H).at(*SEAL_AT, 12), fam).mask()
            base = lay(base, i, C["volt"], 1, seed + 44, .1)
        base = lay(base, stamp(fam, seed + 50), C[ink], .92, seed + 45, .3)
        ms.with_photo(base, seed + 11, tint)
        im = lo.torn_ends(base, seed % 97 + 10)
        im.save(OUT / f"trap_sheets_{fam}.png", optimize=True)
        print(f"trap_sheets_{fam}.png", im.size)


if __name__ == "__main__":
    main()
