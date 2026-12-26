#!/usr/bin/env python3
"""Podgląd planszy: podglad.py <katalog_sprite> <plik_wyjściowy> [numery klatek]"""
import sys, json, os
from PIL import Image, ImageDraw, ImageFont
D, OUT = sys.argv[1:3]; fr = [int(x) for x in sys.argv[3:]] or [1, 4, 11]
J = json.load(open(os.path.join(os.path.dirname(OUT), "fragment.json")))
bg = Image.open(D + "/studio_a_bg.png").convert("RGBA"); st = Image.open(D + "/studio_a_anim.png")
w, h = J["anim"]["frame_size"]; x, y = J["anim"]["pos"]; nx, ny, nw, nh = J["name_rect"]
f = ImageFont.truetype("/home/user/borrowed-time/assets/fonts/SpecialElite-Regular.ttf", J["name_font_size"])
W = Image.new("RGB", (1920, 1080 + 360 * 1))
for i, k in enumerate(fr[:3]):
    c = bg.copy(); c.alpha_composite(st.crop((k * w, 0, k * w + w, h)), (x, y))
    if k == J["anim"]["frames"] - 1:
        ImageDraw.Draw(c).text((nx + nw / 2, ny + nh / 2), "Cambodgan Studios", font=f, fill=J["name_color"], anchor="mm")
    if i == 2: W.paste(c.convert("RGB"), (0, 0)); 
    W.paste(c.convert("RGB").resize((640, 360), Image.LANCZOS), (i * 640, 1080))
W.save(OUT)
