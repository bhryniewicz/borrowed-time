# start_valve – przycisk „ZACZNIJ FALĘ” (zawór parowy)

Potok: `scene.js` (three.js, 11 ustawień dźwigni) → `render.mjs` (Playwright, ×8) → `pack.py` (kratka 170×80, tony z tokenów, ×2).

    D=/tmp/claude-0/s/944135267093/scratchpad
    THREE_DIR=$D/roj/node_modules/three node render.mjs $D/roj/start_valve/raw
    python3 pack.py $D/roj/start_valve/raw $D/roj/start_valve/podglad.png $D/poprawki/walka_v3/maszyny_zycie.png
    rm -r $D/roj/start_valve/raw

Wynik w `assets/sprites/v3/roj/`, wspólny kadr **340×160** (korpus w dolnych ok. 116 px, wyżej gwizdek i miejsce na parę):

- `start_valve_idle.png`, `start_valve_hover.png`, `start_valve_locked.png`
- `start_valve_press.png` – taśma 2720×160, 8 klatek (propozycja 14 kl./s, bez pętli; dźwignia mija poziom w klatce 2,
  pierwsza para w klatce 2, wybuch i skok manometru od klatki 3, ostatnia klatka przechodzi w `locked`)

Pole na napis (px kadru): x 28, y 66, 164×52. `BT Silkscreen PL` 16 px mieści „ZACZNIJ FALĘ” w jednej linii.
Napisu w PNG nie ma. Filtr Nearest.
