"""python3 preview.py <kadr gry 1920×1080> <katalog PNG> <katalog podglądu> – podglad.png, podglad.gif, kontrola klatek."""
import sys
import numpy as np
from PIL import Image
S = 240; BG = "#1b1a1d"; bg = Image.open(sys.argv[1]).convert("RGB"); src, out = sys.argv[2:4]
fr = {}
for k, n in (("idle", 6), ("work", 8)):
    t = Image.open(f"{src}/anim_trap_ecto_still_{k}.png"); assert t.size == (S * n, S); fr[k] = [t.crop((S * i, 0, S * i + S, S)) for i in range(n)]
ref = np.asarray(Image.open(f"{src}/trap_ecto_still.png").convert("RGBA")).astype(int)
print("idle[0] vs sprite spoczynku, różne piksele:", int((np.asarray(fr["idle"][0]).astype(int) != ref).any(-1).sum()))
o = Image.new("RGB", (S * 8, S * 4 + 20), BG)
for r, (k, fs) in enumerate(fr.items()):
    a = np.stack([np.asarray(f) for f in fs]); ch = (a != a[:1]).any(-1).sum(0)
    print(k, "zmienne piksele:", int((ch > 0).sum()), "pary identyczne:", [(i, j) for i in range(len(fs)) for j in range(i) if (a[i] == a[j]).all()])
    for i, f in enumerate(fs): o.paste(f, (S * i, S * r), f)
    m = np.zeros((S, S, 3), np.uint8); g = np.asarray(fs[0].convert("RGB")) // 3; m[:] = g; m[ch > 0] = [200, 60, 60]; o.paste(Image.fromarray(m), (S * r, S * 2))
for r, k in enumerate(fr):                                        # praca i spoczynek na posadzce 1:1
    c = bg.crop((420 + S * r, 590, 660 + S * r, 830)); f = fr[k][4]; c.paste(f, (0, 0), f); o.paste(c, (S * (2 + r), S * 2))
for r, (k, i) in enumerate((("idle", 0), ("work", 4), ("work", 6))):   # 120 px: Nearest | Lanczos, ×1 i ×2
    c = bg.crop((420, 590, 660, 710))
    for q, flt in enumerate((0, 1)): h = fr[k][i].resize((120, 120), flt); c.paste(h, (120 * q, 0), h)
    o.paste(c, (S * (4 + r), S * 2)); o.paste(c.resize((480, 240), 0), (490 * r, S * 3 + 10))
o.save(f"{out}/podglad.png")
gif = []
for t in range(24):
    c = Image.new("RGB", (S * 4, S * 2), BG)
    for r, k in enumerate(fr): f = fr[k][t % len(fr[k])].resize((S * 2, S * 2), 0); c.paste(f, (S * 2 * r, 0), f)
    gif.append(c.quantize(128, dither=0))
gif[0].save(f"{out}/podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
