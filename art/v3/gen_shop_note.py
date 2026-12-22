#!/usr/bin/env python3
"""Druczek opisu towaru w sklepie – mały druk UNDEVIL INC. w stylu druków poziomów (firm_sheet; 22.12.2026):
poszarpana góra i dół, bordowy pasek, bez pieczątki, pól i linijek. ROBOCZE. Ilustracja (filtr liniowy), teksty
rysuje gra (ShopItemNote – tam stała ROW, HEAD, FOOT).

Wynik: assets/ui/shop/shop_note_wide.png (620×204, 3 linijki opisu – pod kamieniem towaru),
       assets/ui/shop/shop_note_tall.png (430×256, 5 linijek – stałe miejsce na ścianie).
Uruchom: python3 art/v3/gen_shop_note.py
"""
from pathlib import Path

import firm_sheet as fs

OUT = Path(__file__).resolve().parents[2] / "assets/ui/shop"
SHEETS = {"shop_note_wide": (620, 204, 231, 33), "shop_note_tall": (430, 256, 247, 34)}  # w, h, papier, brzegi

if __name__ == "__main__":
    for name, (w, h, seed, tear) in SHEETS.items():
        fs.torn(fs.paper(w, h, seed), tear).save(OUT / f"{name}.png", optimize=True)
