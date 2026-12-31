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
sys.path[:0] = [str(V3), str(HERE.parent)]
import gen_icons_painted as gi  # noqa: E402
from capsule_ramps import RAMPS as CAPSULE  # noqa: E402
from obwodka import edge  # noqa: E402

# ssawka (big_souls): grafit, guma węża, ciecz w zbiorniku, duszek
gi.RAMPS["graphite"] = [(0, "void-2"), (.08, "panel"), (.26, "ash-light"), (.60, "steel-dark"), (.86, "steel")]
gi.RAMPS["rubber"] = [(0, "void"), (.5, "void-2")]
gi.RAMPS["jar"] = [(0, "panel+grace-dark"), (.30, "grace-dark")]
gi.RAMPS["ghost_jar"] = [(0, "grace-dark+grace"), (.25, "grace"), (.90, "grace+bone")]
gi.RAMPS["glint"] = [(0, "bone")]
gi.RAMPS["ember"] = [(0, "blood"), (.45, "alarm")]
gi.RAMPS["dial"] = [(0, "flesh"), (.08, "bone-shade"), (.26, "bone")]
gi.RAMPS.update(CAPSULE)  # złapany demon – jak w G1/build.py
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
plain = gi.finish
gi.finish = lambda raw, job: edge(plain(raw, job), job)
sys.argv.insert(1, "g3")
gi.main()
