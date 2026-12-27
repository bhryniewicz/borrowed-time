#!/bin/sh
# THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> – render i malowanie; potem godot --import
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
python3 pack.py "$1/raw" ../../../../assets/ui/side_panel/v6/play
