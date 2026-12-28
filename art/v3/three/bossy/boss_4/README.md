# Boss losowy 4 (`bell_bailiff`) – postać w sali (28.12.2026, ROBOCZE)

three.js to tylko aparat poza grą. Ciało jest jedną funkcją odległości (`body.glsl.js`), więc części zlewają się bez szwów;
kości i ruch: `rig.js`; kamera i kadr: `scene.js`; malowanie, krew, popiół: `paint.py`; taśmy i `.tres`: `pack.py`.

```
THREE_DIR=<pakiet three 0.170> node render.mjs --out=RAW --k=1.25      # --anim=walk --frames=0,3 = próba
python3 paint.py RAW FARBA            # trzeci argument: tylko wybrane stany, np. hit,die
python3 pack.py FARBA wpisy.txt       # assets/anim/boss/boss_fig_bell_bailiff/, wpisy do data/assets.json wkleić ręcznie
```

Dzwon umiejętności (`fx/`): `node fx/render.mjs --out=RAW`, `python3 fx/fx.py RAW <taśma.png>` → `boss_fx_bell_bailiff_bell`
(ikony `_icon`, `_icon_out` = klatki 4 i 9 wycięte do 96×96); `fx/bells.mjs` liczy miejsca dzwonów na postaci do
`data/boss_fx/bell_bailiff.json`.
