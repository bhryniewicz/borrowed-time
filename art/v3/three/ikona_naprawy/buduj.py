#!/usr/bin/env python3
"""Ikona naprawy (icon_repair): bryły z ikona.js (three.js) -> farba -> PNG 128x128 (na ekranie 32 px, x4).

  THREE_DIR=<...>/node_modules/three python3 -B art/v3/three/ikona_naprawy/buduj.py <roboczy> [--bez-renderu] [--gra=a|b|c]
Farba: pędzel Kuwahary, 4-5 płaskich plam z rampy tokenów, falujący tusz (grubszy z prawej i od dołu), gładkie brzegi.
"""
import os
import shutil
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "art/v3"))
from gen_icons_painted import NAMES, color, kuwahara  # noqa: E402

KIT = HERE.parent / "icons_painted"
GAME = ROOT / "assets/ui/phase/icon_repair.png"
OUT, SS, PAD = 128, 6, 6  # px pliku, podpiksele, margines na tusz
RAMPS = {
    "steel": [(0, "ash-light"), (.16, "flesh-dark"), (.36, "flesh"), (.58, "bone-shade"), (.80, "bone")],
    "red": [(0, "scab-dark"), (.18, "scab"), (.42, "blood"), (.76, "alarm")],
    "ink": [(0, "void")],
}
LINE, EDGE = 3.2, 5.4  # tusz wewnątrz i obrys, px pliku


def noise(n, cell, seed):
    g = np.random.default_rng(seed).random((n // cell + 3,) * 2).astype(np.float32)
    return cv2.resize(g, (n, n), interpolation=cv2.INTER_CUBIC) * 2 - 1


def paint(raw, name):
    n = OUT * SS
    lum = np.asarray(Image.open(raw / f"{name}_lum.png").convert("RGBA")).astype(np.float32) / 255
    ids = np.asarray(Image.open(raw / f"{name}_id.png").convert("RGBA")).astype(int)
    on = ids[..., 3] > 127
    ys, xs = np.where(on)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    k = (n - 2 * PAD * SS) / max(y1 - y0, x1 - x0)
    m = np.float32([[k, 0, n / 2 - k * (x0 + x1) / 2], [0, k, n / 2 - k * (y0 + y1) / 2]])
    # drżenie ręki: ten sam falujący przesuw kształtu i części
    gx, gy = np.meshgrid(np.arange(n, dtype=np.float32), np.arange(n, dtype=np.float32))
    wob = lambda a, inter: cv2.remap(cv2.warpAffine(a, m, (n, n), flags=inter), gx + noise(n, 90, 1) * SS * 1.1,  # noqa: E731
                                     gy + noise(n, 90, 2) * SS * 1.1, inter)
    ramp, part = (wob(np.round(ids[..., i] / 8).astype(np.uint8), cv2.INTER_NEAREST) for i in (0, 1))
    on = wob(on.astype(np.uint8), cv2.INTER_NEAREST) > 0
    lum = wob(lum[..., 0], cv2.INTER_LINEAR)
    rgb = np.zeros((n, n, 3), np.float32) + color("void")
    for i in np.unique(ramp[on]):
        a = on & (ramp == i)
        lo, hi = np.percentile(lum[a], (2, 98))
        t = np.clip((lum - lo) / (hi - lo), 0, 1) if hi - lo > .06 else np.full_like(lum, .6)
        t = kuwahara(kuwahara(np.where(a, t, 0).astype(np.float32), a, 5 * SS // 2), a, 2 * SS)
        t = cv2.GaussianBlur(t, (0, 0), SS * .5) + noise(n, 40, 3) * .035
        for start, tok in RAMPS[NAMES[i]]:
            rgb[a & (t >= start)] = color(tok)
    # tusz na granicy części – grubość pływa; obrys grubszy po stronie cienia
    line = np.zeros(on.shape, np.uint8)
    line[:, 1:] |= ((part[:, 1:] != part[:, :-1]) & on[:, 1:] & on[:, :-1]).astype(np.uint8)
    line[1:] |= ((part[1:] != part[:-1]) & on[1:] & on[:-1]).astype(np.uint8)
    near = cv2.distanceTransform(1 - line, cv2.DIST_L2, 5) / SS
    rgb[on & (near < LINE / 2 * (1 + .35 * noise(n, 70, 4)))] = color("void")
    far = cv2.distanceTransform((~on).astype(np.uint8), cv2.DIST_L2, 5) / SS
    low = np.roll(on, (round(SS * 1.6),) * 2, (0, 1))
    solid = on | (far < (EDGE - 1.6) * (1 + .22 * noise(n, 80, 5)))
    solid |= cv2.distanceTransform((~low).astype(np.uint8), cv2.DIST_L2, 5) / SS < EDGE - 1.6
    a = solid.astype(np.float32).reshape(OUT, SS, OUT, SS).mean((1, 3))
    c = (rgb * solid[..., None]).reshape(OUT, SS, OUT, SS, 3).mean((1, 3)) / np.maximum(a, 1e-4)[..., None]
    c[a == 0] = color("void")
    return Image.fromarray(np.dstack([c, a * 255]).round().clip(0, 255).astype(np.uint8), "RGBA")


def main():
    args = sys.argv[1:]
    out = Path(next(a for a in args if not a.startswith("--"))).resolve()
    src, raw = out / "zrodlo", out / "raw"
    if "--bez-renderu" not in args:
        src.mkdir(parents=True, exist_ok=True)
        for f in (KIT / "index.html", KIT / "kit.js", KIT / "render.mjs", HERE / "ikona.js"):
            shutil.copy(f, src)
        subprocess.run(["node", str(src / "render.mjs"), "ikona", str(raw)], check=True, env=os.environ)
    for f in sorted(raw.glob("*_lum.png")):
        name = f.name[:-8]
        im = paint(raw, name)
        im.save(out / f"ikona_{name}.png", optimize=True)
        if f"--gra={name}" in args:
            im.save(GAME, optimize=True)
            print(GAME)


if __name__ == "__main__":
    main()
