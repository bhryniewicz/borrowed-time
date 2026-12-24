# Przejścia między ekranami z three.js

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shadery Godota.

- `gate` – żelazne wrota (starsze, bez rozwoju).
- `stamp` – pieczątka na druku, teczka zamyka się i otwiera na nowym ekranie.
- `portcullis` – brama lochu (zjazd na głębszy poziom): kamienny łuk, brona z kolcami spada i idzie w górę, schody w dół.
  Głębia lochu jest zgniłozielona (rampa `GREENS`, `LOOK["portcullis"]["green"]`), czerwone tylko znicze. Ruch zwalnia
  `ease` (klatka taśmy → chwila); zmiana `ease` = nowe `NOTCHES` w `tools/audio/gen_transition_sfx.py`.
  Korytarz to płaskie plany w mgle; `userData.tool` trzyma je w rampie `NIGHT` bez fioletowej mgły na wierzchu.
- `lift` – krata windy: tylko źródło, w grze zastąpiona przez `portcullis` (taśmy usunięte 24.12.2026).

Biurowe (`office.js`) używają grafik gry jako tekstur (druk, pieczęć, teczka, lak, znaki Kręgów, biurko). Ekran gry NIE jest
w klatkach: na kartce leży żywy obraz, a klatki niosą scenę bez ekranu, maskę z cieniem i tor kartki (macierze).

Wygląd ma być ilustracją, nie renderem (autor, 24.12.2026; „mniej szczegółowa, bardziej rozmazana, zobacz na ilustracje
u nas”). Wzór: ekrany postaci – ciemne sylwetki o strzępionych brzegach na fioletowej mgle, płaskie światło w kilku plamach.
- Bryły rekwizytów (stempel, krata) to płaskie plamy farby bez świateł (`matte`, `blot`); bez nitów, śrub i drobnego druku.
- `paint.py` sklepuje wszystko w pociągnięcia i ściąga kolory do ramp `NIGHT` / `PAGE` / `REDS`; siła w `LOOK`.
- Czytelny zostaje tylko znak firmy (`userData.keep` → zielony kanał `zone`).
- Ekran leżący na kartce maluje shader `scene_transition_page.gdshader` (`BRUSH_PX` w `scene_transition_3d.gd`).

1. `npm install` (albo `THREE_DIR=<katalog pakietu three>`), potrzebny Playwright z Chromium.
2. `node render.mjs stamp` → `out/stamp/` (`--frames=0,5 --samples=4` = szybka próba; całość 5–15 min na procesorze).
3. `python3 paint.py stamp out/stamp out/stamp_malowane` (tylko biurowe; ok. 2 min).
4. `python3 pack.py stamp out/stamp_malowane` → `assets/sprites/v3/transitions/`.
5. `godot --headless --import`; ustawienia importu trzymają pliki `.import` (obrazy stratne 0,86, `_path` bezstratny
   z `fix_alpha_border=false` – to dane, nie obraz).

W grze: `scripts/ui/scene_transition_3d.gd`, sonda `tests/scenes/scene_transition_probe.tscn`.
Klatki `HIT`, `COVER`, `END` w skrypcie = `hit_frame`, `cover_frame`, `frames` we wpisach `transition_*` w `data/assets.json`.
Czasy zatrzymania i siła wstrząsu – stałe w `scene_transition_3d.gd`.
