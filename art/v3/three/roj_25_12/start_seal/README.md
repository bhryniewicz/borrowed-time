# start_seal – przycisk „Zacznij falę" jako rozkaz do przypieczętowania

Zwój wisi na łańcuchach pod sztandarem fal; klik = sygnet wbija lak ze znakiem firmy (rogata klepsydra, znak własny).

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co to |
| --- | --- | --- |
| `start_seal_idle.png` | 320×160 | zwój, puste koło na pieczęć, puste pole na napis |
| `start_seal_hover.png` | 320×160 | sygnet uniesiony nad kołem |
| `start_seal_press.png` | 2560×160 (8 × 320×160) | 0 zamach, 1 opad, **2 uderzenie (`hit_frame`)**, 3 docisk, 4–5 sygnet w górę, 6 gorący lak, 7 zastygły lak (stan po kliknięciu) |
| `start_seal_locked.png` | 320×160 | w trakcie fali: pieczęć przybita, zwój przygaszony |

- Piksel 2×2 px ekranu, tylko tokeny palety, alfa 0/255, filtr Nearest, skala 1.
- Górna krawędź płótna = dolna krawędź sztandaru (łańcuchy i odlatujący sygnet w klatce 5 są tam ucięte), więc przycisk rysować **pod** sztandarem fal.
- Sam zwój bez łańcuchów: ok. 316×118 px (od y = 36). Pole na napis: x 38…194, y 66…132, środek (116, 99); Silkscreen 24, 2 wiersze, kolor `scab-dark` (`void` w `locked`). Koło pieczęci: środek ok. (254, 98), średnica ok. 72 px.
- Proponowane czasy klatek `press` (ms): 90, 50, 80, 120, 70, 70, 250, 300. „Ogranicz ruch": od razu klatka 7.

## Odtworzenie

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut gry 1920×1080>` – `render.mjs` (dwa przebiegi: numer materiału i światło), `pack.py` (rampy tokenów, obrys), `podglad.py`; surowe rendery są kasowane.
Kształty, znak i pozy sygnetu: `scene.js` (`signShapes`, `S`); kolory: `RAMP` w `pack.py`. Rzut ukośny (`A`, `B`): papier jest na wprost, wysokość idzie w górę ekranu.
