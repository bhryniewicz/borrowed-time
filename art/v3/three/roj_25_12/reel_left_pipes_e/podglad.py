#!/usr/bin/env python3
"""podglad.py <panel_bazowy.png> <kat. wyjscia> -> podglad.png, podglad.gif"""
import sys; from pathlib import Path
import numpy as np; from PIL import Image, ImageDraw
R = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"; N = "reel_left_pipes_e"; D = Path(sys.argv[2])
base = Image.open(sys.argv[1]).convert("RGBA")
fr = lambda k: [s.crop((519 * i, 0, 519 * i + 519, 1080)) for s in [Image.open(R / f"{N}{k}.png")] for i in range(s.width // 519)]
on = lambda f: Image.alpha_composite(base, f).convert("RGB")
st = fr("")[0]; now = on(st)
s = Image.new("RGB", (1880, 1180), "#1b1a1d"); s.paste(base.convert("RGB"), (0, 0)); s.paste(now, (529, 0)); d = ImageDraw.Draw(s)
for (x, y, w, h), at in (((0, 145, 130, 125), (1058, 0)), ((0, 270, 130, 250), (1058, 385)), ((0, 540, 130, 80), (1470, 0)), ((0, 768, 130, 190), (1470, 250)), ((419, 485, 100, 100), (1470, 830))):
    s.paste(now.crop((x, y, x + w, y + h)).resize((w * 3, h * 3), 0), at)
a = np.array(st); m = a[..., 3] == 255; p = np.array(base.convert("RGB")); lev = np.zeros_like(m); lev[494:578, 422:466] = 1
for j, (t, v) in enumerate((("RURA", a[m][:, :3]), ("OBUDOWA WAJCHY", p[lev]))):
    y = 1090 + j * 42; d.text((8, y + 8), t, fill="#a9adb8"); u, c = np.unique(v, axis=0, return_counts=True); x = 130
    for q in np.argsort(-c)[:12]:
        w = int(c[q] / c.sum() * 850); d.rectangle((x, y, x + w, y + 32), fill=tuple(int(e) for e in u[q]), outline="#74778a"); x += w
s.save(D / "podglad.png")
seq = [now] + [on(f) for f in fr("_spin")] * 3 + [now] + [on(f) for f in fr("_win")]
pal = now.quantize(255); q = [f.quantize(palette=pal, dither=0) for f in seq]
q[0].save(D / "podglad.gif", save_all=True, append_images=q[1:], duration=[700] + [140] * 18 + [500] + [140] * 6, loop=0)
k = Image.new("RGB", (12 * 135, 1160))
for i, f in enumerate(fr("_spin") + fr("_win")): f = on(f); k.paste(f.crop((0, 200, 45, 480)).resize((135, 840), 0), (135 * i, 0)); k.paste(f.crop((0, 570, 45, 620)).resize((130, 145), 0), (135 * i, 845)); k.paste(f.crop((56, 900, 101, 950)).resize((130, 145), 0), (135 * i, 1000))
k.save(D / "klatki.png")
