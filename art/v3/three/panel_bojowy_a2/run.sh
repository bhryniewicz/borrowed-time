#!/bin/sh
# sh run.sh <katalog roboczy> – render w porcjach + farba → <roboczy>/out/battle_a_*.png; potem skopiuj do
# assets/sprites/v3/roj/, `python3 -B manifest.py` i import Godota. THREE_DIR = katalog paczki three.
set -e
W=$1; cd "$(dirname "$0")"; mkdir -p "$W/out"
for b in f0,w1,w2 w3,w4,w5,w6 w7,w8,w9 w10,w11,h0 a0,a1,a2,a3,a4,a5,a6,a7 s0,s1,s2,s3,s4,s5,s6,s7; do
  node render.mjs "$W/raw" $b >"$W/r.log" 2>&1 || node render.mjs "$W/raw" $b >"$W/r.log" 2>&1
done
python3 -B pack.py "$W/raw" "$W" "$W/out"
(cd ../panel_hood && node render.mjs --out="$W/hood" >"$W/h.log" 2>&1)
python3 -B kaptur.py "$W/hood" "$W/raw" "$W" "$W/out"
