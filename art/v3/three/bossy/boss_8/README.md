# Boss 8 „Odwrócony” (`boss_fig_turned_back`) – postać w sali

```
python3 matte.py <ilustracja boss_8.png> <tex>                        # farba, krycie i relief z ilustracji autora
THREE_DIR=<…>/node_modules/three node render.mjs <tex> <raw> [stan[:klatki]]   # ruch: boss.js (stawy, płaszcz, buty, obręcz)
python3 paint.py <raw> boss_fig_turned_back <repo>                    # taśmy, .tres, sprite; wypisuje wpisy manifestu
godot --headless --import
```

Farba jest przyklejona do bryły (nie pływa między klatkami). Gra nie ładuje nic z tego folderu.

## Umiejętność (`fx/`): kolec, obręcz, pęknięcia, gruz

```
THREE_DIR=<…>/node_modules/three node fx/fx.mjs <raw>   # kolec i obręcz w three.js
python3 fx/fx.py <raw> <repo>                            # pędzel, pęknięcia i gruz → boss_fx_turned_back_*.png
```
