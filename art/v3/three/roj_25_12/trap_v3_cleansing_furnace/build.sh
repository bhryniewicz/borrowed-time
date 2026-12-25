#!/bin/sh
# THREE_DIR=<…>/node_modules/three sh build.sh <katalog roboczy> – rendery są kasowane na końcu
set -e
H=$(cd "$(dirname "$0")" && pwd); R="$1/raw"; mkdir -p "$R"
node "$H/bryla/render.mjs" "$R"; node "$H/render.mjs" "$R"
export PYTHONDONTWRITEBYTECODE=1
python3 "$H/bryla/pack.py" "$R" "$R/_p.png"; python3 "$H/pack.py" "$R"; python3 "$H/check.py" "$1"
[ -n "$KEEP" ] || rm -rf "$R"
