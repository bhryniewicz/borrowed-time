# bosscard_main – malowana plansza wejścia „Audytor generalny” (three.js -> pędzel w Pythonie)

- `sculpt.py` – rzeźba ciała (siatki skin/head/horns/armor), `boss.js` – skrzydła, szata, materiały; `room.js` – sala i brama; `kit.js`, `run.js`, `render.mjs` – każda grupa i każde światło osobno (float32).
- `paint.py` – światła, żar rozety, kontra, domalowana twarz (`face`), tusz, pędzel, dym, winieta. Argument `draft` = szybko, bez pędzla.
- `preview.py` – całość, całość z napisem, test paralaksy, warstwy.

    python3 sculpt.py <raw>
    THREE_DIR=<.../node_modules/three> node render.mjs --out=<raw>
    python3 paint.py <raw> <wyniki>          # ok. 4 min; wyniki skopiować do assets/sprites/v3/roj/
    python3 preview.py <wyniki> <podglad.png>

Kolejność warstw: `_tlo`, `_boss`, `_dym`, `_przod` (ma też winietę i ciemny dół pod napis).
