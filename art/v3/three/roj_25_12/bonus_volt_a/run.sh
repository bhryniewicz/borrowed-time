#!/bin/sh
# sh run.sh – z dowolnego katalogu; surowe rendery znikaja po spakowaniu
set -e
R=/tmp/claude-0/s/944135267093/scratchpad
export THREE_DIR=${THREE_DIR:-$R/roj/node_modules/three}
W=$R/bonus_elektryczny/bonus_volt_a; cd "$(dirname "$0")"
node render.mjs "$W/raw" | grep -v 'GL Driver' || true
python3 pack.py "$W/raw" "$W"
python3 shot.py "$W" 2,6,9,10
rm -r "$W/raw"
