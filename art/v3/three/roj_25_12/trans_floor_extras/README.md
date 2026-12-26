# trans_floor_extras – dodatki zjazdu windą (nic nie podpięte)

Pliki `assets/sprites/v3/roj/trans_floor_extras_*.png`; taśmy poziome, przezroczyste tło, Nearest. Kratka 3 px (jak kabina i szyb), kartka 2 px.
Układ odniesienia: pole 1401×1080, kabina z `trans_floor_cabin` (prowadnice x = 348 i 1050).

| Plik | Klatka | Kl. | FPS | Kotwica w klatce | Do czego |
| --- | --- | --- | --- | --- | --- |
| `mist` | 1404×1080 | 1 | – | (0, 0) | smugi mgły; bez szwu góra–dół; przewijać w górę ~1,35× szybciej niż ściana |
| `ghost_a` | 192×360 | 8 | 12, pętla | (96, 180) środek | duży rogaty duch, mija kabinę w górę (~1500 px/s) |
| `ghost_b` | 120×240 | 8 | 12, pętla | (60, 120) środek | mały duch (~1800 px/s) |
| `sparks` | 180×360 | 8 | 16, pętla | (36, 312) styk | snop w górę i w prawo; lewa prowadnica = odbicie, wtedy kotwica (144, 312) |
| `steam` | 480×324 | 10 | 14, raz | (44, 254) dysza | para hamulca w prawo; lewa strona = odbicie, kotwica (436, 254) |
| `order` | 320×420 | 10 | 12, raz | (160, 26) zacisk | zlecenie: 0–3 kartka faluje przy wsuwaniu, 4–5 stempel nadjeżdża, **6 = `hit_frame`**, 7–8 odrywa się, 9 = stan końcowy |

- Napis na zleceniu: prostokąt (46, 110, 228, 84) w klatce, kolor `void`; rysuje go gra przez `tr()`. Środek pieczęci: (232, 326).
- „Ogranicz ruch": bez mgły, duchów, iskier i pary; zlecenie od razu w klatce 9.
- Duchy rysować za kabiną, iskry i parę przed nią.

Render: `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` (surowe rendery kasuje sam; robi `podglad.png`, `kadry.png`, `podglad.gif`;
podgląd bierze ścianę i kabinę z `trans_floor_shaft_*` i `trans_floor_cabin_*`).
