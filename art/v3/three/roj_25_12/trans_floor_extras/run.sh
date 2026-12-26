#!/bin/sh
# run.sh <katalog roboczy>  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"
node render.mjs "$1/raw"; python3 pack.py "$1/raw"; rm -r "$1/raw"; python3 podglad.py "$1"
