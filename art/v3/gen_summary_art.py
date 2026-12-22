#!/usr/bin/env python3
"""Ekran PODSUMOWANIA (22.12.2026, Grafik) – robocze grafiki: tła, druk raportu, pieczątka rekordu.

ROBOCZE (status `placeholder`) – docelowo grafika autora.
  bg      assets/sprites/v3/summary/summary-bg-{win,fail}.png  960×540 – TYMCZASOWO ilustracje postaci autora, odbite
          (postać w lewej, odsłoniętej części ekranu), rozmyte i przyciemnione; docelowo dyrektor działu.
  report  assets/ui/form/form_report.png  800×830 RGBA – druk raportu: papier i pasek jak druki Ocalonego
          (gen_work_form.Form), pasek PREMIA, linijki, przerywane pole pieczątki. Teksty rysuje gra.
  best    assets/ui/stamp/record_stamp_{en,pl}.png – „BEST” / „REKORD”, tusz i ramka jak undevil_stamp.

Użycie: python3 art/v3/gen_summary_art.py [bg report best]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2]


# ---------------------------------------------------------------- tła

BG = {"win": "clockmaker", "fail": "butcher"}


def build_bg() -> None:
    out = ROOT / "assets/sprites/v3/summary"
    out.mkdir(parents=True, exist_ok=True)
    for name, who in BG.items():
        im = Image.open(ROOT / f"assets/sprites/characters/screen/char_screen_{who}.png").convert("RGB")
        im = ImageOps.mirror(im).resize((960, 540), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
        ImageEnhance.Brightness(im).enhance(0.95).save(out / f"summary-bg-{name}.png", optimize=True)


# ---------------------------------------------------------------- druk raportu

BAND = (248, 274)  # pasek PREMIA (y0, y1) – SummarySheet / LifeSummaryScreen


def build_report() -> None:
    import gen_work_form as wf
    wf.XM = 16  # paski 22…778: równe marginesy; linia marginesu przy samej krawędzi

    class Report(wf.Form):
        TOP = 2  # papier zaczyna się ok. 18 px nad paskiem firmy
        FIELD = (300, 150)

        def __init__(self):
            super().__init__(800, 117, True)
            self.HT, self.HB = 296, 198  # pierwsza linijka wierszy, stopka z polem pieczątki

    form = Report()
    w, h = form.W, 830
    img = form.paper(h)
    ink = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ink)
    x0, x1 = wf.XM + 6, w - 22
    d.rectangle([x0, 146, x1, 147], fill=wf.PRINT + (210,))  # pod czasem zlecenia
    d.rectangle([x0, 150, x1, 150], fill=wf.PRINT + (150,))
    d.rectangle([x0, BAND[0], x1, BAND[1]], fill=wf.PRINT + (235,))
    a = np.asarray(ink.getchannel("A")).astype(float) * (0.72 + 0.4 * wf.pw.pnoise(h, w, 0.8, 131))
    ink.putalpha(Image.fromarray(a.clip(0, 255).astype(np.uint8)))
    img.alpha_composite(ink)
    img.save(ROOT / "assets/ui/form/form_report.png", optimize=True)


# ---------------------------------------------------------------- pieczątka rekordu

def build_best() -> None:
    """Ten sam odcisk co znak firmy (tusz, podwójna ramka, krój szablonowy), inny napis."""
    import gen_undevil_stamp as g
    for loc, word, w, h in (("en", "BEST", 196, 84), ("pl", "REKORD", 252, 84)):
        g.sign_mask = lambda cw, ch, box, t=word: g._text(t, "BlackOpsOne-Regular.ttf", box, cw, ch, 30)
        rgb, a = g.imprint(w, h, (4, 4, w - 4, h - 4), True, 57, g.INK, 0.7)
        g.save(f"record_stamp_{loc}.png", rgb, a)


if __name__ == "__main__":
    for k in sys.argv[1:] or ["bg", "report", "best"]:
        {"bg": build_bg, "report": build_report, "best": build_best}[k]()
        print("ok", k)
