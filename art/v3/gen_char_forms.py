#!/usr/bin/env python3
"""Papier karty postaci na wyborze postaci (Grafik, 22–24.12.2026, ROBOCZE): ten sam papier, bordowy pasek i
oderwana góra i dół co druki zleceń poziomów (gen_level_orders). Teksty i cień rysuje gra. `sheet` i `scrap` składają
też druki działu kadr (gen_credit_hour).

  assets/ui/form/form_worker_card.png       karta postaci (CharInfoBody): linia pod opisem mocy, dół czysty (29.12.2026)
  assets/ui/form/form_worker_card_rule.png  linia nad zdobytymi oznakami – gra kładzie ją dopiero z pierwszą oznaką
  assets/ui/form/form_worker.png            krótszy druk z dwiema liniami: okólnik przy drzwiach firmy (SideDealLeaflet)

Linie druku (LINE_Y, CARD_MARKS_Y) muszą zgadzać się z układem w scripts/ui/char_info_body.gd.
Użycie: python3 art/v3/gen_char_forms.py
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

W, H, SEED = 600, 592, 211
LINE_Y = 276
MARKS_Y = 494  # druga linia krótszego druku
CARD_H = 640
CARD_MARKS_Y = 508  # nad oznakami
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


def card_rule():
    """Sama linia nad oznakami, przezroczyste tło (ten sam nierówny druk co linie na papierze)."""
    h = 2
    a = np.clip(0.62 + 0.5 * lo.noise(X1 - X0 + 1, 24, 2, SEED + 9)[:h], 0, 1) * STRONG[3]
    img = np.zeros((h, X1 - X0 + 1, 4), np.uint8)
    img[..., :3], img[..., 3] = wf.PRINT, a
    return Image.fromarray(img, "RGBA")


if __name__ == "__main__":
    for name, img in {
        "form_worker": sheet(W, H, SEED, lambda d: (rule(d, LINE_Y), rule(d, MARKS_Y))),
        "form_worker_card": sheet(W, CARD_H, SEED, lambda d: rule(d, LINE_Y)),
        "form_worker_card_rule": card_rule(),
    }.items():
        img.save(wf.FORM / f"{name}.png", optimize=True)
        print(name, img.size)
