#!/bin/sh
# run.sh <katalog roboczy> [taśmy]  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"; T="${2:-cast,fly,hit,mark,floor}"
node render.mjs "$1/raw" "$T"; python3 pack.py "$1/raw" "$1" "$T"; rm -r "$1/raw"; python3 podglad.py "$1"
