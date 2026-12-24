#!/usr/bin/env python3
"""Ekran PODSUMOWANIA (22.12.2026, Grafik) – robocze grafiki: tła, druk raportu.

ROBOCZE (status `placeholder`) – docelowo grafika autora.
  bg      assets/sprites/v3/summary/summary-bg-{win,fail}.png  960×540 – TYMCZASOWO ilustracje postaci autora, odbite
          (postać w lewej, odsłoniętej części ekranu), rozmyte i przyciemnione; docelowo dyrektor działu.
  report  assets/ui/form/form_report{,_fail}.png  800×1032 RGBA – druk raportu po wygranej / przegranej: arkusz jak
          druki poziomów (firm_sheet), kreski działów, przerywane pole pieczątki. Teksty rysuje gra.
          Do tego form_report{,_fail}_blank.png – wycinek tego samego papieru bez pola (pola wyboru premii).
  void    assets/ui/stamp/report_void_strokes.png – pole pieczątki skreślone piórem (próbka). Bez tekstu.
Pieczątka przegranej: gen_stamp_signs.py.

Użycie: python3 art/v3/gen_summary_art.py [bg report void]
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

REPORT = (800, 1032)  # SummarySheet.SIZE
RULES = (150, 298, 882)  # kreski: pod czasem zlecenia, pod tytułem PREMIA, nad stopką „dalej” (LifeSummaryScreen)
TOTAL_H = 326  # RAZEM: kreska 6 px pod `h - TOTAL_H`
STAMP = (478, 724, 778, 870)  # pole pieczątki = SummarySheet.FIELD
BLANK = (470, 716, 786, 878)  # = SummarySheet.BLANK
SHEETS = {"form_report": (117, 11), "form_report_fail": (119, 27)}  # wygrana i przegrana: (papier, brzegi)


def build_report() -> None:
    import firm_sheet as fs
    w, h = REPORT

    def ink(d, stamp=True):
        for y in RULES:
            fs.rule(d, 28, w - 22, y)
        if stamp:
            fs.field(d, *STAMP)

    for name, (seed, tear) in SHEETS.items():
        img = fs.printed(fs.paper(w, h, seed, foot=TOTAL_H), seed + 14, ink)
        fs.torn(img, tear).save(ROOT / f"assets/ui/form/{name}.png", optimize=True)
        bare = fs.printed(fs.paper(w, h, seed, foot=TOTAL_H), seed + 14, lambda d: ink(d, False))
        fs.torn(bare, tear).crop(BLANK).save(ROOT / f"assets/ui/form/{name}_blank.png", optimize=True)


# ---------------------------------------------------------------- przegrana: pole pieczątki

PEN_INK = (0.52, 0.05, 0.06)


def build_void() -> None:
    """Zamaszyste pociągnięcia pióra na krzyż przez pole; nacisk i prędkość zmieniają grubość."""
    import cv2
    import numpy as np
    import gen_undevil_stamp as g
    w, h, ss = 330, 160, 4
    m = np.zeros((h * ss, w * ss), np.float32)
    # punkty kontrolne (px grafiki): dwa skreślenia, potem drugie poprawione jeszcze raz
    strokes = (([(8, 10), (96, 34), (190, 78), (320, 116)], 9.0), ([(16, 118), (112, 96), (216, 40), (324, 6)], 8.0),
               ([(30, 104), (120, 92), (206, 54), (300, 26)], 5.5))
    for pts, wide in strokes:
        p = np.array(pts, np.float32)
        for t in np.linspace(0, 1, 900):
            q = ((1 - t) ** 3 * p[0] + 3 * (1 - t) ** 2 * t * p[1] + 3 * (1 - t) * t * t * p[2] + t ** 3 * p[3])
            q = q + np.array([0, 1.6 * np.sin(t * 9 + wide)])
            r = wide * 0.5 * (1.15 - 0.75 * t ** 2.2) * (0.9 + 0.1 * np.sin(t * 23))
            cv2.circle(m, tuple(int(v * ss * 16) for v in q), int(r * ss * 16), 1.0, -1, cv2.LINE_AA, 4)
    m = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA)
    blot = g.fbm(w, h, 30, 71)
    dry = np.clip((g._grain(w, h, 0.8, 72) - 0.62) * 6, 0, 1) * np.clip((blot - 0.45) * 5, 0, 1)
    rgb = np.array(PEN_INK, np.float32) * (0.75 + 0.5 * blot[..., None])
    g.save("report_void_strokes.png", rgb, m * (0.95 - 0.55 * dry))


if __name__ == "__main__":
    for k in sys.argv[1:] or ["bg", "report", "void"]:
        {"bg": build_bg, "report": build_report, "void": build_void}[k]()
        print("ok", k)
