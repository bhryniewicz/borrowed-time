# reel_casing_organ – obudowa automatu „organy parowe” (propozycja, 25.12.2026)

`THREE_DIR=…/node_modules/three sh run.sh <kat. roboczy>` = three.js → Playwright → `pack.py` → PNG (komórka 2 px, Nearest, skala 1).
Podgląd: `python3 podglad.py <zrzut spoczynek> <zrzut walki> <kat.>`. Pozy klatek: `poses.json` (ciśnienie, koło, miechy, rogi, proporce).

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co |
| --- | --- | --- |
| `reel_casing_organ_calm.png` | 519×1080 | stan zwykły (= klatka 0 taśmy) |
| `reel_casing_organ_battle.png` | 519×1080 | stan bitewny (= klatka 7) |
| `reel_casing_organ_start.png` | 4152×1080, 8 klatek | uruchomienie, ok. 110 ms na klatkę; w tył = wygaszenie |

Otwory (px panelu, x0 y0 x1 y1): bębny 107 226 411 578 · zegar 168 616 351 668 · waluty 111 698 409 802 · zakładki 128 826 394 965.
Pas na pierścień 6 komór: 67 186 452 618, w walce gładki. Wajcha: gniazdo wklejone piksel w piksel z dzisiejszej ramy v6.
Kaptur, lampki, drążek z gałką i przycisk menu to osobne warstwy gry – nakładane na obudowę.
Przy wdrożeniu: tło kamieni bębnów, zegara i walut jest dziś wypalone w `side-panel-top-wall.png` – trzeba je wyciąć na warstwę pod obudową.
