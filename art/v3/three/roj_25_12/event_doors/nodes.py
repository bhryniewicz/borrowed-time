#!/usr/bin/env python3
"""python3 nodes.py <raw> [katalog] – węzły trasy po wyborze drzwi: route_nodes_c_event_{nimbus,sulphur}_{current,done}.png.
Bryły w route_nodes_c/scene.js (firmDoor), malowanie z route_nodes_c/pack.py:
THREE_DIR=<three> node ../route_nodes_c/render.mjs <raw> event_nimbus,event_sulphur"""
import sys
from pathlib import Path
RAW, OUT = Path(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else None
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "route_nodes_c"))
import pack
OUT = Path(OUT) if OUT else pack.OUT
FIRMS = ("event_nimbus", "event_sulphur")
pack.KINDS += FIRMS
pack.ENAMEL["event_nimbus"] = pack.ENAMEL["event"]
pack.ENAMEL["event_sulphur"] = pack.ENAMEL["mini_boss"]
for k in FIRMS:
    d = pack.build(RAW, k)
    for s in ("current", "done"):
        pack.paint(d, s).save(OUT / f"route_nodes_c_{k}_{s}.png", optimize=True)
