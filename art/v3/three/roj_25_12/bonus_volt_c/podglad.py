"""Podgląd na prawdziwym zrzucie: zwykły | bonus | 4 klatki przemiany (jak złoży je gra) + gif."""
from pathlib import Path
import json, sys
import numpy as np
from PIL import Image, ImageDraw
R = "/tmp/claude-0/s/944135267093/scratchpad/bonus_elektryczny/"
WK = R + "bonus_volt_c/"
A = str(Path(__file__).resolve().parents[5]) + "/assets/sprites/v3/roj/bonus_volt_c_"
J = json.loads(open(WK + "fragment.json").read()); RV = J["tasmy"][0]["reveal_y"]; JARS = J["tasmy"][3]["srodki"]; PH = J["tasmy"][3]["faza_kl"]
g = lambda n: Image.open(A + n + ".png").convert("RGBA")
Z = Image.open(R + "stan_zwykly.png").convert("RGB").crop((1401, 0, 1920, 1080)); B = Image.open(R + "stan_bonus.png").convert("RGB").crop((1401, 0, 1920, 1080))
morph, fx = g("morph"), g("morph_fx")
def cell(t, i, w): return t.crop((i * w, 0, i * w + w, t.height))
base = cell(morph, 0, 519)
z = np.asarray(Z).astype(int); b0 = np.asarray(Image.open(WK + "base.png").convert("RGB")).astype(int)
live = np.abs(z - b0).sum(2) > 48                      # żywe elementy zwykłego panelu: symbole, liczniki, kaptur, wajcha
def drum():
    b = B.crop((97, 228, 436, 582)); m = Image.new("L", b.size, 0); d = ImageDraw.Draw(m)
    d.polygon([(16, 7), (308, 7), (317, 16), (317, 340), (308, 349), (16, 349), (6, 338), (6, 16)], fill=255)
    a = np.asarray(b).astype(int); k = np.zeros(a.shape[:2], bool); k[160:196, 310:] = ((a[..., 0] - a[..., 2]) < 6)[160:196, 310:]
    return b, Image.fromarray(np.maximum(np.asarray(m), k * 255).astype("uint8"))
def timer(o):
    w = z[616:668, 168:351]; m = (w.sum(2) > 260) * 255
    o.paste(Z.crop((168, 616, 351, 668)), (168, 616), Image.fromarray(m.astype("uint8")))
def menu(o): o.paste(Z.crop((466, 12, 508, 54)), (466, 12))
def lever(o, volt):
    if volt: o.paste(g("lever"), (453, 421), g("lever")); k = g("lever_knob"); o.paste(k, (470, 387), k)
def bonus(img, k=0):
    o = img.copy(); b, m = drum(); o.paste(b, (97, 228), m); c = cell(g("idle"), k % 8, 134); o.paste(c, (192, 54))
    for (x, y), p in zip(JARS, PH):
        c = cell(g("idle_jar"), (k + p) % 8, 40); o.paste(c, (x - 20, y - 30), c)
    timer(o); menu(o); lever(o, 1); kg = cell(g("knob_glow"), k % 8, 108); o.paste(kg, (438, 355), kg); return o
FULL = Image.new("RGBA", (519, 1080)); FULL.paste(g("frame"), (0, 0)); FULL.paste(g("bottom"), (0, 956))
def step(i):
    if i == 0: return Z.convert("RGBA")
    if i == 15: return bonus(FULL)
    o = cell(morph, i, 519); y = RV[i]
    m = live.copy(); m[:y] = False; o.paste(Z, (0, 0), Image.fromarray((m * 255).astype("uint8")))
    b, dm = drum(); h = max(0, min(354, y - 228))
    if h: o.paste(b.crop((0, 0, 339, h)), (97, 228), dm.crop((0, 0, 339, h)))
    timer(o); menu(o)
    if y > 520: lever(o, 1)
    f = cell(fx, i, 519); return Image.alpha_composite(o, f)
fr = [step(i) for i in range(16)]
o = Image.new("RGB", (519 * 6 + 50, 1080), (27, 26, 29))
for n, i in enumerate([0, 15, 3, 6, 9, 12]): o.paste(fr[i].convert("RGB"), (n * 529, 0))
o.save(WK + "podglad.png")
o = Image.new("RGB", (260 * 8, 1080)); 
for i in range(16): o.paste(fr[i].convert("RGB").resize((260, 540), 1), (i % 8 * 260, i // 8 * 540))
o.save(WK + "klatki.png")
gif = [f.convert("RGB").resize((346, 720), 1) for f in fr] ; idl = [bonus(FULL, k).convert("RGB").resize((346, 720), 1) for k in range(8)]
sq = [gif[0]] * 8 + gif + idl * 3 + gif[::-1]
sq[0].save(WK + "podglad.gif", save_all=True, append_images=sq[1:], duration=70, loop=0)
fr[15].crop((0, 0, 519, 460)).convert("RGB").resize((1557, 1380), 0).save(WK + "v2.png")
