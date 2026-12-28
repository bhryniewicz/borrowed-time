#!/usr/bin/env python3
"""Para umiejętności bossa 2: 6 malowanych kłębów w jednym pasku → assets/sprites/v3/boss_fx/boss_fx_iron_stoker_steam.png.
Barwy pary i dymu z ilustracji autora (ciepła szarość, od spodu czerwień żaru). Użycie: python3 fx_steam.py"""
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np

HERE = Path(__file__).resolve()
SRC = HERE.parents[2] / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # same pędzle, bez main()
P = SimpleNamespace(**_ns)
N, S, OUT = 6, 512, 256
DARK, MID, LIGHT, EMBER = map(np.float32, [(92, 56, 60), (158, 112, 108), (226, 196, 184), (190, 74, 52)])
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
YY, XX = np.mgrid[0:S, 0:S].astype(np.float32)


def puff(seed):
    """Kilka zlepionych kul: krycie z ich sumy, światło z góry po lewej, żar od dołu."""
    r = np.random.default_rng(seed)
    depth, light = np.zeros((S, S), np.float32), np.zeros((S, S), np.float32)
    n = P.noise(S, S, 46, seed) * .6 + P.noise(S, S, 17, seed + 50) * .4
    for i in range(9):
        a, d = i / 9 * 2 * np.pi + r.uniform(-.3, .3), (0 if i == 0 else r.uniform(48, 96))
        cx, cy, rad = S / 2 + np.cos(a) * d, S / 2 + np.sin(a) * d * .8, r.uniform(74, 112) if i else 124
        q = np.hypot(XX - cx, YY - cy) / rad + n * .12
        z = np.sqrt(np.clip(1 - q * q, 0, 1)) * rad
        up = z > depth
        light = np.where(up, .5 - (XX - cx) / rad * .28 - (YY - cy) / rad * .5 + n * .06, light)
        depth = np.maximum(depth, z)
    a = ss(4, 84, P.blur(depth, 6))
    lt = np.clip(P.blur(light, 5), 0, 1)
    rgb = DARK + (MID - DARK) * ss(.05, .5, lt)[..., None]
    rgb = rgb + (LIGHT - rgb) * ss(.45, 1, lt)[..., None]
    rgb = rgb + (EMBER - rgb) * (ss(.62, .95, YY / S + n * .05) * .55)[..., None]
    rgb = P.kuwahara(rgb.astype(np.float32), 8, 6.0)
    u, v = P.flow(P.blur(rgb.mean(2), 3), 9)
    rgb = P.smear(rgb, u, v, 9, 1.6)
    ax, ay = P.noise(S, S, 22, seed + 9) * 4, P.noise(S, S, 22, seed + 10) * 4
    a = cv2.remap(a, XX + ax, YY + ay, cv2.INTER_LINEAR, borderValue=0)
    return np.dstack([rgb[..., ::-1], np.clip(a, 0, 1) * 255])


strip = np.hstack([cv2.resize(puff(11 * k + 3).astype(np.float32), (OUT, OUT), interpolation=cv2.INTER_AREA) for k in range(N)])
cv2.imwrite(str(HERE.parents[5] / "assets/sprites/v3/boss_fx/boss_fx_iron_stoker_steam.png"), np.clip(strip + .5, 0, 255).astype(np.uint8))
