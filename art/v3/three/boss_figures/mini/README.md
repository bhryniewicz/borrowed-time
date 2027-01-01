# Mini-boss (`boss_mini`) – figura chodząca po sali

Styl małych demonów hordy (29.12.2026, ROBOCZE): twarde ziarno, 5 płaskich tonów, tusz między częściami. Wzór: `bosscard_mini_boss`.

- `figure.js` – bryła (pole odległości, GLSL w three.js), szkielet z IK, pozy i spis taśm; numery materiałów w nagłówku.
- `look_toy.json` – barwy na ekranie; zmiana kolorów wymaga tylko `toy.py`. Wspólne narzędzia: `../../bossy/kit/`.

    K=../../bossy/kit; export THREE_DIR=<…/node_modules/three>
    node $K/render.mjs $PWD <robocze>/raw [taśma:klatka …]
    python3 $K/toy.py $PWD <robocze>/raw <robocze>/kl boss_mini [taśma:klatka …]
    python3 $K/pack_same.py <robocze>/raw <robocze>/kl boss_mini [--gra]     # potem import Godota

Chód: stopa w podporze cofa się 3,125 j. (100 px taśmy = `loop_px`) na pętlę.

## Wygląd matowy (2.01.2027, obecny w grze)

`mat_sdf.js` (uproszczona bryła na tych samych pozach), `mat.json` (barwy), `mat_sprite.py`; `figure.js` bez zmian. Stare taśmy: `art/v3/archiwum_bossy_przed_matem/boss_mini/`.

    cd art/v3/three/boss_figures; export THREE_DIR=<…/node_modules/three>
    PX=128 python3 -B _mat/sdf.py mini <wynik> [taśma:klatka …]
    python3 -B _mat/tasmy.py mini <wynik> --gra; python3 -B mini/mat_sprite.py <wynik>     # potem import Godota
