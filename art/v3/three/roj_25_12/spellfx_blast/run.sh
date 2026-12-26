#!/bin/sh
# run.sh <katalog roboczy>  (THREE_DIR = pakiet three)
set -e; cd "$(dirname "$0")"; rm -rf "$1/raw"; node render.mjs "$1/raw"; python3 pack.py "$1/raw" "$1"; rm -rf "$1/raw"
