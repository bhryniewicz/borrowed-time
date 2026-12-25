"""Podgląd: python3 podglad.py <kadr gry> <wyjście.png> (z katalogu repo)."""
import math
import sys

from PIL import Image

A = "assets/sprites/v3/roj/fx_chain_lightning"
arc, hit = (Image.open(A + s + ".png") for s in ("", "_hit"))
AR = [arc.crop((i * 256, 0, i * 256 + 256, 96)) for i in range(6)]
HI = [hit.crop((i * 64, 0, i * 64 + 64, 64)) for i in range(6)]
bg = Image.open(sys.argv[1]).convert("RGBA")
X0, Y0, W, H = 420, 290, 460, 300


def link(im, f, a, b):
    """Łuk z zaczepem (0,48)->(232,48) rozciągnięty w długości i obrócony od a do b."""
    d = math.hypot(b[0] - a[0], b[1] - a[1])
    k, an = d / 232, math.atan2(b[1] - a[1], b[0] - a[0])
    c, s = math.cos(an), math.sin(an)
    v = max(.6, min(1, k))                              # krótki skok: niższy łuk, żeby ząbki się nie ścisnęły
    m = (c / k, s / k, -(a[0] * c + a[1] * s) / k, -s / v, c / v, 48 + (a[0] * s - a[1] * c) / v)
    im.alpha_composite(AR[f].transform(im.size, Image.AFFINE, m, Image.NEAREST))


def shot(f):
    """Pułapka -> demon -> następne demony; przeskok co klatkę, trafienie rusza, gdy łuk dojdzie."""
    im = bg.copy()
    pts = [(708, 470), (648, 375), (752, 365), (888, 370)]
    for k in range(3):
        if 0 <= f - k < 6:
            link(im, f - k, pts[k], pts[k + 1])
    for k in range(3):
        if 0 <= f - k - 1 < 6:
            im.alpha_composite(HI[f - k - 1], (pts[k + 1][0] - 32, pts[k + 1][1] - 32))
    return im.crop((560, Y0, 960, Y0 + H))


cv = Image.new("RGBA", (1640, 1900), "#1b1a1d")
cv.alpha_composite(arc, (20, 16))
cv.alpha_composite(hit, (20, 124))
for i in range(4):
    cv.alpha_composite(shot(i + 1), (10 + i * 406, 204))
for n, f in enumerate((1, 3)):
    cv.alpha_composite(AR[f].resize((768, 288), 0), (20 + n * 800, 520))
for i in range(6):
    cv.alpha_composite(HI[i].resize((192, 192), 0), (20 + i * 210, 815))
cv.alpha_composite(shot(2).crop((40, 0, 400, 290)).resize((1080, 870), 0), (20, 1018))
cv.convert("RGB").save(sys.argv[2])
