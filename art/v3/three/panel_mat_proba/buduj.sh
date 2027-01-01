#!/bin/bash
# Wszystkie rendery próby: buduj.sh <katalog roboczy> ["sceny"] ["stopnie"]
W=$1; cd "$(dirname "$0")"; : "${THREE_DIR:?}"
for l in ${3:-1 2}; do for s in ${2:-walka przygotowania tabliczka zakladki}; do
  for p in 1 2 3 4 5 6; do node render.mjs --scene=$s --lvl=$l --out=$W/buf/$s$l --k=${K:-3} 2>/dev/null && break; sleep 20; done;  python3 -B mat.py $W/buf/$s$l $W/${s}_$l.png; done; done
