# trap_sacred_light – Generator Światła Sakralnego (rodzina Tesla)

three.js jako aparat poza grą; gra dostaje tylko PNG. Sprite 240×240 (kratka 120×120, piksel ×2), dwie klatki w tym samym kadrze.

```
THREE_DIR=<…>/node_modules/three node render.mjs <surowe>
python3 pack.py <surowe> ../../../../../assets/sprites/v3/roj [podglad.png]
```

- `scene.js` – bryły (1 jednostka = 1 komórka) i trzy przebiegi: część, normalna, głębokość; `pts.json` – punkty świateł w kadrze.
- `pack.py` – światło z lewej-góry, cienie z głębokości, tony z tokenów i ich mieszanek, kontur `void-deep`;
  klatka `_work` dokłada żar w lustrze, wiązkę i wyładowania na cewce. Wynik jest powtarzalny (stałe ziarno).
