# Boss 6 – `the_clog` (28.12.2026)

Postać do sali z ilustracji autora. Podmalówka: pole odległości (SDF) w fragment shaderze three.js – jedna zlana masa,
bez zakładek; faktura pędzla z ilustracji (`prep.py`). Malowanie: `paint.py` (plamy, maźnięcia, mgła, pioruny, krew).

```
python3 prep.py ILUSTRACJA.png RAW/paint.png
THREE_DIR=<…>/node_modules/three node render.mjs --out=RAW --tex=RAW/paint.png --ss=2 [--only="walk:0,1;hit"]
python3 paint.py RAW OUT RAW/paint.png [stan …]
python3 pack.py OUT WPISY.json      # taśmy + the_clog.tres; wpisy do ręcznego wklejenia w data/assets.json
```

Pozy i ruch: `pose()` w `boss.js`. Podgląd w grze: `tests/scenes/boss_the_clog_probe.tscn`.

Efekty umiejętności (`fx/`): twarz oderwana od bossa (`face.js`, `shader.js`), ikona i kałuża szlamu (`fx.py`).

```
THREE_DIR=<…> node render.mjs --dir=fx --out=FXRAW --tex=RAW/paint.png --ss=2
python3 fx/fx.py FXRAW RAW/paint.png      # → assets/sprites/v3/boss_fx/boss_fx_the_clog_*.png
```
