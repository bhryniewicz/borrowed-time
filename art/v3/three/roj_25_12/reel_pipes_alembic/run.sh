# THREE_DIR=<pakiet three> sh run.sh <katalog roboczy z base.png>
cd "$(dirname "$0")" && node render.mjs "$1/raw" && python3 pack.py "$1/raw" && python3 podglad.py "$1"; rm -rf "$1/raw"
