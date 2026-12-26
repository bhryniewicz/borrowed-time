#!/bin/sh
# THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> – render, taśmy, podgląd, sprzątanie surowych
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1" && rm -rf "$1/raw"
