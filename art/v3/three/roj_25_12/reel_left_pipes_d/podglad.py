#!/usr/bin/env python3
"""podglad.py <robocze> – plansza, GIF i pomiary (powierzchnia, strefy zakazane, złoto, nieruchomość)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
T = Path(sys.argv[1]); ROOT = Path(__file__).resolve().parents[5]; N = "reel_left_pipes_d"; R = ROOT / "assets/sprites/v3/roj"
pan = Image.open(T.parent / "panel_bazowy.png").convert("RGBA"); o = Image.open(R / f"{N}.png")
over = lambda f: Image.alpha_composite(pan, f).convert("RGB")
m = over(o); q = Image.new("RGB", (519 * 2 + 20 + 3 * 340, 1080), "#141317"); q.paste(pan.convert("RGB"), (0, 0)); q.paste(m, (529, 0))
for k, (x, y, w, h) in enumerate([(0, 440, 110, 140), (0, 305, 110, 110), (0, 850, 110, 120)]): q.paste(m.crop((x, y, x + w, y + h)).resize((w * 3, h * 3), 0), (1058 + (k % 3) * 340, 0))
for k, (x, y, w, h) in enumerate([(0, 50, 110, 65), (0, 228, 110, 65), (0, 725, 110, 65)]): q.paste(m.crop((x, y, x + w, y + h)).resize((w * 3, h * 3), 0), (1058 + k * 340, 440))
q.paste(pan.convert("RGB").crop((405, 480, 515, 590)).resize((330, 330), 0), (1058, 660)); d = ImageDraw.Draw(q)
def sw(a, y, t):
    c, n = np.unique(a.reshape(-1, 3), axis=0, return_counts=True); s = n.argsort()[::-1][:9]; d.text((1400, y), t, fill="#a9adb8"); x = 1400
    for i in s: w = max(8, int(640 * n[i] / n[s].sum())); d.rectangle((x, y + 16, x + w, y + 70), fill=tuple(int(v) for v in c[i])); x += w
mt = np.asarray(Image.open(T / "metal.png")); sw(np.asarray(pan.convert("RGB"))[494:578, 422:466], 670, "panel: obudowa wajchy"); sw(mt[mt[..., 3] == 255][:, :3], 770, "rura (metal nakladki)")
q.save(T / "podglad.png")
def anim(n): s = Image.open(R / f"{N}{n}.png"); return [s.crop((i * 519, 0, i * 519 + 519, 1080)) for i in range(6)]
sp, wn = anim("_spin"), anim("_win")
def gif(fr, p, box=(0, 0, 519, 1080), z=1):
    f = [over(k).crop(box) for k in fr]; f = [k.resize((k.width * z, k.height * z), 0) for k in f]
    pal = f[0].quantize(255); f = [k.quantize(palette=pal, dither=0) for k in f]; f[0].save(p, save_all=True, append_images=f[1:], duration=120, loop=0)
gif(sp, T / "podglad.gif"); gif(wn, T / "podglad_win.gif")
z = Image.new("RGB", (1500, 1040))
for k, y in enumerate((50, 305, 440, 725, 880)): z.paste(m.crop((0, y, 105, y + (105 if k != 2 else 140))).resize((525, 525 if k != 2 else 700), 0), ((k % 3) * 500 if k < 3 else (k - 3) * 500, 0 if k < 3 else 530))
z.save(T / "zoom.png")
s = Image.new("RGB", (6 * 220, 560))
for r, fr in enumerate((sp, wn)):
    for i, k in enumerate(fr): s.paste(over(k).crop((0, 440, 110, 580)).resize((220, 280), 0), (i * 220, r * 280))
s.save(T / "klatki.png")
A = np.stack([np.asarray(k) for k in sp + wn]).astype(int); al = A[..., 3]
Z = dict(kaptur=(130, 390, 0, 196), bebny=(108, 412, 240, 576), licznik=(156, 362, 610, 674), waluty=(106, 416, 690, 826), zakladki=(104, 418, 802, 1002), wajcha=(418, 519, 376, 602), menu=(464, 510, 10, 58))
print("pod nakladka: %.2f%% panelu" % ((al[0] > 0).mean() * 100), "alfa", np.unique(al))
print("strefy zakazane (px, wszystkie klatki):", {k: int((al[:, c:e, a:b] > 0).sum()) for k, (a, b, c, e) in Z.items()}, "| prawa polowa", int((al[:, :, 260:] > 0).sum()))
print("zloto px:", int(((A[..., 0] > A[..., 2] + 40) & (A[..., 1] > A[..., 2] + 25) & (al > 0)).sum()))
ch = lambda B: np.any(B != B[:1], axis=(0, 3))
for n, B in (("spin", A[:6]), ("win", A[6:])): c = ch(B); y, x = np.where(c); print(n, "zmienne px", int(c.sum()), "bbox", x.min(), x.max(), y.min(), y.max())
print("klatka 0 = statyczna:", bool((A[0] == np.asarray(o)).all() and (A[6] == np.asarray(o)).all()))
