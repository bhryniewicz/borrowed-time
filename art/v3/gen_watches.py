#!/usr/bin/env python3
"""Zegarek zamiast klepsydry (autor 24.12.2026: czas pokazujemy zegarkiem) – podmiana plików pod tymi samymi `id`.
Jedna rodzina: kieszonkowy, koronka z uszkiem, jasna tarcza, wskazówki na czwartą (jak stempel Nadgodzin i wielki bęben).
Oryginały klepsydr: art/v3/src/klepsydry_archiwum/ (z nich brane są tła ikon Kajdan i ramka `chip_slow_sand`).

  --symbol   symbol automatu (reel_sym_hourglass) + źródło dla art/anim_v3/reels_symbole.py + ikona wygranej 40×40
  --male     mały zegarek przy kosztach czasu (ui_hourglass_small)
  --perki    icon_perk_* (komórka 3 px) i perk_pick_icon_* (1 px): slow_grains, turned_glass
  --tusz     ilustracje tuszem: icon_marked, chip_slow_sand, icon_shackle_heavy_sand, icon_shackle_short_fuse
  --teczka   pieczęć i odcisk Chciwości (level_case_seal_4, level_case_mark_4; rysunek w gen_level_cases.py)
  --out=<katalog>  tylko podgląd: płasko do katalogu (z --symbol także warianty a–c)
Użycie (z katalogu repo): python3 art/v3/gen_watches.py --symbol … ; potem godot --headless --import"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_drum_symbols import KEYS, TOK, Art  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OLD = ROOT / "art/v3/src/klepsydry_archiwum"
STEEL = "WAaafFb"
BRASS = "AafFFbB"
RED = "SDDrrR"


def save(im: Image.Image, path: str) -> None:
    out = [a[6:] for a in sys.argv if a.startswith("--out=")]
    f = Path(out[0]) / Path(path).name if out else ROOT / path
    f.parent.mkdir(parents=True, exist_ok=True)
    im.save(f, optimize=True)
    print(f)


def rgb(name: str) -> tuple:
    return tuple(int(TOK[name][i:i + 2], 16) for i in (1, 3, 5))


def cells(a: Art) -> Image.Image:
    """Rysunek z obrysem `void`, 1 komórka = 1 px, kadr do treści."""
    ys, xs = np.where(a.c != ".")
    c = np.pad(a.c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 1, constant_values=".")
    out = np.zeros(c.shape + (4,), np.uint8)
    out[nd.binary_dilation(c != ".", np.ones((3, 3)))] = rgb("void") + (255,)
    for k, t in KEYS.items():
        out[c == k] = rgb(t) + (255,)
    return Image.fromarray(out, "RGBA")


def polar(x, y, deg, r):
    t = math.radians(deg)
    return x + math.sin(t) * r, y - math.cos(t) * r


def dial(a: Art, x, y, r, rim=2.2, ramp=STEEL, face="B", shade="b", turn=0.0, hands=((0, .72, 1.3), (120, .56, 1.6)),
         ticks=4, second=None, tick="f", tick_w=1.0, ring=True):
    """Koperta i tarcza; kąty wskazówek od koronki, `turn` obraca cały zegarek."""
    a.solid(a.ell(x, y, r, r), ramp, max(2.2, rim * 1.3))
    q = r - rim
    if ring:
        a.fill(a.ell(x, y, q, q), "V")
        q -= 1
    a.fill(a.ell(x, y, q, q), shade)
    a.fill(a.ell(x, y, q, q) & a.ell(x - q * .09, y - q * .09, q * .93, q * .93), face)
    for i in range(ticks):
        d = turn + 360 / ticks * i
        w = tick_w if i % (ticks // 4) == 0 else tick_w * .7
        a.fill(a.line([polar(x, y, d, q * .97), polar(x, y, d, q * (.76 if i % (ticks // 4) == 0 else .86))], w), tick)
    if second is not None:
        a.fill(a.line([polar(x, y, turn + second, q * .78), polar(x, y, turn + second + 180, q * .18)], max(1, tick_w * .8)), "r")
    for d, k, w in hands:
        a.fill(a.line([(x, y), polar(x, y, turn + d, q * k)], w), "V")
    return q


def crown(a: Art, x, y, r, k=1.0, turn=0.0, ramp=STEEL + "B"):
    """Koronka i uszko na brzegu koperty pod kątem `turn`."""
    p = lambda d, u: (polar(x, y, turn, d)[0] + math.cos(math.radians(turn)) * u,  # noqa: E731
                      polar(x, y, turn, d)[1] + math.sin(math.radians(turn)) * u)
    lx, ly = polar(x, y, turn, r + 3.9 * k)
    a.solid(a.ell(lx, ly, 3.4 * k, 3.1 * k) & ~a.ell(lx, ly, 1.5 * k, 1.3 * k), ramp, 1.6 * k)
    a.solid(a.poly(p(r - .6, -2.4 * k), p(r + 1.9 * k, -2.4 * k), p(r + 1.9 * k, 2.4 * k), p(r - .6, 2.4 * k)), ramp, 1.6 * k)


RING = """
..bBb..
.bVVVf.
.bVVVf.
.FbFff.
.VbFfV.
"""
RING_S = """
.bBb.
bVVVf
bVVVf
.bFf.
"""


# ---------------------------------------------------------------- symbol automatu (28×28 komórek po 3 px)
SYM_R = 8.5  # promień koperty (24.12.2026, autor: minimalnie mniejszy; było 9.5 → 21 → 19 komórek szerokości)
SYM_NUDGE = (2, 0)  # px: 19 komórek nie ma środka w siatce 3 px, kafel leży 0,5 px na prawo (jak w gen_symbols_pixel)


def sym_a() -> Art:  # sam zegarek, największa tarcza
    a = Art(28, 30)
    dial(a, 13.5, 17.5, SYM_R, 2.0, hands=())
    a.put(10, 4, RING)
    a.fill(a.box(13, 13, 14, 18), "V")
    a.fill(a.line([(13.5, 17.5), (17, 19.7)], 1.6), "V")
    return a


def symbol_image(a: Art) -> Image.Image:
    """Symbol 84×84: rysunek na płótnie 28×28 komórek + przesunięcie SYM_NUDGE."""
    im = place(cells(a), 28, 28, 3)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, SYM_NUDGE)
    return out


def sym_b() -> Art:  # łańcuszek z prawej, jak na wielkim bębnie i stemplu
    a = Art(30, 30)
    a.chain([(14, 6), (18, 5), (22, 7), (24, 11), (24, 15)], 3)
    dial(a, 10.5, 17.5, 8.7, 1.8, hands=())
    a.put(7, 4, RING)
    a.fill(a.box(10, 12, 11, 18), "V")
    a.fill(a.box(10, 17, 12, 19), "V")
    a.fill(a.line([(10.5, 17.7), (15, 20.2)], 1.5), "V")
    return a


def sym_c() -> Art:  # przechylony, czerwony sekundnik, łańcuszek w dół
    a = Art(34, 34)
    x, y, t = 13.5, 19.5, 28
    a.chain([(21, 10), (24, 13), (25, 18), (24, 22)], 3)
    crown(a, x, y, 8.8, .7, t)
    dial(a, x, y, 9.2, 1.9, turn=t, hands=((0, .8, 1.5), (118, .6, 1.8)), second=235)
    return a


SYMBOLS = {"a": sym_a, "b": sym_b, "c": sym_c}
GAME = "a"


def place(im: Image.Image, w: int, h: int, px: int, at=None) -> Image.Image:
    assert im.width <= w and im.height <= h, (im.size, w, h)
    cv = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    cv.paste(im, at or ((w - im.width) // 2, (h - im.height) // 2))
    return cv.resize((w * px, h * px), Image.NEAREST)


def symbol() -> None:
    preview = any(a.startswith("--out=") for a in sys.argv)
    for k in SYMBOLS if preview else (GAME,):
        im = symbol_image(SYMBOLS[k]())
        if preview:
            save(im, f"sym_hourglass_{k}.png")
        if k == GAME:
            save(im, "assets/ui/reels/sym_hourglass.png")
            save(im, "art/v3/src/reel_symbols_proba_piksel3/sym_hourglass.png")
    a = Art(20, 22)  # ikona przy kwocie wygranej: ten sam zegarek na 20×20 komórek po 2 px
    dial(a, 8.5, 11, 7, 1.5, hands=(), ticks=0, ring=False)
    a.put(6, 0, RING_S)
    a.fill(a.box(8, 6, 9, 12), "V")
    a.fill(a.line([(8.5, 11.4), (11.4, 13.2)], 1.3), "V")
    save(place(cells(a), 20, 20, 2), "assets/anim/reels_winfx/icon_sand.png")


# ---------------------------------------------------------------- mały zegarek przy kosztach
# 7×8 komórek po 8 px: na ekranie 14×16 (×2), 21×24 (×3) i 7×8 (×1) komórka = całe piksele, jak MINI w ClockNiche
SMALL = """
...f...
..fff..
.fBBBf.
fBBVBBf
fBBVBBf
fBBVVBf
.fBBBf.
..fff..
"""


def small() -> None:
    im = Image.new("RGBA", (7, 8), (0, 0, 0, 0))
    for y, r in enumerate(SMALL.strip().split("\n")):
        for x, k in enumerate(r):
            if k != ".":
                im.putpixel((x, y), rgb(KEYS[k]) + (255,))
    save(im.resize((56, 64), Image.NEAREST), "assets/sprites/v3/resources/hourglassSmall.png")


# ---------------------------------------------------------------- perki
def blood_watch(n: int, k: float) -> Art:
    """Klepsydra Krwi: krew napełnia tarczę i kapie z koperty; wskazówki ledwo ruszyły."""
    a = Art(n, n)
    x, y, r = n / 2, n * .55, 11.0 * k
    if k > 1.5:
        crown(a, x, y, r - .5, k, ramp="SDDrFb")
    q = dial(a, x, y, r, 2.4 * k, ramp=RED, hands=(), ticks=0)
    if k <= 1.5:
        a.put(round(x) - 4, round(y - r) - 5, RING)
    yy, xx = np.mgrid[0:n, 0:n] + .5
    face = a.ell(x, y, q, q)
    level = y + q * .12 + np.sin((xx - x) / q * 4.2) * .09 * q
    a.fill(face & (yy > level), "r")
    a.fill(face & (yy > level) & (yy <= level + max(1, k * .9)), "R")
    a.fill(face & (yy > level) & ~a.ell(x - q * .12, y - q * .12, q * .95, q * .95), "D")
    for i in range(12 if k > 1.5 else 4):
        d = i * (30 if k > 1.5 else 90)
        a.fill(a.line([polar(x, y, d, q * .97), polar(x, y, d, q * (.78 if d % 90 == 0 else .87))], max(1, k * .55)),
               "f" if polar(x, y, d, q * .87)[1] < y + q * .1 else "S")
    a.fill(a.line([(x, y), polar(x, y, 0, q * .72)], max(1.1, k * .75)), "V")
    a.fill(a.line([(x, y), polar(x, y, 60, q * .55)], max(1.2, k * 1.0)), "V")
    a.fill(a.ell(x, y, max(1, k * .8), max(1, k * .8)), "V")
    for u, l in ((-.42, 3.4), (.05, 5.6), (.40, 2.6)):  # zacieki z dolnego brzegu
        dx, top = u * r, y + math.sqrt(1 - u * u) * r - 1.4 * k
        w = max(1.6, .95 * k)
        m = a.box(round(x + dx - w / 2), round(top), round(x + dx + w / 2), round(top + l * k * .7))
        m |= a.ell(x + dx, top + l * k * .7, w * .75, w * .95)
        a.fill(m, "r")
        a.fill(m & (xx < x + dx - w * .12) & (yy > top + 1), "R" if k > 1.5 else "r")
    return a


def turned_watch(n: int, k: float) -> Art:
    """Odwrócona Klepsydra: zegarek koronką w dół, dookoła dwie strzałki obrotu."""
    a = Art(n, n)
    x, y, r, t = n / 2, n / 2 - .6 * k, 8.6 * k, 205
    for s in (0, 180):  # strzałki po bokach
        q = [polar(x, y, s + d, r + 3.9 * k) for d in np.linspace(34, 122, 30)]
        arc = a.line(q, 1.9 * k)
        e, n1 = polar(x, y, s + 134, r + 3.9 * k), 124 + s
        head = a.poly(polar(e[0], e[1], n1 + 90, 3.0 * k), polar(*polar(x, y, n1 - 6, r + 3.9 * k), n1, 3.1 * k),
                      polar(*polar(x, y, n1 - 6, r + 3.9 * k), n1 + 180, 3.1 * k))
        a.solid(arc | head, "fFFb", 1.4 * k)
    if k > 1.5:
        crown(a, x, y, r - .2, .85 * k, t)
    dial(a, x, y, r, 1.9 * k, turn=t if k > 1.5 else 180, ramp=RED, ticks=12 if k > 1.5 else 4, tick_w=max(1, k * .55),
         hands=((0, .74, max(1.1, k * .75)), (-120, .54, max(1.4, k * 1.0))))
    if k <= 1.5:
        a.put(round(x) - 4, round(y + r) - 1, "\n".join(RING.strip("\n").split("\n")[::-1]))
    return a


def perks() -> None:
    for name, fn in (("slow_grains", blood_watch), ("turned_glass", turned_watch)):
        im = cells(fn(48, 1.0))
        big = place(im, 42, 42, 3)
        cv = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        cv.paste(big, (1, 1))
        save(cv, f"assets/sprites/scar_tree/icons/icon_perk_{name}.png")
        save(place(cells(fn(96, 2.15)), 80, 80, 1), f"assets/ui/perk_pick/icons/perk_pick_icon_{name}.png")


# ---------------------------------------------------------------- ilustracje tuszem
def ink_watch(size: int, x, y, r, face="bone-shade", rim="flesh", glass=None, hot=None, crack=False, hands=(0, 120), mud=False):
    """Zegarek tuszem jak `icon_special_clockmaker`: gruby czarny kontur, blik z lewej-góry, kropki na tarczy."""
    S = 6
    im = Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = lambda n: rgb(n) + (255,)  # noqa: E731
    E = lambda u, v, q, f: d.ellipse([(u - q) * S, (v - q) * S, (u + q) * S, (v + q) * S], fill=c(f))  # noqa: E731

    def L(p0, p1, w, f, w1=None):
        for i in range(81):
            t = i / 80
            E(p0[0] + (p1[0] - p0[0]) * t, p0[1] + (p1[1] - p0[1]) * t, (w + ((w if w1 is None else w1) - w) * t) / 2, f)

    ry = y - r * 1.38
    E(x + r * .05, y + r * .06, r * 1.19, "ink")
    E(x, ry, r * .46, "ink")
    d.rectangle([(x - r * .34) * S, (y - r * 1.36) * S, (x + r * .34) * S, y * S], fill=c("ink"))
    E(x, ry, r * .30, rim)
    E(x + r * .03, ry + r * .03, r * .19, "ink")
    d.rectangle([(x - r * .17) * S, (y - r * 1.16) * S, (x + r * .17) * S, (y - r * .9) * S], fill=c(rim))
    E(x, y, r, rim)
    E(x + r * .05, y + r * .06, r * .95, "flesh-dark" if rim != "blood" else "scab")
    E(x, y, r * .86, "ink")
    f = Image.new("RGBA", im.size, (0, 0, 0, 0))
    k = im
    im, d = f, ImageDraw.Draw(f)
    q = r * .78
    E(x, y, q, face)
    E(x + r * .16, y + r * .18, q * .95, glass or "flesh")
    E(x - r * .05, y - r * .05, q * .93, face)
    if hot:  # reszta czasu: czerwony wycinek
        d.pieslice([(x - q) * S, (y - q) * S, (x + q) * S, (y + q) * S], hot[0] - 90, hot[1] - 90, fill=c("blood"))
        d.pieslice([(x - q * .9) * S, (y - q * .9) * S, (x + q * .86) * S, (y + q * .86) * S], hot[0] - 90, hot[1] - 90,
                   fill=c("alarm"))
    a = np.asarray(im).copy()
    gr = np.random.default_rng(7)
    n = np.kron(gr.random((size, size)), np.ones((S, S)))
    m = (n > .90) & (a[..., 3] > 0) & (a[..., :3] == rgb(face)).all(-1)
    a[m] = c("flesh" if face != "flesh" else "flesh-dark")
    a[..., 3] = np.where(np.hypot(*(np.mgrid[0:size * S, 0:size * S] / S - np.array([y, x])[:, None, None])) < q, a[..., 3], 0)
    f = Image.fromarray(a, "RGBA")
    k.alpha_composite(f)
    im, d = k, ImageDraw.Draw(k)
    for i in range(12):
        L(polar(x, y, i * 30, q * .94), polar(x, y, i * 30, q * (.72 if i % 3 == 0 else .82)), r * (.075 if i % 3 else .1), "ink")
    L((x, y), polar(x, y, hands[0], q * .74), r * .15, "ink", r * .09)
    L((x, y), polar(x, y, hands[1], q * .52), r * .18, "ink", r * .13)
    if mud:  # zakrzepła krew blokuje wskazówki
        for (u, v, w) in ((.02, .02, .27), (.22, .12, .2), (-.12, .16, .19), (.10, .34, .12), (.10, .48, .08)):
            E(x + u * r, y + v * r, w * r + r * .05, "ink")
        for (u, v, w) in ((.02, .02, .27), (.22, .12, .2), (-.12, .16, .19), (.10, .34, .12), (.10, .48, .08)):
            E(x + u * r, y + v * r, w * r, "blood")
        E(x - r * .07, y - r * .07, r * .08, "alarm")
    else:
        E(x, y, r * .13, "ink")
        E(x, y, r * .07, "alarm")
    if crack:
        p = [polar(x, y, 38, q * .98), polar(x, y, 50, q * .66), polar(x, y, 76, q * .62), polar(x, y, 66, q * .36)]
        for u, v in list(zip(p, p[1:])) + [(p[1], polar(x, y, 20, q * .5)), (p[2], polar(x, y, 96, q * .9))]:
            L(u, v, r * .075, "ink", r * .05)
    for t0 in np.linspace(292, 338, 60):  # blik na kopercie
        u, v = polar(x, y, t0, r * .94)
        E(u, v, r * .035, "bone")
    im = im.resize((size, size), Image.BOX)
    return im


def shift_fill(a: np.ndarray, hole: np.ndarray) -> np.ndarray:
    """Tło pod klepsydrą: ukośne pasy (45°) są stałe wzdłuż przekątnej, więc brakujący piksel bierze barwę z niej."""
    out, n, gr = a.copy(), a.shape[0], np.random.default_rng(3)
    for y, x in np.argwhere(hole):
        hit = [(y + k, x - k) for k in range(-n, n)]
        hit = [(j, i) for j, i in hit if 12 <= j < n - 12 and 12 <= i < n - 12 and not hole[j, i]]
        if hit:
            out[y, x] = a[hit[gr.integers(len(hit))]]
    return out


def shackle(name: str, **kw) -> None:
    src = np.asarray(Image.open(OLD / f"icon_shackle_{name}.png").convert("RGBA"))
    rest = [np.asarray(Image.open(f).convert("RGBA")).astype(int) for f in
            sorted((ROOT / "assets/sprites/v3/years").glob("icon_shackle_*.png"))
            if name not in f.name and "heavy_sand" not in f.name and "short_fuse" not in f.name]
    same = (np.ptp(np.stack(rest + [src.astype(int)]), 0) <= 3).all(-1)  # obręcz jest wspólna dla wszystkich ikon
    lab, _ = nd.label(same)
    chain = lab == lab[116, 128 - 16] if lab[116, 112] else lab == lab[150, 150]
    chain = nd.binary_closing(chain, np.ones((3, 3)))
    yy, xx = np.mgrid[0:192, 0:192]
    hole = (xx >= 54) & (xx < 142) & (yy >= 34) & (yy < 162) & ~chain
    ground = shift_fill(src, hole | (chain & (yy < 165)))
    im = Image.fromarray(ground, "RGBA")
    im.alpha_composite(ink_watch(192, 92, 103, 43, **kw))
    out = np.asarray(im).copy()
    out[chain] = src[chain]
    save(Image.fromarray(out, "RGBA"), f"assets/sprites/v3/years/icon_shackle_{name}.png")


def ink() -> None:
    save(ink_watch(128, 63, 76, 42, rim="blood", hot=(0, 120), crack=True), "assets/sprites/v3/cellar/icon_marked.png")
    src = Image.open(OLD / "chip_slow_sand.png").convert("RGBA")
    d = ImageDraw.Draw(src)
    d.rectangle([19, 14, 108, 113], fill=rgb("void") + (255,))
    src.alpha_composite(ink_watch(128, 63, 73, 35, mud=True))
    save(src, "assets/sprites/v3/e6/chip_slow_sand.png")
    shackle("heavy_sand")
    shackle("short_fuse", rim="blood", hot=(0, 120))


def case() -> None:
    import gen_level_cases as g
    out = [a[6:] for a in sys.argv if a.startswith("--out=")]
    if out:
        g.OUT = Path(out[0])
    g.seal(4)
    g.mark(4)


if __name__ == "__main__":
    for flag, fn in (("--symbol", symbol), ("--male", small), ("--perki", perks), ("--tusz", ink), ("--teczka", case)):
        if flag in sys.argv:
            fn()
