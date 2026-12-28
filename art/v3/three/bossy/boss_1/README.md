# Boss 1 – widmo z latarnią (`boiler_warden`), postać w sali

- `figure.js` – bryła jako jedno pole odległości (GLSL w three.js), pozy i spis taśm; `look.json` – kolory farby.
- `../kit/` – wspólne: `render.mjs` + `stage.js` (bufory: normalne, światło, materiał, żar), `paint.py` (ton w plamach, smugi na
  fałdach, mgła, pociągnięcia pędzla, poświata), `pack.py` (taśmy, `SpriteFrames`, sprite, wpisy manifestu w `manifest.txt`).

    THREE_DIR=<…/node_modules/three> ./run.sh <katalog roboczy>                    # wszystko
    THREE_DIR=<…/node_modules/three> ./run.sh <katalog roboczy> idle:0 attack:4    # podgląd wybranych klatek

## Następny boss tym samym sposobem

1. Skopiuj `boss_1/` i narysuj bryłę w `figure.js`: `map()` zwraca (odległość, numer materiału), `smin` skleja części bez szwów,
   `emit()` mówi, co się żarzy. Stopy y=0, wzrost ok. 11, przód w prawo.
2. Sprawdź jedną klatkę bryły i farby (`run.sh … idle:0`), dopiero potem pozy: `REST` i skrajne klatki ciosu, trafienia, śmierci.
3. Kolory z ilustracji wpisz do `look.json`; `paint.py` można powtarzać bez renderu.
4. Pełny `run.sh`, wpisy z `manifest.txt` do `data/assets.json`, id grafiki w polu `figure` bossa w `data/bosses.json`.
