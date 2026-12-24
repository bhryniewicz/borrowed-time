#!/usr/bin/env python3
"""Karta pracownika na wyborze postaci (Grafik, 22.12.2026, ROBOCZE): ten sam papier, bordowy pasek i oderwana góra
i dół co druki zleceń poziomów (gen_level_orders); trzy układy rubryk (w grze układ 1). Teksty i cień rysuje gra
(CharInfoBody). `sheet` składa też druki działu kadr (gen_credit_hour).

  assets/ui/form/form_worker_1.png  – moc + ładunki w jednej linii, opis, pod linią notka (bez zalet i wad)
  assets/ui/form/form_worker_2.png  – karta personalna: wiersze rubryk, etykiety po lewej
  assets/ui/form/form_worker_3.png  – ładunki dużą liczbą w ramce u góry po prawej, cechy jako lista
  assets/ui/form/form_worker_4.png  – makieta 24.12.2026 „porządek”: moc / ładunki / notka jako trzy działy
  assets/ui/form/form_worker_5.png  – makieta 24.12.2026 „przebudowa”: rubryka ładunków i rubryka uwag

Linie druku (y) muszą zgadzać się ze stałymi w scripts/ui/char_info_body.gd i char_info_drafts.gd (4, 5).
Użycie: python3 art/v3/gen_char_forms.py [numer…]  – bez numerów wszystkie
"""
import sys

import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

W = 600
MARGIN = 22  # linia marginesu – jak na druku poziomu
X0, X1 = MARGIN + 6, W - 22
STRONG, SOFT = wf.PRINT + (210,), wf.PRINT + (150,)


def sheet(w, h, seed, draw=None, margin=MARGIN, band=wf.Form.BAND, wear=0.0):
    """Druk w×h: papier i pasek jak zlecenie poziomu; `seed` – plamy i kształt rozdarcia, `draw` – kreski tuszem."""
    class Blank(wf.Form):
        TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends
        BAND = band
        WEAR = wear

        def __init__(self):
            super().__init__(w, seed, False)
            self.HT, self.HB = h, -60  # bez linijek i stopki – kreski rysuje `draw`

    wf.XM = margin
    img = Blank().paper(h)
    if draw is not None:
        ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        draw(ImageDraw.Draw(ink))
        a = np.asarray(ink.getchannel("A")) * np.clip(0.62 + 0.5 * lo.noise(w, h, 2, seed + 9), 0, 1)  # nierówny druk
        ink.putalpha(Image.fromarray(a.astype(np.uint8)))
        img.alpha_composite(ink)
    return lo.torn_ends(img, seed)


def scrap(w, h, seed):
    """Świstek bez nadruku, oderwany z czterech stron (kwit kredytu)."""
    class Bare(wf.Form):
        TOP = BOT = -14

        def __init__(self):
            super().__init__(w + 80, seed, False)
            self.HT, self.HB = h + 400, -60

    wf.XM = MARGIN
    big = Bare().paper(h + 400)  # kawałek czystego papieru spod nagłówka, bez linii marginesu
    img = big.crop((44, 70, 44 + w, 70 + h))
    img = lo.torn_ends(img, seed).transpose(Image.ROTATE_90)
    return lo.torn_ends(img, seed + 1).transpose(Image.ROTATE_270)


def rule(d, y, x0=X0, x1=X1, col=STRONG):
    d.rectangle([x0, y, x1, y + 1], fill=col)


def one(d):
    rule(d, 362)


def two(d):
    for y in (106, 266, 320, 406, 492):
        rule(d, y)
    d.rectangle([186, 58, 187, 650], fill=SOFT)


def three(d):
    wf.Form._dashes(d, 440, 66, 570, 170)  # pole ładunków
    d.rectangle([X0, 184, X0 + 5, 272], fill=wf.PRINT + (235,))  # wyróżniony akapit mocy
    rule(d, 284)
    rule(d, 360, col=SOFT)
    rule(d, 436)


def four(d):
    rule(d, 326)
    rule(d, 402)


def five(d):
    d.rectangle([438, 72, 570, 184], outline=STRONG, width=2)  # rubryka ładunków
    d.rectangle([438, 72, 570, 102], fill=wf.PRINT + (255,))
    d.rectangle([X0, 358, X1, 578], outline=STRONG, width=2)  # rubryka uwag / cechy
    d.rectangle([X0, 358, X1, 390], fill=wf.PRINT + (255,))


if __name__ == "__main__":
    only = sys.argv[1:]
    for name, h, seed, draw in (("form_worker_1", 620, 211, one), ("form_worker_2", 692, 217, two),
                                ("form_worker_3", 610, 223, three), ("form_worker_4", 620, 211, four),
                                ("form_worker_5", 620, 211, five)):
        if only and name[-1] not in only:
            continue
        img = sheet(W, h, seed, draw)
        img.save(wf.FORM / f"{name}.png", optimize=True)
        print(name, img.size)
