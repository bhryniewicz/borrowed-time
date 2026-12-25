# bg3d_b – tło „nawiedzone archiwum” (three.js -> malowane)

- `kit.js` – wspólne: kamera „lens shift” (ściana na wprost, podłoga z góry, styk y=330), materiały z fakturą, klocki. Bez zmian między pomieszczeniami.
- `room.js` – pomieszczenie + `LIGHTS`. **Jedyny plik do podmiany przy nowym piętrze.** `X(px)`, `F(px, py)` przeliczają piksele ekranu na scenę.
- `run.js`, `render.mjs` – każda warstwa światła osobno (amb/green/warm/red/cold/emit + normalne), float32.
- `paint.py` – kolory i siły świateł, tusz, mgła, pociągnięcia pędzla, winieta; druga wersja: piksel 6 px. Zmiana nastroju bez renderu. Pozycje poświat (winda, lampy, witraż, piec) są tu wpisane w px.
- `preview.py` – podstawienie pod zrzut gry.

    THREE_DIR=<.../node_modules/three> node render.mjs --out=<raw> --q=12
    python3 paint.py <raw> assets/sprites/v3/roj
    python3 preview.py <zrzut.png> assets/sprites/v3/roj <podglądy>
