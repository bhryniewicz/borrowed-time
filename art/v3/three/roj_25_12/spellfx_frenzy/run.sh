#!/bin/sh
# run.sh <katalog roboczy>  (THREE_DIR = pakiet three); surowe rendery są kasowane po spakowaniu
set -e; cd "$(dirname "$0")"; node render.mjs "$1/raw"; python3 pack.py "$1/raw" "$1"; rm -rf "$1/raw"
