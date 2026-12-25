#!/bin/sh
# THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <kadr gry 1920x1080.png>; surowe rendery są kasowane
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw" && python3 pack.py "$1/raw" && rm -r "$1/raw"
python3 -B podglad.py "$1" "$2"
rm -rf __pycache__
