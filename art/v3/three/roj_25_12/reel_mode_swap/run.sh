#!/bin/sh
# sh run.sh – z dowolnego katalogu; surowe rendery znikają po spakowaniu
set -e
R=/tmp/claude-0/s/944135267093/scratchpad
export THREE_DIR=${THREE_DIR:-$R/roj/node_modules/three}
W=$R/roj/reel_mode_swap; cd "$(dirname "$0")"
node render.mjs "$W/raw"
python3 pack.py "$W/raw" "$W/podglad.png" "$R/poprawki/walka_v3/naprawa_przerwa.png"
rm -r "$W/raw"
