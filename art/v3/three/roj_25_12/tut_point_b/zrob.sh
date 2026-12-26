#!/bin/bash
# zrob.sh <katalog_wyjscia/> <zrzut_gry.png>: wszystkie elementy + podglad
cd "$(dirname "$0")"; rm -f "$1/log"; { [ "$3" = tusz ] || python3 reka.py "$1" tap & python3 tusz.py "$1"; wait; python3 podglad.py "$1" "$2" ../../../../../assets/fonts/SpecialElite-Regular.ttf; echo koniec; } > "$1/log" 2>&1
