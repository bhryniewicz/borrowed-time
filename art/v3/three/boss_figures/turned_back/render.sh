#!/bin/bash
# Klatka po klatce (powtórka po awarii przeglądarki; bufory kasowane od razu). THREE_DIR=<…>/node_modules/three bash render.sh <robocze> <taśma:klatka …>
H=$(cd "$(dirname "$0")" && pwd); K=$H/../../bossy/kit; W=$1; shift
for j in "$@"; do for n in 1 2 3 4; do node $K/render.mjs $H $W/raw $j && break; done
python3 $K/toy.py $H $W/raw $W/kl boss_fig_turned_back $j; rm -f $W/raw/*.f32; done
