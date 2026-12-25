#!/usr/bin/env python3
"""python3 preview.py <kadr gry 1920×1080> <podglad.png>  – 4 pułapki × 3 stany: 240 px i 120 px na posadzce."""
import sys
from pathlib import Path
from PIL import Image
A = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
IDS = ("resonance_cage", "mist_compressor", "soul_separator", "ecto_still")
floor = Image.open(sys.argv[1]).convert("RGBA").crop((430, 600, 930, 860))
def bg(w, h):
    o = Image.new("RGBA", (w, h))
    for y in range(0, h, 260):
        for x in range(0, w, 500): o.paste(floor, (x, y))
    return o
o = bg(1500, 1000); d = Image.new("RGBA", (780, 1000), "#1b1a1d"); o.paste(d, (0, 0))
for j, t in enumerate(IDS):
    for i, f in enumerate((A / f"trap_{t}.png", A / f"trap_states_ecto_{t}_damaged.png", A / f"trap_states_ecto_{t}_broken.png")):
        a = Image.open(f).convert("RGBA")
        o.alpha_composite(a, (10 + 256 * i, 5 + 250 * j))
        o.alpha_composite(a.resize((120, 120), Image.LANCZOS), (800 + 230 * i, 10 + 250 * j)); o.alpha_composite(a.resize((120, 120), Image.NEAREST), (900 + 230 * i, 125 + 250 * j))
o.convert("RGB").save(sys.argv[2])
