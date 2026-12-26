#!/bin/sh
# sh go.sh <katalog roboczy> <…/node_modules/three> – render, pakowanie, podgląd; surowe rendery znikają.
cd "$(dirname "$0")" && THREE_DIR=$2 node render.mjs "$1/raw" && python3 pack.py "$1/raw" "$1"; rm -rf "$1/raw" __pycache__
