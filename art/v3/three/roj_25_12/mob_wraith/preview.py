#!/usr/bin/env python3
"""python3 preview.py <kadr gry> <katalog wyjścia> – podglad.png (klatki 1:1 na tle i posadzce, ×3) i podglad.gif (pętle ×2)."""
import sys
from pathlib import Path
from PIL import Image
SP = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"; shot = Image.open(sys.argv[1]).convert("RGBA"); out = Path(sys.argv[2]); BG = (0x1b, 0x1a, 0x1d, 255)
T = {k: Image.open(SP / f"mob_wraith_{k}.png") for k in ("idle", "walk", "hit", "die")}; fr = lambda k, i: T[k].crop((160 * i, 0, 160 * i + 160, 160))
W = 1280; im = Image.new("RGBA", (W, 160 * 4 + 270 + 480), BG)
for r, k in enumerate(T): im.alpha_composite(T[k], (0, 160 * r))
fl = shot.crop((200, 260, 200 + W, 530))
for i, (k, f) in enumerate([("idle", 0), ("walk", 2), ("hit", 0), ("die", 3)]): fl.alpha_composite(fr(k, f), (10 + 235 * i, 5))
im.paste(fl, (0, 640))
for i, (k, f) in enumerate([("idle", 0), ("walk", 2)]):
    b = shot.crop((560 + 200 * i, 620, 720 + 200 * i, 780)) if i else Image.new("RGBA", (160, 160), BG); b.alpha_composite(fr(k, f)); im.paste(b.resize((480, 480), Image.NEAREST), (480 * i, 910))
im.convert("RGB").save(out / "podglad.png")
fs = []
for i in range(24):
    b = shot.crop((500, 610, 1140, 770)); [b.alpha_composite(fr(k, i % (T[k].width // 160) if k in ("idle", "walk") else min(i % 12, T[k].width // 160 - 1)), (160 * j, 0)) for j, k in enumerate(T)]; fs.append(b.convert("RGB").resize((1280, 320), Image.NEAREST).quantize(128))
fs[0].save(out / "podglad.gif", save_all=True, append_images=fs[1:], duration=100, loop=0)
