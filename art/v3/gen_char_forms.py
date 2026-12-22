#!/usr/bin/env python3
"""Karta pracownika na wyborze postaci (Grafik, 22.12.2026, ROBOCZE): ten sam papier i bordowy pasek co druki
UNDEVIL INC. (gen_work_form.Form); trzy układy rubryk do wyboru autora. Teksty rysuje gra (CharInfoBody).

  assets/ui/form/form_worker_1.png  – moc + ładunki w jednej linii, pod spodem dwie kolumny: zalety | wady
  assets/ui/form/form_worker_2.png  – karta personalna: wiersze rubryk, etykiety po lewej
  assets/ui/form/form_worker_3.png  – ładunki dużą liczbą w ramce u góry po prawej, cechy jako lista

Linie druku (y) muszą zgadzać się ze stałymi w scripts/ui/char_info_body.gd.
Użycie: python3 art/v3/gen_char_forms.py
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_work_form as wf

W = 600
X0, X1 = wf.XM + 6, W - 22
STRONG, SOFT = wf.PRINT + (210,), wf.PRINT + (150,)


class Card(wf.Form):
    def __init__(self, seed):
        super().__init__(W, seed, False)
        self.HT, self.HB = 5000, -5000  # bez linijek i stopki – rubryki rysuje `build`


def build(name, h, seed, draw):
    img = Card(seed).paper(h)
    ink = Image.new("RGBA", (W, h), (0, 0, 0, 0))
    draw(ImageDraw.Draw(ink))
    a = np.asarray(ink.getchannel("A")).astype(float) * (0.72 + 0.4 * wf.pw.pnoise(h, W, 0.8, seed + 9))
    ink.putalpha(Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    img.alpha_composite(ink)
    img.save(wf.FORM / f"{name}.png", optimize=True)
    print(name, img.size)


def double(d, y):
    d.rectangle([X0, y, X1, y + 1], fill=STRONG)
    d.rectangle([X0, y + 4, X1, y + 4], fill=SOFT)


def one(d):
    double(d, 100)
    d.rectangle([X0, 264, X1, 290], fill=wf.PRINT + (235,))  # pasek ZALETY | WADY
    d.rectangle([310, 264, 311, 290], fill=(0, 0, 0, 0))
    d.rectangle([310, 296, 311, 416], fill=SOFT)
    d.rectangle([X0, 424, X1, 425], fill=STRONG)


def two(d):
    ys = [106, 266, 320, 406, 492]
    for y in ys:
        d.rectangle([X0, y, X1, y + 1], fill=STRONG)
    d.rectangle([190, 53, 191, 673], fill=SOFT)
    d.rectangle([X0, 673, X1, 674], fill=STRONG)


def three(d):
    d.rectangle([444, 53, 445, 162], fill=STRONG)  # pole ładunków przy pasku
    d.rectangle([444, 161, X1, 162], fill=STRONG)
    d.rectangle([X0, 176, X0 + 5, 262], fill=wf.PRINT + (235,))  # wyróżniony akapit mocy
    d.rectangle([X0 + 6, 176, X1, 262], fill=wf.PRINT + (26,))
    double(d, 276)
    d.rectangle([X0, 354, X1, 354], fill=wf.RULE + (200,))
    d.rectangle([X0, 428, X1, 429], fill=STRONG)


if __name__ == "__main__":
    build("form_worker_1", 582, 211, one)
    build("form_worker_2", 692, 217, two)
    build("form_worker_3", 574, 223, three)
