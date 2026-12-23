# Przejścia między ekranami z three.js

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shadery Godota.

- `gate` – żelazne wrota (starsze, bez rozwoju).
- `stamp` – pieczątka na druku, teczka zamyka się i otwiera na nowym ekranie.
- `drawer` – akta wpadają do szuflady szafy, z innej szuflady wyjeżdża nowy ekran.
- `lift` – krata windy, zjazd piętro niżej, wskaźnik Kręgów.

Biurowe (`office.js`) używają grafik gry jako tekstur (druk, pieczęć, teczka, lak, znaki Kręgów, biurko). Ekran gry NIE jest
w klatkach: na kartce leży żywy obraz, a klatki niosą scenę bez ekranu, maskę z cieniem i tor kartki (macierze).

1. `npm install` (albo `THREE_DIR=<katalog pakietu three>`), potrzebny Playwright z Chromium.
2. `node render.mjs stamp` → `out/stamp/` (`--frames=0,5 --samples=4` = szybka próba; całość 5–15 min na procesorze).
3. `python3 pack.py stamp out/stamp` → `assets/sprites/v3/transitions/`.
4. `godot --headless --import`; ustawienia importu trzymają pliki `.import` (obrazy stratne 0,86, `_path` bezstratny
   z `fix_alpha_border=false` – to dane, nie obraz).

W grze: `scripts/ui/scene_transition_3d.gd`, sonda `tests/scenes/scene_transition_probe.tscn`.
Klatki `HIT`, `COVER`, `END` w skrypcie = `hit_frame`, `cover_frame`, `frames` we wpisach `transition_*` w `data/assets.json`.
Czasy zatrzymania i siła wstrząsu – stałe w `scene_transition_3d.gd`.
