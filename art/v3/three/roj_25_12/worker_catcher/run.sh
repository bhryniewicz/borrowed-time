#!/bin/bash
# bash run.sh → taśmy w assets/sprites/v3/roj/, podgląd w katalogu roboczym; surowe rendery są kasowane
W=${W:-/tmp/claude-0/s/944135267093/scratchpad/roj}; cd "$(dirname "$0")" || exit 1
THREE_DIR=${THREE_DIR:-$W/node_modules/three} node render.mjs "$W/worker_catcher/raw" && python3 -B pack.py "$W/worker_catcher/raw" "$W/worker_catcher"
rm -rf "$W/worker_catcher/raw"
