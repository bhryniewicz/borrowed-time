#!/bin/sh
# THREE_DIR=<pakiet three> ./go.sh <katalog roboczy z fragment.json> [bez-renderu]   -> assets/sprites/v3/roj/studio_b_*.png + podglad.png
set -e; cd "$(dirname "$0")"; D=$1; A=../../../../../assets/sprites/v3/roj; export PYTHONDONTWRITEBYTECODE=1
[ -n "$2" ] || { mkdir -p "$D/r"; node render.mjs "$D/r" 1.5; }
python3 paint.py "$D/r" $A; python3 tape.py $A; python3 "$PWD/preview.py" $A "$D/fragment.json" "$D/podglad.png"
