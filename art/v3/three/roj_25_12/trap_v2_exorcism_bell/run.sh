#!/bin/sh
# sh run.sh – render → taśmy → podgląd; surowe rendery są kasowane
set -e
cd "$(dirname "$0")"
W=${W:-/tmp/claude-0/s/944135267093/scratchpad/roj/trap_v2_exorcism_bell}
export THREE_DIR=${THREE_DIR:-/tmp/claude-0/s/944135267093/scratchpad/roj/node_modules/three}
node render.mjs "$W/raw"
PYTHONDONTWRITEBYTECODE=1 python3 pack.py "$W/raw" "$W"
rm -rf "$W/raw"
