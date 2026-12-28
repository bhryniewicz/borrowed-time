#!/bin/sh
# sh run.sh <katalog roboczy> [wyjście] – render three.js + farba → assets/sprites/v3/roj/battle_lever_*.png
# Render pomija gotowe klatki w <katalog>/raw (po zmianie scene.js usuń ten katalog); pada z braku pamięci – próbuje dalej.
set -e
R=/tmp/claude-0/s/944135267093/scratchpad; export THREE_DIR=${THREE_DIR:-$R/roj/node_modules/three}
cd "$(dirname "$0")"
for _ in 1 2 3; do node render.mjs "$1/raw" >"$1/render.log" 2>&1 && break; done
python3 -B pack.py "$1/raw" "${2:-../../../../assets/sprites/v3/roj}"
