#!/usr/bin/env python3
"""Ekran PODSUMOWANIA (22.12.2026, Grafik) – robocze grafiki: tła, druk raportu, pieczątka rekordu.

ROBOCZE (status `placeholder`) – docelowo grafika autora.
  bg      assets/sprites/v3/summary/summary-bg-{win,fail}.png  960×540 – TYMCZASOWO ilustracje postaci autora, odbite
          (postać w lewej, odsłoniętej części ekranu), rozmyte i przyciemnione; docelowo dyrektor działu.
  report  assets/ui/form/form_report{,_fail}.png  800×866 RGBA – druk raportu po wygranej / przegranej: arkusz jak
          druki poziomów (firm_sheet), kreski działów, przerywane pole pieczątki. Teksty rysuje gra.
  best    assets/ui/stamp/record_stamp_{en,pl}.png – „BEST” / „REKORD”, tusz i ramka jak undevil_stamp.

Użycie: python3 art/v3/gen_summary_art.py [bg report best]
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter, ImageOps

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

REPORT = (800, 866)  # SummarySheet.SIZE
RULES = (150, 298)  # kreski: pod czasem zlecenia, pod tytułem PREMIA (LifeSummaryScreen)
TOTAL_H = 212  # stopka: kreska 6 px pod `h - TOTAL_H`
STAMP = (478, 672, 778, 818)  # pole pieczątki = SummarySheet.FIELD
SHEETS = {"form_report": (117, 11), "form_report_fail": (119, 27)}  # wygrana i przegrana: (papier, brzegi)


def build_report() -> None:
    import firm_sheet as fs
    w, h = REPORT

    def ink(d):
        for y in RULES:
            fs.rule(d, 28, w - 22, y)
        fs.field(d, *STAMP)

    for name, (seed, tear) in SHEETS.items():
        img = fs.printed(fs.paper(w, h, seed, foot=TOTAL_H), seed + 14, ink)
        fs.torn(img, tear).save(ROOT / f"assets/ui/form/{name}.png", optimize=True)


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
