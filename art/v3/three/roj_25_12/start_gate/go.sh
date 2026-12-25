#!/bin/sh
# Całość: render + pakowanie + podgląd; surowe rendery znikają.
D=/tmp/claude-0/s/944135267093/scratchpad; cd "$(dirname "$0")"
THREE_DIR=$D/roj/node_modules/three node render.mjs $D/roj/start_gate/raw && python3 pack.py $D/roj/start_gate/raw $D/roj/start_gate/podglad.png $D/poprawki/walka_v3/maszyny_zycie.png
rm -rf $D/roj/start_gate/raw
