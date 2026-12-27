"""Wskazówki zegarka (symbol `hourglass`): rysunek bez wskazówek z build.py + wskazówki pod dowolnym kątem, piksel 1:1.
Kąty w stopniach od koronki, zgodnie z zegarem. (0, 120) = rysunek statyczny."""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
PLAIN = HERE / "zegarek_bez_wskazowek.png"
DIAL = (43.0, 50.0)  # środek tarczy na płótnie 84×84
FACE = 17.8  # promień jasnej tarczy
SS = 8


def _tok():
    import sys
    sys.path.insert(0, str(HERE.parents[2]))
    from gen_perk_pick_icons import TOK as T
    return T


def polar(deg, r):
    t = math.radians(deg)
    return DIAL[0] + math.sin(t) * r, DIAL[1] - math.cos(t) * r


def _mask(polys):
    im = Image.new("L", (84 * SS, 84 * SS))
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon([(x * SS, y * SS) for x, y in p], fill=255)
    return np.asarray(im.resize((84, 84), Image.BOX)) >= 118


def _bar(deg, r0, r1, w):
    c, s = math.cos(math.radians(deg)) * w, math.sin(math.radians(deg)) * w
    (x0, y0), (x1, y1) = polar(deg, r0), polar(deg, r1)
    return [(x0 - c, y0 - s), (x1 - c, y1 - s), (x1 + c, y1 + s), (x0 + c, y0 + s)]


def _hand(deg, r, w0, w1, tail=2.5):
    s = lambda q, w: (polar(deg, q)[0] + math.cos(math.radians(deg)) * w,  # noqa: E731
                      polar(deg, q)[1] + math.sin(math.radians(deg)) * w)
    return [s(-tail, -w0 * .7), s(r * .62, -w1), s(r, -.35), s(r, .35), s(r * .62, w1), s(-tail, w0 * .7)]


def compose(plain, minute=0.0, hour=120.0, smear=0.0, second=None):
    """Zegarek ze wskazówkami; `smear` = smuga za minutową (stopnie), `second` = kąt czerwonego sekundnika."""
    t, a = _tok(), np.asarray(plain).copy()
    yy, xx = np.mgrid[0:84, 0:84] + .5
    face = np.hypot(xx - DIAL[0], yy - DIAL[1]) < FACE
    put = lambda m, c: a.__setitem__(m & face, (*t[c], 255))  # noqa: E731
    for i in range(12):  # kreski godzin
        big = i % 3 == 0
        x, y = polar(i * 30, FACE * (.86 if big else .90))
        r = np.hypot(xx - DIAL[0], yy - DIAL[1])
        near = np.maximum(abs(xx - x), abs(yy - y)) < .75
        put((_mask([_bar(i * 30, FACE * .74, FACE * .93, 1.0)]) & (r < FACE - 1)) if big else near, "void" if big else "flesh")
    if smear > 8:
        for k0, k1, c in ((1.0, 0.0, "bone-shade"), (.5, 0.0, "flesh")):
            arc = [polar(v, FACE * .86) for v in np.linspace(minute - min(smear, 300) * k0, minute - smear * k1, 40)]
            put(_mask([[DIAL, *arc]]), c)
    if second is not None:
        put(_mask([_hand(second, FACE * .86, .8, .6, 5.0)]), "blood")
    put(_mask([_hand(minute, FACE * .84, 1.5, 1.35)]), "void")
    put(_mask([_hand(hour, FACE * .60, 1.7, 1.9)]), "void")
    r = np.hypot(xx - DIAL[0], yy - DIAL[1])
    put(r < 2.7, "void")
    put(r < 1.2, "blood")
    return Image.fromarray(a, "RGBA")


def mini(r, turn, k=1.0):
    """Mały zegarek pokazu wygranej (34×34, środek 17, 17): promień w komórkach 2 px jak w reels_symbole.mini."""
    t, q = _tok(), max(2.4, 2 * r * k)
    c = lambda d, u: (17 + math.sin(math.radians(turn + d)) * u, 17 - math.cos(math.radians(turn + d)) * u)  # noqa: E731
    yy, xx = np.mgrid[0:34, 0:34] + .5
    disc = lambda p, v: np.hypot(xx - p[0], yy - p[1]) < v  # noqa: E731
    out = np.zeros((34, 34, 4), np.uint8)
    put = lambda m, n: out.__setitem__(m, (*t[n], 255))  # noqa: E731
    ear = c(0, q + 3.2)
    solid = disc((17, 17), q + 1) | (disc(ear, 2.6) & ~disc(ear, 1.0)) | disc(c(0, q + 1.2), 1.4)
    grow = solid.copy()
    grow[1:] |= solid[:-1]
    grow[:-1] |= solid[1:]
    grow[:, 1:] |= solid[:, :-1]
    grow[:, :-1] |= solid[:, 1:]
    put(grow, "void")
    put(solid, "flesh")
    put(solid & (xx + yy < 34 - q * .5), "bone-shade")
    put(solid & (xx + yy > 34 + q * .9), "ash-light")
    if q > 4:
        put(disc((17, 17), q - .6), "void")
    put(disc((17, 17), q - 1.4), "bone")
    if q > 4:
        im = Image.new("L", (34 * SS, 34 * SS))
        d = ImageDraw.Draw(im)
        for a, u, v in ((0, .66, 1.3), (120, .48, 1.6)):
            d.line([tuple(p * SS for p in (17, 17)), tuple(p * SS for p in c(a, q * u))], fill=255, width=round(v * SS))
        put(np.asarray(im.resize((34, 34), Image.BOX)) > 110, "void")
    return out
