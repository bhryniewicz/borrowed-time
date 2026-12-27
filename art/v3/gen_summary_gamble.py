#!/usr/bin/env python3
"""ANEKS do raportu – „postaw premię” (propozycja, 23.12.2026, Grafik). ROBOCZE (status `placeholder`), bez tekstów
oferty – te rysuje gra (SummaryGambleAnnex).
  sheet   assets/ui/form/summary_gamble_sheet.png  620×560 – arkusz jak raport (firm_sheet) z siatką milimetrową
          notowania i dwoma przerywanymi polami.
  staple  assets/ui/form/summary_gamble_staple.png  12×44 – zszywka spinająca raport z aneksem.
  boss    assets/ui/form/summary_boss_note.png  640×600 – druga kartka raportu po pierwszym bossie głównym
          (SummaryBossNote): miejsce na wpis, kreska i pole pieczątki.
Pieczątki wyniku: gen_stamp_signs.py.
Użycie: python3 art/v3/gen_summary_gamble.py [sheet staple boss]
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
NOTE = (640, 600)  # SummaryBossNote.SIZE
NOTE_RULE_Y = 378  # SummaryBossNote.RULE_Y
NOTE_FIELD = (330, 398, 618, 556)  # SummaryBossNote.FIELD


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


def boss() -> None:
    import firm_sheet as fs
    w, h = NOTE

    def ink(d):
        fs.rule(d, 28, w - 22, NOTE_RULE_Y)
        fs.field(d, *NOTE_FIELD)

    img = fs.printed(fs.paper(w, h, 163), 177, ink)
    fs.torn(img, 47).save(ROOT / "assets/ui/form/summary_boss_note.png", optimize=True)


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


if __name__ == "__main__":
    for k in sys.argv[1:] or ["sheet", "staple", "boss"]:
        {"sheet": sheet, "staple": staple, "boss": boss}[k]()
        print("ok", k)
