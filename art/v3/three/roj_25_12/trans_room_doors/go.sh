#!/bin/sh
# Render, taśmy, podgląd; surowe rendery kasowane. Katalog roboczy = $1, THREE_DIR = <…>/node_modules/three
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw" && python3 pack.py "$1/raw" && python3 preview.py "$1" && rm -rf "$1/raw"
