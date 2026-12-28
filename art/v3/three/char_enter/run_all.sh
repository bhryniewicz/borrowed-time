#!/bin/sh
# Pełny render przejść z three.js (po dwa naraz): THREE_DIR=... sh run_all.sh <katalog wyników>
cd "$(dirname "$0")" || exit 1
one() { node render.mjs "$1" --out="$2/$1"; }
one gambler "$1"
