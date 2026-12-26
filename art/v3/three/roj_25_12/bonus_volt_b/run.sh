#!/bin/sh
# sh run.sh <katalog roboczy; w katalogu nad nim zrzuty stan_*.png> ; wymaga THREE_DIR
set -e
cd "$(dirname "$0")"; O=../../../../../assets/sprites/v3/roj
python3 base.py "$1"; node render.mjs "$1"; python3 pack.py "$1" "$O"; python3 preview.py "$1" "$O" --gif
rm -rf "$1/raw" "$1/comp.npz"
