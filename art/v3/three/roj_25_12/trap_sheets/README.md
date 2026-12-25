# Karty i sceny pułapek – cztery rodziny (rój, 25.12.2026)

`mech` / `tesla` / `ecto` / `seal`. three.js jest aparatem poza grą; gra dostaje tylko PNG z `assets/sprites/v3/roj/`.

```
export THREE_DIR=<…>/node_modules/three
node render.mjs <surowe>          # sceny (Playwright globalny)
python3 pack_stage.py <surowe>    # trap_sheets_stage_<rodzina>.png
python3 pack_sheets.py            # trap_sheets_<rodzina>.png (sam Python: papier z ../../../gen_machine_sheet.py)
python3 preview.py <katalog>      # podglad.png
rm -rf <surowe>
```

## `trap_sheets_<rodzina>.png` – 540×1030, przezroczyste brzegi, bez tekstów

Zamiennik `machine_sheet_<rodzina>`, układ = stałe w `scripts/ui/machine_sheet.gd` (x, y, szer., wys.):

| Pole | Prostokąt |
| --- | --- |
| pasek: firma z lewej, numer z prawej | 36, 31, 474, 24; **środek zajęty przez znak rodziny: x 211–261** |
| wzór rodziny pod paskiem | y 59–66 |
| zdjęcie (pusta hala, stopy na y 236) | 28, 70, 196, 192 |
| nazwa | 236, 74, 274, 92 |
| rodzaj i poziom | 236, 176, 274, 72 |
| opis | 36, 274, 474, 98 |
| parametry (kreski na y 378 i 550) | 36, 386, 474, 159 |
| gniazda kryształów | 36, 560, 474, 358 |
| **stempel rodziny** (nadruk w papierze) | ok. 390, 566, 124, 100 |
| rozbiórka | 36, 922, 474, 74 |

Jedno gniazdo mija stempel; przy dwóch i trzech prawa oprawa częściowo go zakrywa (rysuje się na nim).
Tusz stempla: `ash-light` / `volt` / `grace-dark` / `blood`.

## `trap_sheets_stage_<rodzina>.png` – 1548×1080, komórka 4 px, bez przezroczystości

Rozmiar `MachinePanel.DESIGN` (jak `machine_backdrop_<id>`); `MachinePanelStage` sam tła nie ma – rysuje je `MachinePanel`.

- Podstawa pułapki: piksel **546, 764** (= `STAGE_AT` 416,764 + przesunięcie tła 130 przy polu 1401 px). Blat: x 202–890, y 716–808.
- Miejsce na bryłę: x 306–786, y 284–764 (sprite 240 px ×2). Lampa kończy się na y ok. 270.
- Pod drukiem (x > 966) celowo ciemno. Gra kładzie na to jeszcze `DIM` 0,26.
