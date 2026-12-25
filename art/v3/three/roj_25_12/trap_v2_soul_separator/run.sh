#!/bin/sh
# Całość: THREE_DIR=<…/node_modules/three> sh run.sh <katalog roboczy>   (surowe rendery są kasowane po spakowaniu)
cd "$(dirname "$0")" && node render.mjs --out="$1/raw" && python3 -B pack.py "$1/raw" ../../../../../assets/sprites/v3/roj "$1" && rm -rf "$1/raw"
