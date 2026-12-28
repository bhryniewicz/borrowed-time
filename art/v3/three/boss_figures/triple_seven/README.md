# Figura bossa `triple_seven` w stylu małych demonów (29.12.2026, ROBOCZE)

`figure.js` (bryła SDF i pozy) → `bossy/kit/render.mjs` (bufory three.js) → `bossy/kit/toy.py` + `look_toy.json` (farba: twarde plamy,
tusz) → `bossy/kit/pack_same.py` (te same taśmy, kadr i kotwica co w `data/assets.json`).

    export THREE_DIR=<.../node_modules/three>; B=<repo>/art/v3/three/boss_figures/triple_seven; K=<repo>/art/v3/three/bossy/kit
    node $K/render.mjs $B <raw> [taśma:klatka …] && python3 $K/toy.py $B <raw> <klatki> boss_fig_triple_seven
    python3 $K/pack_same.py <raw> <klatki> boss_fig_triple_seven [--gra]

Punkty z `scripts/ui/boss_fx/triple_seven.gd` (px ekranu od stóp): środek automatu (5, −153), kapelusz −272; 1 jednostka = 26,2 px ekranu.
