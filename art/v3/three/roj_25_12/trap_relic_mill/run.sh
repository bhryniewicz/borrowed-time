#!/bin/sh
# ./run.sh <katalog roboczy>
cd "$(dirname "$0")" && THREE_DIR=${THREE_DIR:-/tmp/claude-0/s/944135267093/scratchpad/roj/node_modules/three} node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1"
