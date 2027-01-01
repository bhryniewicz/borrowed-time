#!/usr/bin/env python3
"""THREE_DIR=<pakiet three> python3 -B kolba.py <wynik> [--gra] – poziom destylatu w dużej kolbie (ability_ecto_still_level, 6 klatek 24×52).
Gra kładzie tę taśmę na kolbie przez całą walkę (scripts/ui/trap_abilities/ecto_still.gd), dlatego klatki to wycinek tej samej bryły
z cieczą malowaną przez mat_hook.py (ECTO_KOLBA=0…5): kontur i szkło trafiają w sprite co do piksela. Po zmianie kolby uruchom ponownie."""
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PLIK = os.path.abspath(HERE + '/../../../../../assets/sprites/v3/roj/ability_ecto_still_level.png')
X, Y = 164, 92                                   # lewy górny róg klatki na taśmie 240×240: stopy (120, 236) − 2 × anchor (−22, 72)
SZKLO = (1, 2, 21, 48)                           # co zostaje z wycinka, px ekranu: szkło z konturem, bez prętów i kołnierzy
out = os.path.abspath(sys.argv[1])
P = Image.new('RGBA', (144, 52))
for n in range(6):
    d = f'{out}/kolba{n}'
    if not os.path.exists(d + '/kl/idle_00.png'):
        subprocess.run([sys.executable, '-B', HERE + '/../_wspolne/tasmy.py', 'ecto_still', d, 'idle:0'], check=True, env={**os.environ, 'ECTO_KOLBA': str(n)})
    k = Image.open(d + '/kl/idle_00.png').convert('RGBa').crop((X, Y, X + 48, Y + 104)).resize((24, 52), Image.BOX).convert('RGBA')
    P.paste(k.crop(SZKLO), (n * 24 + SZKLO[0], SZKLO[1]))
P.save(out + '/kolba.png')
if '--gra' in sys.argv:
    assert Image.open(PLIK).size == P.size
    P.save(PLIK, optimize=True)
