#!/bin/sh
# ./go.sh <katalog roboczy>  (THREE_DIR = katalog pakietu three)
cd "$(dirname "$0")" && python3 frames.py && node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1"
