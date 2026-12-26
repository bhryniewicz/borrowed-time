#!/usr/bin/env python3
"""Druki poziomu trudności (26.12.2026, Grafik) – ROBOCZE (status `placeholder`), papier jak inne druki firmy
(gen_char_forms.sheet). Teksty i liczby rysuje gra.

  sheet_1…3  assets/ui/form/form_level_<n>.png  440×560 – LevelModal: pasek, kreska pod nazwą, trzy wiersze liczb,
             przerywane pole stempla; trzy różne rozdarcia
  tag        assets/ui/form/form_level_tag.png  360×108 – LevelTag: pasek wyboru na ekranie postaci

Użycie: python3 art/v3/gen_level_forms.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIZE = (440, 560)
BAND = (30, 56)
TITLE_Y = 134
ROWS = (190, 244, 298)  # linijki = LevelSheet.ROW_Y + (n + 1) · ROW_H
FIELD = (36, 334, 408, 520)  # LevelSheet.FIELD
TAG = (360, 108)
TAG_BAND = (18, 42)


def build() -> None:
    import gen_char_forms as cf
    import gen_work_form as wf
    w, h = SIZE

    def draw(d):
        cf.rule(d, TITLE_Y, cf.X0, w - 22)
        for y in ROWS:
            d.line([(cf.X0, y), (w - 22, y)], fill=wf.RULE + (220,), width=1)
        wf.Form._dashes(d, *FIELD)

    out = ROOT / "assets/ui/form"
    for n, seed in enumerate((171, 188, 203), 1):
        cf.sheet(w, h, seed, draw, band=BAND, wear=0.2 + 0.1 * n).save(out / f"form_level_{n}.png", optimize=True)
    cf.sheet(*TAG, 219, None, band=TAG_BAND, wear=0.3).save(out / "form_level_tag.png", optimize=True)


if __name__ == "__main__":
    build()
