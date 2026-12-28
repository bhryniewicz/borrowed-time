#!/usr/bin/env python3
"""Symbole zwykłego automatu (G1, 27.12.2026): dokładne ikony z three.js wspólnym przepisem art/v3/gen_icons_painted.py.
Podmalówki: g1.js (moneta z icons_painted/coin.js), rozmiary: g1.json; wskazówki zegarka: watch.py; taśmy: tasmy.py.

Użycie (z katalogu repo; THREE_DIR = katalog pakietu three):
  python3 -B art/v3/three/ikony/G1/build.py <roboczy> [--bez-renderu] [--tylko=soul,key] [--gra]
Rysunki trafiają do <roboczy>/sym_*.png; --gra zapisuje też do assets/ui/reels (potem tasmy.py i import Godota)."""
import json
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parents[2]), str(HERE.parent), str(HERE)]
import gen_icons_painted as G  # noqa: E402
import watch  # noqa: E402
from obwodka import edge  # noqa: E402

# rampy tylko tej grupy (same tokeny – taśmy reels_symbole.py nie znają półtonów)
G.RAMPS.update({
    "g1_green": [(0, "grace-dark"), (.42, "grace")],
    "g1_robe": [(0, "scab-dark"), (.07, "flesh-dark"), (.24, "flesh"), (.44, "bone-shade"), (.60, "bone")],
    "g1_face": [(0, "bone")],
    "g1_key": [(0, "scab-dark"), (.12, "flesh-dark"), (.36, "flesh"), (.62, "bone-shade"), (.88, "bone")],
})
KIT = HERE.parents[1] / "icons_painted"


def main():
    out = Path([a for a in sys.argv[1:] if not a.startswith("--")][0]).resolve()
    src = out / "zrodlo"  # render.mjs serwuje swój katalog, więc wspólne klocki i nasze bryły leżą razem w roboczym
    src.mkdir(parents=True, exist_ok=True)
    for f in ("kit.js", "render.mjs", "index.html", "coin.js"):
        shutil.copy(KIT / f, src / f)
    js = (HERE / "g1.js").read_text().replace("export const ICONS = {", "export const ICONS = {\n  coin: COIN.coin,")
    (src / "g1.js").write_text("import { ICONS as COIN } from '/coin.js';\n" + js)
    (src / "g1.json").write_text((HERE / "g1.json").read_text())
    json.loads((src / "g1.json").read_text())
    G.SRC = src
    plain = G.finish

    def finish(raw, job):
        im = edge(plain(raw, job), job)
        if job["icon"] == "hourglass":
            im.save(out / "zegarek_bez_wskazowek.png")
            if "--gra" in sys.argv:
                im.save(HERE / "zegarek_bez_wskazowek.png", optimize=True)
            im = watch.compose(im)
        return im
    G.finish = finish
    sys.argv = [sys.argv[0], "g1", str(out)] + [a for a in sys.argv[1:] if a.startswith("--")]
    G.main()


if __name__ == "__main__":
    main()
