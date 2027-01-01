#!/usr/bin/env bash
# Podgląd ożywionej ilustracji. Uruchamiaj z katalogu gry.
#   podglad.sh klatki <id> <katalog> [<s,s,…>] [opcje sondy…]   – PNG 1920×1080 z tych sekund pętli + arkusz.png
#   podglad.sh film   <id> <plik.mp4> <długość s> [<od której s pętli>] [opcje sondy…]   – 30 kl./s, AVI kasowane
# Opcje sondy: --still (Ogranicz ruch), --mouse (kursor krąży), --rig (środki obrotu i zawiasy na wierzchu).
# Zmienna FPS=10 przyspiesza film roboczy. Jeden film i jedne klatki naraz (blokady), bo maszyna jest wspólna.
set -euo pipefail
tryb=$1; id=$2; cel=$(realpath -m "$3"); shift 3
fps=${FPS:-30}
robocze=$(mktemp -d)
trap 'rm -rf "$robocze"' EXIT
gra() {
  HOME="$robocze" GALLIUM_OVERRIDE_CPU_CAPS=avx flock ".godot/living_art_$tryb.lock" \
    xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . \
    --fixed-fps "$fps" "$@" 2>&1 | grep -E "SONDA|ERROR|WARNING|at: .*living" | sort | uniq -c | head -40 || true
}
scena=res://tests/scenes/living_art_probe.tscn
if [ "$tryb" = klatki ]; then
  chwile=0.5,3,6,9,12,15
  if [ $# -gt 0 ] && [[ $1 != --* ]]; then chwile=$1; shift; fi
  mkdir -p "$cel"
  gra "$scena" -- --id="$id" --shots="$cel" --at="$chwile" "$@"
  python3 art/v3/living_art/kit.py arkusz "$cel"
else
  dlugosc=$1; shift
  od=0
  if [ $# -gt 0 ] && [[ $1 != --* ]]; then od=$1; shift; fi
  mkdir -p "$(dirname "$cel")"
  gra --write-movie "$robocze/film.avi" "$scena" -- --id="$id" --s="$dlugosc" --clock="$od" "$@"
  ffmpeg -loglevel error -y -i "$robocze/film.avi" -an -c:v libx264 -crf 18 -pix_fmt yuv420p "$cel"
fi
echo "$cel"
