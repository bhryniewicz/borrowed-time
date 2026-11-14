#!/usr/bin/env python3
"""Iskry wbicia wykutego pierścienia w ścianę Piwnicy (Z08, D207; zdarzenie `ring_forged`, Q-282).

Uruchom: python3 art/anim_v3/src/_gen_ring_forge.py → art/anim_v3/src/cellar_ring_forge_sparks.png
Kadr 96×96 (środek 48,48 = punkt wbicia pierścienia), 6 klatek · 20 fps · 1 tik = 300 ms, raz, bez krwi.
Styl v3: tusz – iskry jako krótkie smugi z ciemną obwódką, miękkie krawędzie (rysunek ×4 → LANCZOS), przezroczystość.

  0  uderzenie: biały błysk (gwiazda 4 ramion) – klatka czytelna sama (hit_frame 0, „Ogranicz ruch”)
  1  błysk największy, iskry ruszają (r ≈ 12)
  2  błysk gaśnie, iskry r ≈ 20, pył kamienny
  3  iskry r ≈ 28, stygną (kość → ciało), opadają
  4  iskry r ≈ 34, cieńsze, pył rzednie
  5  żarzące się drobiny r ≈ 37, zanik
Kolory: bone/bone-shade/flesh/flesh-dark/scab + ciepłe odcienie żaru (żarówki Piwnicy); bez alarm i grace.
"""
from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent
S = 4  # nadpróbkowanie
W = H = 96
C = (48 * S, 48 * S)
N = 6

INK = (14, 12, 14)
BONE = (243, 216, 216)
HOT = (255, 238, 214)
EMBER = (236, 178, 120)
FLESH = (177, 139, 139)
FLESH_D = (138, 106, 108)
SCAB = (110, 23, 25)
DUST = (92, 86, 98)

# promień czoła iskier, szerokość smugi (px kadru), długość smugi, kolor rdzenia, alfa
SPARK_R = [0, 11, 20, 28, 34, 37]
SPARK_LEN = [0, 8, 10, 9, 6, 2.5]
SPARK_W = [0, 2.2, 2.0, 1.7, 1.4, 1.3]
SPARK_COL = [HOT, HOT, BONE, EMBER, FLESH, FLESH_D]
SPARK_A = [0, 255, 255, 235, 190, 130]
FLASH_R = [11, 16, 9, 0, 0, 0]
GRAV = 0.25  # opad iskier (px na klatkę²)


def _sparks() -> list[tuple[float, float]]:
    rnd = random.Random(207)
    out = []
    for k in range(14):
        ang = -math.pi * 0.5 + (k / 14.0) * math.tau + rnd.uniform(-0.18, 0.18)
        out.append((ang, rnd.uniform(0.75, 1.05)))
    return out


def _line(d: ImageDraw.ImageDraw, a, b, col, a_, w) -> None:
    d.line([(a[0] * S, a[1] * S), (b[0] * S, b[1] * S)], fill=col + (a_,), width=max(1, round(w * S)))
    r = w * S * 0.5
    for p in (a, b):
        d.ellipse([p[0] * S - r, p[1] * S - r, p[0] * S + r, p[1] * S + r], fill=col + (a_,))


def _star(d: ImageDraw.ImageDraw, r: float) -> None:
    if r <= 0:
        return
    cx, cy = 48, 48
    for scale, col, a in ((1.25, INK, 150), (1.0, BONE, 235), (0.6, HOT, 255)):
        rr = r * scale
        t = max(1.2, rr * 0.22)
        pts = [(cx, cy - rr), (cx + t, cy - t), (cx + rr, cy), (cx + t, cy + t), (cx, cy + rr), (cx - t, cy + t),
               (cx - rr, cy), (cx - t, cy - t)]
        d.polygon([(x * S, y * S) for x, y in pts], fill=col + (a,))


def _dust(d: ImageDraw.ImageDraw, i: int) -> None:
    if i < 2:
        return
    rnd = random.Random(31 + 0)
    for k in range(7):
        ang = math.pi * (0.15 + 0.7 * k / 6.0)  # pył w dół i na boki (spod pierścienia)
        r = 6 + (i - 1) * 4.5 * rnd.uniform(0.8, 1.2)
        x = 48 + math.cos(ang) * r * 1.3
        y = 52 + math.sin(ang) * r * 0.5
        rad = (2.5 + i * 0.9) * S
        a = max(0, 120 - (i - 2) * 30)
        d.ellipse([x * S - rad, y * S - rad, x * S + rad, y * S + rad], fill=DUST + (a,))


def frame(i: int) -> Image.Image:
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    _dust(d, i)
    if i > 0:
        for ang, sp in _sparks():
            r = SPARK_R[i] * sp
            ln = SPARK_LEN[i] * sp
            drop = GRAV * i * i * sp
            head = (48 + math.cos(ang) * r, 48 + math.sin(ang) * r + drop)
            tail_r = max(0.0, r - ln)
            drop_t = GRAV * max(0, i - 1) ** 2 * sp
            tail = (48 + math.cos(ang) * tail_r, 48 + math.sin(ang) * tail_r + (drop + drop_t) * 0.5)
            w = SPARK_W[i]
            _line(d, tail, head, INK, int(SPARK_A[i] * 0.55), w + 1.4)  # obwódka tuszu
            _line(d, tail, head, SPARK_COL[i], SPARK_A[i], w)
            if i <= 2:  # rozżarzony czubek
                _line(d, head, head, HOT, 255, w * 0.9)
            elif i == 5:
                _line(d, head, head, SCAB, 160, w * 0.6)
    _star(d, FLASH_R[i])
    return img.resize((W, H), Image.LANCZOS)


def main() -> None:
    frames = [frame(i) for i in range(N)]
    strip = Image.new("RGBA", (W * N, H), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.paste(f, (i * W, 0))
    p = OUT / "cellar_ring_forge_sparks.png"
    if p.exists() and Image.open(p).convert("RGBA").tobytes() == strip.tobytes():
        print("cellar_ring_forge_sparks: bez zmian")
        return
    strip.save(p, optimize=True)
    print(f"cellar_ring_forge_sparks: zapisano {N} kl. {W}×{H}")


if __name__ == "__main__":
    main()
