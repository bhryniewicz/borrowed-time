#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut planszy>
set -e; H=$(cd "$(dirname "$0")" && pwd); O="$H/../../../../../assets/sprites/v3/roj"
node "$H/render.mjs" "$1/raw"; python3 "$H/pack.py" "$1/raw" "$O"; python3 "$H/preview.py" "$2" "$O" "$1"
[ -n "$KEEP" ] || rm -rf "$1/raw"
