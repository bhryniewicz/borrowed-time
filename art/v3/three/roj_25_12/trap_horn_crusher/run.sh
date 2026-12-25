R=/tmp/claude-0/s/944135267093/scratchpad/roj
cd "$(dirname "$0")" && THREE_DIR=$R/node_modules/three NODE_PATH=$(npm root -g) node render.mjs $R/trap_horn_crusher/raw && \
python3 pack.py $R/trap_horn_crusher/raw $R/trap_horn_crusher/podglad.png $R/../poprawki/walka_v3/maszyny_zycie.png
