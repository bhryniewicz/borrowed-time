#!/usr/bin/env python3
"""Wspólny bęben bonusu i Alembiku (StoneDrum, autor 24.12.2026: bryła bębna bonusu, ale bardziej rozpikselowana,
wyższe tabliczki, proste grube obramowania, same szarości): python3 gen_stone_drum.py → assets/ui/stone_drum/*.png

Komórka = 1 px pliku = 3 px ekranu; tylko tokeny palety.
  tiles.png – trzy pola bębna 90×54 obok siebie: zwykła tabliczka, tabliczka rzadkiej nagrody (nity i podwójna krawędź),
              tabliczka z wykutym X (Alembik). Walec, obręcze i światło dokłada shaders/stone_drum.gdshader.
  frame.png – żelazna rama okna 108×118 z otworem 86×96 i twardym cieniem u góry otworu.
  pawl.png  – zapadka: 7 klatek 26×26 (od −0,2 do 0,42 rad), sworzeń w (18, 13).
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/stone_drum"
P = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
     for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
INK, DEEP, SHADE, VOID, V2, SEAM, PANEL, ASH = (P[k] for k in (
    "ink", "void-deep", "iron-shadow", "void", "void-2", "wall-seam", "panel", "ash-light"))
W, H = 90, 54  # pole
TW, TH, CUT = 68, 46, 5  # tabliczka i ścięty róg
FW, FH, HW, HH = 108, 118, 86, 96  # rama i otwór
PAWL_N, PAWL_S, PIN, ANG = 7, 26, (18, 13), (-.2, .42)
## płaskie plamy kamienia: (x, y, szer., wys., ton)
SPOTS = [(9, 9, 13, 3, SEAM), (13, 12, 6, 2, SEAM), (50, 31, 11, 4, SEAM), (55, 35, 6, 2, SEAM), (8, 29, 5, 6, SEAM),
         (47, 9, 9, 2, ASH), (50, 11, 4, 1, ASH), (16, 36, 7, 2, ASH)]


def octo(w, h, bw, bh, cut, grow=0, step=1):
    """Maska prostokąta bw×bh ze schodkowo ściętymi rogami na środku pola w×h."""
    y, x = np.mgrid[0:h, 0:w]
    dx = np.minimum(x - (w - bw) // 2, (w + bw) // 2 - 1 - x) + grow
    dy = np.minimum(y - (h - bh) // 2, (h + bh) // 2 - 1 - y) + grow
    return (dx >= 0) & (dy >= 0) & (dx // step + dy // step >= (cut + grow) // step)


def shift(m, dx, dy):
    return np.roll(np.roll(m, dy, 0), dx, 1)


def bevel(c, m, up, down, n=1):
    """Krawędź maski: góra i lewa w tonie `up`, dół i prawa w `down`."""
    c[m & ~shift(m, -n, -n)] = down
    c[m & ~shift(m, n, n)] = up


def rivet(c, x, y, s=3):
    c[y - 1:y + s + 1, x - 1:x + s + 1] = VOID
    c[y:y + s, x:x + s] = PANEL
    c[y:y + s - 1, x:x + s - 1] = ASH


def tile(kind):
    c = np.zeros((H, W, 3), np.uint8)
    c[:] = DEEP
    x0, x1 = 7, 83
    for y, t in ((H - 5, VOID), (H - 4, ASH), (H - 3, ASH), (H - 2, PANEL), (H - 1, PANEL), (0, SEAM), (1, V2), (2, VOID)):
        c[y, x0:x1] = t  # gruby pręt na złączu pól
    for x in (17, 42, 67):  # klamry pręta
        c[H - 5:, x - 1:x + 7] = VOID
        c[:3, x - 1:x + 7] = VOID
        c[H - 5:H - 2, x:x + 6] = ASH
        c[H - 2:, x:x + 6] = PANEL
        c[:2, x:x + 6] = SEAM
    oy = 3
    o, m = np.zeros((H, W), bool), np.zeros((H, W), bool)
    body = octo(W, TH + 2, TW, TH, CUT, step=2)
    o[oy - 1:oy + TH + 1] = octo(W, TH + 2, TW, TH, CUT, 1, 2)
    m[oy - 1:oy + TH + 1] = body
    f = np.zeros((H, W), bool)
    f[oy - 1:oy + TH + 1] = octo(W, TH + 2, TW - 10, TH - 10, CUT - 1, step=2)  # wgłębione pole
    c[o] = VOID
    c[m] = PANEL
    bevel(c, m, ASH, SEAM, 2)
    c[f] = PANEL
    ox = (W - TW) // 2
    for x, y, w, h, t in SPOTS:
        s = np.zeros_like(f)
        s[oy + y:oy + y + h, ox + x:ox + x + w] = True
        c[s & f] = t
    bevel(c, f, V2, ASH)
    if kind == "rare":  # druga krawędź i nity w rogach
        g = shift(f, 2, 2) & shift(f, -2, -2)
        c[f & ~g & shift(f, 1, 1) & shift(f, -1, -1)] = SEAM
        bevel(c, g, V2, ASH)
        for x in (ox + 7, ox + TW - 10):
            for y in (oy + 7, oy + TH - 10):
                rivet(c, x, y)
    if kind == "x":
        y, x = np.mgrid[0:H, 0:W]
        u, v = np.abs(x - (W - 1) / 2), np.abs(y - (oy + (TH - 1) / 2))
        q = (np.abs(u - v) <= 3.5) & (np.maximum(u, v) <= 13.5)
        c[shift(q, 1, 1)] = ASH  # bruzda: dolna krawędź łapie światło, górna w cieniu
        c[q] = P["scab"]
        c[q & shift(q, -1, -1) & shift(q, 0, -2)] = P["blood"]
        c[q & ~shift(q, 1, 1)] = P["scab-deep"]
    return c


def frame():
    c, a = np.zeros((FH, FW, 3), np.uint8), np.zeros((FH, FW), bool)
    out = octo(FW, FH, FW, FH, 8, step=2)
    body = octo(FW, FH, FW - 4, FH - 4, 7, step=2)
    lip = octo(FW, FH, HW + 6, HH + 6, 10, step=2)
    hole = octo(FW, FH, HW, HH, 8, step=2)
    a[out & ~hole] = True
    c[out] = VOID
    c[body] = PANEL
    bevel(c, body, ASH, SEAM, 2)
    for x, y, w, h in ((16, 3, 9, 2), (66, 5, 12, 2), (4, 60, 2, 11), (30, 113, 14, 2), (101, 24, 2, 12), (78, 112, 7, 2)):
        c[y:y + h, x:x + w] = SEAM  # kilka płaskich plam
    c[lip] = VOID
    inner = octo(FW, FH, HW + 4, HH + 4, 9, step=2)
    c[inner] = SEAM
    bevel(c, inner, SHADE, ASH)
    edge = octo(FW, FH, HW, HH, 8, 1, 2)
    c[edge] = INK
    for x in (8, FW - 12):  # cztery nity, po jednym w rogu
        for y in (8, FH - 12):
            rivet(c, x, y, 4)
    for i in range(5):  # nacięcie z lewej: linia odczytu
        c[FH // 2 - 5 + i:FH // 2 + 5 - i, 8 + i] = ASH if i < 4 else VOID
    return np.dstack([c, a.astype(np.uint8) * 255])


def pawl():
    """Żelazny kieł na sworzniu; kształt obracany przed rasteryzacją, więc kratka się nie przekrzywia."""
    fr = []
    for i in range(PAWL_N):
        t = -(ANG[0] + (ANG[1] - ANG[0]) * i / (PAWL_N - 1))
        y, x = np.mgrid[0:PAWL_S, 0:PAWL_S].astype(float)
        x, y = x + .5 - PIN[0] - .5, y + .5 - PIN[1] - .5
        u, v = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)

        def shape(g):
            half = np.interp(u, [-16, -13, 0, 1], [.4, 1.8, 4.8, 4.8])
            return ((u > -16 - g) & (u < 1) & (np.abs(v) <= half + g)) | (np.hypot(x, y) <= 5.6 + g)
        m, o = shape(0), shape(1.05)
        c = np.zeros((PAWL_S, PAWL_S, 3), np.uint8)
        c[o] = VOID
        c[m] = PANEL
        c[m & (v < -.6)] = ASH
        c[m & (v > 2.2)] = SEAM
        c[np.hypot(x, y) <= 2.6] = VOID
        c[np.hypot(x + .5, y + .5) <= 1.2] = ASH
        fr.append(np.dstack([c, o.astype(np.uint8) * 255]))
    return np.hstack(fr)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for n, im in (("tiles", np.hstack([tile("plain"), tile("rare"), tile("x")])), ("frame", frame()), ("pawl", pawl())):
        Image.fromarray(im).save(OUT / f"{n}.png", optimize=True)
        print(n, im.shape)
