#!/bin/sh
# THREE_DIR=<node_modules/three> sh run.sh <katalog roboczy>   (ok. 2 min; surowe przebiegi kasowane)
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 pack.py "$1/raw" && rm -rf "${1:?}/raw" && python3 podglad.py "$1"
