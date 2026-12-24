#!/usr/bin/env python3
"""ZASTĘPCZE figury bossów (BossFigure, 24.12.2026): wycięte z istniejących arkuszy autora (demony_20_12,
demony_rangi_20_12) tą samą drogą co Potępieni, rozjaśnione, z obrysem `scab` – żeby odcinały się od tła Piwnicy.
  boss_mini – brute (rogaty mięśniak), boss_main – lucyfer. Docelowo każdy boss dostanie własną ilustrację.
Użycie: python3 art/v3/gen_boss_figures.py && godot --headless --import   → assets/sprites/v3/cellar/boss_*.png
"""
import json

import cv2
import numpy as np
from PIL import Image

import cut_fiend_ranks_20_12 as R
import cut_fiends_20_12 as F

ROOT = F.ROOT
OUT = ROOT / "assets/sprites/v3/cellar"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
LIGHT = 1.3
CELL = 2.7  # px arkusza rang na komórkę figury


def brute(pal):
    cfg = F.CFG["fiend_brute"]
    src = np.asarray(Image.open(F.SRC / cfg["src"]).convert("RGB")).astype(np.float32)
    x0, y0, x1, y1 = cfg["box"]
    c, _, _ = F.logical(src[y0:y1, x0:x1], *cfg["per"])
    fg = F.mask(c)
    return F.recolor(c, fg, F.victim_stats(), pal, True), fg


def lucifer(pal):
    rgb, red = pal
    src = np.asarray(Image.open(R.SRC).convert("RGB")).astype(np.float32)
    cuts = {f: R.cut(src, f) for f in R.FIGS}
    ts = np.percentile(np.concatenate([R.lum(c)[g] for c, g in cuts.values()]), R.Q)
    ts = np.maximum.accumulate(ts + np.arange(len(R.Q)) * 1e-6)
    c, g = cuts["fiend_lucifer"]
    q = R.recolor(c, g, ts, {"red": rgb[red], "body": rgb[~red]})
    h, w = g.shape
    yy = ((np.arange(round(h / CELL)) + 0.5) * CELL).astype(int).clip(0, h - 1)
    xx = ((np.arange(round(w / CELL)) + 0.5) * CELL).astype(int).clip(0, w - 1)
    return q[yy][:, xx], g[yy][:, xx]


def save(name, q, fg):
    q = np.pad(np.clip(q * LIGHT, 0, 255), ((3, 3), (3, 3), (0, 0)))
    m = np.pad(fg, 3).astype(np.uint8)
    cross = cv2.getStructuringElement(cv2.MORPH_CROSS, (3, 3))
    ink = cv2.dilate(m, cross)
    rim = cv2.dilate(ink, cross)
    out = np.zeros(m.shape + (4,), np.uint8)
    out[rim > 0] = [int(TOK["scab"][i:i + 2], 16) for i in (1, 3, 5)] + [255]
    out[ink > 0] = [int(TOK["void"][i:i + 2], 16) for i in (1, 3, 5)] + [255]
    out[m > 0] = np.dstack([q, np.full(m.shape, 255)])[m > 0]
    im = Image.fromarray(out, "RGBA")
    im = im.crop(im.getbbox())
    im.save(OUT / f"{name}.png", optimize=True)
    print(name, im.size)


if __name__ == "__main__":
    palette = F.load_palette()
    save("boss_mini", *brute(palette))
    save("boss_main", *lucifer(palette))
