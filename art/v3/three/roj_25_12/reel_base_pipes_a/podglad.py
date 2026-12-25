#!/usr/bin/env python3
"""podglad.py <kat. z base.png (zwykły panel ze zrzutu)> → podglad.png, podglad.gif, kontrola pętli i stref."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
D = Path(sys.argv[1]); ROOT = Path(__file__).resolve().parents[5]; R = ROOT / "assets/sprites/v3/roj"; N = "reel_base_pipes_a"
V6 = ROOT / "assets/ui/side_panel/v6"
SL = json.loads((V6 / "side-panel-slots.json").read_text()); SL = SL.get("slots", SL)
base = Image.open(D / "base.png").convert("RGBA")
fr = lambda k: [s.crop((519 * i, 0, 519 * i + 519, 1080)) for s in [Image.open(R / f"{N}{k}.png")] for i in range(s.width // 519)]


def on(f):  # jak w grze: nakładka nad ramą, pod drążkiem i gałką
    o = Image.alpha_composite(base, f)
    for k, p in (("lever_rod", "side-panel-lever.png"), ("lever_knob", "side-panel-lever-knob.png")):
        o.alpha_composite(Image.open(V6 / p).convert("RGBA"), tuple(int(v) for v in SL[k][:2]))
    return o.convert("RGB")


now = on(fr("")[0])
s = Image.new("RGB", (2010, 1080), "#1b1a1d")
s.paste(base.convert("RGB"), (0, 0)); s.paste(now, (529, 0))
s.paste(now.crop((399, 60, 519, 600)).resize((240, 1080), 0), (1058, 0))
s.paste(now.crop((90, 450, 519, 650)).resize((858, 400), 0).crop((0, 0, 692, 400)), (1308, 0))
s.paste(now.crop((360, 480, 519, 640)).resize((477, 480), 0), (1308, 410))
for i, k in enumerate(("boiler", "organ", "press")):
    f = next(p for p in (R / f"reel_casing_{k}_calm.png", R / f"reel_casing_{k}.png", R / f"reel_casing_{k}_battle.png") if p.exists())
    m = Image.open(f).convert("RGBA"); b = Image.new("RGBA", m.size, "#1b1a1d"); b.alpha_composite(m)
    s.paste(b.convert("RGB").resize((86, 179), Image.LANCZOS), (1308 + i * 92, 898))
s.save(D / "podglad.png")
fs = [on(f) for f in fr("_spin")]
c = Image.new("RGB", (6 * 160, 700))
for i, f in enumerate(fs): c.paste(f.crop((439, 130, 519, 480)).resize((160, 700), 0), (160 * i, 0))
c.save(D / "klatki_krecenia.png")
sp, idl = fr("_spin"), fr("_idle")
g = [now] * 1 + [on(f) for f in sp] * 3
pal = g[1].quantize(255); q = [f.quantize(palette=pal, dither=0) for f in g]
q[0].save(D / "podglad.gif", save_all=True, append_images=q[1:], duration=[800] + [110] * 18, loop=0)
a = np.stack([np.asarray(f).astype(int) for f in sp]); d = (a != a[0]).any((0, 3)); ys, xs = np.where(d)
print("spin: zmiana %.2f%%; x %d-%d y %d-%d" % (d.mean() * 100, xs.min(), xs.max(), ys.min(), ys.max()))
print("idle kl.0 = statyczna:", np.array_equal(np.asarray(idl[0]), np.asarray(fr("")[0])))
al = np.asarray(fr("")[0])[..., 3] > 0
for n, (x0, y0, x1, y1) in {"bębny": (112, 240, 408, 572), "kaptur": (130, 0, 390, 198), "licznik": (156, 610, 364, 674), "waluty": (108, 694, 414, 806), "zakładki": (130, 830, 392, 958), "menu": (466, 12, 508, 56), "obudowa wajchy": (422, 494, 480, 576)}.items():
    print(n, int(al[y0:y1, x0:x1].sum()), "px")
print("gif", (D / "podglad.gif").stat().st_size)
