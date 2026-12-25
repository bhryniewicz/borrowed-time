#!/bin/sh
# THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <plansza.png>
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 -B pack.py "$1/raw" "$1/podglad.png" "$2" && rm -rf "$1/raw"
