# reel_left_pipes_e – kolumna destylacyjna po LEWEJ stronie zwykłego automatu (propozycja, 25.12.2026)

`THREE_DIR=…/node_modules/three sh run.sh <kat. automat_lewa>` (`panel_bazowy.png` + `narzedzia/skora.py`, `test_zgodnosci.py`): three.js (`scene.js`: numer części, normalna, wysokość) → Playwright → `pack.py` (światło, skóra panelu, szkło, ruch) → PNG 1:1 + podgląd. `KEEP=1` zostawia surowe rendery.

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co |
| --- | --- | --- |
| `reel_left_pipes_e.png` | 519×1080 | statyczna = klatka 0 obu taśm |
| `reel_left_pipes_e_spin.png` | 3114×1080, 6 kl. | pętla kręcenia, ok. 140 ms: płyn w górę i w dół, motylek 30°/kl., para, wskazówka |
| `reel_left_pipes_e_win.png` | 3114×1080, 6 kl. | impuls wygranej, raz, ok. 140 ms; szczyt w klatce 3 |

Bieg: belka nad bębnami (114, 200) ← szyja y 168 ← kolumna x 22 (y 260–550) → motylek (20, 594) → pion x 20 → kolano (20, 920) → zbiornik z manometrem (78, 920) → rurka x 93 → rama walut (105, 789; kołnierz x 95–105).
Warstwa: nad ramą panelu, pod bębnami, licznikiem, walutami, zakładkami i wajchą. 1:1, filtr Nearest, nie skalować.
Cień i zacieki to gotowe kolory muru z `panel_bazowy.png` (alfa 254, metal ma 255 – test mierzy sam metal). Po zmianie tła panelu trzeba przeliczyć `run.sh`.
