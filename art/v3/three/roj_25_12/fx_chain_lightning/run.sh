#!/bin/sh
# render + taśmy + podgląd; użycie z katalogu repo: THREE_DIR=... sh run.sh <roboczy> <kadr gry>
H=art/v3/three/roj_25_12/fx_chain_lightning
node art/v3/three/skill_bolt/render.mjs arc_core,arc_glow,hit_core,hit_glow --dir=$H --out=$1 && python3 $H/pack.py $1 && python3 $H/podglad.py $2 $1/podglad.png
