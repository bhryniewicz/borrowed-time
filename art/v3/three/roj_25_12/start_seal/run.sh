#!/bin/sh
# run.sh <katalog roboczy> <zrzut 1920x1080>   (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs "$1/raw"; python3 pack.py "$1/raw"; rm -r "$1/raw"; python3 podglad.py "$1" "$2"
