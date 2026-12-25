#!/usr/bin/env python3
"""podglad.py <kat. z base.png (panel bitewny) i calm.png (panel zwykły)> → podglad.png, podglad.gif, maska pętli."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
D = Path(sys.argv[1]); R = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"; N = "reel_pipes_lever"
base = Image.open(D / "base.png").convert("RGBA")
fr = lambda k: [s.crop((519 * i, 0, 519 * i + 519, 1080)) for s in [Image.open(R / f"{N}_{k}.png")] for i in range(s.width // 519)]
on = lambda f: Image.alpha_composite(base, f).convert("RGB")
now = on(Image.open(R / f"{N}_battle.png"))
s = Image.new("RGB", (1980, 1080), "#1b1a1d")
s.paste(base.convert("RGB"), (0, 0)); s.paste(now, (529, 0))
s.paste(now.crop((369, 0, 519, 345)).resize((300, 690), 0), (1058, 0)); s.paste(now.crop((399, 480, 519, 825)).resize((240, 690), 0), (1368, 0))
s.paste(now.crop((369, 5, 459, 95)).resize((360, 360), 0), (1058, 710)); s.paste(now.crop((399, 585, 489, 675)).resize((360, 360), 0), (1428, 710))
for i, k in enumerate(("boiler", "organ", "press")):
    m = Image.open(R / f"reel_casing_{k}_battle.png").convert("RGBA")
    b = Image.new("RGBA", m.size, "#1b1a1d"); b.alpha_composite(m)
    s.paste(b.convert("RGB").resize((168, 350), Image.LANCZOS), (1640 + (i % 2) * 172, 10 + (i // 2) * 360))
s.save(D / "podglad.png")
e, l = fr("in"), fr("loop")
g = [base.convert("RGB")] + [on(f) for f in e] + [on(f) for f in (l[1:] + l[:1]) * 4]
pal = g[8].quantize(255); q = [f.quantize(palette=pal, dither=0) for f in g]
q[0].save(D / "podglad.gif", save_all=True, append_images=q[1:], duration=[700] + [90] * 8 + [120] * 24, loop=0)
a = np.stack([np.asarray(f).astype(int) for f in l]); d = (a != a[0]).any((0, 3))
ys, xs = np.where(d); print("pętla: zmiana %.2f%% panelu; x %d-%d y %d-%d; szwy in→loop: %s" % (d.mean() * 100, xs.min(), xs.max(), ys.min(), ys.max(), np.array_equal(np.asarray(e[-1]), np.asarray(l[0]))))
print("gif", (D / "podglad.gif").stat().st_size)
c = Image.new("RGB", (150 * 8, 1080))
for i, f in enumerate(e): c.paste(on(f).crop((369, 0, 519, 1080)), (150 * i, 0))
c.save(D / "wejscie.png")
