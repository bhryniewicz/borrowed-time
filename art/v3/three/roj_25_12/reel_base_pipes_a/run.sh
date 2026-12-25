#!/bin/sh
# THREE_DIR=… sh run.sh <kat. roboczy z base.png>
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 pack.py "$1/raw" && rm -rf "${1:?}/raw" && python3 podglad.py "$1"
