# spellfx_blast – „Wybuch” (automat bitewny)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/spellfx_blast_*.png` + podgląd i `fx_fragment.json`.
`scene.js` – bryły (wyjście: światło, żar, rodzaj), `pack.py` – siatka, tony z tokenów, obrys `void`, ×2. Stałe ziarno.
Ładunek = bryła z ikony `sym_blast.png` (trzy laski, obejma, manometr, lont; 29.12.2026).

| taśma | klatka | klatek (w rzędzie) | kl./s | hit_frame | still | kotwica | co |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `cast` | 192×192 | 12 (12) | 18 | 5 = start ładunku | 4 | 96,140 = środek wnęki | ładunek wyjeżdża, rozgrzewa się, para, odrzut |
| `fly` | 128×128 | 8 (8), pętla | 16 | – | 0 | 54,64 = środek ładunku | pełny obrót; płomień z prawej (leci w lewo) |
| `trail` | 96×96 | 8 (8) | 14 | – | 2 | 48,52 | kłąb zostawiany na torze co `trail_every_s` |
| `hit` | 960×360 | 14 (4) | 16 | 1 = błysk | 3 | 480,216 = linia stóp | błysk, ogień, pierścień, wał pyłu, dym, blachy, sadza |

Lot zaczyna się na `cast.hit` w punkcie wnęka + (0, `launch_dy`); w taśmie `cast` ładunku od klatki 5 już nie ma.
`arc` 600 = punkt kontrolny toru w `_ctx.fly` (szczyt łuku ok. 300 px nad cięciwą). Kłęby `trail` przestań stawiać `trail_stop_s` przed trafieniem.
