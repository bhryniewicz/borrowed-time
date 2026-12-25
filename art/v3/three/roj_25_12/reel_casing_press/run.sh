#!/bin/sh
# run.sh <katalog roboczy> <zrzut 1920×1080>  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs "$1/raw"; python3 -B pack.py "$1/raw" "$1" "$2"; rm -rf "$1/raw"
