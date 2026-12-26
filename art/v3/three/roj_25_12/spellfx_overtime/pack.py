#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – siatka 2x2 px, tony z tokenów, obrys, taśmy + podgląd na zrzucie gry."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
GAME = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png")
SS = 6
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
RAMP = [  # indeks = rodzaj ze scene.js
    [(.20, "void-2"), (.38, "panel"), (.58, "ash-light"), (.80, "steel-dark"), (9, "steel")],
    [(.35, "flesh-dark"), (.6, "flesh"), (.76, "bone-shade"), (9, "bone")],
    [(.40, "scab"), (.62, "blood"), (9, "alarm")],
    [(.30, "ash-light"), (.52, "steel-dark"), (.72, "flesh"), (.88, "steel"), (9, "bone-shade")],
    [(9, "panel")],
    [(9, "void")],
]
CAST_FACE = {4: [(.5, "flesh"), (9, "bone-shade")]}  # mała tarcza we wnęce jest kościana jak ikona zaklęcia
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
FR = {"cast": 12, "stream": 12, "hit": 14}
FPS = {"cast": 18, "stream": 18, "hit": 16}
HITF = {"cast": 3, "stream": 6, "hit": 4}
ANCH = {"cast": (72, 92), "stream": (176, 420), "hit": (240, 208)}
FACE_A = [.30, .52, .74, .74, .78, .76, .74, .70, .64, .56, .46, .34, .20, .08]
HAND_A = [.45, .75, 1, 1, 1, 1, 1, 1, 1, .95, .8, .6, .36, .14]
RING_A = [0, 0, 0, 0, .9, .85, .75, .64, .52, .42, .32, .22, .13, .06]


def cells(name, thr=.45, ramps=None):
    a = np.asarray(Image.open(RAW / f"{name}.png").convert("RGBA")).astype(int)
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    out = np.zeros((h, w, 4), float)
    kinds = np.zeros((h, w), int) - 1
    for y, x in zip(*np.nonzero((c[..., 3] > 0).any(-1))):
        p = c[y, x][c[y, x, :, 3] > 0]
        k = (p[:, 1] + 16) // 32
        best = np.bincount(k).argmax()
        if len(p) / c.shape[2] < (.32 if best == 3 else thr):
            continue
        lum = p[k == best, 0].mean() / 255
        out[y, x] = (*TOK[next(n for t, n in (ramps or {}).get(best, RAMP[best]) if lum < t)], 255)
        kinds[y, x] = best
    return out, kinds


def outline(img, kinds, col="void"):
    q = np.pad((kinds >= 0) & (kinds != 3), 1)
    ring = (q[:-2, 1:-1] | q[2:, 1:-1] | q[1:-1, :-2] | q[1:-1, 2:]) & (kinds < 0)
    img[ring] = (*TOK[col], 255)
    return img


def over(dst, src, a=1.0):
    sa = src[..., 3:] / 255 * a
    da = dst[..., 3:] / 255
    oa = sa + da * (1 - sa)
    rgb = np.where(oa > 0, (src[..., :3] * sa + dst[..., :3] * da * (1 - sa)) / np.maximum(oa, 1e-6), 0)
    return np.concatenate([rgb, oa * 255], -1)


def frame(k, i):
    if k != "hit":
        im, kd = cells(f"{k}_{i}_all", ramps=CAST_FACE if k == "cast" else {})
        if k == "cast":
            im = outline(im, kd)
            im[..., 3] *= [.8, 1, 1, 1, 1, 1, 1, 1, 1, .9, .65, .3][i]
        else:
            im[..., 3] *= ([1] * 10 + [.85, .55])[i]
        return im
    acc, _ = cells(f"hit_{i}_ring")
    acc[..., 3] *= RING_A[i]
    d, kd = cells(f"hit_{i}_disc")
    d = outline(d, kd)
    if i >= 10:  # rozpad: tarcza ziarni się zamiast tylko blednąć
        h, w = kd.shape
        d[np.tile(BAYER, (h // 4, w // 4)) < (i - 9) * .17] = 0
    # pole tarczy najbardziej przezroczyste, obręcz i kreski mocniejsze
    d[..., 3] *= np.where(kd == 4, FACE_A[i] * .72, FACE_A[i] * np.where(kd == 1, 1.2, .84))
    acc = over(acc, d)
    wd, _ = cells(f"hit_{i}_wedge")
    acc = over(acc, wd, max(0, .62 - .09 * max(0, i - 4)))
    hd, kd = cells(f"hit_{i}_hands")
    acc = over(acc, outline(hd, kd), HAND_A[i])
    g, _ = cells(f"hit_{i}_grain")
    return over(acc, g, 1 if i < 12 else .6)


tapes, meta = {}, {}
for k, n in FR.items():
    fr = [Image.fromarray(np.rint(frame(k, i)).astype(np.uint8)) for i in range(n)]
    fr = [f.resize((f.width * 2, f.height * 2), Image.NEAREST) for f in fr]
    cols = min(n, 4096 // fr[0].width)
    rows = -(-n // cols)
    sh = Image.new("RGBA", (fr[0].width * cols, fr[0].height * rows))
    for i, f in enumerate(fr):
        sh.paste(f, (f.width * (i % cols), f.height * (i // cols)))
    sh.save(OUT / f"spellfx_overtime_{k}.png", optimize=True)
    tapes[k] = fr
    meta[k] = {"file": f"res://assets/sprites/v3/roj/spellfx_overtime_{k}.png", "frame_w": fr[0].width,
               "frame_h": fr[0].height, "frames": n, "cols": cols, "fps": FPS[k], "anchor": list(ANCH[k]),
               "hit_frame": HITF[k], "still": {"cast": 6, "stream": 6, "hit": 7}[k], "scale": 1,
               "layer": {"cast": "panel", "stream": "panel", "hit": "board"}[k], "blend": "mix"}
(PRE / "fx_fragment.json").write_text(json.dumps(
    {"tapes": meta, "params": {"stream_delay_s": .15, "hit_delay_s": .4}}, indent=2, ensure_ascii=False) + "\n")

# podgląd na zrzucie gry 1:1 z prawdziwym rozkładem w czasie
game = Image.open(GAME).convert("RGBA")
AT = {"cast": (1773, 895), "stream": (1773, 895), "hit": (757, 450)}
START = {"cast": 0, "stream": .15, "hit": .4}


def shot(t):
    g = game.copy()
    for k in ("hit", "cast", "stream"):
        i = int((t - START[k]) * FPS[k] + 1e-6)
        if t >= START[k] - 1e-6 and i < FR[k]:
            g.alpha_composite(tapes[k][i], (AT[k][0] - ANCH[k][0], AT[k][1] - ANCH[k][1]))
    return g


gif = [shot(j / 15).crop((440, 200, 1920, 1010)).convert("P", palette=Image.ADAPTIVE) for j in range(21)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=67, loop=0)
sheet = Image.new("RGB", (1920, 1420 + 700), TOK["void"])
for i, f in enumerate(tapes["hit"][j] for j in (0, 2, 3, 4, 5, 7, 9, 12)):
    c = game.crop((757 - 240, 242, 757 + 240, 242 + 336))
    c.alpha_composite(f, (0, 0))
    sheet.paste(c.convert("RGB"), (480 * (i % 4), 340 * (i // 4)))
for i, j in enumerate((0, 1, 2, 3, 4, 5, 6, 8, 9, 10)):
    c = game.crop((1701, 803, 1845, 979))
    c.alpha_composite(tapes["cast"][j], (0, 0))
    sheet.paste(c.convert("RGB"), (150 * i, 690))
for i, j in enumerate((1, 3, 5, 6, 7, 8, 9, 11)):
    c = game.crop((1597, 475, 1829, 923))
    c.alpha_composite(tapes["stream"][j], (0, 0))
    sheet.paste(c.convert("RGB"), (238 * i, 880))
sheet.paste(shot(.68).crop((0, 200, 1920, 980)).convert("RGB"), (0, 1340))
sheet.save(PRE / "podglad.png")
