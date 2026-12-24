#!/usr/bin/env python3
"""KARTA MASZYNY M-nn – druk ekranu MASZYNY i nagroda „ZDOBYTO SCHEMAT!” (Grafik, 22.12.2026 – ROBOCZE).

Wyjście (assets/ui/form/), bez tekstów i cienia:
  machine_sheet_{verdict,trial,penance}.png 540×1030 – papier i pasek druków poziomów, małe wydarte zdjęcie z pustą
      halą z lewej u góry (światło w odcieniu rodziny; Maszynę stawia gra), dwie kreski działów; dół pusty – gniazda
      kryształów stawia gra (27.12.2026: karta stojącej Maszyny, bez pola pieczątki),
  machine_sheet_prize.png 540×400 – sam odcinek karty z paskiem i siatką kreślarską pod rysunek tuszem.
Funkcje papieru, rozdarć i brzegu zdjęcia: gen_level_orders.py / gen_work_form.py. Współrzędne = MachineSheet.
Użycie: python3 art/v3/gen_machine_sheet.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

OUT = Path(__file__).resolve().parents[2] / "assets/ui/form"
W, H = 540, 1030  # = MachineSheet.SIZE
PHOTO = (28, 70, 224, 262)  # = MachineSheet.PHOTO
RULES = (378, 550)  # kreski działów: nad parametrami i nad gniazdami kryształów
FLOOR = 0.85  # linia posadzki na zdjęciu
PRIZE_H = 400
PRIZE_XM = 18  # linia marginesu odcinka 4 px bliżej lewej krawędzi (autor 24.12.2026)
SETS = {"verdict": (610, (96, 40, 50)), "trial": (640, (78, 66, 104)), "penance": (670, (98, 92, 104))}


class Sheet(wf.Form):
    TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends
    BAND = (30, 56)  # = MachineSheet.HEAD_Y; 8 px niżej niż na małych drukach (autor 24.12.2026)
    WEAR = 0.26

    def __init__(self, seed, h):
        super().__init__(W, seed, False)
        self.HT, self.HB = h, -60  # bez linijek i stopki


class Prize(Sheet):
    BAND = wf.Form.BAND
    WEAR = 0.0
    TEX = H  # ta sama skala plam co na karcie – niski odcinek nie ma ciemnej chmury na środku


def hall(w, h, seed, tint):
    """Pusta hala: snop światła z góry, zamglony mur, posadzka z plamą światła."""
    xx, yy = lo.grid(w, h)
    u, v = (xx - w / 2) / w, yy / h
    beam = np.clip(1 - np.abs(u) / (0.13 + 0.30 * v), 0, 1) ** 1.1 * (1.0 - 0.35 * v)
    beam *= 0.72 + 0.55 * lo.fbm(w, h, 70, seed)
    rgb = np.array([20, 18, 25.0]) + beam[..., None] * np.array(tint, np.float32)
    wall = (np.minimum(yy % 42, (xx + (yy // 42 % 2) * 46) % 92) < 1.6) & (v < FLOOR)
    rgb *= np.where(wall, 0.80, 1.0)[..., None]
    pool = np.clip(1 - np.hypot(u / 0.42, (v - FLOOR - 0.02) / 0.10), 0, 1) ** 0.8 * (v >= FLOOR - 0.005)
    rgb = np.where((v >= FLOOR)[..., None], rgb * 0.62, rgb) + pool[..., None] * np.array(tint) * 0.95
    rgb *= (1 - 0.45 * np.clip(np.hypot(u * 1.7, (v - 0.5) * 1.3) - 0.45, 0, 1))[..., None]
    rgb += (lo.noise(w, h, 1.6, seed + 2)[..., None] - 0.5) * 8
    return np.clip(rgb / 255, 0, 1)


def with_photo(paper, seed, tint):
    x0, y0, x1, y1 = PHOTO
    m = lo.EDGE_M
    w, h = x1 - x0 + 2 * m, y1 - y0 + 2 * m
    rgb = np.asarray(paper.convert("RGB").crop((x0 - m, y0 - m, x1 + m, y1 + m))) / 255.0
    d = lo.tear(w, h, seed)
    fibre = 1.4 + 5.2 * np.clip(lo.noise(w, h, 13, seed + 1), 0, 1) * np.clip(lo.noise(w, h, 4, seed + 2), 0, 1) ** 0.5
    edge = np.clip(d + 0.5, 0, 1)
    cast = cv2.GaussianBlur(cv2.warpAffine(edge, np.float32([[1, 0, 2], [0, 1, 3]]), (w, h)), (0, 0), 2.0)
    rim = (0.90 + 0.12 * (lo.noise(w, h, 2, seed + 3) - 0.5))[..., None] * np.array([1.0, 0.965, 0.935])
    rgb = rgb * (1 - 0.42 * cast[..., None])
    rgb = rgb * (1 - edge[..., None]) + rim * edge[..., None]
    ink = np.clip(d - fibre + 0.5, 0, 1)[..., None]
    rgb = rgb * (1 - ink) + hall(w, h, seed + 5, tint) * ink
    paper.paste(Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB"), (x0 - m, y0 - m))


def worn(paper, draw_fn, seed):
    """Nadruk o nierównym kryciu."""
    ink = Image.new("RGBA", paper.size, (0, 0, 0, 0))
    draw_fn(ImageDraw.Draw(ink))
    a = np.asarray(ink.getchannel("A")) * np.clip(0.62 + 0.5 * lo.noise(*paper.size, 2, seed), 0, 1)
    ink.putalpha(Image.fromarray(a.astype(np.uint8)))
    paper.alpha_composite(ink)


def main():
    wf.XM = 22  # linia marginesu i pasek jak na drukach poziomów
    for fam, (seed, tint) in SETS.items():
        paper = Sheet(seed, H).paper(H)

        def marks(d):
            for y in RULES:
                d.rectangle([wf.XM + 6, y, W - 22, y + 1], fill=wf.PRINT + (210,))

        worn(paper, marks, seed + 9)
        with_photo(paper, seed + 11, tint)
        lo.torn_ends(paper, seed % 97 + 10).save(OUT / f"machine_sheet_{fam}.png", optimize=True)
        print(f"machine_sheet_{fam}.png")
    wf.XM = PRIZE_XM
    paper = Prize(760, PRIZE_H).paper(PRIZE_H)

    def grid(d):
        for x in range(PRIZE_XM + 18, W - 24, 26):
            d.line([(x, 66), (x, PRIZE_H - 26)], fill=wf.PRINT + (70 if (x - PRIZE_XM - 18) % 130 else 120,))
        for y in range(66, PRIZE_H - 24, 26):
            d.line([(PRIZE_XM + 18, y), (W - 28, y)], fill=wf.PRINT + (70 if (y - 66) % 130 else 120,))

    worn(paper, grid, 714)
    lo.torn_ends(paper, 71).save(OUT / "machine_sheet_prize.png", optimize=True)
    print("machine_sheet_prize.png")


if __name__ == "__main__":
    main()
