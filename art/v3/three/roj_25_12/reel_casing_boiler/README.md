# reel_casing_boiler – obudowa automatu: kocioł parowy (propozycja, nic nie podpięte)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy z ref.png>` – three.js → Playwright → `pack.py` → PNG + podgląd. `ref.png` = panel 519×1080 z gry.

| Plik (`assets/sprites/v3/roj/`) | Rozmiar | Co to jest |
| --- | --- | --- |
| `reel_casing_boiler_calm.png` | 519×1080 | stan zwykły; otwory UI przezroczyste |
| `reel_casing_boiler_battle.png` | 519×1080 | stan bitewny; pas pod pierścień 6 komór pusty |
| `reel_casing_boiler_start.png` | 8 × 519×1080 | nakładka na `calm`: tylko zmienione komórki + para; klatka 0 pusta, klatka 7 na `calm` = `battle` |

- Otwory (x, y, szer., wys.): okno (108, 226, 302, 352), zegar (170, 618, 180, 48), waluty (112, 698, 296, 104), zakładki (130, 828, 262, 134).
- Warstwy: wnęki UI → obudowa → taśma → kaptur, lampki, wajcha, menu. Oś wajchy bez zmian (463, 517). Nearest, skala 1, komórka 2 px.
- Tempo: 90 ms na klatkę; na klatce 4 znika rama okna i wysuwa się pancerz. „Ogranicz ruch”: od razu `battle`.
- Stany klatek (koło, ciśnienie, żar, pancerz): tablica `F` w `scene.js`, żar w `HEAT` w `pack.py`.
