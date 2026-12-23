#!/usr/bin/env python3
"""Pieczątki klauzuli losowej na druku N-1 (Grafik, 23.12.2026) – ROBOCZE, propozycja. Ten sam odcisk co znak firmy.

assets/ui/stamp/credit_waived_{en,pl}.png  – „WAIVED” / „UMORZONO” (zielony tusz),
assets/ui/stamp/credit_denied_{en,pl}.png  – „DENIED” / „ODRZUCONO”,
assets/ui/stamp/credit_double_{en,pl}.png  – „FEE X2” / „KARA X2”.
Użycie: python3 art/v3/gen_credit_gamble.py
"""
import gen_undevil_stamp as g

GREEN = (0.20, 0.40, 0.23)  # ciemniejszy od `grace-dark`: tusz na jasnym papierze
RED = (0.62, 0.05, 0.06)
H = 156
WORDS = (
    ("credit_waived_en", "WAIVED", 470, GREEN), ("credit_waived_pl", "UMORZONO", 600, GREEN),
    ("credit_denied_en", "DENIED", 470, RED), ("credit_denied_pl", "ODRZUCONO", 640, RED),
    ("credit_double_en", "FEE X2", 420, RED), ("credit_double_pl", "KARA X2", 470, RED),
)

for i, (name, word, w, ink) in enumerate(WORDS):
    g.sign_mask = lambda cw, ch, box, t=word: g._text(t, "BlackOpsOne-Regular.ttf", box, cw, ch, 24)
    rgb, a = g.imprint(w, H, (6, 6, w - 6, H - 6), True, 83 + i * 7, ink, 0.6)
    g.save(f"{name}.png", rgb, a)
