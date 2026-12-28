#!/usr/bin/env python3
"""Malowanie dzwonu Komornika: python3 fx.py <katalog z render.mjs> <wynik.png>

Taśma 10 klatek 320×226: 0–8 wychył od lewej do prawej, 9 = dzwon pęknięty (już uderzył albo zamilkł).
Pędzle z ../../../transitions/paint.py (tylko czyta), jak postać (../paint.py).
"""
import sys
from pathlib import Path
from types import SimpleNamespace

import cv2
import numpy as np

SRC = Path(__file__).resolve().parents[3] / "transitions/paint.py"
_ns = {"__name__": "paint_lib", "__file__": str(SRC)}
exec(compile(SRC.read_text().rsplit("\nmain()", 1)[0], str(SRC), "exec"), _ns)  # bez uruchamiania main()
P = SimpleNamespace(**_ns)
W, H = 640, 452
RAMP = np.array([[16, 11, 20], [38, 27, 46], [78, 58, 84], [132, 101, 118], [190, 156, 156], [240, 212, 204]], np.float32)
DEAD = np.array([[12, 10, 14], [24, 20, 28], [42, 37, 47], [62, 56, 66], [84, 77, 86], [112, 103, 110]], np.float32)
CRACK = [(352, 372), (338, 330), (356, 296), (332, 262), (344, 226), (326, 196)]


def paint(im, dead):
    rgb, al = im[..., 2::-1].astype(np.float32), im[..., 3].astype(np.float32) / 255
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    f = lambda cell, seed: P.noise(H, W, cell, seed)
    fill = P.blur(rgb * al[..., None], 8) / (P.blur(al, 8)[..., None] + 1e-3)
    art = rgb * al[..., None] + fill * (1 - al[..., None])
    ax, ay = f(26, 1) * 3 + f(9, 2) * 3, f(26, 4) * 3 + f(9, 5) * 3
    wob = lambda a: cv2.remap(a.astype(np.float32), x + ax.astype(np.float32), y + ay.astype(np.float32), cv2.INTER_LINEAR)
    art, al = wob(art), P.blur(wob(al), 1.4)
    art = P.kuwahara(art, 6, 5.0)
    u, v = P.flow(P.blur(art.mean(2), 3), 10)
    art = P.smear(art, u, v, 4, 1.8)
    lum = art.mean(2) / 255 * 1.35 + P.smear(f(28, 41) * 0.035 + f(9, 42) * 0.035, u, v, 6, 2.5)
    lum *= 1 - 0.35 * (1 - np.clip(P.blur(al, 7) * 2 - 1, 0, 1))
    if dead:
        m = np.zeros((H, W), np.float32)
        for i in range(len(CRACK) - 1):
            cv2.line(m, CRACK[i], CRACK[i + 1], 1.0, 13 - i * 2, cv2.LINE_AA)
        cv2.line(m, CRACK[2], (392, 282), 1.0, 5, cv2.LINE_AA)
        cv2.fillPoly(m, [np.array([(334, 384), (344, 344), (366, 350), (374, 384)])], 1.0)
        m = P.blur(wob(m), 1)
        lum = lum * (1 - m) + np.roll(m, 3, 1) * (1 - m) * 0.25
    t = np.clip(lum, 0, 0.999) * (len(RAMP) - 1)
    i = t.astype(int)
    w = np.clip((t - i - 0.25) / 0.5, 0, 1)[..., None]          # stopnie z miękkim przejściem
    r = DEAD if dead else RAMP
    col = r[i] * (1 - w) + r[np.minimum(i + 1, len(r) - 1)] * w
    if not dead:
        col += (art - art.mean(2, keepdims=True)) * 0.35
    glow = np.clip(P.blur(cv2.dilate(al, np.ones((9, 9))), 4), 0, 1)  # ciemna otoczka, żeby był czytelny na posadzce
    a = np.maximum(al, glow * 0.75)
    col = col * al[..., None] + r[0] * (1 - al[..., None])
    return np.dstack([np.clip(col, 0, 255)[..., ::-1], a * 255])


def main():
    raw = [cv2.imread(str(Path(sys.argv[1]) / f"bell_{i}.png"), -1)[:H] for i in range(9)]
    fr = [paint(im, False) for im in raw] + [paint(raw[4], True)]
    fr = [cv2.resize(a.astype(np.float32), (W // 2, H // 2), interpolation=cv2.INTER_AREA) for a in fr]
    cv2.imwrite(sys.argv[2], (np.hstack(fr) + 0.5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])


main()
