#!/usr/bin/env python3
"""ANEKS do raportu – „postaw premię” (propozycja, 23.12.2026, Grafik). ROBOCZE (status `placeholder`), bez tekstów
oferty – te rysuje gra (SummaryGambleAnnex).
  sheet   assets/ui/form/summary_gamble_sheet.png  620×560 – arkusz jak raport (firm_sheet) z siatką milimetrową
          notowania i dwoma przerywanymi polami.
  staple  assets/ui/form/summary_gamble_staple.png  12×44 – zszywka spinająca raport z aneksem.
  stamps  assets/ui/stamp/summary_gamble_{double,half}_{en,pl}.png – wygrana: pełny ciemny blok, jasne litery;
          assets/ui/stamp/summary_gamble_lost_{en,pl}.png – przegrana: czerwona ramka jak undevil_stamp.
Użycie: python3 art/v3/gen_summary_gamble.py [sheet staple stamps]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SIZE = (620, 560)  # SummaryGambleAnnex.SIZE
PLOT = (36, 160, 360, 364)  # SummaryGambleAnnex.PLOT
FIELDS = ((36, 424, 290, 530), (302, 424, 556, 530))  # SummaryGambleAnnex.TAKE / STAKE
RULE_Y = 142
WIN_INK = (0.13, 0.12, 0.15)
KNOCK = (0.98, 0.93, 0.90)


def sheet() -> None:
    import firm_sheet as fs
    w, h = SIZE

    def ink(d):
        fs.rule(d, 28, w - 22, RULE_Y)
        x0, y0, x1, y1 = PLOT
        for i in range((x1 - x0) // 12 + 1):
            d.line([(x0 + i * 12, y0), (x0 + i * 12, y1)], fill=fs.PRINT + (92 if i % 3 == 0 else 38,))
        for i in range((y1 - y0) // 12 + 1):
            d.line([(x0, y0 + i * 12), (x1, y0 + i * 12)], fill=fs.PRINT + (38,))
        d.rectangle([x0, y0, x1, y1], outline=fs.PRINT + (200,), width=2)
        for f in FIELDS:
            fs.field(d, *f)

    img = fs.printed(fs.paper(w, h, 131), 145, ink)
    fs.torn(img, 33).save(ROOT / "assets/ui/form/summary_gamble_sheet.png", optimize=True)


def staple() -> None:
    k = 8
    w, h = 12, 44
    m = Image.new("L", (w * k, h * k), 0)
    ImageDraw.Draw(m).rounded_rectangle([3 * k, 2 * k, 8 * k, 41 * k], 2 * k, fill=255)
    a = np.asarray(m.resize((w, h), Image.LANCZOS), np.float32) / 255
    u = np.clip((np.arange(w) + 0.5 - 3) / 5, 0, 1)
    lum = 0.30 + 0.62 * np.exp(-((u - 0.32) / 0.2) ** 2)  # drut: blik z lewej
    y = np.arange(h)[:, None]
    lum = lum[None, :] * (1 - 0.45 * np.exp(-((y - 3) / 3.0) ** 2) - 0.45 * np.exp(-((y - 40) / 3.0) ** 2))
    rgb = lum[..., None] * np.array([0.92, 0.90, 0.98])
    top = Image.fromarray((np.dstack([rgb, a]) * 255).clip(0, 255).astype(np.uint8), "RGBA")
    sh = Image.new("RGBA", (w, h), (20, 16, 20, 0))
    sh.putalpha(Image.fromarray((np.roll(a, (2, 2), (0, 1)) * 150).astype(np.uint8))
                .filter(ImageFilter.GaussianBlur(0.8)))
    sh.alpha_composite(top)
    sh.save(ROOT / "assets/ui/form/summary_gamble_staple.png", optimize=True)


def _two_lines(g, top, big):
    """Mały wiersz nad dużym, w polu znaku."""
    def mask(cw, ch, box):
        x0, y0, x1, y1 = box
        h, mid, wide = y1 - y0, (x0 + x1) / 2, (x1 - x0) * (0.19 if len(big) < 3 else 0.36)
        m = g._text(top, "BlackOpsOne-Regular.ttf", (x0, y0, x1, y0 + h * 0.40), cw, ch, 30)
        return np.maximum(m, g._text(big, "BlackOpsOne-Regular.ttf", (mid - wide, y0 + h * 0.52, mid + wide, y1),
                                     cw, ch, 14))
    return mask


def stamps() -> None:
    import gen_undevil_stamp as g
    w, h = 300, 150
    box = (5, 5, w - 5, h - 5)
    for loc, paid, lost in (("en", "PAID OUT", "WRITTEN OFF"), ("pl", "WYPŁACONO", "UMORZONO")):
        for name, big in (("double", "×2"), ("half", "+50%")):
            words = _two_lines(g, paid, big)
            g.sign_mask = lambda cw, ch, b: g._poly([(5 * g.SS, 5 * g.SS), (cw - 5 * g.SS, 5 * g.SS),
                                                     (cw - 5 * g.SS, ch - 5 * g.SS), (5 * g.SS, ch - 5 * g.SS)], cw, ch)
            rgb, a = g.imprint(w, h, box, False, 61, WIN_INK, 0.35)
            g.sign_mask = words
            _, letters = g.imprint(w, h, (30, 24, w - 30, h - 22), False, 63, WIN_INK, 0.15)
            line = np.zeros((h, w), np.float32)  # jasna linia wzdłuż brzegu bloku
            line[12:h - 12, 12:w - 12] = 1
            line[14:h - 14, 14:w - 14] = 0
            k = np.clip(np.maximum(letters, line * 0.8), 0, 1)
            rgb = rgb * (1 - k[..., None]) + np.array(KNOCK, np.float32) * k[..., None]
            g.save(f"summary_gamble_{name}_{loc}.png", rgb, np.maximum(a, k))
        g.sign_mask = lambda cw, ch, b, t=lost: g._text(t, "BlackOpsOne-Regular.ttf", b, cw, ch, 24)
        lw, lh = 324, 118
        rgb, a = g.imprint(lw, lh, (4, 4, lw - 4, lh - 4), True, 71, g.INK, 0.6)
        g.save(f"summary_gamble_lost_{loc}.png", rgb, a)


if __name__ == "__main__":
    for k in sys.argv[1:] or ["sheet", "staple", "stamps"]:
        {"sheet": sheet, "staple": staple, "stamps": stamps}[k]()
        print("ok", k)
