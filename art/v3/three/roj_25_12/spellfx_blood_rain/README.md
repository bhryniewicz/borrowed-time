# spellfx_blood_rain – zaklęcie blood_rain (więcej monet za zabitych do końca fali)

Bez spadających monet i bez krwi. `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> [cast,fly,hit,mark,floor]`:
`scene.js` (three.js, numery tonów) → `render.mjs` → `pack.py` (tokeny, komórka 2×2 px, alfa 0/255) → `podglad.py`.
Wynik: `assets/sprites/v3/roj/spellfx_blood_rain_<faza>.png`; dane do `data/spell_fx/blood_rain.json`: `fx_fragment.json`.

| Faza | Klatka | Klatki | Kl./s | hit_frame | Kotwica | Gdzie |
| --- | --- | --- | --- | --- | --- | --- |
| cast | 128×192 | 9 | 20 | 6 (moneta odrywa się) | 64,124 | `ctx.chamber` |
| fly | 256×320 | 10 | 25 | – | 40,120 (moneta) | lot, warstwa sky |
| hit | 960×200, 4 w rzędzie | 10 | 22 | 0 | 480,140 | środek `ctx.ground` |
| mark | 128×128 | 11 | 20 | 2 | 64,64 | `chest` każdego stwora |
| floor | 192×128 | 11 | 20 | 2 | 96,76 | środek `ctx.ground`, gdy brak celów |

Kolejność: `cast` → po `cast_s` lot z `chamber + (0, from_dy)` do `ground.position + (to_dx, to_dy)` → w `arrived`:
`hit` + `ctx.impact()`, a `mark` z `delay = sweep_s * (x − ground.x) / ground.w` (od lewej, razem z czołem fali).
Smuga w `fly` jest wyrysowana wzdłuż toru: zmiana `arc`, `from_dy`, `to_*` lub `fly_s` wymaga zmiany `PATH` w `scene.js`
i `fps = 10 / fly_s`. Taśma ma przejść dokładnie raz na lot.
