#!/bin/sh
# run.sh <katalog roboczy>  (THREE_DIR = pakiet three); surowe rendery kasowane po spakowaniu
set -e; W="${1:?podaj katalog roboczy}"; cd "$(dirname "$0")"; node render.mjs "$W/raw"; python3 pack.py "$W/raw" "$W"; rm -rf "${W:?}/raw"
