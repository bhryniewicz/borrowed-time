#!/bin/bash
# run.sh <katalog roboczy> [pozy] – render + obróbka + podgląd
set -e
H=$(cd "$(dirname "$0")" && pwd); W=$1; O=$H/../../../../../assets/sprites/v3/roj; mkdir -p "$W/raw"
node "$H/render.mjs" "$W/raw" "$2" "${3:-28}"
python3 "$H/pack.py" "$W/raw" "$O" $4
python3 "$H/podglad.py" "$O" "$W/../dzis.png" "$W/podglad.png"
