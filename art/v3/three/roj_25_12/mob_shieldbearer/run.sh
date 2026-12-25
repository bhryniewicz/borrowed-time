#!/bin/bash
# THREE_DIR=<pakiet three> bash run.sh <katalog roboczy> <zrzut gry 1920×1080>
set -e
H="$(cd "$(dirname "$0")" && pwd)"
node "$H/render.mjs" "$1/raw"
python3 "$H/pack.py" "$1/raw" "$1" "$2"
rm -r "$1/raw"
