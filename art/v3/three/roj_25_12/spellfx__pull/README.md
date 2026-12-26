# spellfx__pull – kocioł automatu bitewnego przy każdym pociągnięciu

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` (ścieżka bezwzględna) → `assets/sprites/v3/roj/spellfx__pull_*.png` + `podglad.png/.gif`, `fx_fragment.json`.

- `pull.js` – sceny (jednostka = klocek 2×2 px), `pack.py` – tony z tokenów, krycie w 4 stopniach, taśmy, podgląd w kadrze gry.
- Punkty liczone od `ctx.chamber` (w `_pull` = (1660, 900)); przesunięcia w `fx_fragment.json` → `params`.

| taśma | klatka | klatek / kl./s | kotwica | hit_frame | punkt ekranu |
| --- | --- | --- | --- | --- | --- |
| `rim` – obręcz zegara podskakuje o 2 px i błyska stalą | 240×112 | 8 / 18 | 120, 56 | 1 | 1661, 637 |
| `steam_a`, `steam_b` – para z boku zegara (prawa strona: `flip`) | 160×148 | 10 / 18 | 148, 104 | 2 | 1558 i 1764, 640 (po 0,04 s) |
| `mist` – zielony dym spod gzymsu ołtarza | 480×88 | 10 / 16, `cols` 8 | 240, 16 | 2 | 1660, 972 (po 0,05 s) |
| `spark_a`, `spark_b` – iskry z osi wajchy | 128×128 | 8 / 18 | 48, 52 | 1 | 1862, 540 |

Warianty a/b na zmianę przy kolejnych pociągnięciach. „Ogranicz ruch”: `rim` stoi na klatce 3, reszta na prawie pustej ostatniej.
Bez `ctx.shake()` – drgnięcie jest w `rim`, bo wstrząs całego ekranu męczy przy częstym klikaniu.
