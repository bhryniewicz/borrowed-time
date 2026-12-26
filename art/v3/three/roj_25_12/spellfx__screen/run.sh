#!/bin/sh
# run.sh <katalog roboczy> [tylko ta taśma, np. impact]  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs "$1/raw" $2
python3 pack.py "$1/raw" "$1"
rm -rf "$1/raw"
