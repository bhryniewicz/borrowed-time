#!/bin/sh
# THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>: render → taśmy → podgląd; surowe rendery są kasowane
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
python3 pack.py "$1/raw" "$1"
[ -n "$KEEP_RAW" ] || rm -rf "$1/raw"
