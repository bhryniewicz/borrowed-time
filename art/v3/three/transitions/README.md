# Przejścia między ekranami z three.js

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shadery Godota.

- `gate` – żelazne wrota (starsze, bez rozwoju).
- `stamp` – pieczątka na druku, teczka zamyka się i otwiera na nowym ekranie.
- `lift` – krata windy, zjazd piętro niżej, wskaźnik Kręgów.

Biurowe (`office.js`) używają grafik gry jako tekstur (druk, pieczęć, teczka, lak, znaki Kręgów, biurko). Ekran gry NIE jest
w klatkach: na kartce leży żywy obraz, a klatki niosą scenę bez ekranu, maskę z cieniem i tor kartki (macierze).

Wygląd ma być ilustracją, nie renderem (autor, 24.12.2026): powierzchnie są malowane pędzlem (`strokes`, `surfaces().paint`),
a `paint.py` maluje klatki – otoczenie (`zone`, z `mesh.userData.soft`) rozmyte, w plamach farby, mgle i kolorach teł gry,
dokument / stempel / krata tylko ze zmiękczonymi brzegami. Siłę ustawia `LOOK` w `paint.py`.

1. `npm install` (albo `THREE_DIR=<katalog pakietu three>`), potrzebny Playwright z Chromium.
2. `node render.mjs stamp` → `out/stamp/` (`--frames=0,5 --samples=4` = szybka próba; całość 5–15 min na procesorze).
3. `python3 paint.py stamp out/stamp out/stamp_malowane` (tylko biurowe; ok. 1 min).
4. `python3 pack.py stamp out/stamp_malowane` → `assets/sprites/v3/transitions/`.
5. `godot --headless --import`; ustawienia importu trzymają pliki `.import` (obrazy stratne 0,86, `_path` bezstratny
   z `fix_alpha_border=false` – to dane, nie obraz).

W grze: `scripts/ui/scene_transition_3d.gd`, sonda `tests/scenes/scene_transition_probe.tscn`.
Klatki `HIT`, `COVER`, `END` w skrypcie = `hit_frame`, `cover_frame`, `frames` we wpisach `transition_*` w `data/assets.json`.
Czasy zatrzymania i siła wstrząsu – stałe w `scene_transition_3d.gd`.
