# scrap3d_crate – ikona Złomu: kaseta na części (three.js)

`THREE_DIR=<three> node render.mjs <surowe>` → `python3 pack.py <surowe> <podglad.png>`

- `scene.js` – bryła (kaseta, wieko, zębatka, śruba, sprężyna, stempel), 1 jednostka = 1 komórka ikony; shader daje 4 tony wprost z tokenów, drugi przebieg to numery części.
- `pack.py` – 32 px renderu → komórka przez głosowanie (bez rozmycia), kontur `void` z numerów części, potem `PATCH`: ręczne wygładzenie zawartości i znaku firmy. Zmiana bryły w `scene.js` wymaga poprawienia albo usunięcia `PATCH`.
- Odmiana 1: na wprost, czerwona tabliczka. Odmiana 2: z narożnika, czerwona podszewka wieka i okrągła pieczęć.
- Kadr jak `icon_scrap`: 22×20 komórek po 5 px na 144×112, mała 12×12. `pack.py` korzysta z `../icon_scrap/pack.py` (paleta, „brak”).
