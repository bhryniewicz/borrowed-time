set -e
R=/tmp/claude-0/s/944135267093/scratchpad/roj
W=$R/mob_miniboss
cd "$(dirname "$0")" && THREE_DIR=$R/node_modules/three NODE_PATH=$(npm root -g) node render.mjs $W/raw
python3 pack.py $W/raw $W $R/../poprawki/walka_v3/maszyny_zycie.png
rm -rf $W/raw
