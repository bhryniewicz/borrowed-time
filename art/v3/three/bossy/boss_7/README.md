# Boss 7 – `triple_seven` (hazardzista z automatem w piersi)

Ilustracja autora → `prep.py` (wycięcie, relief, bębny z siódemką) → `scene.js` + `poses.js` w three.js (relief 3D z
rzutowaną ilustracją, bębny, żetony i buty z brył) → `paint.py` (mgła, pędzel, miękkie krawędzie, taśmy) → `pack.py`
(sprite spoczynkowy, `triple_seven.tres`, wpisy do `data/assets.json` na wyjście).

    THREE_DIR=<.../node_modules/three> ./go.sh <boss_7.png> <katalog roboczy> <repo>/assets/anim/boss/triple_seven
    python3 pack.py <katalog roboczy>

Podgląd w silniku: `tests/scenes/boss_triple_seven_probe.tscn`.

`fx/` – znaki umiejętności (`scripts/ui/boss_fx/triple_seven.gd`): `parts.js` (bryły) → `fx.py` (pędzel z `../kit/`).

    cd fx; THREE_DIR=<...> node render.mjs --out=<katalog> && python3 fx.py <katalog> --gra
