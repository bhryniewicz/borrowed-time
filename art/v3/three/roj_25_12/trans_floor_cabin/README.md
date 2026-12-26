# trans_floor_cabin – kabina windy (przejście między piętrami)

`scene.js` (three.js, 1 jednostka = 1 piksel kratki) → `render.mjs` (Playwright, ×6) → `pack.py` (tony z tokenów, kontur,
drgania, lampy, iskry, liny, szyna) → `preview.py` (składa przejście z gotowych PNG).
Całość: `sh go.sh <katalog roboczy> <…/node_modules/three>`; surowe rendery kasuje sam.

Wynik: `assets/sprites/v3/roj/trans_floor_cabin*.png` w skali kratki, na ekranie ×3, filtr Nearest. Pozycje w kratkach pola 467×360.

| Plik (przyrostek) | Klatka | Kl. | Pozycja | Co |
| --- | --- | --- | --- | --- |
| (brak) | 256×360 | 24 | 105, 0 | kabina; otwór przezroczysty |
| `_back` | 176×192 | 2 | 145, 92 | wnętrze: 0 światło, 1 przygasa |
| `_dial` | 132×80 | 1 | 167, 14 | tarcza wskaźnika |
| `_needle` | 132×80 | 13 | jak tarcza | strzałka co 12°; piętro 1 / 2 / 3 = klatka 0 / 6 / 12 |
| `_plate` | 204×64 | 1 | 131, 288 | tabliczka; numer 50,8 104×20, nazwa 7,32 190×25 |
| `_rail` | 14×60 | 1 | x 109 i 343 | szyna, kafel pionowy |

Taśma (15 kl./s): 0–6 krata się zamyka (6 = trzask), 7–8 start, 9–14 jazda (pętla), 15–17 hamowanie, 18–23 otwarcie.
Drgania są w taśmie; `_back`, `_dial`, `_needle`, `_plate` i napisy przesuwa się o `DX`/`DY` z `pack.py`.
„Ogranicz ruch”: klatka 0.
