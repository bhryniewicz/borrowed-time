# _stal – metal maszyn w nowym kolorze (PRÓBA, decyzja autora 25.12.2026)

Tokeny `steel` `#a9adb8` i `steel-dark` `#74778a`: jasny metal maszyn i pułapek oraz ich ikon. Nie tekst, nie papier, nie kość.

- `przemaluj.py <przed>` – liczy zawsze z wersji sprzed zmiany (rozpakuj `przed.zip`): 48 × `trap_v3_*`, 32 × `trap_states_*`,
  6 efektów (`fx_slow_mark`, `fx_cage_hold_*`, `fx_hits_mech_*`), 4 kamienie rodzin `glyph_*`. Kolor stali bierze z `tokens.json`,
  więc inny odcień = zmiana tokenu, `tools/sync_palette.py` i ponowne uruchomienie (oraz `../icons_traps/pack.py`).
- 17 miniatur `icons_traps*.png` robi generator `../icons_traps/pack.py` (rampy IRON / STEEL / TIN).
- Karty i kreski schematów bez zmian: to tusz na papierze, metalu w nich nie ma.
- `kontrola.py <przed>` – alfa, złoto, resztki różowego metalu.
- `pack.py` w `trap_v3_*` nie zna stali: po nowym renderze pułapki puść jej PNG przez `przemaluj.py`.

## Jak cofnąć całość

1. `python3 cofnij.py` – 107 PNG i `icons_traps/pack.py` wracają z `przed.zip`. Nadpisuje też późniejsze zmiany tych plików.
2. `assets/palette/tokens.json` – usuń wpisy `steel` i `steel-dark`.
3. `tools/sync_palette.py` – usuń oba z `EXPECTED` i litery `M`/`m` z `LETTERS`, potem `python3 tools/sync_palette.py`.
4. Liczba tokenów w opisach 27 → 25: `tools/sync_palette.py`, `tools/harness/check_art.py`, `tools/harness/harness.py`.
5. `art/PALETA.md` – wiersze 39 i 40, „40 kolorów” → „38”, zdanie o stali przy „Maszyny”.
6. `godot --headless --import`, `python3 tools/harness/harness.py grafika`.
