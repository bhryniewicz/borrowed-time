# start_punch – przycisk „ZACZNIJ FALĘ” (zegar do odbijania kart pracy)

Potok: `scene.js` (three.js, 11 klatek) → `render.mjs` (Playwright, ×8) → `pack.py` (kratka 130×130, tony z tokenów, ×2) → `podglad.py`.

    D=/tmp/claude-0/s/944135267093/scratchpad
    THREE_DIR=$D/roj/node_modules/three sh run.sh $D/roj/start_punch $D/poprawki/walka_v3/naprawa_przerwa.png

Wynik w `assets/sprites/v3/roj/`, wspólny kadr **260×260**, przezroczyste tło, filtr Nearest:

- `start_punch_idle.png`, `start_punch_hover.png` (karta niżej, złota lampka i emalia jaśniejsze)
- `start_punch_press.png` – taśma 2080×260, 8 klatek (propozycja 14 kl./s, bez pętli): 0–1 karta wjeżdża, **uderzenie = 2**
  (cały zegar 2 px w dół, iskry), 3–6 dzwonek, 7 = karta odbita, lampka czerwona; dalej `locked`
- `start_punch_locked.png` – fala trwa: karta w szczelinie z pieczęcią, lampka czerwona, tabliczka i tarcza przygaszone

Pole na napis (px kadru): x 28, y 192, 204×40. `BT Silkscreen PL` 24 px mieści „ZACZNIJ FALĘ”. Napisu w PNG nie ma.
W klatce 2 taśmy pole leży 2 px niżej.
