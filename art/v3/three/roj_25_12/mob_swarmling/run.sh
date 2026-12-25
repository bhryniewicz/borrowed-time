#!/bin/sh
# run.sh <katalog roboczy>  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs --out="$1/raw"; python3 pack.py "$1/raw" "$1"; rm -r "$1/raw"
