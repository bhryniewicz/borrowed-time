# trap_v2_sin_archive – Archiwum Grzechów v2 (rodzina Pieczęci; pod 120 px)

`./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_v2_sin_archive.png` (240×240), `_idle.png` (6 kl.), `_work.png` (8 kl.)
+ `podglad.png` i `podglad.gif`; komórka 2 px, 10 kl./s, surowe rendery są kasowane (`KEEP=1` zostawia).

- **`hit_frame` = 5** (od 0): karta grzechu wpada do szuflady, błysk, lak bieleje, manometr w czerwonym polu; 6–7 dym i domknięcie szuflady.
- Klatka 0 obu taśm = sprite (assert). Kotwica jak w v1: dół bryły y = 239, brzegi x = 6–229; nad dachem 32 px wolnego.
- Koło: 8 jednakowych kart i 8 zębów (podziałka 45°); spoczynek 7,5°/kl., praca 90° na pętlę, najwyżej 15°/kl. – tylko w przód.
- Części ruchome nie rzucają cienia; na nieruchomych zmieniają się tylko błysk, smuga i dym (kontrola w `pack.py`).
- `scene.js` bryła · `frames.json` pozy · `pack.py` tony z tokenów, papier z `form_credit.png`, znak rodziny, tarcza i efekty na siatce.
