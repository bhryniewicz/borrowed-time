#!/bin/bash
# Znaki umiejętności bossa 1: THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>
set -e
W=$1; H=$(cd "$(dirname "$0")" && pwd); K=$H/../kit; O=$H/../../../../../assets/sprites/v3/boss_fx; mkdir -p "$W/raw" "$W/klatki" "$O"
node "$K/render.mjs" "$H" "$W/raw"
python3 "$K/paint.py" "$H" "$W/raw" "$W/klatki"
python3 - "$W/klatki" "$O" <<'P'
import sys
from PIL import Image
for n in ('lantern', 'lantern_out', 'valve'):
    im = Image.open(f'{sys.argv[1]}/{n}_00.png'); b = im.getchannel('A').point(lambda v: 255 * (v > 40)).getbbox()
    if n == 'lantern_out': b = box
    if n == 'lantern': box = b
    if n == 'valve': b = (0, 0, *im.size)
    im.crop(b).save(f'{sys.argv[2]}/boiler_warden_{n}.png', optimize=True); print(n, im.crop(b).size)
P
python3 "$H/pool.py" "$O/boiler_warden_pool.png"
