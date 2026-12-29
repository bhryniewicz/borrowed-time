# Boss 6 – `the_clog`: efekty umiejętności

Figura na sali jest w `../../boss_figures/the_clog_v4/` (29.12.2026). Tu zostają źródła efektów (`fx/`): twarz oderwana od
bossa (`face.js`, `shader.js`), ikona i kałuża szlamu (`fx.py`, korzysta z `paint.py`).

```
python3 prep.py ILUSTRACJA.png RAW/paint.png
THREE_DIR=<…> node render.mjs --dir=fx --out=FXRAW --tex=RAW/paint.png --ss=2
python3 fx/fx.py FXRAW RAW/paint.png      # → assets/sprites/v3/boss_fx/boss_fx_the_clog_*.png
```
