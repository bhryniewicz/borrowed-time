#!/usr/bin/env python3
"""Papier karty postaci na wyborze postaci (Grafik, 22–24.12.2026, ROBOCZE): ten sam papier, bordowy pasek i
oderwana góra i dół co druki zleceń poziomów (gen_level_orders), linie pod opisem mocy i nad znakami. Teksty i cień
rysuje gra (CharInfoBody). `sheet` i `scrap` składają też druki działu kadr (gen_credit_hour).

  assets/ui/form/form_worker.png

Linie druku (LINE_Y, MARKS_Y) muszą zgadzać się z układem w scripts/ui/char_info_body.gd.
Użycie: python3 art/v3/gen_char_forms.py
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

W, H, SEED = 600, 592, 211
LINE_Y = 276
MARKS_Y = 494  # nad rzędem znaków ukończeń
MARGIN = 22  # linia marginesu – jak na druku poziomu
X0, X1 = MARGIN + 6, W - 22
STRONG = wf.PRINT + (210,)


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


if __name__ == "__main__":
    img = sheet(W, H, SEED, lambda d: (rule(d, LINE_Y), rule(d, MARKS_Y)))
    img.save(wf.FORM / "form_worker.png", optimize=True)
    print("form_worker", img.size)
