#!/bin/sh
# Użycie: THREE_DIR=… run.sh KATALOG_ROBOCZY [ZRZUT]
set -e
H=$(cd "$(dirname "$0")" && pwd); O="$1"; A="$H/../../../../../assets/sprites/v3/roj"
node "$H/render.mjs" "$O/raw" l1,l2,g1,g2,g3,g4
python3 "$H/pack.py" "$O/raw" "$A"
python3 "$H/podglad.py" "$A" "${2:-$O/../dzis.png}" "$O/podglad.png"
