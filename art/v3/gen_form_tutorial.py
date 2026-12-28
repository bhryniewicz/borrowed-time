#!/usr/bin/env python3
"""Samouczek (27.12.2026, ROBOCZE): czysty druk na tekst punktów – papier i bordowy pasek pozostałych druków
(gen_char_forms.sheet), 9-patch.

Wyjście: assets/ui/form/form_tutorial.png, form_tutorial_slim.png
Użycie: python3 art/v3/gen_form_tutorial.py [katalog wyjścia]
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "art/v3"))
_args, sys.argv = sys.argv[1:], sys.argv[:1]
import gen_char_forms as cf  # noqa: E402

OUT = Path(_args[0]) if _args else ROOT / "assets/ui/form"


def druk(w: int, h: int, ziarno: int, pasek: tuple) -> Image.Image:
    return cf.sheet(w, h, ziarno, lambda d: None, band=pasek, wear=0.24)


if __name__ == "__main__":
    druk(540, 240, 31, (18, 46)).save(OUT / "form_tutorial.png", optimize=True)
    druk(260, 300, 37, (18, 46)).save(OUT / "form_tutorial_slim.png", optimize=True)
