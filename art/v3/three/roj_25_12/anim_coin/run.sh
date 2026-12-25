#!/bin/sh
# run.sh <katalog roboczy> [taśmy]  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs "$1/raw" "${2:-idle,win,pile}"; python3 pack.py "$1/raw" "$1" "${2:-idle,win,pile}"; rm -r "$1/raw"
