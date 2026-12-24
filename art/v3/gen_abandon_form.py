#!/usr/bin/env python3
"""Druk „Porzucić zlecenie?” (24.12.2026, Grafik) – ROBOCZE (status `placeholder`), arkusz jak inne druki (firm_sheet).

  form    assets/ui/form/form_abandon.png  760×540 – pasek, kreski rubryk, dwa przerywane pola decyzji
          (AbandonForm: STAY, QUIT). Teksty rysuje gra.
  stamp   assets/ui/stamp/abandon_stamp_{en,pl}.png – „ABANDONED” / „PORZUCONE”, tusz i ramka jak undevil_stamp.

Użycie: python3 art/v3/gen_abandon_form.py [form stamp]
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SIZE = (760, 540)
RULES = (152, 200)  # pod tytułem, pod wierszem zlecenia
FIELDS = ((40, 338, 366, 494), (398, 338, 724, 494))  # AbandonForm.STAY, QUIT
WORDS = (("en", "ABANDONED"), ("pl", "PORZUCONE"))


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


def build_stamp() -> None:
    import gen_undevil_stamp as g
    w, h = 432, 156
    for loc, word in WORDS:
        g.sign_mask = lambda cw, ch, box, t=word: g._text(t, "BlackOpsOne-Regular.ttf", box, cw, ch, 14)
        rgb, a = g.imprint(w, h, (4, 4, w - 4, h - 4), True, 61, g.INK)
        g.save(f"abandon_stamp_{loc}.png", rgb, a)


if __name__ == "__main__":
    for k in sys.argv[1:] or ["form", "stamp"]:
        {"form": build_form, "stamp": build_stamp}[k]()
        print("ok", k)
