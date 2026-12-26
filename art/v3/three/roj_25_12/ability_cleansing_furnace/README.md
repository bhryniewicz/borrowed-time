# ability_cleansing_furnace – WYPALONY KRĄG (Piec Oczyszczenia)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut sali 1920×1080>` → `assets/sprites/v3/roj/ability_cleansing_furnace_*.png`, `fx_fragment.json` i podglądy w katalogu roboczym (surowe rendery kasuje).

| Taśma | Klatka | Klatki · kl./s | `hit_frame` | Kotwica | Pętla | Warstwa |
| --- | --- | --- | --- | --- | --- | --- |
| `cast` | 264×176 | 10 · 14 | 4 (wybuch płomieni, 0,29 s) | (132, 124) = środek kręgu | nie | `mid` |
| `ring` | 264×176 | 12 · 10 | 0 | (132, 124) | tak | `mid` |
| `end` | 264×176 | 10 · 12 | 4 (ogień zostaje już tylko na obwodzie) | (132, 124) | nie | `mid` |
| `burn` | 96×96 | 8 · 10 | 0 | (48, 80) = stopy stwora | tak | `over` |

Skala 1, Nearest. `cast` (0,71 s) → `ring` do końca strefy → `end`; `burn` przez `follow_victim`, dopóki trwa `burn`.
Środek kręgu: x = `center` pułapki, y = stopy stworów przy niej; krąg ma 208×79 px, więc przy stopach nie sięga pułapki.

- `scene.js`: znak (SDF, stała grubość kresek w rzucie), 58 języków ognia, 16 smug dymu, iskry; stałe ziarno, ruch okresowy.
- `pack.py`: komórki 4×4 → czerwienie i szarości z tokenów, dym z kryciem 160, osmalenie 150. Bez złota.
- Znak w pętli stoi; zmienia go tylko zamierzona fala żaru od środka (jedna na pętlę).
