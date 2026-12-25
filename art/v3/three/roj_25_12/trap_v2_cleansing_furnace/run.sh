#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>  – render, taśmy, podgląd; surowe rendery kasuje
set -e
D=$(cd "$(dirname "$0")" && pwd)
node "$D/render.mjs" "$1/raw"
python3 "$D/pack.py" "$1/raw" "$1"
[ -n "$KEEP_RAW" ] || rm -rf "$1/raw"
