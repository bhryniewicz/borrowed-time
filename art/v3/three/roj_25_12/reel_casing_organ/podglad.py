#!/usr/bin/env python3
"""python3 podglad.py <zrzut spoczynek> <zrzut walki> <kat. wyjściowy> – dziś | spokój | walka | walka + pas na pierścień."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[5]
W, H, OUT = 519, 1080, Path(sys.argv[3])
shot = [Image.open(p).convert("RGB").crop((1401, 0, 1920, 1080)) for p in sys.argv[1:3]]
UI = ROOT / "assets/ui/side_panel"


def poly(pts, box=None):
    m = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(m)
    for p in pts:
        d.polygon(p, fill=255) if len(p) > 2 else d.ellipse(p, fill=255)
    return m


def compose(c, now, battle):
    im = now.copy()
    if battle:
        im.paste(shot[0].crop((0, 812, W, H)), (0, 812))
    im.paste(c, (0, 0), c)
    hood = Image.open(UI / "hood/hood_a.png").convert("RGBA").resize((200, 160), Image.LANCZOS)
    im.paste(hood, (159, 40), hood)
    lamps = poly([[(218 + 17 * k, 177), (232 + 17 * k, 191)] for k in range(5)])
    im.paste(now, (0, 0), lamps)
    r = Image.open(UI / "v6/side-panel-lever.png").convert("RGBA")
    im.paste(r, (453, 421), r)
    k = Image.open(UI / "v6/side-panel-lever-knob.png").convert("RGBA")
    im.paste(k, (470, 387), k)
    im.paste(now, (0, 0), poly([[(466, 13), (507, 54)]]))
    if battle:
        im.paste(now.crop((103, 676, 418, 712)), (103, 676))
    return im


calm = Image.open(ROOT / "assets/sprites/v3/roj/reel_casing_organ_calm.png")
bat = Image.open(ROOT / "assets/sprites/v3/roj/reel_casing_organ_battle.png")
a, b = compose(calm, shot[0], False), compose(bat, shot[1], True)
g = b.copy()
d = ImageDraw.Draw(g)
d.rectangle((67, 186, 451, 618), outline="#c79f52", width=2)
for x, y in ((107, 232), (107, 402), (107, 572), (411, 232), (411, 402), (411, 572)):
    x += -20 if x < 259 else 20
    d.ellipse((x - 19, y - 19, x + 19, y + 19), fill="#0d0c0f", outline="#c79f52", width=2)
s = Image.new("RGB", (W * 4 + 60, H), "#1b1a1d")
for i, im in enumerate((shot[0], a, b, g)):
    s.paste(im, (i * (W + 20), 0))
s.save(OUT / "podglad.png")
st = ROOT / "assets/sprites/v3/roj/reel_casing_organ_start.png"
if st.exists():
    t, fr = Image.open(st), []
    for i in range(8):
        fr.append(compose(t.crop((W * i, 0, W * i + W, H)), shot[0], False))
    sh = Image.new("RGB", (W * 4, H * 2))
    for i, f in enumerate(fr):
        sh.paste(f, (W * (i % 4), H * (i // 4)))
    sh.resize((W * 4 * 3 // 4, H * 2 * 3 // 4), Image.LANCZOS).save(OUT / "start_klatki.png")
    fr[0].save(OUT / "start.gif", save_all=True, append_images=fr[1:], duration=[500] + [110] * 6 + [900], loop=0)
