#!/usr/bin/env python3
"""Maski kamiennych pól automatu – podświetlenia dokładnie w kształcie kamienia (decyzja autora 23.12.2026).

Kształt jest CZYTANY z grafiki ramy (assets/ui/side_panel/…/side-panel-top.png), nie rysowany: ścięte rogi,
wyszczerbienia i jasna krawędź kamienia są takie jak w panelu, co do piksela. Po zmianie ramy – uruchomić ponownie.
Części (biel, barwę daje Pal w grze; ReelCellShape):
  fill – lico kamienia, pełne          glow – światło na licu, 3 progi po 3 px od krawędzi do środka
  halo – żar w szczelinie wokół kamienia (tylko ciemna fuga, nigdy sąsiedni kamień), progi po 3 px
  edge – sama krawędź kamienia (jasny brzeg z grafiki; w wyszczerbieniach słabsza)
Wynik: assets/ui/side_panel/cells/*.png (wiersz = część, kolumna = pole) + pola `cell_size`, `origins` do manifestu.
Użycie: python3 art/v3/gen_reel_cell_masks.py [--podglad KATALOG]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[2]
PANEL = ROOT / "assets/ui/side_panel"
OUT = PANEL / "cells"
PAD = 12  # margines pola wokół lica (cała fuga)
STEP = 3  # siatka progów światła (px)
HALO = [1.0, 0.62, 0.30]
GLOW = [0.55, 0.30, 0.14]
CHIP = 0.6  # krawędź w miejscu wyszczerbienia
PARTS = ["fill", "glow", "halo", "edge"]
EIGHT = np.ones((3, 3), bool)
RAYS = 900  # promienie ze środka pola przy śledzeniu brzegu
DEPTH = 11  # jak głęboko od skosu szukamy jasnego brzegu (px)
CROSS = nd.generate_binary_structure(2, 1)


def lum(path):
    return np.asarray(Image.open(path).convert("L")).astype(int)


def region(mask, c):
    lab, _ = nd.label(mask, CROSS)
    return lab == lab[c[1], c[0]]


def solid(mask):
    """Bez dziur i jednopikselowych wypustek szumu grafiki."""
    return nd.binary_fill_holes(nd.binary_opening(nd.binary_fill_holes(mask), np.ones((3, 3), bool)))


def bright_rim(l, stone, c):
    """Lico = wnętrze jasnego brzegu kamienia: najjaśniejsza zamknięta ścieżka tuż pod skosem (programowanie
    dynamiczne po promieniach), więc przerwy w brzegu nie wyciekają na skos."""
    ang = np.arange(RAYS) * 2 * np.pi / RAYS
    d = np.stack([np.cos(ang), np.sin(ang)], 1)
    t = np.arange(20, 80, 0.5)
    px = lambda r: (np.round(c[1] + d[:, 1] * r).astype(int), np.round(c[0] + d[:, 0] * r).astype(int))
    ins = np.stack([stone[px(r)] for r in t], 1)
    rim = np.array([t[row].max() for row in ins])
    k = np.arange(0, DEPTH, 0.5)
    val = np.stack([np.clip(l[px(rim - q)], 27, 80) - 0.7 * np.clip(l[px(rim - q + 1.5)], 27, 80) for q in k], 1)
    two = np.concatenate([val, val])  # dwa okrążenia – ścieżka się domyka
    cost, back = two[0].copy(), []
    for row in two[1:]:
        opt = np.stack([np.roll(cost, s) - (1e9 if s else 0) * edge(len(k), s) - 3.0 * abs(s) for s in (-1, 0, 1)])
        back.append(opt.argmax(0) - 1)
        cost = opt.max(0) + row
    j = int(cost.argmax())
    path = [j]
    for b in reversed(back):
        j = j - int(b[j])
        path.append(j)
    q = k[np.array(path[::-1])[RAYS // 2:RAYS // 2 + RAYS]]
    q = np.roll(q, RAYS // 2)
    r = rim - q + 0.5
    im = Image.new("1", (l.shape[1], l.shape[0]))
    ImageDraw.Draw(im).polygon([(c[0] + a[0] * v, c[1] + a[1] * v) for a, v in zip(d, r)], fill=1)
    return nd.median_filter(np.asarray(im), 3)


def edge(n, s):
    """Pola, które przy przesunięciu o `s` zawijają się przez brzeg pasa."""
    e = np.zeros(n)
    if s:
        e[0 if s > 0 else -1] = 1
    return e


def slabs(l, rects, bonus):
    """Dla każdego pola: (lico, cały kamień ze skosem, jasna krawędź)."""
    out = []
    for x, y, w, h in rects:
        box = np.zeros(l.shape, bool)
        box[y - 10:y + h + 10, x - 10:x + w + 10] = True
        c = (x + w // 2, y + h // 2)
        if bonus:  # ciemne okno w kościanej ramce: lico = okno + wewnętrzna kreska ramki
            hi = l >= 100
            inner = solid(region(box & ~nd.binary_closing(hi, np.ones((7, 7), bool)), c))
            face = solid(inner | nd.binary_dilation(inner, EIGHT, 2) | (nd.binary_dilation(inner, EIGHT, 4) & hi))
            stone = face
        else:
            stone = solid(region(nd.binary_opening(box & (l >= 32), CROSS), c))
            face = bright_rim(l, nd.median_filter(stone, 9), c)
            stone = stone | face
            hi = l >= 70
        out.append((face, stone, hi & face))
    return out


def build(src, rects, name, bonus):
    l = lum(src)
    cells = slabs(l, rects, bonus)
    stones = np.any([s for _, s, _ in cells], axis=0)
    win = np.zeros(l.shape, bool)
    x0, y0 = min(r[0] for r in rects), min(r[1] for r in rects)
    x1, y1 = max(r[0] + r[2] for r in rects), max(r[1] + r[3] for r in rects)
    win[y0 - 8:y1 + 8, x0 - 8:x1 + 8] = True
    boxes = []
    for face, _, _ in cells:
        ys, xs = np.nonzero(face)
        boxes.append((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    cw = max(b[2] - b[0] for b in boxes) + 2 * PAD
    ch = max(b[3] - b[1] for b in boxes) + 2 * PAD
    sheet = np.zeros((ch * len(PARTS), cw * len(rects)), np.uint8)
    origins = []
    for i, (face, stone, hi) in enumerate(cells):
        din = nd.distance_transform_edt(face)  # głębokość w licu
        dout = nd.distance_transform_edt(~face)
        band = lambda d, a: sum(((d > STEP * k) & (d <= STEP * (k + 1))) * v for k, v in enumerate(a))
        ring = face & (din <= STEP + 0.2)
        others = stones & ~stone
        part = {
            "fill": face * 1.0,
            "glow": face * band(din, GLOW),
            "halo": (win & ~face & ~others) * band(dout, HALO),
            "edge": ring * np.where(nd.binary_dilation(hi, EIGHT), 1.0, CHIP),
        }
        ox, oy = boxes[i][0] - PAD, boxes[i][1] - PAD
        origins.append([int(ox), int(oy)])
        for k, p in enumerate(PARTS):
            sheet[ch * k:ch * (k + 1), cw * i:cw * (i + 1)] = np.round(part[p][oy:oy + ch, ox:ox + cw] * 255)
    OUT.mkdir(exist_ok=True)
    rgba = np.full(sheet.shape + (4,), 255, np.uint8)
    rgba[..., 3] = sheet
    Image.fromarray(rgba, "RGBA").save(OUT / f"{name}.png")
    print(name, json.dumps({"size": [sheet.shape[1], sheet.shape[0]], "cell_size": [int(cw), int(ch)],
                            "origins": origins}), "lica:", [tuple(int(v) for v in b) for b in boxes])
    return cells


def preview(src, cells, path):
    im = np.asarray(Image.open(src).convert("RGB")).copy()
    for face, stone, _ in cells:
        im[face & ~nd.binary_erosion(face)] = (255, 60, 60)
        im[stone & ~nd.binary_erosion(stone) & ~face] = (60, 160, 255)
    a = Image.fromarray(im).crop((95, 225, 425, 585))
    a.resize((990, 1080), 0).save(path)


def main():
    slots = json.loads((PANEL / "v6/side-panel-slots.json").read_text())
    r = [slots[f"reel_{i}"] for i in range(9)]
    tall = [[r[c][0], r[c][1], r[c][2], r[c + 6][1] + r[c + 6][3] - r[c][1]] for c in range(3)]
    for d, rects, name, bonus in (("v6", r, "reel-cells", False), ("bonus", tall, "reel-cells-bonus", True)):
        src = PANEL / d / "side-panel-top.png"
        cells = build(src, rects, name, bonus)
        if "--podglad" in sys.argv:
            preview(src, cells, Path(sys.argv[sys.argv.index("--podglad") + 1]) / f"{name}_kontur.png")


if __name__ == "__main__":
    main()
