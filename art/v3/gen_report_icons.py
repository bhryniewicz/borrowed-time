#!/usr/bin/env python3
"""Ikony trzech kategorii w nagłówku raportu ze zlecenia (LifeSummaryScreen, 29.12.2026), ROBOCZE.

Czarna kreska na papierze, ten sam odcisk co zegarek `form_time_icon` (gen_time_icon.ink) – zegarek stoi w tym samym
rzędzie. clean – miotła i błyski (wyczyszczone demony), machine – zębatka (Maszyny).
Użycie: python3 art/v3/gen_report_icons.py → assets/ui/form/form_clean_icon.png, form_machine_icon.png
"""
import math

import gen_stamp_signs as st
import gen_time_icon as ti
import gen_undevil_stamp as g


def spark(a, x, y, r):
    a.poly([(x + math.sin(math.pi * i / 4) * r * (1 if i % 2 == 0 else 0.28),
             y - math.cos(math.pi * i / 4) * r * (1 if i % 2 == 0 else 0.28)) for i in range(8)])


def clean():
    """Miotła pod kątem: kij, obejma, wachlarz włosia z jasnymi szparami; dwa błyski czystości."""
    b = st.Art()  # stoi pionowo, potem obrót
    x = 700
    b.line((x, 20), (x, 390), 40)
    b.poly([(x - 62, 372), (x + 62, 372), (x + 84, 428), (x - 84, 428)])
    b.poly([(x - 92, 446), (x + 92, 446)] + st.curve((x + 92, 446), (x + 118, 560), (x + 178, 668))
           + [(x - 178, 668)] + st.curve((x - 178, 668), (x - 118, 560), (x - 92, 446)))
    for q in (-0.52, 0.0, 0.52):
        b.line((x + 92 * q, 500), (x + 190 * q, 676), 9, 0, 22)
    a = st.Art()
    a.paste(b, 0, 0, -40, (700, 380))
    spark(a, 800, 560, 96)
    spark(a, 930, 430, 58)
    return a


def machine():
    a = st.Art()
    x, y, r = 700, 350, 212
    for i in range(8):
        t = math.pi * (i + 0.5) / 4
        d = (math.sin(t), -math.cos(t))
        a.line((x + d[0] * r * 0.8, y + d[1] * r * 0.8), (x + d[0] * r * 1.42, y + d[1] * r * 1.42), 138, 255, 104)
    a.disc(x, y, r * 1.08)
    a.disc(x, y, r * 0.72, 0)
    a.disc(x, y, r * 0.44)
    a.disc(x, y, r * 0.17, 0)
    return a


if __name__ == "__main__":
    for name, pic, seed in (("clean", clean(), 61), ("machine", machine(), 64)):
        im = ti.ink(pic, ti.BLACK, seed, 0.15)
        im.save(g.ROOT / f"assets/ui/form/form_{name}_icon.png", optimize=True)
        print(name, im.size)
