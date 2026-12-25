#!/bin/sh
# ./run.sh [id…] – render, pakowanie, podgląd; surowe rendery znikają na końcu (KEEP=1 zostawia)
R=/tmp/claude-0/s/944135267093/scratchpad/roj; W=$R/trap_states_mech
cd "$(dirname "$0")" && THREE_DIR=${THREE_DIR:-$R/node_modules/three} NODE_PATH=$(npm root -g) node render.mjs $W/raw "$@" && python3 pack.py $W/raw $W "$@"
[ -n "$KEEP" ] || rm -rf $W/raw
