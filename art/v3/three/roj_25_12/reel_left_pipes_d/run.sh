#!/bin/sh
# THREE_DIR=…/node_modules/three sh run.sh <…/automat_lewa/reel_left_pipes_d>
cd "$(dirname "$0")" && export PYTHONDONTWRITEBYTECODE=1 && node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1" && rm -rf "${1:?}/raw" && python3 podglad.py "$1" && python3 test_zgodnosci.py "$1/metal.png"
