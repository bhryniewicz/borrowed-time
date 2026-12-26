#!/bin/sh
# z katalogu repo: THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <kadr gry 1920x1080>
H=art/v3/three/roj_25_12/spellfx_bolt
K=${K:-cell_core,cell_glow,cast_core,cast_glow,fly_core,fly_glow,burst_core,burst_glow,strike_core,strike_glow,strike2_core,strike2_glow,scorch_core,scorch_glow,scorch_soot}
node art/v3/three/skill_bolt/render.mjs $K --dir=$H --out=$1/raw && python3 $H/pack.py $1/raw && python3 $H/podglad.py $2 $1; rm -rf "$1/raw"
