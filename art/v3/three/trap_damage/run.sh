#!/bin/sh
# THREE_DIR=<pakiet three> ./run.sh <katalog podglądu>
: "${THREE_DIR:?ustaw THREE_DIR}"
set -e; d=$(dirname "$0"); r=$(mktemp -d "$1/raw.XXXX"); trap 'rm -rf "$r"' EXIT
node "$d/render.mjs" "$r"; python3 "$d/pack.py" "$r" "$1"
