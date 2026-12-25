# reel_pipes_sides – rury po bokach automatu bitewnego (propozycja, 25.12.2026)

Nakładka na dzisiejszy panel walki (nic nie zastępuje). `THREE_DIR=…/node_modules/three sh run.sh <kat. roboczy>` = three.js → `pack.py` → PNG (komórka 2 px).
Podgląd: `python3 podglad.py <zrzut spoczynek> <zrzut walki> <kat. roju>`. Pozy: `poses.json` (0–7 wejście, 7–12 pętla).

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co |
| --- | --- | --- |
| `reel_pipes_sides_battle.png` | 519×1080 | stan bitewny (= ostatnia klatka wejścia = klatka 0 pętli) |
| `reel_pipes_sides_calm.png` | 519×1080 | puste – zwykły automat zostaje kamienny |
| `reel_pipes_sides_in.png` | 4152×1080, 8 kl. | wejście, ok. 90 ms na klatkę; wstecz = wyjście |
| `reel_pipes_sides_loop.png` | 3114×1080, 6 kl. | para, wskazówka, prawy dolny zawór; ok. 130 ms na klatkę |

Bieg: rura dolna ze szkłem (ektoplazma z 6 komór, dwa króćce w ołtarz) → piony zewnętrzne x=15/504 → odgałęzienia y=72 → piony wewnętrzne x=98/421
i poprzeczka y=18 → krąg; spod kręgu krótkie rury do boków licznika. Części za kamieniem wycina maska z `pack.py` (`stone()`).
Wdrożenie: w `BattleSkin` między `_frame` a `_light` (poświata świec i runy malują się na rurach), dolna część nad ołtarzem, pod wajchą i menu.
