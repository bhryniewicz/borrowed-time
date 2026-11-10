#!/usr/bin/env python3
"""Pętle _reduced 3 krwawych Kart Losu rz. 5–7 (A6, 09.11.2026): crimson_vow, blood_tide, bled_dry.

Źródło: uzupełnienie v3 „26 kart” (fate-<id>-strip.png + para statyk fate-<id>.png / fate-<id>_reduced.png,
skopiowane do tego folderu). Każda klatka pętli → reduce_idle z tools/art/anim_v3.py (jak `remap` Maszyn):
piksel równy statyce pełnej → piksel statyki _reduced; reszta przez mapę kolorów pełna → _reduced
(najbliższy znany kolor < 40). Klatka 0 = dokładnie fate-<id>_reduced.png; te same 8 klatek i kadr.

Uruchom: python3 -I art/anim_v3/src/card_fate/_gen_reduced.py
Potem:   python3 -I tools/art/anim_v3.py build card
"""
from __future__ import annotations

import importlib.util
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
spec = importlib.util.spec_from_file_location("anim_v3", ROOT / "tools/art/anim_v3.py")
a = importlib.util.module_from_spec(spec)
spec.loader.exec_module(a)

REL = "art/anim_v3/src/card_fate/"
for cid in ("crimson_vow", "blood_tide", "bled_dry"):
    frames = a.split(REL + f"fate-{cid}-strip.png", 8)
    full, red = a.rgba(REL + f"fate-{cid}.png"), a.rgba(REL + f"fate-{cid}_reduced.png")
    out = [a.reduce_idle(f, full, red, full, red) for f in frames]
    if out[0].tobytes() != red.tobytes():
        raise SystemExit(f"{cid}: klatka 0 ≠ fate-{cid}_reduced.png")
    a.hstrip(out).convert("RGB").save(HERE / f"fate-{cid}_reduced-strip.png")
    print("zapisano", f"fate-{cid}_reduced-strip.png")
