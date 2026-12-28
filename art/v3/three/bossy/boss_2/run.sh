#!/bin/bash
# THREE_DIR=<pakiet three> ./run.sh <katalog roboczy> – render → taśmy w assets/anim/boss/iron_stoker/ (ok. 2 min)
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
python3 pack.py "$1/raw" ../../../../../assets/anim/boss/iron_stoker boss_fig_iron_stoker
python3 fx_steam.py
