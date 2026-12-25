#!/bin/sh
# sh run.sh <katalog roboczy> <zrzut planszy>  (THREE_DIR = katalog pakietu three); surowe rendery kasowane na końcu
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 -B pack.py "$1/raw" "$1" "$2" && [ -n "$KEEP" ] || rm -rf "$1/raw"
