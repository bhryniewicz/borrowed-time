#!/bin/sh
# sh run.sh [katalog roboczy] – render (ok. 20 s) + farba (ok. 40 s) → assets/sprites/v3/roj/battle_a_*.png i wpisy w manifeście
set -e
R=/tmp/claude-0/s/944135267093/scratchpad; export THREE_DIR=${THREE_DIR:-$R/roj/node_modules/three}
W=${1:-$R/play29/wariant-a}; cd "$(dirname "$0")"
node render.mjs "$W/raw" 2>&1 | grep -v "GL Driver" || true
python3 -B pack.py "$W/raw" "$W" ../../../../assets/sprites/v3/roj
python3 -B manifest.py
rm -r "$W/raw"
