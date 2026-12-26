"""podglad.py <katalog roboczy> – odtwarza zaklęcie na zrzucie gry wg fx_fragment.json (jak _tape.gd): podglad.png, podglad.gif, arkusz.png."""
import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
DIR = Path(sys.argv[1])
GAME = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png"
C = json.loads((Path(__file__).parent / "fx_fragment.json").read_text())
TP, P = C["tapes"], C["params"]
IMG = {k: Image.open(ROOT / v["file"][6:]).convert("RGBA") for k, v in TP.items()}
CH, GR = (1697, 896), (270, 420, 975, 60)
bg = Image.open(GAME).convert("RGBA")
# zrzut ma stare efekty i dymki: czysta posadzka z prawej strony na pas stworów, potem impy w miejscach stworów
patch = bg.crop((1180, 285, 1385, 428))
for x in range(270, 1080, 200):
    bg.paste(patch, (x, 285))
imp = Image.open(ROOT / "assets/sprites/v3/roj/mob_imp_walk.png").convert("RGBA")
MOBS = [(346, 470), (486, 444), (626, 474), (772, 448), (905, 468), (1060, 450)]
for j, (x, y) in enumerate(MOBS):
    bg.alpha_composite(imp.crop((160 * (j % 8), 0, 160 * (j % 8) + 160, 160)), (x - 80, y - 160))


def frame(k, i):
    t = TP[k]; w, h, c = t["frame_w"], t["frame_h"], t.get("cols", t["frames"])
    return IMG[k].crop((i % c * w, i // c * h, i % c * w + w, i // c * h + h))


def put(im, k, at, t, loop=False):
    c = TP[k]; i = int(t * c["fps"] + 1e-6)
    if t < 0 or (i >= c["frames"] and not loop):
        return
    f = frame(k, i % c["frames"]); x, y = int(at[0] - c["anchor"][0]), int(at[1] - c["anchor"][1])
    f = f.crop((0, 0, min(f.width, 1920 - x), min(f.height, 1080 - y)))
    im.alpha_composite(f, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))


def shot(t, empty=False):
    im = bg.copy(); t0 = P["cast_s"]; t1 = t0 + P["fly_s"]
    a, b = (CH[0], CH[1] + P["from_dy"]), (GR[0] + P["to_dx"], GR[1] + P["to_dy"])
    put(im, "hit", (GR[0] + GR[2] // 2, GR[1] + GR[3] // 2), t - t1)
    for x, y in ([] if empty else MOBS):
        put(im, "mark", (x, y - 56), t - t1 - P["sweep_s"] * (x - GR[0]) / GR[2])
    if empty:
        put(im, "floor", (GR[0] + GR[2] // 2, GR[1] + GR[3] // 2), t - t1 - P["sweep_s"] * .5)
    put(im, "cast", CH, t)
    if t0 <= t < t1:
        u = (t - t0) / P["fly_s"]; m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 - P["arc"])
        put(im, "fly", [round(((1 - u) ** 2 * a[q] + 2 * u * (1 - u) * m[q] + u * u * b[q]) / 2) * 2 for q in (0, 1)], t - t0, True)
    return im.convert("RGB")


t1 = P["cast_s"] + P["fly_s"]
pick = [.12, P["cast_s"] - .02, t1 - .22, t1 - .1, t1 + .1, t1 + .24, t1 + .38, t1 + .6]
sheet = Image.new("RGB", (1920 * 2, 1080 * 4))
for j, t in enumerate(pick):
    sheet.paste(shot(t), (j % 2 * 1920, j // 2 * 1080))
sheet.resize((1920, 2160), Image.LANCZOS).save(DIR / "arkusz.png")
a = Image.new("RGB", (1240, 1572))                        # wycinki 1:1
for j, t in enumerate((t1 + .06, t1 + .2, t1 + .4)):
    a.paste(shot(t).crop((160, 240, 1400, 560)), (0, 322 * j))
a.paste(shot(t1 + .42, True).crop((160, 240, 1400, 560)), (0, 966))
for j in range(7):
    a.paste(shot(.03 + j * .055).crop((1610, 700, 1784, 980)), (j * 176, 1290))
a.save(DIR / "podglad.png")
n = int((t1 + P["sweep_s"] + .65) * 20)
g = [shot(k / 20).resize((960, 540), Image.LANCZOS).quantize(128) for k in range(n)]
g[0].save(DIR / "podglad.gif", save_all=True, append_images=g[1:], duration=50, loop=0)
