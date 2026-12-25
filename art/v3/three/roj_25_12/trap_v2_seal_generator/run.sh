#!/bin/bash
# run.sh [katalog roboczy z podglądem] – render, pakowanie, kasowanie surowych przebiegów
cd "$(dirname "$0")"; W=${1:-/tmp/claude-0/s/944135267093/scratchpad/roj/trap_v2_seal_generator}
export THREE_DIR=${THREE_DIR:-/tmp/claude-0/s/944135267093/scratchpad/roj/node_modules/three}
node render.mjs "$W/raw" && python3 pack.py "$W/raw" "$W"
[ "$KEEP" ] || rm -rf "$W/raw"
