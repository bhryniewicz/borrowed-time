#!/usr/bin/env python3
"""python3 podglad.py <kopie przed> <zrzut gry> <podglad.png> – efekty przed/po ×3 i 16 pułapek × 3 stany w 120 px."""
import sys
sys.dont_write_bytecode = True
from PIL import Image, ImageDraw
from wspolne import SRC, Path

BEF, OUT = Path(sys.argv[1]), Path(sys.argv[3])
FAM = {"mech": ["horn_crusher", "salt_pump", "exorcism_bell", "relic_mill"], "ecto": ["resonance_cage", "mist_compressor", "soul_separator", "ecto_still"],
       "seal": ["cleansing_furnace", "curse_splitter", "seal_generator", "sin_archive"], "tesla": ["fear_condenser", "penance_clock", "sacred_light", "sigil_projector"]}
FX = [("fx_slow_mark", 24, [0]), ("fx_cage_hold_front", 128, [0, 3]), ("fx_cage_hold_back", 128, [0]), ("fx_sigil_shield_immune", 160, [0, 4]),
      ("fx_hits_mech_crush", 160, [0, 1]), ("fx_hits_mech_grind", 160, [3]), ("fx_hits_mech_stun", 160, [0])]
fl = Image.open(sys.argv[2]).convert("RGBA").crop((180, 620, 420, 860))
W = Image.new("RGBA", (1980, 3400), "#1b1a1d"); d = ImageDraw.Draw(W)
def floor(x, y, w, h):
    for yy in range(0, h, 240):
        for xx in range(0, w, 240): W.paste(fl.crop((0, 0, min(240, w - xx), min(240, h - yy))), (x + xx, y + yy))
# plansza pułapek: 4 rzędy × 4 pułapki × 3 stany
for r, (f, ids) in enumerate(FAM.items()):
    for q, i in enumerate(ids):
        x, y = q * 495, r * 150; floor(x + 4, y + 16, 480, 130); d.text((x + 6, y + 3), f"{i}: sprawna | uszkodzona | zniszczona", "#d8b5b5")
        for s, n in enumerate((f"trap_v3_{i}", f"trap_states_{f}_{i}_damaged", f"trap_states_{f}_{i}_broken")):
            im = Image.open(SRC / f"{n}.png").convert("RGBA").resize((120, 120), 0); W.alpha_composite(im, (x + 20 + s * 155, y + 20))
x, y, H = 4, 616, 0                                                        # efekty ×3 przycięte do treści: lewa przed, prawa po
for n, w, fr in FX:
    for k in fr:
        a, b = (Image.open(p / f"{n}.png").convert("RGBA") for p in (BEF, SRC))
        a, b = (z.crop((k * w, 0, k * w + w, z.height)) for z in (a, b)); bb = a.getbbox()
        a, b = (z.crop(bb).resize(((bb[2] - bb[0]) * 3, (bb[3] - bb[1]) * 3), 0) for z in (a, b))
        t = a.width * 2 + 8
        if x + t > 1976: x, y, H = 4, y + H + 8, 0
        floor(x, y + 12, t, a.height + 4); d.text((x, y), f"{n[3:]}[{k}]", "#d8b5b5")
        W.alpha_composite(a, (x, y + 14)); W.alpha_composite(b, (x + a.width + 8, y + 14)); x += max(t, 130) + 10; H = max(H, a.height + 18)
W.crop((0, 0, 1980, y + H + 4)).convert("RGB").save(OUT)
