#!/usr/bin/env python3
"""Druk „Porzucić zlecenie?” (24.12.2026, Grafik) – ROBOCZE (status `placeholder`), arkusz jak inne druki (firm_sheet).

  form    assets/ui/form/form_abandon.png  760×540 – pasek, kreski rubryk, dwa przerywane pola decyzji
          (AbandonForm: STAY, QUIT). Teksty rysuje gra.

Użycie: python3 art/v3/gen_abandon_form.py
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIZE = (760, 540)
RULES = (152, 200)  # pod tytułem, pod wierszem zlecenia
FIELDS = ((40, 338, 366, 494), (398, 338, 724, 494))  # AbandonForm.STAY, QUIT


def build_form() -> None:
    import firm_sheet as fs
    w, h = SIZE

    def ink(d):
        for y in RULES:
            fs.rule(d, 28, w - 22, y)
        for f in FIELDS:
            fs.field(d, *f)

    img = fs.printed(fs.paper(w, h, 151), 163, ink)
    fs.torn(img, 33).save(ROOT / "assets/ui/form/form_abandon.png", optimize=True)


if __name__ == "__main__":
    build_form()
