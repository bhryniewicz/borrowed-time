R=/tmp/claude-0/s/944135267093/scratchpad/roj
W=$R/trap_v3_horn_crusher
cd "$(dirname "$0")" && THREE_DIR=$R/node_modules/three NODE_PATH=$(npm root -g) node render.mjs $W/raw && \
python3 pack.py $W/raw $W $R/../poprawki/pulapki_v2/01_plansza_spoczynek.png
