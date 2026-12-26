# reel_left_pipes_a – rury zwykłego automatu po LEWEJ
Nakładka 519×1080 na panel (1:1, alfa 0/255, `texture_filter` Nearest, bez skalowania). Warstwa: nad ramą, pod bębnami, licznikiem, walutami i zakładkami.
- `reel_left_pipes_a.png` – spoczynek; `_spin.png` – 6 klatek poziomo (3114×1080), pętla ok. 8 kl./s; `_win.png` – 6 klatek, raz, ok. 10 kl./s, szczyt w klatce 3 (liczone od 0). Klatka 0 obu taśm = spoczynek.
- Rusza się tylko dźwignia, wskazówka, płyn we wzierniku i para przy (37, 446).
- Cień to pełne piksele pobrane z ramy (`rama.png`) i przyciemnione o 1–2 tony: po zmianie grafiki ramy uruchom ponownie.
- Potok: `scene.js` (three.js: id, normalna, głębokość) → `render.mjs` → `pack.py` (komórka 2,4 px, rampa 9 tonów ramy) → `podglad.py`. `THREE_DIR=…/three sh run.sh <katalog roboczy>`; w katalogu nadrzędnym musi leżeć `panel_bazowy.png`.
- Rysowane w `pack.py`, nie w 3D: wskazówka i kreski, obwódka manometru, ramka wziernika, para, zacieki.
