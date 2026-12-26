# ROZDARCIE – efekt umiejętności Separatora Dusz (`ability_soul_separator`)

`THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>` → trzy taśmy w `assets/sprites/v3/roj/` + podgląd i `fx_fragment.json` w katalogu roboczym.

| Taśma | Klatka | Kl. · kl./s | Kotwica | `hit_frame` | Co |
| --- | --- | --- | --- | --- | --- |
| `_rip` | 160×128 | 10 · 14 | 52, 80 (pierś stwora 1) | 3 | szczelina, zjawa wyrwana, wisi na nici (4–7), nić pęka (8), rusza (9) |
| `_soul` | 104×64 | 6 · 12, pętla | 72, 32 (głowa) | 0 | lot głową w prawo |
| `_splash` | 128×128 | 8 · 14 | 64, 68 (pierś stwora 2) | 1 | wpada, błysk, dym |

- Kolejność: `rip` w piersi stwora 1 → po jego końcu `soul` od piersi + (70, −36) do piersi stwora 2 → `splash`. Cel z lewej: `flip` i −70. Jeden stwór: samo `rip`.
- Klocek 2×2 px, tylko zieleń (`grace*`), `bone` i `void-deep`; bez złota i półprzezroczystości. Światło z lewej-góry liczone w `pack.py` z normalnych.
