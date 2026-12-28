#!/usr/bin/env python3
"""Symbole wielkiego bębna bonusu (G3) wspólnym przepisem ikon – art/v3/gen_icons_painted.py.
Składa w katalogu roboczym kit + g3.js + g3.json i woła wspólny skrypt; dopisuje rampy tego zestawu.
Użycie (z katalogu repo): THREE_DIR=<…>/node_modules/three python3 -B art/v3/three/ikony/G3/buduj.py <roboczy>
  [--bez-renderu] [--tylko=big_coin,jackpot] [--gra]   (--gra podmienia assets/ui/reels/drum/sym_*.png; potem import)
"""
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
V3 = HERE.parents[2]
sys.path.insert(0, str(V3))
import gen_icons_painted as gi  # noqa: E402

gi.RAMPS["leather"] = [(0, "void"), (.10, "scab-deep"), (.22, "scab-dark"), (.42, "scab"), (.90, "blood")]
gi.RAMPS["ember"] = [(0, "blood"), (.45, "alarm")]
gi.RAMPS["dial"] = [(0, "flesh"), (.08, "bone-shade"), (.26, "bone")]
gi.RAMPS["g1_green"] = [(0, "grace-dark"), (.42, "grace")]  # Ocalony – jak w G1/build.py
gi.RAMPS["g1_robe"] = [(0, "scab-dark"), (.07, "flesh-dark"), (.24, "flesh"), (.44, "bone-shade"), (.60, "bone")]
gi.RAMPS["drawing"] = [(0, "panel"), (.3, "ash-light")]

work = Path(next(a for a in sys.argv[1:] if not a.startswith("--"))).resolve()
stage = work / "scena"
stage.mkdir(parents=True, exist_ok=True)
for f in ("kit.js", "coin.js", "render.mjs", "index.html"):
    shutil.copy(gi.SRC / f, stage / f)
shutil.copy(V3 / "three/drum_prize/kit.js", stage / "prizekit.js")
shutil.copy(HERE.parent / "G1/g1.js", stage / "g1.js")
for f in ("g3.js", "g3.json"):
    shutil.copy(HERE / f, stage / f)
gi.SRC = stage
sys.argv.insert(1, "g3")
gi.main()
