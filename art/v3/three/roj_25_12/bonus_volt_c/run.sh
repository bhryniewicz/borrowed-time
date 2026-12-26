#!/bin/sh
# sh run.sh – render (ok. 5 min przy obciążonej maszynie) + obróbka; surowe pliki znikają
set -e
R=/tmp/claude-0/s/944135267093/scratchpad; export THREE_DIR=${THREE_DIR:-$R/roj/node_modules/three}
W=$R/bonus_elektryczny/bonus_volt_c; cd "$(dirname "$0")"
node render.mjs "$W/raw"
python3 pack.py "$W/raw" "$W" ../../../../../assets/sprites/v3/roj
rm -r "$W/raw"
