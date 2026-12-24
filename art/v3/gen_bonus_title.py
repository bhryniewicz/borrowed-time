#!/usr/bin/env python3
"""Atlas liter nazwy bonusu („TRZYNASTKA” / „HAZARD PAY”) przy wejściu w bonus: styl „big” z gen_trial_grenze.py (Grenze
Gotisch Black, 3 warstwy na glif), 200 px – tyle, ile widać w grze (BonusStampEntry.NAME_PX). Cały alfabet PL/EN, więc
zmiana nazwy nie wymaga nowego atlasu. Import: VRAM Compressed + High Quality.
Uruchom: python3 art/v3/gen_bonus_title.py → assets/ui/bonus_entry/bonus_glyphs.{png,json}"""
import json
import os

import gen_trial_grenze as t

OUT = os.path.join(t.REPO, "assets", "ui", "bonus_entry")

if __name__ == "__main__":
    t.OUT, t.ATLAS_W = OUT, 3072
    m = t.build("big", t.scaled(t.BASE["big"], 200))
    os.replace(os.path.join(OUT, "glyphs_big.png"), os.path.join(OUT, "bonus_glyphs.png"))
    m["file"] = "bonus_glyphs.png"
    with open(os.path.join(OUT, "bonus_glyphs.json"), "w") as f:
        json.dump(m, f, ensure_ascii=False, indent=1)
