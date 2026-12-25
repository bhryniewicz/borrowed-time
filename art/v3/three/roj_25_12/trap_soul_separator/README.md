# Separator Dusz (`trap_soul_separator`)

`THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_soul_separator.png`
(spoczynek) i `trap_soul_separator_work.png` (praca) + `podglad.png` w katalogu roboczym.

- `scene.js` – bryły; 1 jednostka = 1 komórka, płótno 120×120. Przebiegi: numer części, światło z cieniami, żar, zieleń.
- `pack.py` – komórka bierze część o największym udziale; tony z ramp tokenów, kontur `void-deep`, piksel ×2 → 240×240.
- Obie klatki mają ten sam kadr i podest, więc można je podmieniać w miejscu.
