"""python3 preview.py <kadr gry 1920×1080> <katalog PNG> <podglad.png>"""
import sys
from PIL import Image
bg = Image.open(sys.argv[1]).convert("RGB"); fs = [Image.open(f"{sys.argv[2]}/trap_ecto_still{s}.png") for s in ("", "_work")]
o = Image.new("RGB", (1500, 1760), "#1b1a1d")
for i, f in enumerate(fs):
    o.paste(f, (20 + i * 250, 10), f); c = bg.crop((420 + 250 * i, 590, 670 + 250 * i, 850)); c.paste(f, (5, 10), f); o.paste(c, (520 + i * 250, 5))
    b = f.resize((720, 720), 0); o.paste(b, (10 + i * 740, 280), b)
    c = bg.crop((420 + 240 * i, 590, 660 + 240 * i, 830)); c.paste(f, (0, 0), f); o.paste(c.resize((720, 720), 0), (10 + i * 740, 1020))
o.paste(bg.crop((655, 440, 965, 590)), (1060, 60)); o.save(sys.argv[3])
