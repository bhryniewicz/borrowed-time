#!/bin/sh
# sh run.sh <katalog roboczy> <zrzut walki> <zrzut przerwy>   (THREE_DIR = pakiet three)
set -e
cd "$(dirname "$0")"
node render.mjs "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 pack.py "$1/raw"
PYTHONDONTWRITEBYTECODE=1 python3 podglad.py "$2" "$3" "$1/podglad.png"
rm -r "$1/raw"
