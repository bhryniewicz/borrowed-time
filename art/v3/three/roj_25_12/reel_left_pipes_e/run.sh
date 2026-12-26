#!/bin/sh
# THREE_DIR=…/node_modules/three sh run.sh <kat. automat_lewa: panel_bazowy.png + narzedzia/>
set -e; here=$(cd "$(dirname "$0")" && pwd); A=$1; O=$A/reel_left_pipes_e; mkdir -p "$O"
node "$here/render.mjs" "$O/raw"
python3 "$here/pack.py" "$O/raw" "$A/narzedzia" "$A/panel_bazowy.png"
python3 "$here/podglad.py" "$A/panel_bazowy.png" "$O"
python3 "$A/narzedzia/test_zgodnosci.py" "$here/../../../../../assets/sprites/v3/roj/reel_left_pipes_e.png" || true
[ -n "$KEEP" ] || rm -rf "$O/raw"
