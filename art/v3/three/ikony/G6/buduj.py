#!/usr/bin/env python3
"""Nowe symbole automatów (G6, 30.12.2026: zawór, list gończy, sterta zaworów, super jackpot) wspólnym przepisem
ikon – art/v3/gen_icons_painted.py. Składa w roboczym kit + bryły i woła wspólny skrypt.
Użycie (z katalogu repo): THREE_DIR=<…>/node_modules/three python3 -B art/v3/three/ikony/G6/buduj.py <roboczy>
  [--bez-renderu] [--tylko=scrap,wanted] [--gra]   (--gra zapisuje pliki w assets/; potem import Godota)
"""
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
V3 = HERE.parents[2]
sys.path[:0] = [str(V3), str(HERE.parent)]
import gen_icons_painted as gi  # noqa: E402
from capsule_ramps import RAMPS as CAPSULE  # noqa: E402

gi.RAMPS["enamel"] = [(0, "scab-deep"), (.10, "scab-dark"), (.26, "scab"), (.48, "blood"), (.82, "alarm")]  # = G4
gi.RAMPS["ember"] = [(0, "blood"), (.45, "alarm")]  # = G3
gi.RAMPS.update(CAPSULE)

work = Path(next(a for a in sys.argv[1:] if not a.startswith("--"))).resolve()
stage = work / "scena"
stage.mkdir(parents=True, exist_ok=True)
for f in ("kit.js", "coin.js", "render.mjs", "index.html"):
    shutil.copy(gi.SRC / f, stage / f)
shutil.copy(V3 / "three/drum_prize/kit.js", stage / "prizekit.js")
for f in (HERE.parent / "G1/g1.js", HERE.parent / "G3/g3.js", HERE / "g6.js", HERE / "g6.json"):
    shutil.copy(f, stage / f.name)
gi.SRC = stage
sys.argv.insert(1, "g6")
gi.main()
