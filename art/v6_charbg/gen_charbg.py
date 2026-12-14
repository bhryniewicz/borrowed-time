#!/usr/bin/env python3
"""Tła postaci v6 (decyzja autora 19.11.2026, D267): Condemned i Butcher na wyborze i odblokowaniu postaci.

Źródło: art/v6_charbg/src/charbg-<id>.png (1920×1080, paczka borrowed-time-pulapki-i-tla/tla-postaci/tla; .gdignore).
Wynik: assets/sprites/backgrounds/bg_char_<id>.png (bez zmian, filtr Linear) + assets/sprites/v3/reduced/
bg_char_<id>_reduced.png (krew ograniczona – deblood G8 „luma” jak dotychczasowe tła; placeholder).
Poprzednie tła v3 – w historii git (przed D267).
"""
import os
import shutil
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "art"))
from anim_v3 import deblood  # noqa: E402
from PIL import Image  # noqa: E402

for cid in ("condemned", "butcher"):
    src = os.path.join(ROOT, "art/v6_charbg/src/charbg-%s.png" % cid)
    shutil.copyfile(src, os.path.join(ROOT, "assets/sprites/backgrounds/bg_char_%s.png" % cid))
    deblood(Image.open(src).convert("RGBA"), "luma").convert("RGB").save(
        os.path.join(ROOT, "assets/sprites/v3/reduced/bg_char_%s_reduced.png" % cid))
    print("bg_char_%s: tło + _reduced" % cid)
