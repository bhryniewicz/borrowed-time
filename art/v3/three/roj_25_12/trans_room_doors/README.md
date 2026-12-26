# trans_room_doors – brama, pas muru i kurz przejścia między salami

`scene.js` (three.js: mur z bloków, krata, koła, łańcuch, lampa; osobne przebiegi światła i identyfikatorów) → `render.mjs`
(Playwright, ×6) → `pack.py` (komórka 3×3 px, rampy z tokenów) → `preview.py`. Całość: `THREE_DIR=… sh go.sh <katalog roboczy>`.

Wynik: `assets/sprites/v3/roj/trans_room_doors_*.png`, filtr Nearest, skala 1, taśmy poziome bez pętli.

| Plik | Klatka | Klatek | Zaczepienie |
| --- | --- | --- | --- |
| `side_open`, `side_close` | 240×420 | 6 | prawa krawędź pola, y 390; lewa strona = odbicie w poziomie |
| `top_open`, `top_close` | 420×240 | 6 | środek pola, y 104 (próg na linii posadzki ok. 344) |
| `bottom_open`, `bottom_close` | 420×162 | 6 | środek pola, dolna krawędź |
| `wall_v` | 144×1080 | 1 | między salami, ruch poziomy; portal y ok. 530–720 |
| `wall_v_tile` | 144×180 | 1 | przedłużenie `wall_v` w górę i w dół (okres 180 px, bez szwu) |
| `wall_h` | 1401×144 | 1 | między salami, ruch pionowy; portal na środku |
| `dust_v` | 240×750 | 7 | lewa krawędź nowej sali, y 330; prawa = odbicie w poziomie |
| `dust_h` | 1401×240 | 7 | dolna krawędź nowej sali; górna = odbicie w pionie |

Klatka 0 `open` = zamknięte, klatka 5 = otwarte. `close`: klatka 2 = uderzenie (`hit_frame`), 3 = odbicie, 5 = zamknięte.
Lampa: czerwona = zamknięte, zielona = otwarte. Czasy: otwieranie 0,12 s, opadanie 0,08–0,12 s, kurz ok. 0,4 s
(start razem z zatrzymaniem sali, może dogrywać już po przejściu).
