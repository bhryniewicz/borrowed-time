#!/usr/bin/env python3
"""Ikony G5 (27.12.2026): znaki stanu Maszyny na sali (wyłączona, spowolniona) – przepis art/v3/gen_icons_painted.py.

  THREE_DIR=<…>/node_modules/three python3 -B art/v3/three/ikony/G5/gen_g5.py <roboczy> [--bez-renderu] [--gra]
"""
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2]))
import gen_icons_painted as gip  # noqa: E402

out = Path(next(a for a in sys.argv[1:] if not a.startswith("--"))).resolve()
src = out / "zrodlo"
src.mkdir(parents=True, exist_ok=True)
for f in [gip.SRC / n for n in ("index.html", "kit.js", "render.mjs")] + [HERE / "g5.js", HERE / "g5.json"]:
    shutil.copy(f, src)
gip.SRC = src
sys.argv = ["g5", "g5", str(out)] + [a for a in sys.argv[1:] if a.startswith("--")]
gip.main()
