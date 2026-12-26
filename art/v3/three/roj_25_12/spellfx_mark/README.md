# spellfx_mark – Piętno, zaklęcie automatu bitewnego (25.12.2026)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/spellfx_mark_*.png` + `podglad.png/.gif`, `fx_fragment.json`.
`scene.js` = bryły i dane (R światło/żar, G część, B rozgrzanie; osobna warstwa poświaty), `pack.py` = komórka 2 px, barwy z tokenów.

| Taśma | Klatka | Klatki | Tempo | Kotwica | Rola |
| --- | --- | --- | --- | --- | --- |
| `_cast` | 128×160 | 12, `hit_frame` 6 = odlot | 18 | 64,96 (środek wnęki) | pieczęć żarzy się, stalowy stempel ją wybija |
| `_fly` | 112×112 | 8, pętla | 16 | 38,46 (środek znaku) | obrót skokami po 45°, smuga w prawo-dół (lot w lewo-górę) |
| `_hit` | 192×192 | 12, `hit_frame` 1 | 14 | 96,96 (pierś celu) | wbicie, pierścień, odpryski żaru i stali |
| `_over` | 96×112 | 14 (1 s) | 14 | 48,104 (czubek głowy) | znak nad celem: wskok, dwa tętnienia, zgaśnięcie |

„Ogranicz ruch”: cast 4, hit 5, over 3. Bez krwi i złota.
