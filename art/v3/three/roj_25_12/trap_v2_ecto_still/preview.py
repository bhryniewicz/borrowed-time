"""python3 preview.py <zrzut planszy> <katalog PNG> <katalog podglądu> – podglad.png, podglad.gif, kontrola części nieruchomych."""
import sys
import numpy as np
from PIL import Image
S = 240; BG = "#1b1a1d"; bg = Image.open(sys.argv[1]).convert("RGB"); src, out = sys.argv[2:4]
op = lambda n: Image.open(f"{src}/{n}.png").convert("RGBA")
cut = lambda t: [t.crop((i, 0, i + S, S)) for i in range(0, t.width, S)]
v2 = {k: cut(op(f"trap_v2_ecto_still_{k}")) for k in ("idle", "work")}; v1 = {k: cut(op(f"anim_trap_ecto_still_{k}")) for k in ("idle", "work")}
A = lambda f: np.asarray(f).astype(int)
print("klatka 0: spoczynek = praca = sprite:", (A(v2["idle"][0]) == A(v2["work"][0])).all(), (A(v2["idle"][0]) == A(op("trap_v2_ecto_still"))).all())
print("bbox:", *(f.getbbox() for fs in v2.values() for f in fs))
fl = bg.crop((560, 930, 800, 1050))                                  # pusta posadzka
floor = lambda w, h: (lambda c: [c.paste(fl if (x // 240 + y // 120) % 2 == 0 else fl.transpose(0), (x, y)) for x in range(0, w, 240) for y in range(0, h, 120)] and c)(Image.new("RGB", (w, h)))
o = Image.new("RGB", (S * 8, S * 3 + 130), BG)
for r, fs in enumerate(v2.values()):
    a = np.stack([A(f) for f in fs]); ch = (a != a[:1]).any(-1).any(0); print(("idle", "work")[r], "zmienne piksele:", int(ch.sum()), "identyczne pary:", [(i, j) for i in range(len(fs)) for j in range(i) if (a[i] == a[j]).all()])
    # nieruchome: poza prostokątami ruchu (kratka) nic nie może się zmienić
    ok = np.zeros((120, 120), bool)
    for x0, y0, x1, y1 in ((0, 0, 61, 62), (58, 14, 80, 38), (76, 48, 98, 96), (99, 30, 120, 82), (56, 82, 78, 102), (16, 92, 56, 110)): ok[y0:y1, x0:x1] = True
    bad = ch[::2, ::2] & ~ok; print("  zmiany poza częściami ruchomymi:", int(bad.sum()), np.argwhere(bad)[:5].tolist())
    for i, f in enumerate(fs): c = floor(S, S); c.paste(f, (0, 0), f); o.paste(c, (S * i, S * r))
    m = (np.asarray(fs[0].convert("RGB")) // 3).astype(np.uint8); m[ch] = [200, 60, 60]; o.paste(Image.fromarray(m), (S * (6 + r), 0 if r == 0 else 0))
pairs = [v1["idle"][0], v2["idle"][0], v1["work"][3], v2["work"][3], v1["work"][6], v2["work"][6]]
c = floor(S * 8, S + 130)
for i, f in enumerate(pairs):
    c.paste(f, (S * i, 0), f); h = f.resize((120, 120), 0); c.paste(h, (S * i + 60, S + 5), h)
for i in (0, 1): c.paste((v1, v2)[i]["work"][2], (S * (6 + i), 0), (v1, v2)[i]["work"][2])
for i, f in enumerate((v1['work'][2], v2['work'][2])): h = f.resize((120, 120), 0); c.paste(h, (S * (6 + i) + 60, S + 5), h)
o.paste(c, (0, S * 2)); o.save(f"{out}/podglad.png")
gif = []
for t in range(24):
    c = floor(S * 4, S * 2 + 120)
    for r, d in enumerate((v1, v2)):
        for q, k in enumerate(("idle", "work")):
            f = d[k][t % len(d[k])]; c.paste(f, (S * (2 * r + q), 0), f); h = f.resize((120, 120), 0); c.paste(h, (S * (2 * r + q) + 60, S + 60), h)
    gif.append(c.quantize(128, dither=0))
gif[0].save(f"{out}/podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
