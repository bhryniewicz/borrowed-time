#!/usr/bin/env python3
"""Makieta Alembiku – rekomendowane zestawienie (Grafik, 21.12.2026): A1 słój + B2 lakowa pieczęć + C3 tabliczka.

Dwa ekrany 1920×1080:
  rekomendacja.png        – lewa gotowa (słój świeci, tabliczka ZBIERZ), środek trwa (2:40), prawa zamknięta
                            (pieczęć 300 – nie stać);
  rekomendacja_start.png  – start: środek trwa, lewa zamknięta – najechana (pieczęć 150, OTWÓRZ), prawa nie stać;
oraz rekomendacja_zoom.png – pas lady ×2.

Uruchom: python3 art/v3/makiety/alembik_rekomendacja.py <src> <out>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import alembik_wspolne as W  # noqa: E402
import alembik_a_naczynie as A  # noqa: E402
import alembik_b_plakietka as B  # noqa: E402
import alembik_c_zbierz as C  # noqa: E402


def main(src, out):
    os.makedirs(out, exist_ok=True)
    s1 = W.base_screen(src, {"l": "work", "c": "work", "r": "locked"})
    s1 = A.place(s1, "c", "A1", 0.6, False)
    s1 = A.place(s1, "l", "A1", 1.0, True)
    s1 = C.c3(s1, "l", False)
    s1 = B.b2(s1, "r", "poor")
    s1.convert("RGB").save(os.path.join(out, "rekomendacja.png"))
    s2 = W.base_screen(src, {"l": "locked", "c": "work", "r": "locked"})
    s2 = A.place(s2, "c", "A1", 0.6, False)
    s2 = B.b2(s2, "l", "hover")
    s2 = B.b2(s2, "r", "poor")
    s2.convert("RGB").save(os.path.join(out, "rekomendacja_start.png"))
    z = W.sheet([("GOTOWA · TRWA · NIE STAĆ", W.zoom(s1, (200, 660, 1240, 1010), 2)),
                 ("NAJECHANIE · TRWA · NIE STAĆ", W.zoom(s2, (200, 660, 1240, 1010), 2))], 1,
                "REKOMENDACJA: A1 SŁÓJ + B2 PIECZĘĆ + C3 TABLICZKA · ×2")
    z.convert("RGB").save(os.path.join(out, "rekomendacja_zoom.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
