"""Symbole umiejętności na bębny automatu (PROPOZYCJA, 23.12.2026, ROBOCZE): `bolt` – piorun („Burza”), `rain` –
ochłap chmury ciekący krwią („Krwawy deszcz”; sama kropla to już symbol Krwi), `overtime` – zegar kontrolny z kartą
(„Nadgodziny”).
Ta sama kreska co reszta symboli: komórka 3 px, płótno 28×28 komórek, tokeny palety, obrys `void` 1 komórka.
Piorun jest zimny (kość + popiół) – z daleka nie myli się z Krwią, Duszą ani Pieczęcią; Klucz ma ciepły cień.
Mapy: art/v3/three/pixel_maps/<nazwa>.txt (`.` = tło, legenda KEYS z gen_symbols_pixel).
Użycie (z katalogu repo): python3 art/v3/gen_skill_symbols.py ; potem godot --headless --import"""
from pathlib import Path

import gen_symbols_pixel as gs

for name in ("bolt", "rain", "overtime"):
    gs.FULL["_"] = Path(f"art/v3/three/pixel_maps/{name}.txt").read_text()
    gs.place(gs.art("_"), 28, 28, 3).save(f"assets/ui/reels/sym_{name}.png")
