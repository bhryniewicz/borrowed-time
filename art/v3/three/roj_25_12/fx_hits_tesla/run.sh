#!/bin/sh
# z katalogu repo: THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <kadr gry 1920x1080>
H=art/v3/three/roj_25_12/fx_hits_tesla; K=zap_core,zap_glow,slowtime_core,slowtime_glow,fear_core,fear_glow,arc_core,arc_glow
node art/v3/three/skill_bolt/render.mjs $K --dir=$H --out=$1/raw && python3 $H/pack.py $1/raw && python3 $H/podglad.py $2 $1; rm -rf "$1/raw"
