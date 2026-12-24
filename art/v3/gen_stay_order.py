#!/usr/bin/env python3
"""Druk decyzji po fali, układ B (24.12.2026, Grafik) – ROBOCZE (status `placeholder`): jeden szeroki arkusz rodziny
UNDEVIL INC. (gen_abandon_form), po bokach dwie połówki z polem stempla, pośrodku miejsce na zegarek.

  assets/ui/form/form_stay_order.png  1300×796, bez tekstów i cienia. Współrzędne = StayScreen, StayOrderHalf.
Użycie: python3 art/v3/gen_stay_order.py
"""
from pathlib import Path

import gen_char_forms as cf
import gen_work_form as wf

ROOT = Path(__file__).resolve().parents[2]
SIZE = (1300, 796)  # = StayScreen.PAPER_SIZE
BAND = (30, 56)
TITLE_Y = 132
HALF = 436  # szerokość połówki = ChoiceSheet.SIZE.x
FIELD = (91, 626, 351, 750)  # = ChoiceSheet.FIELD


def draw(d):
    w, h = SIZE
    cf.rule(d, TITLE_Y, cf.X0, w - 22)
    for x in (HALF, w - HALF):
        d.line([(x, TITLE_Y + 16), (x, h - 44)], fill=wf.RULE + (220,), width=2)
    for x in (0, w - HALF):
        cf.rule(d, 610, x + 36, x + HALF - 30)
        wf.Form._dashes(d, FIELD[0] + x, FIELD[1], FIELD[2] + x, FIELD[3])
    d.line([(HALF + 40, 624), (w - HALF - 40, 624)], fill=wf.RULE + (220,), width=1)


if __name__ == "__main__":
    cf.sheet(*SIZE, 173, draw, band=BAND, wear=0.26).save(ROOT / "assets/ui/form/form_stay_order.png", optimize=True)
