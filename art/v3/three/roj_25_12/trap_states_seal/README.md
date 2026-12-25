# trap_states_seal – stany pułapek rodziny Pieczęci (uszkodzona / zniszczona), rój 25.12.2026

    export THREE_DIR=<…>/node_modules/three        # Playwright globalny
    node render.mjs /tmp/raw [id,id]
    python3 pack.py /tmp/raw [podglad.png]

- `render.mjs` – czyta `../trap_<id>/scene.js` i wstrzykuje w pamięci dwa zaczepy (bryła, światło żaru); źródeł nie zmienia.
- `states.js` – co się przekrzywia, odpada i sypie w każdej pułapce (`MOD.<id>.damaged/broken`).
- `pack.py` – kolory z `../trap_<id>/pack.py`; piksele stanu tylko tam, gdzie zmieniła się bryła lub blask żaru, reszta to kopia
  `trap_<id>.png`. Dalej 2D: pęknięcia, szkło, dym, iskry.
- Wynik: `assets/sprites/v3/roj/trap_states_seal_<id>_{damaged,broken}.png`, 240×240, kadr i kotwica jak `trap_<id>.png`.
