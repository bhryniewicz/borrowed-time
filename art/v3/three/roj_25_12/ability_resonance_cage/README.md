# ability_resonance_cage – CELA DUCHÓW (Klatka Rezonansu)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut sali 1920×1080>` → `assets/sprites/v3/roj/ability_resonance_cage_*.png`, `fx_fragment.json` i podglądy w katalogu roboczym (surowe rendery kasuje).

| Taśma | Klatka | Klatki · kl./s | `hit_frame` | Kotwica | Pętla | Gdzie |
| --- | --- | --- | --- | --- | --- | --- |
| `grab` | 168×176 | 9 · 16 | 3 (dym kryje stwora – schować go) | (84, 150) = stopy stwora | nie | przy stworze; **wstecz** = powrót (stwora pokazać w 6. klatce od startu) |
| `wisp` | 64×64 | 8 · 16 | 0 | (32, 32) | tak | `ctx.fly`: 8 kopii co 0,03 s = smuga, od piersi (66 px nad stopami) do celi |
| `cell` | 112×144 | 10 · 10 | 2 (uderzenie w prawo; w lewo: 7) | (56, 80) = `center` pułapki | tak | cały areszt |
| `open` | 192×176 | 10 · 14 | 2 (drzwi odskakują) | (96, 102) = `center` pułapki | nie | koniec aresztu; **wstecz** = cela składa się z dymu i zamyka |

Wszystkie: warstwa `over` (nad pułapką), skala 1, Nearest. Klatka 0 `cell` = klatka 0 `open` co do piksela.
Kolejność (s od odpalenia): `grab` 0 → `open` wstecz 0,4 → `wisp` 0,5 → `cell` 1,11. Powrót: `open` 0 → `wisp` 0,28 → `grab` wstecz 0,5.

- `scene.js`: cela z prętów, dwa skrzydła na zawiasach, więzień, bryła dymu z kul (stałe ziarno).
- `pack.py`: komórki 6×6 → stal i zieleń z tokenów; strzępy dymu wycina szum (`ERODE` = próg na klatkę). Bez złota.
