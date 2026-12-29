#!/usr/bin/env python3
"""Kaptur nad tarczą zegara (31.12.2026): ta sama bryła co w zwykłym panelu (../panel_hood/), ale malowana farbą panelu
bojowego i osadzona ZA łukiem niszy: przycięta do otworu i progu, cień łuku pada na tkaninę, cień postaci na tył niszy.
python3 -B kaptur.py <surowe hood> <surowe panelu> <robocze> <wyjscie>   (woła run.sh; surowe hood: ../panel_hood/render.mjs --out=…)"""
import sys
from pathlib import Path

HOOD, OUT = Path(sys.argv[1]), Path(sys.argv[4])
sys.argv = [sys.argv[0], *sys.argv[2:5]]

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
from scipy import ndimage as nd  # noqa: E402

import pack as P  # noqa: E402

X, Y, W, H = 160, 40, 200, 160   # kadr PanelHood.RECT
NX, NY, NR, SILL = 259, 118, 63.5, 175.5  # otwór niszy i góra progu (px panelu; scene.js)
yy, xx = np.mgrid[0:H, 0:W].astype(float)
px, py = xx + X + .5, yy + Y + .5


def raw(n):
    a = np.asarray(Image.open(HOOD / f"{n}.png").convert("RGBA")).astype(np.float32) / 255
    a[..., :3] *= a[..., 3:]
    k = a.shape[0] // H
    return a.reshape(H, k, W, k, 4).mean((1, 3))


def shift(a, dy, dx, s):
    return nd.gaussian_filter(nd.shift(a, (dy, dx), order=1, mode="nearest"), s)


hole = np.clip(np.minimum(NR - np.hypot(px - NX, py - NY), SILL - py) + .5, 0, 1)
frame = np.asarray(Image.open(OUT / "battle_a_frame.png").convert("RGB")).astype(float)[Y:Y + H, X:X + W]
base, void = raw("hood_base"), raw("hood_void")[..., :3].mean(-1)
void = nd.grey_closing(void, 5)
m = base[..., 3]
lum = np.where(m > .01, base[..., :3].mean(-1) / np.maximum(m, .01), 0)
g = P.GRAIN[Y:Y + H, X:X + W]
# tkanina: tony kamienia, światło z lewej-góry jak na tarczy
side = np.clip(1.08 - .0042 * (px - 200) - .0022 * (py - 60), .55, 1.2)
q = np.clip(lum / np.percentile(lum[(m > .9) & (void < .1) & (hole > .9)], 97), 0, 1.25)
fold = np.clip((q - nd.gaussian_filter(q, 5)) * 8, -1.8, 2.4)    # fałdy: szerokie, czytelne pociągnięcia
t = (1.5 + q ** .8 * 5.2 + fold) * side
t = P.brush(t, m > .5) * .45 + t * .55 + g * .22
arch = 1 - np.clip(shift(hole, 9, 5, 4.5), 0, 1)                # cień łuku na postaci
sill = np.exp(-np.maximum(SILL - py, 0) / 13.0)                 # zagłębienie za progiem
t = (t + 2.0 * np.clip((py - 138) / 14, 0, 1) * m) * (1 - .5 * arch) * (1 - .3 * sill)
deep = np.clip(np.hypot((xx - 100) / 31, (yy - 82) / 40) - .5, 0, 1)
t = t * (1 - void) + (.05 + 1.1 * deep ** 2.2) * void           # pustka twarzy
t = np.rint(t * 1.6) / 1.6
cloth = P.ramp(P.STONE, t)
# tył niszy: ciemny kamień z cieniem postaci
back = 2.1 + g * .5 + P.STAIN[Y:Y + H, X:X + W] * .25 - 1.4 * arch - .9 * shift(m, 5, 6, 5) - .5 * sill
back = P.ramp(P.STONE, np.rint(np.clip(back, .3, 9) * 1.6) / 1.6)
edge = nd.grey_dilation(m, 3) * (1 - m)                          # cienki ciemny obrys, bez jasnej otoczki
back = back * (1 - .75 * edge[..., None])
img = cloth * m[..., None] + back * (1 - m[..., None])
# styk z kamieniem: ciemna spoina po obwodzie otworu
rim = np.clip(1 - np.minimum(NR - np.hypot(px - NX, py - NY), SILL - py) / 2.6, 0, 1)
img = img * (1 - .7 * rim[..., None])
out = np.dstack([img, hole * 255]).clip(0, 255).round().astype(np.uint8)
out[hole <= 0] = 0
Image.fromarray(out, "RGBA").save(OUT / "battle_a_hood.png", optimize=True)

# mapa światła (R pustka, G podszewka i rąbek, B krawędź + poświata na łuku) – poza niszą tylko miękka poświata
fx = np.asarray(Image.open(P.ROOT / "assets/ui/side_panel/hood/hood_fx.png").convert("RGB")).astype(float)
fx = fx.reshape(H, 2, W, 2, 3).mean((1, 3)) / 255
spill = np.clip(nd.gaussian_filter(hole, 9) * 1.25, 0, 1) * (1 - hole) * np.clip((186 - py) / 30, 0, 1)
fx = fx * hole[..., None]
fx[..., 2] = np.maximum(fx[..., 2], spill * .5)
Image.fromarray((fx * 255).round().astype(np.uint8)).save(OUT / "battle_a_hood_fx.png", optimize=True)
Image.fromarray((frame * (1 - hole[..., None]) + img * hole[..., None]).clip(0, 255).astype(np.uint8)).resize((800, 640), 0) \
    .save(P.WORK / "kaptur.png")
