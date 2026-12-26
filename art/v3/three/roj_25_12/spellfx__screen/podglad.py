"""Podgląd w kadrze gry 1:1: python3 podglad.py <kadr 1920x1080> <katalog roboczy>. Czasy z params fx_fragment.json."""
import json
import sys
from pathlib import Path

from PIL import Image

REPO, OUT = Path(__file__).resolve().parents[5], Path(sys.argv[2])
CFG = json.loads((OUT / "fx_fragment.json").read_text())
T, P = CFG["tapes"], CFG["params"]
BG = Image.open(sys.argv[1]).convert("RGBA")
IM = {k: Image.open(v["file"].replace("res:/", str(REPO))).convert("RGBA") for k, v in T.items()}
CX, CY, REEL = (1560, 1660, 1760), (297, 406, 514), (1660, 406)
NICHE = {k: (1471 + 76 * i, 900) for i, k in enumerate(("bolt", "mark", "frenzy", "blood_rain", "overtime", "repair"))}


def put(im, k, t, at):
    c = T[k]
    f = int(t * c["fps"] + 1e-6)
    if t < 0 or f >= c["frames"]:
        return
    w, h, n = c["frame_w"], c["frame_h"], c["cols"]
    fr = IM[k].crop((f % n * w, f // n * h, f % n * w + w, f // n * h + h))
    lay = Image.new("RGBA", im.size)
    lay.paste(fr, (round(at[0] - c["anchor"][0]), round(at[1] - c["anchor"][1])))
    im.alpha_composite(lay)


def shot(t, sp, cells):
    im, hue, to = BG.copy(), P["hue"][sp], NICHE[sp]
    put(im, f"cast_{hue}", t, REEL)
    for c in cells:
        put(im, f"cell_{hue}", t, (CX[c % 3], CY[c // 3]))
    put(im, f"impact_{hue}", t - P["travel_at"] - P["travel_s"] + P["impact_lead"], to)
    u = (t - P["travel_at"]) / P["travel_s"]
    if 0 <= u < 1:
        for c in cells:
            a = (CX[c % 3], CY[c // 3])
            e = u * u if P.get("ease") else u
            put(im, f"travel_{sp}", t - P["travel_at"], [round((a[i] + (to[i] - a[i]) * e) / 2) * 2 for i in (0, 1)])
    return im.convert("RGB").crop((1402, 180, 1920, 1000))


ts = (.05, .15, .25, .42, .5, .6, .76, .85)
for name, sp, cells in (("podglad", "bolt", (0, 8)), ("podglad_red", "blood_rain", (4,)), ("podglad_ghost", "overtime", (5, 6))):
    a = Image.new("RGB", (518 * 4, 820 * 2))
    for i, t in enumerate(ts):
        a.paste(shot(t, sp, cells), (i % 4 * 518, i // 4 * 820))
    a.save(OUT / f"{name}.png")
g = [shot(i / 20, *x).quantize(128, dither=0) for x in (("bolt", (0, 8)), ("blood_rain", (4,)), ("overtime", (5, 6))) for i in range(24)]
g[0].save(OUT / "podglad.gif", save_all=True, append_images=g[1:], duration=50, loop=0, optimize=True)
