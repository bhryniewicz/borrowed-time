#!/bin/sh
# THREE_DIR=…/node_modules/three sh run.sh
K=/tmp/claude-0/s/944135267093/scratchpad/automat_lewa; W=$K/reel_left_pipes_b
cd "$(dirname "$0")" && node render.mjs $W/raw && python3 pack.py $W/raw && rm -rf $W/raw && python3 podglad.py && python3 pomiar.py && python3 $K/narzedzia/test_zgodnosci.py $W/metal.png
