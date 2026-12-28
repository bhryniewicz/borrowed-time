#!/bin/bash
# Dozorca kotłowni: render.sh <katalog roboczy> [taśma:klatka …] – bufory bryły i farba, klatka po klatce (osobny proces na klatkę,
# nieudana powtarzana do 6 razy). Gotowe bufory (<katalog roboczy>/raw/*.npz) pomija i tylko maluje; po zmianie figure.js usuń raw/.
# THREE_DIR = pakiet three. Surowe f32 leżą tylko chwilę w /dev/shm.
set -u
H=$(cd "$(dirname "$0")" && pwd); K=$H/../../bossy/kit; W=$1; shift; S=/dev/shm/boiler_warden_f32; mkdir -p "$S" "$W/raw" "$W/kl"
J=("$@"); [ $# -gt 0 ] || for t in idle:8 walk:12 attack:8 hit:3 die:10; do for ((i = 0; i < ${t#*:}; i++)); do J+=("${t%:*}:$i"); done; done
for j in "${J[@]}"; do
  n=${j/:/_}
  for p in 1 2 3 4 5 6; do [ -f "$W/raw/$n.npz" ] && break
    timeout 300 node "$K/render.mjs" "$H" "$S" "$j" 2>&1 | grep -q 'ms$' && cp "$S/meta.json" "$W/raw/" && python3 "$H/bufor.py" pakuj "$S" "$W/raw" "$n" || sleep 5; done
  [ -f "$W/raw/$n.npz" ] || { echo "BRAK $j"; continue; }
  python3 "$H/bufor.py" wypakuj "$S" "$W/raw" "$n" && cp "$W/raw/meta.json" "$S/" && python3 "$K/toy.py" "$H" "$S" "$W/kl" boss_fig_boiler_warden "$j"; find "$S" -name "*.f32" -delete
done
find "$S" -maxdepth 1 -type f -delete; rmdir "$S"
