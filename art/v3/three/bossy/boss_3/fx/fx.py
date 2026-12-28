#!/usr/bin/env python3
"""Malowanie zegara bossa 3: python3 fx.py <katalog z render.mjs> [--gra]

boss_fx_overtime_{dial,hand,pend}.png 384×384 (środek tarczy = środek kadru, wahadło wisi od y = 8) i ikona 96×96.
Pędzle jak w postaci (../paint.py); poświata jest w pliku, żeby zegar był czytelny na ciemnej posadzce.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import paint as P  # noqa: E402

N, ID = 384, "boss_fx_overtime"
GLOW = np.array([1.0, 0.62, 0.42], np.float32)  # BGR, błękit szkła z ilustracji
RAMP = np.float32([[17, 16, 31], [35, 34, 60], [62, 64, 104], [96, 116, 178], [158, 184, 246], [226, 236, 255]]) / 255


def painted(path, halo, gain=1.15):
    im = cv2.imread(str(path), cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    im[..., :3] *= im[..., 3:]
    h, w = im.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = P.field(h, w, 40, 3) * 2.6 + P.field(h, w, 14, 4) * 0.6
    dy = P.field(h, w, 40, 5) * 2.6 + P.field(h, w, 14, 6) * 0.6
    im = cv2.remap(im, x + dx, y + dy, cv2.INTER_LINEAR)
    im = P.daubs(im, 6) * 0.8 + cv2.GaussianBlur(im, (0, 0), 1.2) * 0.2
    a = im[..., 3:]
    c = im[..., :3] / np.maximum(a, 1e-3)
    c = c * (1 + 0.09 * P.field(h, w, 60, 8) + 0.05 * P.field(h, w, 10, 9))[..., None]
    lum = np.clip(c @ np.float32([0.42, 0.3, 0.28]) * gain, 0, 0.999)
    t = lum * (len(RAMP) - 1)
    i = t.astype(int)
    k = P.smooth(t - i, 0.15, 0.85)[..., None]
    c = (RAMP[i] * (1 - k) + RAMP[np.minimum(i + 1, len(RAMP) - 1)] * k)[..., ::-1]
    hot = P.smooth(lum, 0.7, 0.92) * a[..., 0]
    im = np.dstack([c * a, a]).astype(np.float32)
    soft = cv2.GaussianBlur(hot, (0, 0), 22) * 0.9 + cv2.GaussianBlur(hot, (0, 0), 7) * 0.5
    im[..., :3] += (soft * im[..., 3])[..., None] * GLOW * 0.5
    ring = np.clip(soft * halo, 0, 0.6)
    under = np.dstack([GLOW * ring[..., None], ring]).astype(np.float32)
    dark = cv2.GaussianBlur(im[..., 3], (0, 0), 7) * 0.5
    under = P.over(under, np.dstack([np.float32([0.16, 0.07, 0.07]) * dark[..., None], dark]).astype(np.float32))
    return np.clip(P.over(im, under), 0, 1)


def turn(im, deg):
    h, w = im.shape[:2]
    return cv2.warpAffine(im, cv2.getRotationMatrix2D((w / 2, h / 2), -deg, 1), (w, h))


def main(src, game):
    out = {k: painted(src / f"{k}.png", v) for k, v in {"dial": 0.35, "hand": 0.8, "pend": 0.7}.items()}
    icon = P.over(turn(out["hand"], -38), out["dial"])
    out = {k: cv2.resize(v, (N, N), interpolation=cv2.INTER_AREA) for k, v in out.items()}
    out["icon"] = cv2.resize(icon, (96, 96), interpolation=cv2.INTER_AREA)
    to = P.ROOT / "assets/sprites/v3/boss_fx" if game else src
    for k, v in out.items():
        P.save(to / f"{ID}_{k}.png", v)


main(Path(sys.argv[1]), "--gra" in sys.argv)
