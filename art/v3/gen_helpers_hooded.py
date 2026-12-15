#!/usr/bin/env python3
"""Pomocnicy z arkusza „Gothic Hooded Pixel Sprites” (decyzja autora 22.11.2026) – Spowiednik i Kat.

Użycie:  python3 art/v3/gen_helpers_hooded.py [arkusz.png]   (domyślnie art/v3/src/helpers-hooded-sheet.png)

Wycina obie postacie z jednolitego tła (flood fill od krawędzi po jasności tła, osobno cień pod stopami),
usuwa drobinki i składa formaty pomocników: 144×216 (stopy 4 px nad dołem), -small 64×96 (2 px), -icon 96×96
(głowa i ramiona) oraz hd/ (natywna rozdzielczość arkusza). Obie postacie w jednej skali (jak na arkuszu).
Nadpisuje pliki w assets/sprites/v3/helpers/ (zostają .import/UID) i size/source w data/assets.json.
"""
from __future__ import annotations

import json
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEET = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "art/v3/src/helpers-hooded-sheet.png"
OUT = "assets/sprites/v3/helpers"
BOX = {"confessor": (540, 90, 800, 510), "executioner": (520, 610, 880, 1100)}  # kadry na arkuszu 1310×1200
BG_LO, BG_HI, BG_SAT = 8, 17, 6  # tło: max kanał 8–17, prawie szare
MIN_BLOB = 40  # mniejsze wyspy kryjących pikseli to drobinki tła
ICON_FRAC = 0.45  # bok kwadratu ikony / wysokość postaci
TAG = "nowy styl (22.11.2026): arkusz autora Gothic Hooded Pixel Sprites (art/v3/gen_helpers_hooded.py)"


def _flood(mask: np.ndarray, seeds: list) -> np.ndarray:
    h, w = mask.shape
    out = np.zeros_like(mask)
    q = deque(seeds)
    while q:
        y, x = q.pop()
        if out[y, x] or not mask[y, x]:
            continue
        out[y, x] = True
        if y > 0:
            q.append((y - 1, x))
        if y < h - 1:
            q.append((y + 1, x))
        if x > 0:
            q.append((y, x - 1))
        if x < w - 1:
            q.append((y, x + 1))
    return out


def _blobs(opaque: np.ndarray) -> np.ndarray:
    """Zostawia tylko wyspy kryjących pikseli ≥ MIN_BLOB (4-sąsiedztwo)."""
    seen = np.zeros_like(opaque)
    keep = np.zeros_like(opaque)
    for y, x in zip(*np.where(opaque)):
        if seen[y, x]:
            continue
        comp = _flood(opaque & ~seen, [(y, x)])
        seen |= comp
        if comp.sum() >= MIN_BLOB:
            keep |= comp
    return keep


def cut(box: tuple) -> Image.Image:
    a = np.array(Image.open(SHEET).convert("RGBA").crop(box))
    mx = a[..., :3].max(-1).astype(int)
    mn = a[..., :3].min(-1).astype(int)
    h, w = mx.shape
    border = [(y, x) for x in range(w) for y in (0, h - 1)] + [(y, x) for y in range(h) for x in (0, w - 1)]
    bg = _flood((mx >= BG_LO) & (mx <= BG_HI) & (mx - mn <= BG_SAT), border)
    rows = np.where((~bg).any(1))[0]
    zone = np.zeros_like(bg)
    zone[int(rows.max() - (rows.max() - rows.min()) * 0.06):, :] = True  # cień pod stopami
    bg |= _flood(((mx <= BG_HI) | bg) & zone, [(y, x) for y, x in zip(*np.where(bg & zone))]) & zone
    keep = _blobs(~bg)
    a[~keep, 3] = 0
    im = Image.fromarray(a)
    return im.crop(im.getbbox())


def place(fig: Image.Image, k: float, canvas: tuple, feet: int) -> Image.Image:
    f = fig.resize((round(fig.width * k), round(fig.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", canvas, (0, 0, 0, 0))
    out.alpha_composite(f, ((canvas[0] - f.width) // 2, canvas[1] - feet - f.height))
    return out


def icon(fig: Image.Image, size: int | None) -> Image.Image:
    a = np.array(fig.getchannel("A")) > 128
    top = int(np.where(a.any(1))[0].min())
    mids = [(np.where(a[y])[0].min() + np.where(a[y])[0].max()) / 2
            for y in range(top, top + max(4, fig.height // 8)) if a[y].any()]
    cx = sum(mids) / len(mids)
    s = round(fig.height * ICON_FRAC)
    x0 = round(cx - s / 2)
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.alpha_composite(fig.crop((max(0, x0), top, min(fig.width, x0 + s), top + s)), (max(0, -x0), 0))
    return out.resize((size, size), Image.LANCZOS) if size else out


def main() -> int:
    figs = {n: cut(b) for n, b in BOX.items()}
    tallest = max(f.height for f in figs.values())
    widest = max(f.width for f in figs.values())
    k = min(208 / tallest, 140 / widest)  # 144×216, stopy 4 px nad dołem
    ks = min(92 / tallest, 62 / widest)  # 64×96, stopy 2 px
    files: dict[str, tuple] = {}
    for n, fig in figs.items():
        outs = {f"{OUT}/helper-{n}.png": place(fig, k, (144, 216), 4),
                f"{OUT}/helper-{n}-small.png": place(fig, ks, (64, 96), 2),
                f"{OUT}/helper-{n}-icon.png": icon(fig, 96),
                f"{OUT}/hd/helper-{n}-hd.png": fig,
                f"{OUT}/hd/helper-{n}-icon-hd.png": icon(fig, None)}
        for p, im in outs.items():
            im.save(ROOT / p)
            files[p] = list(im.size)
            print(f"{p} {im.size}")
    mpath = ROOT / "data/assets.json"
    man = json.loads(mpath.read_text(encoding="utf-8"))
    for a in man["assets"]:
        if a.get("file") in files:
            a["size"] = files[a["file"]]
            a["source"] = f"{TAG} · {Path(a['file']).name}"
    mpath.write_text(json.dumps(man, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
