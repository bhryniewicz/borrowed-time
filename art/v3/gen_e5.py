"""Pakiet E5 (Grafik, 09.11.2026): demon wg fazy (popiersia p1/p2, cała postać p3, miniatury angry p1/p3) z paczki v3
+ warianty `_reduced` (deblood G8, tryb lift – krew korony) i tło pola drzewka Maszyny (próbka 11_probki).
Użycie: python3 art/v3/gen_e5.py  (z katalogu repo)."""
import os, shutil, sys
from PIL import Image
sys.path.insert(0, os.path.join(os.getcwd(), "tools", "art"))
from anim_v3 import deblood  # noqa: E402

V3 = os.path.expanduser("~/Downloads/borrowed-time-v3-game/assets/Demon")
OUT = "assets/sprites/v3/years/demon"
RED = "assets/sprites/v3/reduced"
# (źródło, id, obszary krwi do przemalowania [x0, y0, x1, y1] albo None) – jak G8: tylko krew korony (i kałuże pod
# stopami całej postaci); paszcza, oczy, iskry i czerwona lamówka szaty zostają.
JOBS = [
    ("p1/bust-c.png", "demon_veiled_bust_p1", [(200, 120, 700, 310)]),
    ("p2/bust-c.webp", "demon_veiled_bust_p2", [(200, 120, 700, 310)]),
    ("p3/full.png", "demon_veiled_full_p3", [(190, 30, 430, 100), (0, 900, 600, 960)]),
    ("p1/mini-angry.png", "demon_veiled_mini_angry_p1", None),
    ("p3/mini-angry.png", "demon_veiled_mini_angry_p3", None),
]
for src, id_, red in JOBS:
    im = Image.open(os.path.join(V3, src)).convert("RGBA")
    im.save(os.path.join(OUT, id_ + ".png"), optimize=True)
    if red:
        db = deblood(im, "lift")
        out = im.copy()
        for box in red:
            out.paste(db.crop(box), box[:2])
        out.save(os.path.join(RED, id_ + "_reduced.png"), optimize=True)
    print(id_, im.size)
shutil.copy(os.path.expanduser("~/Downloads/v3-zrzuty/11_probki/upgrade_tree_field_bg_probka.png"),
            "assets/sprites/v3/upgrade_tree/upgrade_tree_field_bg.png")
print("upgrade_tree_field_bg", Image.open("assets/sprites/v3/upgrade_tree/upgrade_tree_field_bg.png").size)
