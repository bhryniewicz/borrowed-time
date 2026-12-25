#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> [slash,flood,burst,rain]
set -e
d=$(dirname "$0"); k=${2:-slash,flood,burst,rain}
node "$d/render.mjs" "$1/raw" "$k"
python3 "$d/pack.py" "$1/raw" "$k"
rm -rf "$1/raw"
python3 "$d/podglad.py" "$1"
