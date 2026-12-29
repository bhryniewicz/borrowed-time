# Boss 8 „Odwrócony” – grafiki umiejętności (`fx/`)

Figura w sali: `../../boss_figures/turned_back_v4/`. Tu zostaje źródło kolca, obręczy, pęknięć i gruzu.

```
THREE_DIR=<…>/node_modules/three node fx/fx.mjs <raw>   # kolec i obręcz w three.js
python3 fx/fx.py <raw> <repo>                            # pędzel, pęknięcia i gruz → boss_fx_turned_back_*.png
```
