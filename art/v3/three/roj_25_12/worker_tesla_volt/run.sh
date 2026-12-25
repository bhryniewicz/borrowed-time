# bash run.sh  (render bryły z ../worker_tesla → taśmy volt → kontrola → podgląd; surowe rendery kasowane)
set -e
R=/tmp/claude-0/s/944135267093/scratchpad/roj
W=$R/worker_tesla_volt
cd "$(dirname "$0")"
mkdir -p "$W"
trap 'rm -rf "$W/raw"' EXIT
THREE_DIR=$R/node_modules/three NODE_PATH=$(npm root -g) node ../worker_tesla/render.mjs "$W/raw"
python3 -B pack.py "$W/raw" "$W" "$R/../poprawki/walka_v3/maszyny_zycie.png"
