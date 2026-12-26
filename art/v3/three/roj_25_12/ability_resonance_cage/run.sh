#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut gry 1920×1080 do podglądu>
set -e
d=$(dirname "$0"); mkdir -p "$1"
node "$d/render.mjs" "$1/raw"
python3 "$d/pack.py" "$1/raw" "$1" "$2"
rm -rf "$1/raw"
