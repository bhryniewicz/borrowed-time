#!/bin/sh
# run.sh <katalog roboczy> – render + pakowanie + podgląd (THREE_DIR = pakiet three)
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1/podglad.png"
