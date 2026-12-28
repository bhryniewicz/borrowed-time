#!/bin/bash
# Całość: THREE_DIR=... ./go.sh <boss_7.png> <katalog roboczy> [katalog taśm]
set -e; cd "$(dirname "$0")"; mkdir -p "$2"; python3 prep.py "$1" "$2"; node render.mjs --raw="$2" | grep -v Driver || true
for s in idle walk attack hit die; do python3 paint.py "$2" "${3:--}" $s; done
