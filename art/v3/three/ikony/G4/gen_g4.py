#!/usr/bin/env python3
"""Ikony G4 (27.12.2026): liczniki, ceny i ich małe wersje – wspólny przepis art/v3/gen_icons_painted.py.

  THREE_DIR=<…>/node_modules/three python3 -B art/v3/three/ikony/G4/gen_g4.py <roboczy> [--bez-renderu] [--tylko=…] [--gra]
Bryły: g4.js, zadania: g4.json (`open` – mały kadr bez obrysu w prześwitach). Potem import Godota.
"""
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parents[2]), str(HERE.parent)]
import gen_icons_painted as gip  # noqa: E402
from obwodka import edge  # noqa: E402

# spokojniejsze odmiany wspólnych ramp: bez kościanych i brunatnych plam na dużych polach
gip.RAMPS["ghost"] = [(0, "panel"), (.07, "grace-dark"), (.24, "grace-dark+grace"), (.42, "grace")]
gip.RAMPS["glint"] = [(0, "bone")]  # białe elementy duszy (29.12.2026)
gip.RAMPS["enamel"] = [(0, "scab-deep"), (.10, "scab-dark"), (.26, "scab"), (.48, "blood"), (.82, "alarm")]
gip.RAMPS["skull"] = [(0, "ash-light"), (.08, "flesh-dark"), (.24, "flesh"), (.42, "bone-shade"), (.66, "bone")]
gip.RAMPS["case"] = [(0, "ash-light"), (.16, "flesh-dark"), (.40, "flesh"), (.66, "bone-shade"), (.90, "bone")]
gip.RAMPS["case_s"] = [(0, "ash-light"), (.25, "flesh-dark"), (.70, "flesh")]
gip.RAMPS["dial"] = [(0, "bone")]
base_finish = gip.finish


def finish(raw, job):
    im = edge(base_finish(raw, job), job)
    if not job.get("open"):
        return im
    a = np.asarray(im).copy()
    ink = (a[..., :3] == gip.TOK["void"]).all(-1) | (a[..., 3] == 0)
    lab, _ = ndimage.label(ink)
    outer = set(lab[0]) | set(lab[-1]) | set(lab[:, 0]) | set(lab[:, -1])
    a[ink & ~np.isin(lab, list(outer))] = 0
    return Image.fromarray(a)


def main():
    args = sys.argv[1:]
    out = Path(next(a for a in args if not a.startswith("--"))).resolve()
    src = out / "zrodlo"  # wspólny serwer podmalówek czyta jeden katalog: kit + moneta wzorcowa + G4
    src.mkdir(parents=True, exist_ok=True)
    for f in [gip.SRC / n for n in ("index.html", "kit.js", "render.mjs", "coin.js")] + [HERE / "g4.js", HERE / "g4.json", HERE.parent / "G1/g1.js"]:
        shutil.copy(f, src)
    gip.SRC, gip.finish = src, finish
    sys.argv = ["g4", "g4", str(out)] + [a for a in args if a.startswith("--")]
    gip.main()


if __name__ == "__main__":
    main()
