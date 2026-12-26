#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>
set -e; cd "$(dirname "$0")"; R=$(cd ../../../../.. && pwd); mkdir -p "$1/raw"
node render.mjs "$1/raw"; python3 pack.py "$1/raw" "$R/assets/sprites/v3/roj" fragment.json; rm -r "$1/raw"
