#!/usr/bin/env python3
"""Cofnięcie próby stali – same pliki: python3 cofnij.py (PNG i icons_traps/pack.py z przed.zip). Tokeny: README.md."""
import zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[4]
with zipfile.ZipFile(HERE / "przed.zip") as z:
    for n in z.namelist():
        d = (HERE.parent / "icons_traps/pack.py" if n.endswith(".py") else
             ROOT / ("assets/ui/machines/build" if n.startswith("glyph") else "assets/sprites/v3/roj") / n)
        d.write_bytes(z.read(n))
    print(len(z.namelist()), "plików przywróconych – teraz: godot --headless --import")
