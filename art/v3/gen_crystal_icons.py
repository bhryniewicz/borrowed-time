#!/usr/bin/env python3
"""Ikony czterech kryształów – każdy o innej sylwetce (Grafik, 22.12.2026 – ROBOCZE).

Kwarc = grono strzelistych słupków na skale, Granat = szlif brylantowy (jak towar w sklepie), Onyks = płaska ośmiokątna
płyta z jasnymi warstwami, Opal = owalny mleczny kaboszon z barwnymi plamkami.
Siatka 64×64, tylko tokeny palety, obrys 1 px void; plik 128×128 (piksel ×2) – w kadrze 32 px wypada dokładnie 1:4.
Stare pliki: art/v3/src/crystals_stare/. Użycie: python3 art/v3/gen_crystal_icons.py [katalog wyjścia]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
N, ZOOM = 64, 2
OUT = {
    "quartz": "assets/sprites/v3/resources/crystalQuartz.png",
    "garnet": "assets/sprites/v3/cellar/icon_crystal_garnet.png",
    "onyx": "assets/sprites/v3/resources/crystalOnyx.png",
    "opal": "assets/sprites/v3/resources/crystalOpal.png",
}
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5)) + (255,)
       for t in json.load(open(ROOT / "assets/palette/tokens.json"))["color"]["tokens"] if len(t["value"]) == 7}


class Pic:
    def __init__(self):
        self.im = Image.new("RGBA", (N, N))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, tok):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=TOK[tok])

    def line(self, pts, tok):
        self.d.line([(round(x), round(y)) for x, y in pts], fill=TOK[tok])

    def dots(self, pts, tok):
        for p in pts:
            self.im.putpixel(p, TOK[tok])

    def outline(self):
        """Obrys 1 px void dookoła (sąsiedzi z czterech stron – cienkie, czyste schodki)."""
        on = np.asarray(self.im)[..., 3] > 0
        p = np.pad(on, 1)
        ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~on
        a = np.asarray(self.im).copy()
        a[ring] = TOK["void"]
        self.im = Image.fromarray(a, "RGBA")
        self.d = ImageDraw.Draw(self.im)
        return self.im


def column(pic, base, ang, length, tip, w, tones):
    """Słupek sześciokątny: trzy ściany i trzy ścianki ostrza; tones = (lewa, przód, prawa, ostrze L, ostrze P)."""
    a = np.radians(ang)
    u, v = np.array([np.sin(a), -np.cos(a)]), np.array([np.cos(a), np.sin(a)])

    def at(side, up):
        return tuple(np.array(base, float) + v * side + u * up)
    e1, e2 = -.38 * w, .42 * w  # krawędzie ściany przedniej
    low = length - tip * .30
    top = at(-.08 * w, length + tip)
    # obrys słupka na tle sąsiadów
    m = Pic()
    m.poly([at(-w, 0), at(-w, length), top, at(w, length), at(w, 0)], "void")
    pic.im.alpha_composite(m.im.filter(ImageFilter.MaxFilter(3)))
    pic.d = ImageDraw.Draw(pic.im)
    left, front, right, tl, tr = tones
    pic.poly([at(-w, 0), at(-w, length), at(e1, low), at(e1, 0)], left)
    pic.poly([at(e2, 0), at(e2, low), at(w, length), at(w, 0)], right)
    pic.poly([at(e1, 0), at(e1, low), at(e2, low), at(e2, 0)], front)
    pic.poly([at(-w, length), top, at(e1, low)], tl)
    pic.poly([at(e2, low), top, at(w, length)], tr)
    pic.poly([at(e1, low), top, at(e2, low)], "bone")
    pic.line([at(e2, 0), at(e2, low), top], "flesh-dark")
    pic.line([at(e1, low), at(e2, low)], "flesh")
    return at, e1, e2, low


def quartz():
    p = Pic()
    dim = ("bone-shade", "flesh", "flesh-dark", "bone", "flesh-dark")
    lit = ("bone", "bone-shade", "flesh", "bone", "flesh")
    column(p, (24, 55), -30, 24, 9, 5.5, lit)
    column(p, (40, 55), 30, 22, 9, 5.5, dim)
    at, e1, e2, low = column(p, (32, 56), 0, 38, 14, 9, lit)
    # wnętrze głównego słupka: cień u nasady, pęknięcie i smugi światła
    p.poly([at(e1 + 1, 0), at(e1 + 1, 7), at(e2 - 1, 15), at(e2 - 1, 0)], "flesh")
    p.line([at(-1, 30), at(1, 27), at(0, 23)], "flesh")
    p.line([at(e1 + 2, low - 3), at(e1 + 2, 19)], "bone")
    p.line([at(e1 + 3, low - 3), at(e1 + 3, 26)], "bone")
    p.line([at(8, 4), at(8, 26)], "flesh-dark")
    column(p, (19, 57), -14, 9, 6, 4, lit)
    column(p, (45, 57), 16, 10, 7, 4.5, lit)
    # skała, z której rosną
    rock = [(9, 58), (13, 53), (19, 54), (24, 50), (31, 53), (37, 50), (43, 54), (50, 53), (55, 58), (50, 62), (14, 62)]
    m = Pic()
    m.poly(rock, "void")
    p.im.alpha_composite(m.im.filter(ImageFilter.MaxFilter(3)))
    p.d = ImageDraw.Draw(p.im)
    p.poly(rock, "panel")
    p.poly([(9, 58), (13, 53), (19, 54), (17, 59)], "flesh-dark")
    p.poly([(19, 54), (24, 50), (31, 53), (28, 58), (17, 59)], "ash-light")
    p.poly([(31, 53), (37, 50), (43, 54), (39, 58)], "flesh-dark")
    p.poly([(43, 54), (50, 53), (55, 58), (46, 60)], "ash-light")
    p.line([(28, 58), (31, 62)], "void-2")
    p.line([(39, 58), (37, 62)], "void-2")
    # dolny rząd: nic poniżej siatki
    return p.outline()


def garnet():
    p = Pic()
    a, b, c, d, e, f = (20, 7), (44, 7), (52, 13), (41, 20), (23, 20), (12, 13)  # tafla
    gl, g1, g2, g3, gr, cu = (2, 27), (17, 33), (32, 35), (47, 33), (61, 27), (32, 59)  # rondysta i kolet
    for pts, tok in (
        ((a, b, c, d, e, f), "alarm"),
        ((f, gl, g1), "alarm"), ((f, e, g1), "bone-shade"), ((e, g1, g2), "blood"), ((e, d, g2), "alarm"),
        ((d, g2, g3), "scab"), ((c, d, g3), "blood"), ((c, g3, gr), "scab"),
        ((gl, g1, cu), "blood"), ((g1, g2, cu), "alarm"), ((g2, g3, cu), "blood"), ((g3, gr, cu), "scab"),
    ):
        p.poly(pts, tok)
    # drugi stopień cienia i odbicia wewnątrz ścianek
    p.poly([(26, 38), (32, 39), cu], "blood")
    p.poly([(38, 44), (45, 37), (34, 55)], "scab")
    p.poly([(52, 34), (59, 29), (38, 53)], "scab-dark")
    p.poly([(56, 21), (52, 28), (59, 27)], "scab-dark")
    p.poly([(6, 29), (13, 33), (22, 46)], "scab")
    p.poly([(35, 9), (43, 9), (49, 13), (41, 17), (37, 17)], "blood")
    p.poly([(20, 9), (29, 9), (22, 17), (15, 13)], "bone")
    p.line([(32, 9), (25, 17)], "bone-shade")
    for pts in ((f, e, d, c), (f, g1), (e, g1), (e, g2), (d, g2), (d, g3), (c, g3), (gl, g1, g2, g3, gr),
                (g1, cu), (g2, cu), (g3, cu)):
        p.line(pts, "scab-dark")
    p.line([(20, 36), (28, 50)], "bone-shade")
    p.line([(20, 37), (24, 44)], "bone")
    p.line([(5, 25), (10, 17)], "bone-shade")
    p.line([(28, 22), (35, 22)], "bone-shade")
    return p.outline()


def onyx():
    p = Pic()

    def octa(x0, y0, x1, y1, k):
        return [(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k),
                (x0, y0 + k)]
    o, i = octa(1, 9, 62, 55, 13), octa(11, 18, 52, 45, 8)
    side = ["ash-light", "panel", "void-2", "void-2", "void-2", "wall-seam", "panel", "ash-light"]
    # warstwy kamienia: skośne pasy na tafli, przesunięte na ściankach (grubość płyty)
    face = Image.new("L", (N, N))
    ImageDraw.Draw(face).polygon(i, fill=255)
    for n in range(8):
        p.poly([o[n], o[(n + 1) % 8], i[(n + 1) % 8], i[n]], side[n])
    p.poly(i, "void-deep")
    px = p.im.load()
    fa = np.asarray(face) > 0
    for y in range(N):
        for x in range(N):
            if px[x, y][3] == 0:
                continue
            t = y + round(x * .5) - (0 if fa[y, x] else 3 if x > 50 else -3 if x < 13 else 0)
            band = "bone" if 43 <= t <= 47 else "bone-shade" if 48 <= t <= 49 else "flesh-dark" if 55 <= t <= 57 else ""
            if fa[y, x]:
                px[x, y] = TOK[band or ("void-deep" if t > 47 else "void-2")]
            elif band:
                dark = x > 50 or y > 44
                px[x, y] = TOK[{"bone": "flesh" if dark else "bone-shade", "bone-shade": "flesh-dark",
                                "flesh-dark": "ash-light"}[band]]
    for n in range(8):
        lit = n in (5, 6, 7, 0)
        p.line([o[n], i[n]], "void" if not lit else "wall-seam")
    p.line([i[6], i[7], i[0], i[1]], "flesh")       # krawędź tafli od światła
    p.line([i[1], i[2], i[3], i[4], i[5], i[6]], "ash-light")
    p.line([o[7], o[0], o[1]], "flesh-dark")
    p.line([(o[7][0], o[7][1]), (o[6][0], o[6][1] - 6)], "flesh-dark")
    # refleks na polerowanej tafli
    p.poly([(21, 21), (31, 21), (25, 26), (16, 26)], "ash-light")
    p.line([(20, 21), (28, 21)], "bone")
    p.line([(34, 21), (37, 21)], "ash-light")
    return p.outline()


def opal():
    p = Pic()
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    dx, dy = xx - 31.5, yy - 31.5
    k = np.radians(38)  # kaboszon lekko pochylony
    sx, sy = dx * np.cos(k) + dy * np.sin(k), -dx * np.sin(k) + dy * np.cos(k)
    nx, ny = sx / 25.6, sy / 29.4
    r2 = nx ** 2 + ny ** 2
    nz = np.sqrt(np.clip(1 - r2, 0, 1))
    light = -.42 * dx / 26 - .52 * dy / 28 + .74 * nz
    a = np.zeros((N, N, 4), np.uint8)
    for start, tok in ((-9, "flesh-dark"), (.14, "flesh"), (.44, "bone-shade"), (.72, "bone")):
        a[(r2 <= 1) & (light >= start)] = TOK[tok]
    # fazowany brzeg kaboszonu: od światła jasny, od dołu ciemny, pod nim światło odbite od spodu
    rim = (r2 <= 1) & (r2 > .83)
    side = -.62 * dx - .78 * dy
    a[(r2 <= .83) & (r2 > .70) & (side < -14)] = TOK["bone-shade"]
    a[rim] = TOK["flesh"]
    a[rim & (side < -2)] = TOK["flesh-dark"]
    a[rim & (side < -23)] = TOK["ash-light"]
    a[rim & (side > 20)] = TOK["bone"]
    # gra barw: mozaika łusek w głębi kamienia; (miejsce w układzie kamienia, barwa) – puste miejsca to mleczne tło
    flakes = (
        (-6, -17, "bone"), (5, -18, "grace"), (13, -13, "bone-shade"), (-13, -9, "bone"), (0, -11, "alarm"),
        (9, -8, "bone"), (-6, -5, "bone"), (16, -3, "blood"), (5, -3, "grace"), (-15, 1, "bone"), (-3, 2, "grace-dark"),
        (11, 3, "grace-dark"), (-10, 6, "alarm"), (4, 7, "blood"), (17, 8, ""), (-2, 12, "bone-shade"), (11, 13, "alarm"),
        (-13, 14, "bone-shade"), (3, 18, "grace"), (-6, 19, "grace"), (13, 20, ""))
    dist = np.stack([np.hypot((sx - u) * 1.25 + (sy - v) * .55, (sy - v) * .8) for u, v, _ in flakes])
    order = np.sort(dist, 0)
    cell = dist.argmin(0)
    inside = (r2 < .62) & (order[1] - order[0] > .5)
    for n, (_, _, tok) in enumerate(flakes):
        if tok:
            a[inside & (cell == n)] = TOK[tok]
    for _ in range(2):  # brzeg bez pojedynczych wypustek
        q = np.pad(a[..., 3] > 0, 1)
        a[((q[:-2, 1:-1] & q[2:, 1:-1]) | (q[1:-1, :-2] & q[1:-1, 2:])) == 0] = 0
        q = np.pad(a[..., 3] > 0, 1).astype(int)
        a[q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:] < 2] = 0
    p.im = Image.fromarray(a, "RGBA")
    p.d = ImageDraw.Draw(p.im)
    # refleks gładkiego kaboszonu
    p.poly([(17, 22), (22, 14), (29, 10), (31, 12), (25, 17), (20, 24)], "bone")
    p.line([(20, 25), (25, 18), (32, 12)], "flesh")
    return p.outline()


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    ok = set(TOK.values())
    for name, make in (("quartz", quartz), ("garnet", garnet), ("onyx", onyx), ("opal", opal)):
        im = make()
        used = {c for _, c in im.getcolors(9999) if c[3]}
        assert used <= ok, f"{name}: kolor spoza palety {used - ok}"
        print(name, im.getbbox())
        im.resize((N * ZOOM, N * ZOOM), Image.NEAREST).save(out / f"{name}.png" if out else ROOT / OUT[name], optimize=True)


if __name__ == "__main__":
    main()
