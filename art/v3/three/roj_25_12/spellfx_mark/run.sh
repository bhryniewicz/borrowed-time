#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>
set -e
D=$(dirname "$0")
node "$D/render.mjs" "$1/raw"
python3 "$D/pack.py" "$1/raw" "$1"
rm -rf "$1/raw"
