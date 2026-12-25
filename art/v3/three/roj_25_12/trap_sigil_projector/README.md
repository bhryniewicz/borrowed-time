# Projektor Sigili (rodzina Tesla) – rój three.js 25.12.2026

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs /tmp/raw                        # id.png, nrm.png, lit.png (×8), data.json
python3 pack.py /tmp/raw [katalog podglądu]     # assets/sprites/v3/roj/trap_sigil_projector{,_work}.png
```

`scene.js` – bryła (1 jednostka = 1 komórka, siatka 120 × 120); `pack.py` – rampy z tokenów, kontur, rdza, żar, sigil,
snop i iskry. Wynik 240 × 240 (komórka 2 px). Obie klatki mają tę samą bryłę i kotwicę: posadzka w y = 232.
Krótki snop jest wpieczony w `_work`; dłuższy promień do celu powinien być osobnym efektem.
