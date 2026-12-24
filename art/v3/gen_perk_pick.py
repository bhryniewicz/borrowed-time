#!/usr/bin/env python3
"""Druki przydziału perka – ekran wyboru 1 z 3 (Grafik, 22.12.2026 – ROBOCZE; docelowo grafika autora).

Wyjście: assets/ui/form/perk_pick_sheet_{1,2,3}.png 436×796 – ten sam papier i bordowy pasek co druki zleceń poziomów
(gen_level_orders.sheets), od razu z wydartym zdjęciem (zamglona ciemność pod ikonę perka), kreską nad stopką
i przerywanym polem pieczątki na środku. Każdy druk ma inaczej wyrwaną górę i dół oraz brzeg zdjęcia. Bez tekstów,
ikony i cienia – to rysuje gra (scripts/ui/perk_pick_form.gd; te same współrzędne).
Użycie: python3 art/v3/gen_perk_pick.py
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

OUT = Path(__file__).resolve().parents[2] / "assets/ui/form"
W, H = 436, 796
PHOTO = (28, 70, 414, 320)  # = PerkPickForm.PHOTO
FIELD = (91, 626, 351, 750)  # = PerkPickForm.FIELD
FOOT = 204  # kreska stopki: y = H - FOOT + 6
SEED = 3  # brzegi inne niż na drukach poziomów


class Order(wf.Form):
    TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends
    BAND = (30, 56)  # = PerkPickForm.HEAD_Y; niżej, żeby nie dotykał oderwanej krawędzi (autor 24.12.2026)
    WEAR = 0.26

    def __init__(self):
        super().__init__(W, 171, False)
        self.HT, self.HB = H, FOOT


def backdrop(w, h, seed):
    """Zimna mgła z plamą światła na środku – jasny perk i ciemny perk mają się od niej odcinać."""
    xx, yy = lo.grid(w, h)
    r = np.hypot((xx - w / 2) / (w * 0.46), (yy - h * 0.46) / (h * 0.66))
    k = np.clip(1 - r, 0, 1) ** 1.2 * (0.72 + 0.5 * lo.fbm(w, h, 60, seed))
    fog = np.clip(yy / h - 0.5, 0, 1) * lo.noise(w, h, 26, seed + 1)
    rgb = np.array([22, 20, 27.0]) + k[..., None] * np.array([66, 60, 84.0]) + fog[..., None] * np.array([40, 35, 50.0])
    rgb += (lo.noise(w, h, 1.5, seed + 2)[..., None] - 0.5) * 7
    return np.clip(rgb / 255, 0, 1)


def with_photo(paper, n):
    x0, y0, x1, y1 = PHOTO
    m = lo.EDGE_M
    w, h = x1 - x0 + 2 * m, y1 - y0 + 2 * m
    rgb = np.asarray(paper.convert("RGB").crop((x0 - m, y0 - m, x1 + m, y1 + m))) / 255.0
    d = lo.tear(w, h, 700 + n * 17)
    fibre = 1.4 + 5.2 * np.clip(lo.noise(w, h, 13, 800 + n), 0, 1) * np.clip(lo.noise(w, h, 4, 820 + n), 0, 1) ** 0.5
    edge = np.clip(d + 0.5, 0, 1)
    cast = cv2.GaussianBlur(cv2.warpAffine(edge, np.float32([[1, 0, 2], [0, 1, 3]]), (w, h)), (0, 0), 2.0)
    rim = (0.90 + 0.12 * (lo.noise(w, h, 2, 840 + n) - 0.5))[..., None] * np.array([1.0, 0.965, 0.935])
    rgb = rgb * (1 - 0.42 * cast[..., None])
    rgb = rgb * (1 - edge[..., None]) + rim * edge[..., None]
    ink = np.clip(d - fibre + 0.5, 0, 1)[..., None]
    rgb = rgb * (1 - ink) + backdrop(w, h, 860 + n * 5) * ink
    out = paper.copy()
    patch = np.dstack([np.clip(rgb, 0, 1), np.ones((h, w))])
    out.paste(Image.fromarray((patch * 255 + 0.5).astype(np.uint8), "RGBA"), (x0 - m, y0 - m))
    return out


def main():
    wf.XM = 22
    paper = Order().paper(H)
    ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wf.Form._dashes(ImageDraw.Draw(ink), *FIELD)
    a = np.asarray(ink.getchannel("A")) * np.clip(0.62 + 0.5 * lo.noise(W, H, 2, 178), 0, 1)
    ink.putalpha(Image.fromarray(a.astype(np.uint8)))
    paper.alpha_composite(ink)
    for n in (1, 2, 3):
        name = f"perk_pick_sheet_{n}.png"
        lo.torn_ends(with_photo(paper, n), SEED + n).save(OUT / name, optimize=True)
        print(name)


if __name__ == "__main__":
    main()
