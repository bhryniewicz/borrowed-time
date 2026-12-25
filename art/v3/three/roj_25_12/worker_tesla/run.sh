# bash run.sh  (render → taśmy → podgląd; surowe rendery kasowane)
set -e
R=/tmp/claude-0/s/944135267093/scratchpad/roj
W=$R/worker_tesla
cd "$(dirname "$0")"
trap 'rm -rf "$W/raw"' EXIT
THREE_DIR=$R/node_modules/three NODE_PATH=$(npm root -g) node render.mjs $W/raw
python3 -B pack.py $W/raw $W $R/../poprawki/walka_v3/maszyny_zycie.png
