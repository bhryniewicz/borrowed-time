"""Wspólny arkusz druków UNDEVIL INC. w stylu druków poziomów (decyzja autora 22.12.2026): kremowy papier i bordowy
pasek z gen_work_form.Form, linia marginesu, góra i dół wyrwane jak w gen_level_orders (`torn_ends`).
Używają: gen_summary_art (raport), gen_staff_file (Akta), gen_shop_note (druczek towaru). Każdy druk ma inne `seed`
(plamy papieru) i `tear` (brzegi; 1–6 zajęte przez druki poziomów i wybór perka).
"""
import numpy as np
from PIL import Image, ImageDraw

import gen_level_orders as lo
import gen_work_form as wf

PRINT, RULE = wf.PRINT, wf.RULE


def paper(w, h, seed, xm=22, foot=-60, head=None, pitch=28):
    """Niewyrwany arkusz: papier, pasek (y 22…52), linia marginesu; `foot` – kreska stopki 6 px pod `h - foot`,
    `head` / `pitch` – blade linijki wierszy (brak – bez linijek)."""

    class Sheet(wf.Form):
        TOP = BOT = -14  # bez perforacji – górę i dół wyrywa torn_ends

        def __init__(self):
            super().__init__(w, seed, False)
            self.HT, self.HB, self.HM = h if head is None else head, foot, pitch

    was = wf.XM
    wf.XM = xm
    img = Sheet().paper(h)
    wf.XM = was
    return img


def printed(img, seed, draw):
    """Nadruk `draw(ImageDraw)` z nierównym tuszem jak na drukach poziomów."""
    ink = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw(ImageDraw.Draw(ink))
    a = np.asarray(ink.getchannel("A")) * np.clip(0.62 + 0.5 * lo.noise(img.width, img.height, 2, seed), 0, 1)
    ink.putalpha(Image.fromarray(a.astype(np.uint8)))
    img.alpha_composite(ink)
    return img


def rule(d, x0, x1, y):
    d.rectangle([x0, y, x1, y + 1], fill=PRINT + (210,))


def field(d, x0, y0, x1, y1):
    """Przerywane pole pieczątki."""
    wf.Form._dashes(d, x0, y0, x1, y1)


def torn(img, tear):
    return lo.torn_ends(img, tear)
