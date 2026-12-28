#!/bin/bash
# Boss 1 (boiler_warden): run.sh <katalog roboczy> [taśma:klatka …] – z listą klatek tylko podgląd, bez zapisu taśm do gry.
# THREE_DIR = pakiet three (np. node_modules/three).
set -e
W=$1; shift; H=$(cd "$(dirname "$0")" && pwd); K=$H/../kit
rm -rf "$W/raw" "$W/klatki"; mkdir -p "$W/raw" "$W/klatki"
node "$K/render.mjs" "$H" "$W/raw" "$@"
python3 "$K/paint.py" "$H" "$W/raw" "$W/klatki" "$@"
[ $# -gt 0 ] || python3 "$K/pack.py" "$W/raw" "$W/klatki" boss_fig_boiler_warden 290 "three.js: art/v3/three/bossy/boss_1/ z ilustracji 1 autora (28.12.2026 – ROBOCZE)" > "$W/manifest.txt"
