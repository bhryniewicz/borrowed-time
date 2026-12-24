#!/bin/sh
# Pełny render pięciu przejść (po dwa naraz): THREE_DIR=... sh run_all.sh <katalog wyników>
cd "$(dirname "$0")" || exit 1
one() { node render.mjs "$1" --out="$2/$1"; }
(one condemned "$1"; one butcher "$1"; one clockmaker "$1") & (one penitent "$1"; one gambler "$1") & wait
