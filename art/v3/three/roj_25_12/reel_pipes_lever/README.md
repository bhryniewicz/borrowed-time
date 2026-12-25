# reel_pipes_lever – napęd wajchy: rury na dzisiejszym bitewnym panelu (propozycja, 25.12.2026)

`THREE_DIR=…/node_modules/three sh run.sh <kat. roboczy z base.png>` (base.png = zrzut panelu bitewnego 519×1080) = three.js → Playwright → `pack.py` → PNG (komórka 2 px) + podgląd.

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co |
| --- | --- | --- |
| `reel_pipes_lever_battle.png` | 519×1080 | nakładka w fali (= klatka 0 pętli = ostatnia klatka wejścia) |
| `reel_pipes_lever_calm.png` | 519×1080 | puste – w stanie zwykłym rur nie ma |
| `reel_pipes_lever_in.png` | 4152×1080, 8 klatek | wejście, ok. 90 ms na klatkę; w tył = powrót |
| `reel_pipes_lever_loop.png` | 3114×1080, 6 klatek | praca, ok. 120 ms: para, pęcherzyki, obrót koła zaworu |

Bieg: oś wajchy → trójnik (508, 541) → za kręgiem → wziernik (y 262–326) → za półką → kolano → zawór z gwizdkiem (428, 84) → łuk kaptura; tłoczysko pod wajchą (430, 582) → siłownik → płyta ołtarza (430, 812).
Warstwa w grze: nad ramą i ołtarzem `BattleSkin`, pod drążkiem i gałką wajchy oraz przyciskiem menu. Zasłanianie (krąg, półka, świece) wycięte w PNG – maska `FRONT` w `pack.py`.
