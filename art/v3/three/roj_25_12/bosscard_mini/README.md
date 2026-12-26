# bosscard_mini – malowana plansza wejścia „Młodszy audytor” (three.js -> pędzel w Pythonie)

- `boss.js` – postać wg sprite'a `boss_mini` (u,v = piksele sprite'a ×9 / 100), rzeźba z `sdf.js`; `room.js` – sala; `front.js` – brama, krata, latarnia; `kit.js` – kamera i materiały; `run.js` / `render.mjs` – każda grupa i każde światło osobno (float32).
- `paint.py` – światła, żar, kontra, tusz, pędzel, dym, winieta. `SZKIC=1` = szybko bez pędzla; `TLO=stare` = bez malowania tła od nowa.
- `preview.py` – całość z przykładowym napisem, kontrola składania warstw.

    THREE_DIR=<.../node_modules/three> node render.mjs --out=<raw> --q=3 [--layers=boss:key,boss:amb,...]
    python3 paint.py <raw> assets/sprites/v3/roj
    python3 preview.py assets/sprites/v3/roj <podglad.png>

Kolejność warstw: `_tlo`, `_boss`, `_dym` (bezszwowy w poziomie), `_przod` (ma też winietę i ciemny dół pod napis).
