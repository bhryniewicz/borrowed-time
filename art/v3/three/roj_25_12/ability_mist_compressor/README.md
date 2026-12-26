# ability_mist_compressor – ZIMNA MGŁA (Kompresor Mgły)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/ability_mist_compressor_{cast,fog,wisp}.png` + podglądy (render ok. 3 min; `ONLY=3,12` = wybrane klatki).

| Taśma | Klatka | Klatki · kl./s | `hit_frame` | Kotwica | Warstwa | Gdzie |
| --- | --- | --- | --- | --- | --- | --- |
| `cast` | 320×208 | 10 · 14 | 3 | (160, 144) = stopy pułapki | under | mgła z zaworów przy płycie i z leja; na koniec ta sama taśma wstecz = sprężarka wciąga mgłę |
| `fog` | 288×168 | 12 · 7, pętla | 0 | (144, 104) = stopy pułapki | under | jedna na każdą objętą pułapkę; przy odstępie 200 px łączą się w pas; co druga odbita i z inną klatką startu |
| `wisp` | 144×104 | 10 · 8, pętla | 0 | (72, 80) = stopy stwora | over | kłęby do pasa stwora |

- `scene.js`: mgła jako objętość z elipsoid (kłębów) z szumem, liczona promieniem w shaderze; pętle domykają się same (faza kłębu mod taśma).
- `pack.py`: komórka = 2 px, 5 zielonkawych szarości z tokenów (progi wspólne dla całej taśmy), 4 stopnie krycia. Celowo bez obrysu `void`.
- Wejście i zejście `fog`/`wisp`: krycie w 4 skokach (0,3 s) w kodzie. „Ogranicz ruch”: `cast` 4, pętle 0.
