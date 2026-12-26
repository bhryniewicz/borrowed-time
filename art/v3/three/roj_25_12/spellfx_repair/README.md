# spellfx_repair – zaklęcie „Naprawa / Repair” (automat bitewny)

`THREE_DIR=<pakiet three> ./run.sh <katalog podglądu>` → `scene.js` (three.js) → `render.mjs` (Chromium) → `pack.py`
(siatka 8×8 → piksel, tony z tokenów, obrys `void`, ×2). Wynik: `assets/sprites/v3/roj/spellfx_repair_<faza>.png`
oraz `podglad.png`, `podglad.gif`, `fx_fragment.json` (gotowe `tapes` + `params` do `data/spell_fx/repair.json`).

| taśma | klatka | kl. | kl./s | kotwica | hit_frame | still |
| --- | --- | --- | --- | --- | --- | --- |
| `cast` – klucz obraca koło o dwa skoki (kl. 2 i 5), od kl. 6 klucza nie ma: leci jako `fly` | 176×176 | 12 | 18 | 88,88 (`chamber`) | 5 | 5 |
| `fly` – klucz koziołkuje, warkocz iskier w prawo (lot w lewo), pętla | 128×96 | 8 | 18 | 40,48 | – | 0 |
| `shard` – rozgrzana śruba z iskrami, jedna na pułapkę, pętla | 64×64 | 6 | 18 | 24,32 | – | 0 |
| `hit` – klucz spada, dwa skoki (kl. 2 i 5), snop iskier, zielona mgła od stóp | 160×192 | 14 | 18 | 80,176 (`feet`) | 2 | 6 |

Przebieg z podglądu: `cast` 0,33 s → `fly` 0,24 s do punktu 170 px nad stopami, na środku pułapek → co 0,08 s od lewej naraz: `shard`
(0,11 s) do (feet + (4, −84)) i `hit` w `feet`. Pierwsze uderzenie: 0,68 s po rzuceniu. `applied == false`: sam `cast`. Bez błysku planszy.
