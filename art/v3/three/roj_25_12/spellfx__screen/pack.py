"""Rendery -> taśmy, fx_fragment.json: python3 pack.py <rendery> <katalog roboczy>. Komórka 2 px, barwy z tokenów.
Energia ma trzy odmiany barw (volt, red, ghost) z tych samych renderów; travel_<id> dostaje barwę swojego zaklęcia."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RAW, WORK, SS = Path(sys.argv[1]), Path(sys.argv[2]), 4
REPO = Path(__file__).resolve().parents[5]
OUT = REPO / "assets/sprites/v3/roj"
C = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)])
     for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
mid = lambda a, b, k=.5: (C[a] * (1 - k) + C[b] * k).astype(int)
# poświata (alfa rośnie progami), rant, kanał, jasny, rdzeń
RAMP = {"volt": ("volt-dark", C["volt-dark"], C["volt"], mid("volt", "bone"), C["bone"]),
        "red": ("blood", C["blood"], C["alarm"], mid("alarm", "bone"), C["bone"]),
        "ghost": ("grace-dark", C["grace-dark"], C["grace"], mid("grace", "bone"), C["bone"])}
HUE = {"bolt": "volt", "mark": "red", "frenzy": "volt", "rain": "red", "overtime": "ghost", "repair": "volt", "blast": "red"}
NAME = {"rain": "blood_rain"}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
SIZE = {"cell": (64, 72, 12), "cast": (176, 196, 12), "impact": (88, 96, 12), "travel": (72, 88, 8)}
STEEL = [C["void"], C["panel"], C["steel-dark"], C["steel"], C["bone"]]


def load(k, f, l, w, h):
    a = np.asarray(Image.open(RAW / f"{k}_{f}_{l}.png").convert("RGB"), np.float32) / 255
    return a.reshape(h, SS, w, SS, 3).swapaxes(1, 2).reshape(h, w, -1, 3)


def near(m):
    p = np.pad(m, 1)
    return p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]


def frame(k, f, w, h, hue):
    e = load(k, f, "e", w, h)[..., 0]
    v = e.mean(2) * .75 + e.max(2) * .25
    yy, xx = np.mgrid[:h, :w]
    fade = np.clip(np.minimum(np.minimum(yy + .5, h - yy - .5), np.minimum(xx + .5, w - xx - .5)) / 5, 0, 1)
    q = v * fade + BAYER[yy % 4, xx % 4] * .06
    g, rim, line, pale, core = RAMP[hue]
    out = np.zeros((h, w, 4), np.uint8)
    for t, al in ((.05, 60), (.11, 110), (.18, 165)):
        out[q > t] = (*C[g], al // 3 if k == "cell" else al)  # pole: wypełnienie najwyżej ok. 20%
    for t, c in ((.27, rim), (.42, line), (.68, pale), (.86, core)):
        out[v * fade > t] = (*c, 255)
    if (RAW / f"{k}_{f}_s.png").exists():
        s = load(k, f, "s", w, h)
        m = s[..., 2].mean(2) > .5
        if m.any():
            lum = s[..., 0].mean(2) / np.maximum(s[..., 2].mean(2), .01)
            for i, c in enumerate(STEEL):
                out[m & (lum >= (0, .3, .5, .7, .9)[i])] = (*c, 255)
            out[near(m) & ~m] = (*C["void"], 255)
    return out


def save(name, k, w, h, n, hue, cols):
    if not (RAW / f"{k}_0_e.png").exists():              # render jednej taśmy: reszta plików zostaje
        return
    fr = [frame(k, f, w, h, hue) for f in range(n)]
    fr = fr + [np.zeros_like(fr[0])] * (-n % cols)
    a = np.concatenate([np.concatenate(fr[i:i + cols], 1) for i in range(0, len(fr), cols)], 0).repeat(2, 0).repeat(2, 1)
    Image.fromarray(a).save(OUT / f"spellfx__screen_{name}.png", optimize=True)
    print(name, a.shape[1], a.shape[0], [round(float((x[..., 3] > 0).mean()), 2) for x in fr[:n]])


tapes = {}


def entry(name, w, h, n, cols, fps, anchor, hit, still, layer="panel"):
    tapes[name] = {"file": f"res://assets/sprites/v3/roj/spellfx__screen_{name}.png", "frame_w": w * 2, "frame_h": h * 2, "frames": n,
                   "cols": cols, "fps": fps, "anchor": anchor, "hit_frame": hit, "still": still, "scale": 1, "layer": layer, "blend": "mix"}


for kind, fps, hit, cols in (("cell", 24, 4, 12), ("cast", 20, 5, 6), ("impact", 20, 4, 12)):
    w, h, n = SIZE[kind]
    for hue in RAMP:
        save(f"{kind}_{hue}", kind, w, h, n, hue, cols)
        entry(f"{kind}_{hue}", w, h, n, cols, fps, [w, h], hit, hit)
w, h, n = SIZE["travel"]
for k, hue in HUE.items():
    name = f"travel_{NAME.get(k, k)}"
    save(name, f"travel_{k}", w, h, n, hue, n)
    entry(name, w, h, n, n, 20, [w, h], 0, 0, "sky")
params = {"travel_at": .35, "travel_s": .4, "impact_lead": .2, "hue": {NAME.get(k, k): v for k, v in HUE.items()}}
(WORK / "fx_fragment.json").write_text(json.dumps({"tapes": tapes, "params": params}, ensure_ascii=False, indent=1))
