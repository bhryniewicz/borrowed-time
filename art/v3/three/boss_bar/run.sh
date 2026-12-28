#!/bin/sh
# sh run.sh <katalog roboczy>   (THREE_DIR = pakiet three)
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 pack.py "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 medals.py "$1/raw"
rm -r "$1/raw"
