#!/usr/bin/env python3
"""Druk „Zerwanie zlecenia” (24.12.2026, Grafik) – ROBOCZE (status `placeholder`), arkusz jak druk działu umów
(gen_credit_hour.py: form).

  form    assets/ui/form/form_abandon.png  880×400 – pasek, kreska pod tytułem, linijki treści z lewej, jedno
          przerywane pole stempla z prawej (AbandonForm.FIELD). Teksty rysuje gra.

Użycie: python3 art/v3/gen_abandon_form.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIZE = (880, 400)
BAND = (30, 56)  # jak form_credit = AbandonForm.HEAD
TITLE_Y = 132  # kreska pod tytułem, jak form_credit
LINES = (206, 252, 298)  # linijki treści = AbandonForm.LINE_Y + n · LINE_H
LINES_X1 = 520
FIELD = (554, 170, 850, 334)  # AbandonForm.FIELD


def build_form() -> None:
    import gen_char_forms as cf
    import gen_work_form as wf
    w, h = SIZE

    def draw(d):
        cf.rule(d, TITLE_Y, cf.X0, w - 22)
        for y in LINES:
            d.line([(cf.X0, y), (LINES_X1, y)], fill=wf.RULE + (220,), width=1)
        wf.Form._dashes(d, *FIELD)

    cf.sheet(w, h, 151, draw, band=BAND, wear=0.26).save(ROOT / "assets/ui/form/form_abandon.png", optimize=True)


if __name__ == "__main__":
    build_form()
