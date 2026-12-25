#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>   (potem: godot --headless --import)
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 pack.py "$1/raw"
rm -r "$1/raw"
