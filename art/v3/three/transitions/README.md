# Przejścia między ekranami z three.js

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shadery Godota.

1. `npm install` (albo `THREE_DIR=<katalog pakietu three>`), potrzebny Playwright z Chromium.
2. `node render.mjs gate` / `node render.mjs shatter` → `out/<rodzaj>/` (`--frames=0,5 --samples=4` = szybka próba).
3. `python3 pack.py gate out/gate` / `python3 pack.py shatter out/shatter` → `assets/sprites/v3/transitions/`.
4. `godot --headless --import`; ustawienia importu trzymają pliki `.import` (taśmy obrazu stratne, `_ids` i `_uv`
   bezstratne, `fix_alpha_border=false` – to dane, nie obraz).

W grze: `scripts/ui/scene_transition_3d.gd`, sonda `tests/scenes/scene_transition_probe.tscn`.
Zmiana liczby klatek = zmiana `frames` / `hit_frame` / `size` we wpisach `transition_*` w `data/assets.json`.
