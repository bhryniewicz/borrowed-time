#!/usr/bin/env python3
"""pack.py <surowe> <robocze> – klocki 2x2 px, tony z tokenów, taśmy spellfx__pull_*.png, podgląd w kadrze gry, fx_fragment.json."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SHOT = "/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png"
SS = 8
TOK = {c["name"]: tuple(int(c["value"][i:i + 2], 16) for i in (1, 3, 5))
       for c in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if c["value"][0] == "#"}
# materiał: rampa (próg jasności, token), krycie
RAMP = {1: ([(.42, "steel-dark"), (.84, "steel"), (9, "bone")], 225),
        2: ([(.72, "grace-dark"), (9, "grace")], 150),
        3: ([(.22, "grace-dark"), (.52, "grace"), (.70, "steel"), (9, "bone")], 255),
        4: ([(.30, "ash-light"), (.50, "steel-dark"), (.78, "steel"), (9, "bone")], 255)}
COVER = {1: .5, 2: .5, 3: .26, 4: .45}
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
FPS = {"mist": 16}
ANCHOR = {"steam_a": (148, 104), "steam_b": (148, 104), "mist": (240, 16), "rim": (120, 56), "spark_a": (48, 52), "spark_b": (48, 52)}
CHAMBER, RIM = (1660, 900), (1661, 637)
# położenie w podglądzie: (taśma, punkt ekranu, odbicie, opóźnienie s)
PLACE = [("mist", (1661, 972), False, .05), ("rim", RIM, False, 0), ("steam_a", (1558, 640), False, .04),
         ("steam_b", (1764, 640), True, .04), ("spark_a", (1862, 540), False, 0)]


def cells(name, i):
    a = np.asarray(Image.open(RAW / f"{name}_{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            on = c[y, x, :, 3] > .5
            if not on.any():
                continue
            px = c[y, x, on]
            kind = int(np.bincount(np.rint(px[:, 1] * 10).astype(int)).argmax())
            if on.mean() < COVER[kind] or px[:, 2].mean() < .12:
                continue
            ramp, alpha = RAMP[kind]
            # krycie w 4 stopniach; przejście stopni rozproszone siatką 4x4, bez dziur w kłębach
            step = min(4, int(px[:, 2].mean() * 4 + B4[y % 4, x % 4])) / 4
            alpha = int(alpha * max(.25, step))
            lum = px[:, 0].max() if kind == 3 else px[:, 0].mean() + (B4[y % 4, x % 4] - .5) * .08
            out[y, x] = (*TOK[next(n for t, n in ramp if lum < t)], alpha)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


names = sorted({p.stem.rsplit("_", 1)[0] for p in RAW.glob("*.png")})
tapes, meta = {}, {}
for n in names:
    fr = [cells(n, i) for i in range(len(list(RAW.glob(f"{n}_[0-9]*.png"))))]
    w, h = fr[0].size
    cols = min(len(fr), 4096 // w)
    strip = Image.new("RGBA", (w * cols, h * -(-len(fr) // cols)))
    for i, f in enumerate(fr):
        strip.paste(f, (w * (i % cols), h * (i // cols)))
    strip.save(OUT / f"spellfx__pull_{n}.png")
    tapes[n] = fr
    meta[n] = {"file": f"res://assets/sprites/v3/roj/spellfx__pull_{n}.png", "frame_w": w, "frame_h": h, "frames": len(fr),
               "cols": cols, "fps": FPS.get(n, 18), "anchor": list(ANCHOR[n]), "hit_frame": 1 if n in ("rim", "spark_a", "spark_b") else 2,
               "still": 3 if n == "rim" else len(fr) - 1, "scale": 1, "layer": "panel", "blend": "mix"}
off = {f"{k}_dx": x - CHAMBER[0] for k, x in (("steam_l", 1558), ("steam_r", 1764))}
frag = {"tapes": meta, "params": {**off, "steam_dy": 640 - 900, "rim_dy": RIM[1] - 900, "rim_dx": 1, "mist_dy": 972 - 900, "spark_dx": 1862 - CHAMBER[0], "spark_dy": 540 - 900, "steam_delay": .04, "mist_delay": .05}}
(PRE / "fx_fragment.json").write_text(json.dumps(frag, indent=1, ensure_ascii=False))

game = Image.open(SHOT).convert("RGBA")
shots = []
for k in range(15):
    t, g = k / 18, game.copy()
    for n, (x, y), flip, delay in PLACE:
        i = int((t - delay) * meta[n]["fps"] + 1e-6)
        if t < delay - 1e-6 or i >= len(tapes[n]):
            continue
        f, ax = tapes[n][i], ANCHOR[n][0]
        if flip:
            f, ax = f.transpose(Image.FLIP_LEFT_RIGHT), f.width - ax
        g.alpha_composite(f, (x - ax, y - ANCHOR[n][1]), ) if x - ax + f.width <= 1920 else g.alpha_composite(f.crop((0, 0, 1920 - x + ax, f.height)), (x - ax, y - ANCHOR[n][1]))
    shots.append(g.crop((1400, 440, 1920, 1080)).convert("RGB"))
sheet = Image.new("RGB", (520 * 4, 640 * 2))
for j, k in enumerate((0, 1, 2, 3, 5, 7, 9, 11)):
    sheet.paste(shots[k], (520 * (j % 4), 640 * (j // 4)))
sheet.save(PRE / "podglad.png")
shots[0].save(PRE / "podglad.gif", save_all=True, append_images=shots[1:] + [shots[-1]] * 4, duration=56, loop=0)
