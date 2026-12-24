# Zmiana bohatera z three.js (makieta 24.12.2026)

three.js działa tu tylko jako aparat: renderuje klatki poza grą. Gra dostaje WebP/PNG i shader Godota.
Po jednym przejściu na wchodzącą postać, 49 klatek przy 60 kl./s (0,82 s):

- `condemned` – łańcuch napina się, ogniwo pęka, stara ilustracja rozpada się na odłamki.
- `butcher` – tasak tnie po skosie, płaty rozchodzą się na ścięgnach. Krew zawsze pełna (D270 – gra nie ma trybu ograniczonego).
- `penitent` – witraż składa się i pęka od uderzenia krucyfiksu.
- `gambler` – talia zasłania kadr i odlatuje, dwie kości.
- `clockmaker` – zegarek i przysłona zamykają się i otwierają.

Ilustracji NIE ma w klatkach: maska mówi, gdzie widać starą i nową, a macierze – jak leci każdy kawałek starej.

1. `THREE_DIR=<katalog pakietu three>` (albo `npm install three` tutaj), potrzebny Playwright z Chromium.
2. `node render.mjs condemned --out=DIR/condemned` (`--frames=0,18,30 --samples=4` = próba); wszystko: `sh run_all.sh DIR`.
3. `python3 pack.py DIR` → `assets/anim/char_enter_3d/`, potem `godot --headless --import`.
   Import: taśma stratna 0,9; `_mask` i `_path` bezstratne z `fix_alpha_border=false` (to dane, nie obraz).

`aparat.js` – kamera, światła, maski, pękanie, lot odłamków. `kit.js` – szum, materiały, próbkowanie
(własna kopia z przejść ekranów). 
`HIT` w skrypcie = `hit_frame` we wpisach `char_enter_3d_*` w `data/assets.json`. W grze: `scripts/ui/char_enter_3d.gd`,
sonda `tests/scenes/char_enter_3d_probe.tscn`.
