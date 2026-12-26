#!/usr/bin/env python3
"""Złożenie przejścia: podglad.png + podglad.gif. python3 preview.py <katalog wyniku> <katalog podglądu>"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
A, OUT = Path(sys.argv[1]), Path(sys.argv[2]); ROOT = Path(__file__).resolve().parents[5]
L = {k: Image.open(A / f"trans_floor_shaft_{k}.png").convert("RGBA") for k in "wall wall_fast ropes ropes_cw counterweight beam window_a window_b window_c sweep vignette vignette_field".split()}
font = next(iter(sorted((ROOT / "assets").rglob("BTSilkscreenPL.ttf"))), None); F = ImageFont.truetype(str(font), 32) if font else ImageFont.load_default(32)
GAP, T, DIST = 1080, 2.5, 3240; HUE = {"a": (113, 176, 113), "b": (239, 26, 26), "c": (216, 181, 181)}
def off(t):                                             # rozpęd 0,4–0,9, stała, hamowanie do 2,0
    u = np.clip((t - .4) / 1.6, 0, 1); k = .3; v = 1 / (1 - k)
    return DIST * (v * u * u / 2 / k if u < k else v * (u - k / 2) if u < 1 - k else 1 - v * (1 - u) ** 2 / 2 / k)
def frame(t, field=False):
    o = off(t); sp = (off(t + .01) - off(t - .01)) / .02; s = lambda v: int(round(v / 4)) * 4; c = Image.new("RGBA", (1920, 1080))
    w = L["wall"].copy()
    if sp > 1400: w = Image.blend(w, L["wall_fast"], min(1, (sp - 1400) / 1000))
    y = -s(o) % 1080; [c.paste(w, (0, y + k)) for k in (-1080, 0)]
    for i, k in enumerate("abcb"):
        y = s(540 + i * GAP - o)
        if -400 < y < 1480:
            c.alpha_composite(L["window_" + k], (640, 0), (0, 0, 0, 0)) if 0 else paste(c, L["window_" + k], 640, y - 400)
            ImageDraw.Draw(c).text((960, y - 400 + 119), f"F-{i + 1:03d}", (243, 216, 216), F, "mm")
    y = -s(1.6 * o) % 1080; cw = s(540 + 2900 - 1.6 * o)
    for k in (-1080, 0): paste(c, L["ropes"], 592, y + k)
    r = Image.new("RGBA", (96, 1080)); [paste(r, L["ropes_cw"], 0, y + k) for k in (-1080, 0)]
    if cw < 0: r = Image.new("RGBA", r.size)
    elif cw < 1080: r = r.crop((0, 0, 96, 1080)); r.paste((0, 0, 0, 0), (0, cw - 205, 96, 1080))
    paste(c, r, 1200, 0); paste(c, L["counterweight"], 1148, cw - 210)
    for j in range(2): paste(c, L["beam"], 0, s(2100 + j * 1800 - o * 1.5))
    for i, k in enumerate("abcb"):
        q = Image.new("RGBA", (1920, 480), HUE[k]); q.putalpha(L["sweep"].getchannel("A").point(lambda v, m=min(1, sp / 1200): int(v * m))); paste(c, q, 0, s(540 + i * GAP - o * 1.0) - 240)
    if field: c = c.crop((260, 0, 260 + 1404, 1080))
    c.alpha_composite(L["vignette_field" if field else "vignette"])
    f = max(np.clip(1 - t / .3, 0, 1), np.clip((t - 2.2) / .3, 0, 1)); return Image.blend(c.convert("RGB"), Image.new("RGB", c.size, (13, 12, 15)), f)
def paste(c, im, x, y):
    b = Image.new("RGBA", c.size); b.paste(im, (x, y)); c.alpha_composite(b)
if __name__ == "__main__":
    S = [(.35, 0), (.85, 0), (1.13, 0), (1.26, 0), (1.6, 0), (2.1, 1)]; sh = Image.new("RGB", (1920, 1640), (60, 60, 80))
    for i, (t, f) in enumerate(S): q = frame(t, f); sh.paste(q.resize((q.width // 2, 540), Image.BOX), (i % 2 * 960, i // 2 * 546))
    sh.save(OUT / "podglad.png"); frame(.35).save(OUT / "podglad_1do1.png")
    fr = [frame(i / 20).resize((640, 360), Image.BOX).quantize(128) for i in range(50)]; fr[0].save(OUT / "podglad.gif", save_all=True, append_images=fr[1:], duration=50, loop=0)
