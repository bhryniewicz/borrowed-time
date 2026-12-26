# ability_sin_archive – PIECZĘĆ PROGU (umiejętność Archiwum grzechów)

`bash run.sh` (ok. 1 min) → `assets/sprites/v3/roj/ability_sin_archive_{cast,card,on,seal,off,stamp}.png` + podgląd i `fx_fragment.json` w katalogu roboczym.
`scene.js` – bryły three.js (przebiegi id i światło), `pack.py` – kratka 2 px, tony z tokenów, kontur `void-deep`.

| Taśma | Klatka | Klatki, tempo | hit_frame | Kotwica | Co |
| --- | --- | --- | --- | --- | --- |
| `cast` | 224×256 | 10, 14 kl./s | 4 (karty w powietrzu, 0,29 s – start `card`) | [112, 186] środek pułapki | żar w szufladach, błysk lampy, wachlarz kart |
| `card` | 48×48 | 8, 16 kl./s, pętla | 0 | [24, 24] | wirująca karta do `ctx.fly` na miejsce w rzędzie |
| `on` | 80×96 | 8, 14 kl./s | 3 (lak uderza w kartę) | [40, 46] środek laku | zapalenie pieczęci; kl. 7 = `seal` 0 |
| `seal` | 80×96 | 6, 7 kl./s, pętla | 0 | [40, 46] | pieczęć w rzędzie: puls znaku, wstęgi; karta i zacisk stoją |
| `off` | 80×96 | 8, 14 kl./s | 1 (lak pęka) | [40, 46] | zużyta pieczęć: lak spada, karta się spala |
| `stamp` | 144×188 | 10, 14 kl./s | 3 (uderzenie, 0,21 s) | [72, 124] pierś stwora | ręczny stempel; kl. 9 = sam znak (puszczać z `hold`) |

Jedno miejsce w rzędzie: `card` → `on` → `seal` → `off`. Trafienie stwora: `stamp` i `off` startują razem.
„Ogranicz ruch”: cast 3, on 7, seal 0, off 1, stamp 9.
