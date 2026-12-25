"""Rendery (numer materiału + światło) → PNG w tokenach palety. python3 pack.py <raw>"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[5]
OUT = ROOT / "assets/sprites/v3/roj"
TOK = {t["name"]: t["value"] for t in json.loads((ROOT / "assets/palette/tokens.json").read_text())["color"]["tokens"]}
SS, PX = 6, 2
FRAMES = {"idle": 1, "hover": 1, "press": 8, "locked": 1}
JOLT = {("press", 2): 1}                  # klatka uderzenia: cały zwój 1 komórkę w dół
# rampa materiału: ciemny → jasny; progi światła 0..1
RAMP = {
    1: ["scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"], 2: ["scab-dark", "flesh-dark", "flesh", "bone-shade", "bone"],
    3: ["flesh-dark"] * 5, 4: ["void-deep", "void-2", "panel", "ash-light", "flesh-dark"],
    5: ["scab-dark", "gold-dark", "gold-dark", "gold", "bone"], 6: ["scab-deep", "scab-dark", "scab", "scab", "blood"],
    7: ["scab-dark", "scab", "scab", "blood", "alarm"], 8: ["scab", "blood", "blood", "alarm", "bone"],
    9: ["scab-dark", "blood", "alarm", "bone-shade", "bone"], 10: ["scab"] * 5, 11: ["void-deep", "void-2", "panel", "ash-light", "ash-light"]}
STEP = {1: (.3, .5, .66, .97), 2: (.3, .5, .72, .93), 6: (.3, .5, .7, .9), 7: (.3, .52, .74, .95), 8: (.3, .52, .76, .97), 9: (.3, .5, .72, .9)}
DIM = {"bone": "flesh", "bone-shade": "flesh-dark", "flesh": "flesh-dark", "flesh-dark": "scab-dark", "gold": "gold-dark", "ash-light": "panel", "panel": "void-2"}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


def rgb(n):
    return [int(TOK[n][k:k + 2], 16) for k in (1, 3, 5)]


def stains(h, w):
    """Stałe plamy papieru (ten sam szum w każdej klatce)."""
    g = np.random.default_rng(66).random((h // 8 + 2, w // 14 + 2))
    big = np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
    return np.minimum(big - .62, 0) * .3


def cells(raw, k, i):
    a = np.asarray(Image.open(raw / f"{k}_{i}_id.png").convert("RGBA")).astype(int)
    b = np.asarray(Image.open(raw / f"{k}_{i}_lit.png").convert("RGBA")).astype(float)[..., 0] / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    cut = lambda x: x.reshape(h, SS, w, SS).swapaxes(1, 2).reshape(h, w, SS * SS)
    ids = cut(np.where(a[..., 3] > 0, np.round(a[..., 0] / 20), 0).astype(int))
    cnt = np.stack([(ids == n).sum(-1) for n in range(12)], -1)
    top = cnt.argmax(-1)
    mine = ids == top[..., None]
    return top, (cut(b) * mine).sum(-1) / np.maximum(1, mine.sum(-1))


def frame(raw, k, i):
    top, lum = cells(raw, k, i)
    h, w = top.shape
    lum = lum + np.where(np.isin(top, (1, 2)), stains(h, w), 0)
    pap = np.pad(top, 4)                      # przybrudzony brzeg karty
    for d, dark in ((1, .16), (2, .08), (4, .05)):
        free = np.zeros((h, w), bool)
        for x in (-d, d):
            free |= pap[4:4 + h, 4 + x:4 + x + w] == 0
        lum = lum - np.where((top == 1) & free, dark, 0)
    lum = lum + np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] * np.where(top == 1, .05, .035)
    out = np.zeros((h, w, 4), np.uint8)
    name = np.full((h, w), "", object)
    for m, ramp in RAMP.items():
        t = np.digitize(lum, STEP.get(m, (.3, .5, .7, .9)))
        name[top == m] = np.array(ramp, object)[t[top == m]]
    # obrys: na zewnątrz `void`, wewnątrz wokół sygnetu i laku ciemny kontur
    grp = np.select([top == 0, np.isin(top, (7, 8, 9)), np.isin(top, (1, 2, 3, 10))], [0, 2, 1], 3)
    p = np.pad(grp, 1, constant_values=0)
    p[0] = p[1]
    near = np.stack([p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]])
    name[(grp == 0) & (near > 0).any(0)] = "void"
    name[(grp == 1) & (near == 2).any(0)] = "scab-dark"
    name[(grp < 3) & (grp > 0) & (near == 3).any(0)] = "void"
    if k == "locked":
        keep = np.isin(top, (7, 8, 9))
        for y, x in zip(*np.where((name != "") & ~keep)):
            name[y, x] = DIM.get(name[y, x], name[y, x])
        name[(top == 9) & (name == "bone")] = "bone-shade"
    for n in set(name[name != ""]):
        out[name == n] = rgb(n) + [255]
    j = JOLT.get((k, i), 0)
    if j:
        out = np.concatenate([np.repeat(out[:1], j, 0), out[:-j]])
    return Image.fromarray(out).resize((w * PX, h * PX), Image.NEAREST)


raw = Path(sys.argv[1])
for k, n in FRAMES.items():
    fr = [frame(raw, k, i) for i in range(n)]
    im = Image.new("RGBA", (fr[0].width * n, fr[0].height))
    for i, f in enumerate(fr):
        im.paste(f, (i * f.width, 0))
    im.save(OUT / f"start_seal_{k}.png", optimize=True)
    print(k, im.size, n)
