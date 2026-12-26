R=/tmp/claude-0/s/944135267093/scratchpad
W=$R/umiejetnosci/curse_splitter/anim
cd "$(dirname "$0")" && THREE_DIR=$R/roj/node_modules/three NODE_PATH=$(npm root -g) node render.mjs $W/raw && \
python3 pack.py $W/raw $W $R/poprawki/walka_v3/maszyny_zycie.png; rm -rf $W/raw
