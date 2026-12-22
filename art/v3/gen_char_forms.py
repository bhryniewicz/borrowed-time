#!/usr/bin/env python3
"""Karta pracownika na wyborze postaci (Grafik, 22.12.2026, ROBOCZE): ten sam papier, bordowy pasek i oderwana góra
i dół co druki zleceń poziomów (gen_level_orders); trzy układy rubryk (w grze układ 1). Teksty i cień rysuje gra
(CharInfoBody). `sheet` składa też druki działu kadr (gen_credit_hour).

  assets/ui/form/form_worker_1.png  – moc + ładunki w jednej linii, pod spodem dwie kolumny: zalety | wady
  assets/ui/form/form_worker_2.png  – karta personalna: wiersze rubryk, etykiety po lewej
  assets/ui/form/form_worker_3.png  – ładunki dużą liczbą w ramce u góry po prawej, cechy jako lista

Linie druku (y) muszą zgadzać się ze stałymi w scripts/ui/char_info_body.gd.
Użycie: python3 art/v3/gen_char_forms.py
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

W = 600
MARGIN = 22  # linia marginesu – jak na druku poziomu
X0, X1 = MARGIN + 6, W - 22
BAND = (20, 53)  # wyraźniejszy pasek (y od–do) = FormBand.Y, FormBand.H
BAND_RGB = (110, 23, 25)  # token `scab`
STRONG, SOFT = wf.PRINT + (210,), wf.PRINT + (150,)


def strong_band(img, x0, x1, seed):
    """Wyraźniejszy pasek na wierzchu dotychczasowego: 34 px, kryjący `scab` (ziarno tylko ±5%), kreska pod spodem."""
    y0, y1 = BAND
    n = lo.noise(img.width, img.height, 2, seed + 41)[y0:y1 + 1, x0:x1 + 1, None]
    rgb = np.array(BAND_RGB, np.float32) * (1 + 0.10 * (n - 0.5))
    img.paste(Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), (x0, y0))
    ImageDraw.Draw(img).rectangle([x0, y1 + 3, x1, y1 + 4], fill=BAND_RGB + (255,))
    return img


def sheet(w, h, seed, draw=None, margin=MARGIN):
    """Druk w×h: papier i pasek jak zlecenie poziomu; `seed` – plamy i kształt rozdarcia, `draw` – kreski tuszem."""
    class Blank(wf.Form):
        TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends

        def __init__(self):
            super().__init__(w, seed, False)
            self.HT, self.HB = h, -60  # bez linijek i stopki – kreski rysuje `draw`

    wf.XM = margin
    img = strong_band(Blank().paper(h), margin + 6, w - 22, seed)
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
    rule(d, 262)
    d.rectangle([302, 276, 303, 428], fill=SOFT)
    rule(d, 440)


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


if __name__ == "__main__":
    for name, h, seed, draw in (("form_worker_1", 620, 211, one), ("form_worker_2", 692, 217, two),
                                ("form_worker_3", 610, 223, three)):
        img = sheet(W, h, seed, draw)
        img.save(wf.FORM / f"{name}.png", optimize=True)
        print(name, img.size)
