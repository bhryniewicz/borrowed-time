#!/bin/sh
# sh run.sh <katalog roboczy> <kadr gry> – render, pakowanie, podgląd; surowe przebiegi są kasowane. Wymaga THREE_DIR.
set -e; H=$(cd "$(dirname "$0")" && pwd); O="$H/../../../../../assets/sprites/v3/roj"
node "$H/render.mjs" "$1/raw"; python3 "$H/pack.py" "$1/raw" "$O"; rm -rf "$1/raw"; python3 "$H/preview.py" "$2" "$1"
