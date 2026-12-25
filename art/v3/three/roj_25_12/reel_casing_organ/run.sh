#!/bin/sh
# sh run.sh <kat. roboczy> [klatki]
cd "$(dirname "$0")" && node render.mjs "$1/raw" "$2" && python3 pack.py "$1/raw" && rm -rf "$1/raw"
