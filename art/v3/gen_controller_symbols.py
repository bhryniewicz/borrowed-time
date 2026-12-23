"""Symbol „Wizyta kontrolera” na bęben automatu – dwie propozycje (23.12.2026, ROBOCZE): 1 – oko w trójkącie
ostrzegawczym, 2 – kontroler w meloniku. Ta sama kreska co reszta symboli: komórka 3 px, płótno 28×28 komórek,
tokeny palety, obrys `void` 1 komórka (gen_symbols_pixel.place).
Mapy: art/v3/three/pixel_maps/controller_1.txt, controller_2.txt (`.` = tło, legenda KEYS z gen_symbols_pixel).
Użycie (z katalogu repo): python3 art/v3/gen_controller_symbols.py ; potem godot --headless --import"""
from pathlib import Path

import gen_symbols_pixel as gs

MAPS = Path("art/v3/three/pixel_maps")
OUT = Path("assets/ui/reels")

for i in (1, 2):
    gs.FULL["_"] = (MAPS / f"controller_{i}.txt").read_text()
    gs.place(gs.art("_"), 28, 28, 3).save(OUT / f"sym_controller_{i}.png")
