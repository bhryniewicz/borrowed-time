#!/usr/bin/env python3
"""Druki PRZYDZIAŁU Ocalonego i ROZPORZĄDZEŃ w stylu druków poziomów (Grafik, 22.12.2026 – ROBOCZE).

Wyjście (assets/ui/form/), 436×764, bez tekstów i cienia:
  fate_sheet_{1,2,3}.png      – los Ocalonego (scripts/ui/survivor_form.gd),
  decree_sheet_{1,2,3,4}.png  – rozporządzenia (scripts/ui/decree_form.gd).
Papier, bordowy pasek, wyrwana góra i dół, brzeg zdjęcia, kreska stopki i przerywane pole pieczątki – funkcje
gen_level_orders.py / gen_work_form.py. Każdy arkusz ma własne plamy i własne rozdarcia. Miejsce zdjęcia jest puste
(przezroczyste): gra wkłada zdjęcie POD arkusz, obszarpany papier je przykrywa.
Użycie: python3 art/v3/gen_fate_decree.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

OUT = Path(__file__).resolve().parents[2] / "assets/ui/form"
W, H = 436, 764  # = SurvivorForm.SIZE
PHOTO = (28, 64, 414, 386)  # = SurvivorForm.PHOTO
FIELD = (117, 588, 325, 706)  # = SurvivorForm.FIELD
FOOT = 206  # kreska stopki: y = H - FOOT + 6
SETS = {"fate_sheet": (3, 300), "decree_sheet": (4, 500)}  # liczba arkuszy, ziarno


class Sheet(wf.Form):
    TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends

    def __init__(self, seed):
        super().__init__(W, seed, False)
        self.HT, self.HB = H, FOOT


def window(paper, seed):
    """Wydarte zdjęcie: cień i jasne włókna na brzegu, w środku otwór (jak lo.photo_edge)."""
    x0, y0, x1, y1 = PHOTO
    m = lo.EDGE_M
    w, h = x1 - x0 + 2 * m, y1 - y0 + 2 * m
    at = (x0 - m, y0 - m)
    rgb = np.asarray(paper.convert("RGB").crop((*at, x1 + m, y1 + m))) / 255.0
    d = lo.tear(w, h, seed)
    fibre = 1.4 + 5.2 * np.clip(lo.noise(w, h, 13, seed + 1), 0, 1) * np.clip(lo.noise(w, h, 4, seed + 2), 0, 1) ** 0.5
    edge = np.clip(d + 0.5, 0, 1)
    cast = cv2.GaussianBlur(cv2.warpAffine(edge, np.float32([[1, 0, 2], [0, 1, 3]]), (w, h)), (0, 0), 2.0)
    rim = (0.90 + 0.12 * (lo.noise(w, h, 2, seed + 3) - 0.5))[..., None] * np.array([1.0, 0.965, 0.935])
    rgb = rgb * (1 - 0.42 * cast[..., None])
    rgb = rgb * (1 - edge[..., None]) + rim * edge[..., None]
    patch = np.dstack([np.clip(rgb, 0, 1), 1 - np.clip(d - fibre + 0.5, 0, 1)])
    paper.paste(Image.fromarray((patch * 255 + 0.5).astype(np.uint8), "RGBA"), at)


def field(paper, seed):
    ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wf.Form._dashes(ImageDraw.Draw(ink), *FIELD)
    a = np.asarray(ink.getchannel("A")) * np.clip(0.62 + 0.5 * lo.noise(W, H, 2, seed), 0, 1)
    ink.putalpha(Image.fromarray(a.astype(np.uint8)))
    paper.alpha_composite(ink)


def main():
    wf.XM = 22  # linia marginesu i pasek jak na drukach poziomów
    for name, (count, base) in SETS.items():
        for n in range(1, count + 1):
            seed = base + n * 23
            paper = Sheet(seed).paper(H)
            field(paper, seed + 9)
            window(paper, seed + 11)
            lo.torn_ends(paper, seed % 97 + 10).save(OUT / f"{name}_{n}.png", optimize=True)
            print(f"{name}_{n}.png")


if __name__ == "__main__":
    main()
