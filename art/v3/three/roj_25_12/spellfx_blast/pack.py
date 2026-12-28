#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – siatka logicznych pikseli, tony z tokenów, obrys, ×2, taśmy + podgląd + fragment JSON."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
GAME = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png")
SS = 5
TAPES = {  # klatki, cols, fps, hit_frame, still, anchor (px pliku), layer
    "cast": (12, 12, 18, 5, 4, [96, 140], "panel"),
    "fly": (8, 8, 16, 0, 0, [54, 64], "sky"),
    "trail": (8, 8, 14, 0, 2, [48, 52], "sky"),
    "hit": (14, 4, 16, 1, 3, [480, 216], "board"),
}
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}


def mix(a, b, k):
    return TOK[a] * (1 - k) + TOK[b] * k


HEAT = [(.16, TOK["scab-deep"]), (.27, TOK["scab-dark"]), (.40, TOK["scab"]), (.55, TOK["blood"]), (.76, TOK["alarm"]),
        (.86, mix("alarm", "bone", .5)), (.94, TOK["bone-shade"]), (9, TOK["bone"])]
SMOKE = [(.20, TOK["void-2"]), (.34, TOK["wall-seam"]), (.48, TOK["panel"]), (.63, TOK["ash-light"]),
         (.80, mix("ash-light", "steel-dark", .55)), (9, TOK["steel-dark"])]
STEEL = [(.30, TOK["iron-shadow"]), (.48, TOK["panel"]), (.68, TOK["ash-light"]), (.88, TOK["steel-dark"]), (9, TOK["steel"])]
BRASS = [(.30, TOK["scab-dark"]), (.50, TOK["gold-dark"]), (.68, mix("gold-dark", "gold", .5)), (.86, TOK["gold"]), (9, mix("gold", "bone", .5))]
SOOT = [(.38, TOK["void-deep"]), (9, TOK["iron-shadow"])]
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5


def ramp(r, v):
    for t, c in r:
        if v < t:
            return c
    return r[-1][1]


def cell_frame(name, i):
    a = np.asarray(Image.open(RAW / f"{name}_{i}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    kind = np.where(c[..., 3] > .5, np.rint(c[..., 2] * 8), 0).astype(int)
    out = np.zeros((h, w, 4), np.uint8)
    solid = np.zeros((h, w), bool)
    for y, x in np.argwhere((kind > 0).mean(-1) >= .4):
        k = kind[y, x]
        if (k == 3).mean() > .3:
            kk = 3
        elif ((k == 2) | (k == 5)).mean() > .34:
            kk = 5 if (k == 5).sum() >= (k == 2).sum() else 2
        else:
            kk = int(np.bincount(k[k > 0]).argmax())
        m = k == kk
        lum, heat, d = c[y, x, m, 0].mean(), c[y, x, m, 1].mean(), BAYER[y % 4, x % 4]
        if kk == 3:
            col, al = ramp(HEAT, heat), 255
        elif kk in (2, 5):
            base = ramp(STEEL if kk == 2 else BRASS, lum)
            col, al = (ramp(HEAT, heat * .78 + (lum - .5) * .5 + .08) if heat > .22 else base), 255
        elif kk == 4:
            col, al = (ramp(HEAT, heat) if heat > .3 else ramp(SOOT, lum + d * .2)), (235 if heat > .3 else 190)
        else:
            hh = heat + d * .07 + (lum - .5) * .22
            col, al = (ramp(HEAT, hh) if hh > .2 else ramp(SMOKE, lum + d * .07)), 255
        out[y, x] = (*np.rint(col).astype(int), al)
        solid[y, x] = kk in (1, 2, 5)
    p = np.pad(solid, 1)
    near = sum(np.roll(p.astype(int), (dy, dx), (0, 1)) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
    p &= near >= 5
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & (out[..., 3] == 0)
    out[ring] = (*TOK["void"].astype(int), 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


fr, tapes = {}, {}
for name, (n, cols, fps, hit, still, anchor, layer) in TAPES.items():
    fr[name] = [cell_frame(name, i) for i in range(n)]
    fw, fh = fr[name][0].size
    strip = Image.new("RGBA", (fw * cols, fh * -(-n // cols)))
    for i, f in enumerate(fr[name]):
        strip.paste(f, (fw * (i % cols), fh * (i // cols)))
    strip.save(OUT / f"spellfx_blast_{name}.png", optimize=True)
    tapes[name] = {"file": f"res://assets/sprites/v3/roj/spellfx_blast_{name}.png", "frame_w": fw, "frame_h": fh, "frames": n,
                   "cols": cols, "fps": fps, "anchor": anchor, "hit_frame": hit, "still": still, "scale": 1, "layer": layer, "blend": "mix"}
frag = {"tapes": tapes, "params": {"fly_s": 0.36, "arc": 600, "launch_dy": -46, "trail_every_s": 0.05, "trail_stop_s": 0.09, "shake_px": 2, "shake_frames": 10}}
(PRE / "fx_fragment.json").write_text(json.dumps(frag, ensure_ascii=False, indent=1) + "\n")

# podgląd: cały pokaz w kadrze gry, 30 kl./s (krok 2 = GIF 15 kl./s)
P = frag["params"]
CH, GR = np.array([1660, 895]), np.array([757, 450])
START = CH + [0, P["launch_dy"]]
MID = (START + GR) / 2 - [0, P["arc"]]
game = Image.open(GAME).convert("RGBA")
T0 = tapes["cast"]["hit_frame"] / 18
T1 = T0 + P["fly_s"]


def put(img, name, i, at):
    if 0 <= i < len(fr[name]):
        f, a = fr[name][i], tapes[name]["anchor"]
        x, y = int(at[0] // 2 * 2) - a[0], int(at[1] // 2 * 2) - a[1]
        full = Image.new("RGBA", img.size)
        full.paste(f, (x, y))
        img.alpha_composite(full)


def fly_at(u):
    return (START * (1 - u) + MID * u) * (1 - u) + (MID * (1 - u) + GR * u) * u


def show(t):
    g = game.copy()
    if t >= T1:
        put(g, "hit", int((t - T1) * 16), GR)
    put(g, "cast", int(t * 18), CH)
    for j in range(1, 8):
        tj = T0 + j * P["trail_every_s"]
        if t >= tj and tj < T1 - P["trail_stop_s"]:
            put(g, "trail", int((t - tj) * 14), fly_at((tj - T0) / P["fly_s"]))
    if T0 <= t < T1:
        put(g, "fly", int((t - T0) * 16) % 8, fly_at((t - T0) / P["fly_s"]))
    return g


BG = (0x1b, 0x1a, 0x1d, 255)
sheet = Image.new("RGBA", (1920, 192 + 128 + 360 * 7), BG)
for i, f in enumerate(fr["cast"][:10]):
    sheet.alpha_composite(f, (192 * i, 0))
for i, f in enumerate(fr["fly"]):
    sheet.alpha_composite(f, (128 * i, 192))
for i, f in enumerate(fr["trail"]):
    sheet.alpha_composite(f, (1030 + 96 * i, 200))
for i in range(14):
    g = game.copy()
    put(g, "hit", i, GR)
    sheet.paste(g.crop((277, 234, 1237, 594)), (960 * (i % 2), 320 + 360 * (i // 2)))
sheet.convert("RGB").save(PRE / "podglad.png")
steps = [show(t) for t in (T0 - .03, T0 + .16, T0 + .3, T1 + 1.3 / 16)]
wide = Image.new("RGB", (1920, 1080))
for k, im in enumerate(steps):
    wide.paste(im.convert("RGB").resize((960, 540), Image.NEAREST), (960 * (k % 2), 540 * (k // 2)))
wide.save(PRE / "podglad_gra.png")
steps[3].convert("RGB").crop((0, 100, 1440, 740)).save(PRE / "podglad_1do1.png")
gif = [show(k / 20).convert("RGB").resize((960, 540), Image.NEAREST).crop((0, 0, 960, 520)) for k in range(34)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=50, loop=0)
