#!/usr/bin/env python3
"""Malowanie znaków bossa 7: python3 fx.py <katalog z render.mjs> [--gra]  → boss_fx_triple_seven_*.png
frame 512, reel (3 symbole jeden pod drugim: moneta, młot, siódemka, 192×576), hammer 384, chip (4 obroty 96×96), open 384, icon 96."""
import sys
from pathlib import Path
import cv2
import numpy as np
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[5]
sys.path.insert(0, str(HERE.parents[1] / "kit"))
from paint import brush, noise, ss, gb  # noqa: E402
ID = "boss_fx_triple_seven"


def painted(src, name, halo=(0.1, 0.05, 0.75), k=0.45):
    """Pędzel postaci na bryle; brzeg z ręki, ciemny obrys i lekki żar tam, gdzie bryła świeci."""
    im = cv2.imread(str(src / f"{name}.png"), cv2.IMREAD_UNCHANGED)[..., [2, 1, 0, 3]].astype(np.float32) / 255
    im[..., :3] *= im[..., 3:]
    h, w = im.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    X, Y = xx / 100, yy / 100
    im = cv2.remap(im, xx + (noise(X, Y, .7, 51) - .5) * 14, yy + (noise(X, Y, .7, 52) - .5) * 14, cv2.INTER_LINEAR)
    c = im[..., :3] * (.80 + .4 * noise(X, Y, 1.4, 5) + .16 * noise(X * .5, Y, .2, 6))[..., None]
    lum = c.mean(2)
    c *= (1 - np.clip((gb(lum, 9) - lum) * 1.6, 0, .4))[..., None]
    im = np.dstack([c, im[..., 3]]).astype(np.float32)
    b = brush(im, X, Y)
    im = np.clip(b * .72 + im * .28, 0, 1)
    glow = np.clip(im[..., 0] - .62, 0, 1) * 2.2
    im[..., :3] = np.clip(im[..., :3] + gb(glow, 20)[..., None] * np.float32([.5, .12, .08]) * im[..., 3:], 0, 1)
    dk = np.clip(gb(im[..., 3], 10) * 1.25, 0, 1) * .8
    red = gb(np.clip(glow * im[..., 3], 0, 1), 46) * k
    under = np.dstack([np.float32([.07, .04, .06]) * dk[..., None] + np.float32([.75, .1, .1]) * red[..., None], np.clip(dk + red, 0, 1)])
    return np.clip(im + under * (1 - im[..., 3:]), 0, 1).astype(np.float32)


def fit(im, w, h=None):
    return cv2.resize(im, (w, h or w), interpolation=cv2.INTER_AREA)


def save(path, im):
    a = im[..., 3:]
    c = np.where(a > .004, im[..., :3] / np.maximum(a, .004), 0)
    cv2.imwrite(str(path), (np.dstack([np.clip(c, 0, 1)[..., ::-1], a]) * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])


def main(src, game):
    frame = painted(src, "frame")
    syms = [painted(src, n, k=0) for n in ("coin", "sym_hammer", "sym_seven")]
    reel = np.vstack([np.pad(fit(s, 164), ((14, 14), (14, 14), (0, 0))) for s in syms])
    chips = np.hstack([fit(painted(src, f"chip{i}", k=0), 96) for i in range(4)])
    icon = fit(frame, 96)
    bg = np.zeros_like(icon)
    bg[27:69, 15:81] = (.55, .06, .09, 1)
    icon = icon + bg * (1 - icon[..., 3:])
    s = fit(syms[2], 24)
    for x in (13, 36, 59):
        r = icon[36:60, x:x + 24]
        icon[36:60, x:x + 24] = s + r * (1 - s[..., 3:])
    out = {"frame": fit(frame, 512), "reel": reel, "chip": chips, "icon": icon, "hammer": fit(painted(src, "hammer"), 384),
           "open": fit(painted(src, "open", k=.8), 384), "icon_hammer": fit(syms[1], 96), "icon_seven": fit(syms[2], 96)}
    to = ROOT / "assets/sprites/v3/boss_fx" if game else src
    for k, v in out.items():
        save(to / f"{ID}_{k}.png", v)
        print(k, v.shape[1], v.shape[0])


main(Path(sys.argv[1]), "--gra" in sys.argv)
