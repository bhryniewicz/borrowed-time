# reel_base_pipes_b – rury pod oknem bębnów, stan zwykły (nic nie podpięte)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` – three.js -> Playwright -> `pack.py` -> PNG + podgląd.

Układ: dwa kielichy pod gzymsem okna -> kolektor (wziernik na środku, końce w filarach) -> trójniki -> zawory po bokach
licznika -> rozdzielacz -> trzy wyloty nad monetami, ektoplazmą i częściami. Szara stal, 2 czerwone zawory, 1 szkło.

| Plik (`assets/sprites/v3/roj/`) | Klatki 519×1080 | Co |
| --- | --- | --- |
| `reel_base_pipes_b.png` | 1 | spoczynek |
| `reel_base_pipes_b_spin.png` | 6 (pętla, ok. 100 ms/kl.) | para z lewego złącza, bąble, obrót prawego zaworu (72° = 1 szprycha) |
| `reel_base_pipes_b_win.png` | 8 (raz, ok. 90 ms/kl.) | impuls od kielichów do walut; kl. 6 boczne krople, kl. 7 środkowa |

Kłaść na kamień, pod licznik i waluty. Nearest, skala 1, komórka 2 px. Bez zieleni: impuls = `PULSE` i `dull` w `pack.py`.
