#!/bin/sh
# render -> pikselizacja -> podgląd; surowe rendery kasowane
set -e
cd "$(dirname "$0")"
S=/tmp/claude-0/s/944135267093/scratchpad/roj
export THREE_DIR="${THREE_DIR:-$S/node_modules/three}"
node render.mjs "$S/scrap3d_nut/raw"
python3 pack.py "$S/scrap3d_nut/raw" "$S/scrap3d_nut/podglad.png"
[ -n "$KEEP" ] || rm -r "$S/scrap3d_nut/raw"
