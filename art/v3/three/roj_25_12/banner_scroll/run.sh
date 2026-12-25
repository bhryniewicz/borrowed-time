#!/bin/sh
# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut gry 1920x1080>
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 pack.py "$1/raw"
rm -r "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 podglad.py "$2" "$1"
