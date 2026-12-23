#!/usr/bin/env python3
"""Ikony czterech kryształów – runda 3 (Grafik, 22.12.2026 – ROBOCZE): ten sam warsztat co ikony perków.

Kwarc i Granat wycięte z gładkiego arkusza towarów (art/v3/src/shop_items_wzorzec.png – ten sam rodzaj wzorca co
perk_icons_wzorzec.png) i przepuszczone przez funkcje z gen_perk_pick_icons.py (rampy tokenów, usuwanie samotnych
pikseli). Onyks i Opal rysowane tutaj wielokątami w tej samej manierze: tusz między fasetami, płaskie stopnie cienia,
małe ostre refleksy. Siatka 64×64 (kamień ok. 60 px – tyle co przedmiot na ikonie perka), plik 128×128 (piksel ×2).
Towary sklepu (assets/ui/shop/item_quartz.png, item_garnet.png): ten sam kamień tą samą drogą w siatce 96×96, piksel ×1.
Poprzednie wersje: art/v3/src/crystals_stare/ (runda1, runda2). Użycie: python3 art/v3/gen_crystal_icons.py [katalog]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from gen_perk_pick_icons import ROOT, TOK, tidy, tokens

N, ZOOM, MAX, K = 64, 2, 59, 16
OUT = {
    "quartz": "assets/sprites/v3/resources/crystalQuartz.png",
    "garnet": "assets/sprites/v3/cellar/icon_crystal_garnet.png",
    "onyx": "assets/sprites/v3/resources/crystalOnyx.png",
    "opal": "assets/sprites/v3/resources/crystalOpal.png",
}
SHOP = {"quartz": "assets/ui/shop/item_quartz.png", "garnet": "assets/ui/shop/item_garnet.png"}
SHOP_N, SHOP_MAX = 96, 84


# rdzawe pęknięcia Kwarcu na arkuszu → chłodne szarości, jak na ikonie perka z kryształem
GREY = {"alarm": "flesh-dark", "blood": "flesh-dark", "scab": "ash-light", "scab-dark": "ash-light", "scab-deep": "panel"}


def finish(px, on, n=N):
    """Obrys 2 px void wokół (razem z konturem tuszu z rysunku ok. 3 px – jak na ikonach perków)."""
    h, w = on.shape
    a = np.zeros((n, n, 4), np.uint8)
    y, x = (n - h) // 2, (n - w) // 2
    a[y:y + h, x:x + w][on] = np.dstack([tidy(px, on), np.full(on.shape, 255, np.uint8)])[on]
    near = np.asarray(Image.fromarray(a[..., 3]).filter(ImageFilter.MaxFilter(3))) > 0
    q = np.pad(near, 1)
    a[(near | q[:-2, 1:-1] | q[2:, 1:-1] | q[1:-1, :-2] | q[1:-1, 2:]) & (a[..., 3] == 0)] = TOK["void"] + (255,)
    return Image.fromarray(a)


def from_sheet(col, row, gain, swap=None, n=N, most=MAX):
    """Ikona z arkusza towarów (4×3, tło-klucz zielone)."""
    a = np.asarray(Image.open(ROOT / "art/v3/src/shop_items_wzorzec.png").convert("RGB")).astype(float)
    h, w = a.shape[:2]
    a = a[row * h // 3:(row + 1) * h // 3, col * w // 4:(col + 1) * w // 4]
    spill = np.clip((a[..., 1] - np.maximum(a[..., 0], a[..., 2])) / 255, 0, 1)
    al = np.clip(1 - (spill - .08) / .5, 0, 1)
    rgb = np.where((al < 1)[..., None], np.array(TOK["void"], float), a)
    ys, xs = np.where(al > .5)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    k = most / max(box[2] - box[0], box[3] - box[1])
    size = (round((box[2] - box[0]) * k), round((box[3] - box[1]) * k))

    def fit(v):
        return np.asarray(Image.fromarray(v.astype(np.float32)).crop(box).resize(size, Image.BOX))
    alpha = fit(al)
    small = np.dstack([fit(rgb[..., c] * al) / np.maximum(alpha, .01) for c in range(3)])
    px = tokens(small, gain)
    for old, new in (swap or {}).items():
        px[(px == TOK[old]).all(2)] = TOK[new]
    return finish(px, alpha > .5, n)


class Ink:
    """Rysunek tuszem w dużej skali (jednostka = piksel ikony), potem zmniejszenie i najbliższy token."""

    def __init__(self):
        self.im = Image.new("RGBA", (N * K, N * K))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, tok, *pts):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=TOK[tok] + (255,))

    def oval(self, tok, cx, cy, rx, ry):
        self.d.ellipse([(cx - rx) * K, (cy - ry) * K, (cx + rx) * K, (cy + ry) * K], fill=TOK[tok] + (255,))

    def line(self, tok, w, *pts):
        p = [(x * K, y * K) for x, y in pts]
        self.d.line(p, fill=TOK[tok] + (255,), width=round(w * K), joint="curve")
        for x, y in p:
            r = w * K / 2
            self.d.ellipse([x - r, y - r, x + r, y + r], fill=TOK[tok] + (255,))

    def done(self, *allowed):
        a = np.asarray(self.im).astype(np.float32)
        al = np.asarray(Image.fromarray(a[..., 3]).resize((N, N), Image.BOX)) / 255
        rgb = np.dstack([np.asarray(Image.fromarray(a[..., c] * a[..., 3] / 255).resize((N, N), Image.BOX))
                         / np.maximum(al, .01) for c in range(3)])
        pal = np.array([TOK[t] for t in allowed], float)
        px = pal[((rgb[:, :, None] - pal) ** 2).sum(3).argmin(2)].astype(np.uint8)
        return finish(px, al > .5)


def octa(x0, y0, x1, y1, k):
    return [(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)]


def onyx():
    """Szlif schodkowy, lekko pochylony: ciemne fasety, jeden jasny pas łamiący się na stopniach."""
    p = Ink()
    o, m, t = octa(9, 3, 55, 61, 13), octa(15, 9.5, 49, 54.5, 10), octa(21, 16, 43, 48, 7)
    outer = ("ash-light", "panel", "void-2", "iron-shadow", "void-2", "void-2", "ash-light", "flesh-dark")
    inner = ("panel", "wall-seam", "iron-shadow", "void-deep", "iron-shadow", "wall-seam", "panel", "ash-light")
    for ring, a, b in ((outer, o, m), (inner, m, t)):
        for i in range(8):
            p.poly(ring[i], a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i])
    p.poly("void-2", *t)
    p.poly("void-deep", (43, 24), (43, 41), (36, 48), (28, 48))
    # odbicia: jasne kliny przy krawędziach stopni, ciemniejsze połówki faset
    p.poly("flesh", o[7], o[0], (22.4, 5.4), (11.2, 16.6))
    p.poly("flesh-dark", (24, 3), (39, 3), (36, 6), (24, 6))
    p.poly("panel", (9, 33), (9, 48), (15, 44.5), (15, 38))
    p.poly("panel", (55, 40), (55, 48), (42, 61), (41, 57.5), (51.5, 46))
    p.poly("ash-light", (53.4, 42), (53.4, 47.2), (44, 56.6), (43.4, 55), (51.8, 46))
    p.poly("wall-seam", (21, 41), (28, 48), (36, 48), (24, 38))
    # jasny pas: na tafli prosty, na każdym stopniu przesunięty
    p.poly("bone", (21, 33), (43, 22), (43, 29), (21, 40))
    p.poly("bone-shade", (21, 37.6), (43, 26.6), (43, 29), (21, 40))
    p.poly("bone-shade", (15, 38), (21, 33), (21, 40), (15, 44.5))
    p.poly("flesh", (9, 40), (15, 38), (15, 44.5), (9, 47))
    p.poly("flesh", (43, 22), (49, 17.8), (49, 24), (43, 29))
    p.poly("flesh-dark", (49, 17.8), (55, 16), (55, 22), (49, 24))
    p.line("flesh-dark", 1.0, (22, 43.6), (42.4, 33.4))
    for i in range(8):
        p.line("void", 1.0, o[i], t[i])
    p.line("void", 1.1, *m, m[0])
    p.line("void", 1.1, *t, t[0])
    # krawędzie od światła i połysk na tafli
    p.line("flesh", .9, (22.3, 31), (22.3, 23.6), (28.6, 17.3), (35, 17.3))
    p.poly("bone", (29.4, 19), (34.6, 19), (24, 29), (24, 24.4))
    p.poly("bone-shade", (37, 19), (39, 19), (31, 26.4), (28.6, 27.6))
    p.line("bone", 1.1, (12, 15.6), (20, 7.6))
    p.line("bone-shade", 1.0, (25.6, 5), (33, 5))
    p.line("void", 1.3, *o, o[0])
    return p.done("void", "void-deep", "iron-shadow", "void-2", "wall-seam", "panel", "ash-light", "flesh-dark", "flesh",
                  "bone-shade", "bone")


def ring(cx, cy, rx, ry, tilt, k=1.0, dx=0.0, dy=0.0, frm=0, to=360, step=4):
    """Punkty pochylonej elipsy od kąta `frm` do `to` (0 = góra, zgodnie z zegarem)."""
    t, a = np.radians(np.arange(frm, to + .1, step)), np.radians(tilt)
    u, v = rx * k * np.sin(t), -ry * k * np.cos(t)
    return list(zip(cx + dx + u * np.cos(a) - v * np.sin(a), cy + dy + u * np.sin(a) + v * np.cos(a)))


def opal():
    """Owalny kaboszon: fasetowany rant dookoła mlecznej kopuły, w głębi kilka wąskich błysków wzdłuż łuku."""
    p = Ink()
    base = (32, 32, 24.5, 30, 24)

    def shape(tok, k, dx=0.0, dy=0.0):
        p.poly(tok, *ring(*base, k, dx, dy))
    shape("void", 1.0)
    # rant z 12 faset: jasne od lewej-góry, ciemne od prawego dołu
    tones = ("flesh", "flesh-dark", "ash-light", "panel", "ash-light", "panel", "ash-light", "flesh-dark", "flesh",
             "bone-shade", "bone", "bone-shade")
    for i, tok in enumerate(tones):
        p.poly(tok, *ring(*base, .95, frm=i * 30 - 24, to=i * 30 + 6, step=5),
               *ring(*base, .76, frm=i * 30 - 24, to=i * 30 + 6, step=5)[::-1])
    for i in range(12):
        p.line("void", .8, ring(*base, .97, frm=i * 30 + 6, to=i * 30 + 6)[0], ring(*base, .76, frm=i * 30 + 6, to=i * 30 + 6)[0])
    shape("void", .795)
    # kopuła: płaskie stopnie przesunięte ku światłu
    shape("flesh-dark", .74)
    shape("flesh", .69, -.9, -.9)
    shape("bone-shade", .60, -2.0, -2.2)
    shape("bone", .36, -5.2, -6.2)
    # światło odbite na dolnym brzegu kopuły
    p.line("bone-shade", 1.0, *ring(*base, .68, frm=118, to=168, step=5))
    # iskry w głębi: drobne romby, rozrzucone wzdłuż łuku od światła
    for x, y, r, dark, lit in ((40, 25.5, 2.3, "blood", "alarm"), (34.5, 32, 3.0, "blood", "alarm"),
                               (42.5, 34, 1.7, "blood", "alarm"), (36.5, 41, 2.3, "blood", "alarm"),
                               (27.5, 41.5, 1.8, "blood", "alarm"), (27, 34, 1.9, "grace-dark", "grace")):
        p.poly(dark, (x, y - r * 1.3), (x + r, y), (x, y + r * 1.3), (x - r, y))
        p.poly(lit, (x, y - r * 1.3), (x + r * .3, y), (x, y + r * .5), (x - r, y))
    # ostry refleks kopuły: okno z przerwą
    p.poly("bone", (20.5, 25), (24.5, 18), (30, 14.2), (32, 16.6), (26.6, 21), (23, 27.4))
    p.line("flesh", .9, (22.4, 29.6), (25.6, 23.4), (32.6, 17.6))
    return p.done("void", "panel", "ash-light", "flesh-dark", "flesh", "bone-shade", "bone", "blood", "alarm", "grace",
                  "grace-dark")


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    ok = {v + (255,) for v in TOK.values()}
    for name, make in (("quartz", lambda: from_sheet(1, 2, 1.0, GREY)), ("garnet", lambda: from_sheet(1, 1, 1.35)),
                       ("onyx", onyx), ("opal", opal)):
        im = make()
        cols = [c for _, c in im.getcolors(9999) if c[3]]
        assert set(cols) <= ok, f"{name}: kolor spoza palety"
        print(name, im.getbbox(), len(cols), "barw")
        im.resize((N * ZOOM, N * ZOOM), Image.NEAREST).save(out / f"{name}.png" if out else ROOT / OUT[name], optimize=True)
    for name, args in (("quartz", (1, 2, 1.0, GREY)), ("garnet", (1, 1, 1.35))):
        im = from_sheet(*args, n=SHOP_N, most=SHOP_MAX)
        im.save(out / f"item_{name}.png" if out else ROOT / SHOP[name], optimize=True)


if __name__ == "__main__":
    main()
