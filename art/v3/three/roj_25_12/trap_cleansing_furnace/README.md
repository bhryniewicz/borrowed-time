# Piec Oczyszczenia (rodzina Pieczęci) – rój three.js 25.12.2026

    export THREE_DIR=<…>/node_modules/three        # Playwright globalny
    node render.mjs /tmp/raw
    python3 pack.py /tmp/raw [podglad.png]

- `scene.js` – bryły (numery części w nagłówku), klatki `idle` i `work`; przebiegi: część + cień, normalna, położenie.
- `pack.py` – światło z lewej-góry, cegły, poświata żaru, kontur, rampy z tokenów, komórka 2 px.
- Wynik: `assets/sprites/v3/roj/trap_cleansing_furnace.png` i `_work.png`, 240×240, to samo płótno (podmiana 1:1).
