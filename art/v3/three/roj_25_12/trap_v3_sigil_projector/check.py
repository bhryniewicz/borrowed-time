"""Kontrola kolorów i sylwetki względem pierwszej wersji + podglad.png. python3 check.py <katalog podglądu>"""
import colorsys
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
NEW = {"": "trap_sigil_projector", "_idle": "anim_trap_sigil_projector_idle", "_work": "anim_trap_sigil_projector_work"}
FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def count(a, lo, hi):
    c, n = np.unique(a[a[..., 3] > 0][:, :3], axis=0, return_counts=True)
    h = np.array([colorsys.rgb_to_hsv(*(x / 255)) for x in c])
    return int(n[(h[:, 0] * 360 >= lo) & (h[:, 0] * 360 <= hi) & (h[:, 1] > .3) & (h[:, 2] > .2)].sum())


def main(prev):
    im = {}
    for s, o in NEW.items():
        new, old = (Image.open(OUT / f"{n}.png").convert("RGBA") for n in (f"trap_v3_sigil_projector{s}", o))
        a, b = np.asarray(new), np.asarray(old)
        gold = sum(int(((a[..., :3] == g).all(-1) & (a[..., 3] > 0)).sum()) for g in ((199, 159, 82), (127, 95, 48)))
        full = (a[..., 3] == 255) != (b[..., 3] == 255)
        print(f"v3{s or ' (sprite)'} {a.shape}: złoto {gold}, odcienie żółtawe {count(a, 25, 60)} (było {count(b, 25, 60)}); "
              f"różnice alfy {int((a[..., 3] != b[..., 3]).sum())}, pełnej maski {int(full.sum())}; "
              f"niebieskie {count(a, 195, 230)} / zielone {count(a, 85, 165)}")
        im[s] = new, old
    fl = Image.open(FLOOR).convert("RGB").crop((560, 750, 1160, 1080)).crop((0, 170, 600, 330)).resize((1200, 320), Image.NEAREST)
    o = Image.new("RGB", (1920, 1080), "#1b1a1d")
    for x in (0, 1200):
        o.paste(fl, (x, 0))
        o.paste(fl, (x, 260))
    w = im["_work"]
    hit = [k.crop((960, 0, 1200, 240)) for k in w]
    x = 10
    for k in (im[""][1], im[""][0], hit[1], hit[0]):
        o.paste(k, (x, 20), k)
        x += 250
    for k in (im[""][1], im[""][0], hit[1], hit[0]):
        for how in (Image.NEAREST, Image.LANCZOS):
            s = k.resize((120, 120), how)
            o.paste(s, (x, 20 if how == Image.NEAREST else 150), s)
        x += 130
    for r, k in enumerate((w[1], w[0], im["_idle"][0])):
        o.paste(k, (0, 300 + r * 250), k)
    o.save(prev / "podglad.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
