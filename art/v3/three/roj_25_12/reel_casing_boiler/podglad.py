#!/usr/bin/env python3
"""python3 podglad.py <ref.png 519×1080 z gry> <katalog> – obudowy na prawdziwym zrzucie + kaptur z gry; GIF rozruchu."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
ref, out = Image.open(sys.argv[1]).convert("RGBA"), Path(sys.argv[2])
S = lambda n: Image.open(ROOT / f"assets/sprites/v3/roj/reel_casing_boiler_{n}.png").convert("RGBA")
P = ROOT / "assets/ui/side_panel"
hood = Image.open(P / "hood/hood_a.png").convert("RGBA").resize((200, 160), Image.LANCZOS)
rod, knob = (Image.open(P / f"v6/side-panel-{n}.png").convert("RGBA") for n in ("lever", "lever-knob"))


def panel(casing, over=None):
    im = ref.copy()
    im.alpha_composite(casing)
    if over:
        im.alpha_composite(over)
    im.alpha_composite(hood, (160, 40))
    im.paste(ref.crop((217, 177, 303, 193)), (217, 177))      # lampki
    im.alpha_composite(rod, (453, 421))
    im.alpha_composite(knob, (470, 387))
    im.paste(ref.crop((466, 13, 508, 55)), (466, 13))         # menu
    return im


calm, battle = panel(S("calm")), panel(S("battle"))
ring = battle.copy()
d = ImageDraw.Draw(ring)
for r in ((67, 186, 451, 618), (107, 226, 411, 578)):
    d.rectangle(r, outline="#71b071", width=2)
sheet = Image.new("RGB", (519 * 4 + 60, 1080), "#1b1a1d")
for i, im in enumerate((ref, calm, battle, ring)):
    sheet.paste(im.convert("RGB"), (i * 539, 0))
sheet.save(out / "podglad.png")
if (ROOT / "assets/sprites/v3/roj/reel_casing_boiler_start.png").exists():
    t, c = S("start"), S("calm")
    fr = [panel(c, t.crop((519 * i, 0, 519 * i + 519, 1080))).convert("RGB") for i in range(8)]
    kl = Image.new("RGB", (260 * 8, 540))
    for i, f in enumerate(fr):
        kl.paste(f.resize((260, 540), Image.LANCZOS), (260 * i, 0))
    kl.save(out / "podglad_klatki.png")
    fr[0].save(out / "podglad.gif", save_all=True, append_images=fr[1:], duration=[700, 90, 90, 90, 90, 90, 90, 1100], loop=0)
