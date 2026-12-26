# spellfx_bolt – zaklęcie „Piorun” automatu bitewnego

three.js to aparat poza grą: `kit.js` (kopia z `../fx_hits_tesla/`), `sets.js` (sceny), `pack.py` (komórka 2 px, tokeny
`bone`, `volt`, `volt-dark`, `void`), `podglad.py` (kadr gry 1:1, czasy z `fx_fragment.json`). Z katalogu repo:

`THREE_DIR=<pakiet three> sh art/v3/three/roj_25_12/spellfx_bolt/run.sh <roboczy z fx_fragment.json> <kadr 1920x1080>`

Pojedynczy zestaw: `K=strike_core,strike_glow sh …`. Wynik: `assets/sprites/v3/roj/spellfx_bolt_<faza>.png`, Nearest, skala 1.

| Faza | Klatka, liczba (w rzędzie) | Tempo | `hit_frame` | Kotwica | Gdzie |
| --- | --- | --- | --- | --- | --- |
| `cell` | 128×144, 8 (8) | 18 | 2 | 64, 72 = środek pola | każde `ctx.hit_cells`, razem z `cast` |
| `cast` | 192×208, 10 (5) | 18 | 4 (wystrzał) | 96, 112 = środek wnęki | `ctx.chamber` |
| `fly` | 128×128, 8 (8), pętla | 18 | – | 52, 52 = kula | lot w lewo-górę, warkocz w prawo-dół |
| `burst` | 480×160, 8 (4) | 16 | 1 | 240, 56 = kula | koniec lotu, razem z pierwszym `strike` |
| `strike`, `strike2` | 192×480, 12 (6) | 18 | 2 | 96, 416 = pierś | na zmianę, co drugi z `flip`; posadzka 42 px pod kotwicą |
| `scorch` | 192×80, 10 (5) | 14 | 0 | 96, 40 | `feet`, od `hit` pioruna, najlepiej pod `strike` |

`strike`: 0–1 lider schodzi z góry, 2–3 pełny błysk, 4 przygaśnięcie, 5 drugie uderzenie tym samym kanałem, 6–7 zanik,
8–11 iskry. Czubek klatki jest 416 px nad piersią: pierś niżej niż y = 416 odsłoni ucięty początek pioruna.
