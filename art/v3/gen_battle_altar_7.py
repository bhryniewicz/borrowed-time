#!/usr/bin/env python3
"""Ołtarz automatu bitewnego z 7 wnękami (26.12.2026, ROBOCZE): układa rząd z gotowego altar.png (6 wnęk).

Każda wnęka z filarem traci ze środka 5–6 kolumn pikseli (kratka 2 px), a siódma jest kopią szóstej – bez skalowania.
Oryginały zostają; gra bierze altar_7.png i niche_7.png przez data/assets.json (panel_battle_altar, panel_battle_niche).
Wypisuje środki wnęk do pola `niches`.
"""
from pathlib import Path

from PIL import Image

DIR = Path(__file__).resolve().parents[2] / "assets/ui/side_panel/battle"
X0, PERIOD, INNER, TOP, BOTTOM = 38, 76, 62, 42, 159
CUTS = [10, 12, 10, 12, 10, 12, 10]  # suma = 7 * 76 - 6 * 76
CUT_END = 74 - X0

src = Image.open(DIR / "altar.png")
out = src.copy()
x, centers = X0, []
for i, cut in enumerate(CUTS):
    left = X0 + PERIOD * min(i, 5)
    a = src.crop((left, TOP, left + CUT_END - cut, BOTTOM))
    b = src.crop((left + CUT_END, TOP, left + PERIOD, BOTTOM))
    out.paste(a, (x, TOP))
    out.paste(b, (x + a.width, TOP))
    centers.append(x + (INNER - cut) // 2)
    x += PERIOD - cut
assert x == X0 + PERIOD * 6
out.save(DIR / "altar_7.png")

glow = Image.open(DIR / "niche.png")
cut = 12
mid = glow.width // 2
thin = Image.new(glow.mode, (glow.width - cut, glow.height))
thin.paste(glow.crop((0, 0, mid - cut // 2, glow.height)), (0, 0))
thin.paste(glow.crop((mid + cut // 2, 0, glow.width, glow.height)), (mid - cut // 2, 0))
thin.save(DIR / "niche_7.png")
print("niches", centers, "niche_7", thin.size)
