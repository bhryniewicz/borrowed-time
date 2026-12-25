"""Kontrola złota, alfy i błękitu względem pierwszej wersji + podglad.png: python3 check.py <katalog podglądu>"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[5] / "assets/sprites/v3/roj"
FLOOR = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/pulapki_v2/01_plansza_spoczynek.png"


def main(prev):
    im = {}
    for s in ("", "_idle", "_work"):
        pair = [Image.open(OUT / f"{n}{s}.png").convert("RGBA") for n in ("anim_trap_mist_compressor" if s else "trap_mist_compressor", "trap_v3_mist_compressor")]
        o, n = (np.asarray(p).astype(int) for p in pair)
        im[s] = pair
        R, G, B, vis = n[..., 0], n[..., 1], n[..., 2], n[..., 3] > 0
        gold = sum(int(((n[..., :3] == g).all(-1) & vis).sum()) for g in ((199, 159, 82), (127, 95, 48)))
        yel = lambda a: int(((a[..., 0] - a[..., 2] > 25) & (a[..., 1] - a[..., 2] > 8) & (a[..., 0] >= a[..., 1]) & (a[..., 3] > 0)).sum())
        print(f"{s or 'sprite'} {n.shape}: złoto {gold}, żółtawe {yel(o)}->{yel(n)}, różnice alfy {(o[..., 3] != n[..., 3]).sum()}, "
              f"zmienione {(o != n).any(-1).sum()}, niebieskie {(vis & (B - R > 40)).sum()}, zielone {(vis & (G - R > 15) & (G - B > 10)).sum()}")
    fl = Image.open(FLOOR).convert("RGBA").crop((20, 580, 440, 840))
    w = Image.new("RGBA", (1920, 1290), "#1b1a1d")
    for k in (0, 1):
        bg = fl.copy()
        bg.alpha_composite(im[""][k], (10, 10))
        bg.alpha_composite(im[""][k].resize((120, 120), Image.LANCZOS), (270, 5))
        bg.alpha_composite(im["_work"][k].crop((1200, 0, 1440, 240)).resize((120, 120), Image.LANCZOS), (270, 130))
        w.paste(bg.resize((840, 520), Image.NEAREST), (k * 850, 0))
        w.alpha_composite(im["_work"][k], (0, 530 + 250 * k))
    w.alpha_composite(im["_idle"][1], (0, 1040))
    w.convert("RGB").save(prev / "podglad.png")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
