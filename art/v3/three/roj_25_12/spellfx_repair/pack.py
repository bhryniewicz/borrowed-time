#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – kratka 8x8 -> piksel, tony z tokenów, obrys void, x2, taśmy + podglad.png/gif."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SHOT = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png")
SS, FPS = 8, 18
FRAMES = {"cast": 12, "fly": 8, "shard": 6, "hit": 14}
ANCHOR = {"cast": (88, 88), "fly": (40, 48), "shard": (24, 32), "hit": (80, 176)}
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
RAMP = {1: [(.30, "panel"), (.46, "ash-light"), (.60, "steel-dark"), (.86, "steel"), (9, "bone")],
        2: [(.34, "scab-dark"), (.50, "scab"), (.80, "blood"), (1.0, "alarm"), (9, "bone")],
        3: [(.30, "iron-shadow"), (.46, "void-2"), (.62, "panel"), (.85, "ash-light"), (9, "steel-dark")],
        4: [(.22, "ash-light"), (.42, "steel-dark"), (.62, "steel"), (.76, "bone-shade"), (9, "bone")]}
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16 - .5


def cells(p):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // SS, a.shape[1] // SS
    return a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)


def frame(tape, i):
    c = cells(RAW / f"{tape}_solid_{i}.png")
    h, w = c.shape[:2]
    kind = np.where(c[..., 3] > .5, np.rint(c[..., 1] * 8), 0).astype(int)
    out = np.zeros((h, w, 4), np.uint8)
    d = cells(RAW / f"{tape}_mist_{i}.png")[..., 0].mean(-1) if tape == "hit" else np.zeros((h, w))
    for y, x in zip(*np.nonzero(d > .05)):
        v = d[y, x] + BAYER[y % 4, x % 4] * .16
        if v > .74:
            out[y, x] = (*TOK["grace"], 205)
        elif v > .40:
            out[y, x] = (*TOK["grace-dark"], 190)
        elif v > .16:
            out[y, x] = (*TOK["grace-dark"], 110)
    metal = np.zeros((h, w), bool)
    for y in range(h):
        for x in range(w):
            k = kind[y, x]
            cov = [(k == n).mean() for n in range(5)]
            if cov[4] >= .34:
                n = 4
            elif 1 - cov[0] >= .5:
                n = max((2, 1, 3), key=lambda q: cov[q])
                metal[y, x] = True
            else:
                continue
            lum = c[y, x, k == n, 0].mean()
            out[y, x] = (*TOK[next(t for lim, t in RAMP[n] if lum < lim)], 255)
    p = np.pad(metal, 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~metal & (out[..., 3] < 255)
    out[ring] = (*TOK["void"], 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


F, tapes = {}, {}
for t, n in FRAMES.items():
    F[t] = [frame(t, i) for i in range(n)]
    w, h = F[t][0].size
    strip = Image.new("RGBA", (w * n, h))
    for i, f in enumerate(F[t]):
        strip.paste(f, (w * i, 0))
    strip.save(OUT / f"spellfx_repair_{t}.png")
    tapes[t] = {"file": f"res://assets/sprites/v3/roj/spellfx_repair_{t}.png", "frame_w": w, "frame_h": h, "frames": n, "cols": n,
                "fps": FPS, "anchor": list(ANCHOR[t]), "hit_frame": {"cast": 5, "hit": 2}.get(t, 0),
                "still": {"cast": 5, "hit": 6}.get(t, 0), "scale": 1,
                "layer": {"cast": "panel", "hit": "board"}.get(t, "sky"), "blend": "mix"}
P = {"cast_s": .33, "fly_s": .24, "arc": 120, "shard_s": .11, "shard_arc": 24, "trap_step_s": .08, "split_up": 170}
(PRE / "fx_fragment.json").write_text(json.dumps({"tapes": tapes, "params": P}, ensure_ascii=False, indent=2) + "\n")

# --- podgląd: przebieg w zrzucie gry 1:1
game = Image.open(SHOT).convert("RGBA")
CH, FEET = (1850, 900), [(505, 558), (707, 558), (908, 558), (1118, 558)]
SPLIT = (810, 558 - P["split_up"])
T0 = P["cast_s"] + P["fly_s"]
T1 = T0  # iskra i klucz schodzą się na klatce uderzenia


def put(g, t, k, at):
    f, (ax, ay) = F[t][k], ANCHOR[t]
    x, y = round(at[0] - ax), round(at[1] - ay)
    g.alpha_composite(f.crop((0, 0, min(f.width, g.width - x), f.height)), (x, y))


def lerp(a, b, k, arc):
    return (a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k - arc * 4 * k * (1 - k))


def scene(t):
    g = game.copy()
    for i, ft in enumerate(FEET):
        a = t - T1 - i * P["trap_step_s"]
        if 0 <= a < FRAMES["hit"] / FPS:
            put(g, "hit", int(a * FPS), ft)
    if t < FRAMES["cast"] / FPS:
        put(g, "cast", int(t * FPS), CH)
    if P["cast_s"] <= t < T0:
        put(g, "fly", int((t - P["cast_s"]) * FPS) % 8, lerp(CH, SPLIT, (t - P["cast_s"]) / P["fly_s"], P["arc"]))
    for i, ft in enumerate(FEET):
        a = (t - T0 - i * P["trap_step_s"]) / P["shard_s"]
        if 0 <= a < 1:
            put(g, "shard", int(a * 6) % 6, lerp(SPLIT, (ft[0] + 4, ft[1] - 84), a, P["shard_arc"]))
    return g


gif = [scene(k / FPS).convert("RGB").resize((960, 540), Image.LANCZOS) for k in range(32)]
mix = Image.new("RGB", (960, 840))  # wspólna paleta GIF: kadr + powiększone uderzenie (zieleń mgły)
mix.paste(gif[20], (0, 0))
mix.paste(gif[20].crop((220, 200, 600, 300)).resize((960, 300), Image.NEAREST), (0, 540))
pal = mix.quantize(256)
gif = [g.quantize(palette=pal, dither=Image.Dither.NONE) for g in gif]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=56, loop=0)
BG = (0x1b, 0x1a, 0x1d, 255)
sh = Image.new("RGBA", (2240, 1500), BG)
y = 0
for t in FRAMES:
    x0 = 0 if t != "shard" else 1100
    for i, f in enumerate(F[t]):
        sh.alpha_composite(f, (x0 + i * f.width, y))
    y += 0 if t == "fly" else (180 if t == "cast" else 200 if t == "hit" else 104)
for k, (tm, box) in enumerate([(.30, (1400, 640, 1920, 1080)), (.44, (1000, 340, 1920, 780)), (T1 + .14, (400, 340, 1200, 780))]):
    sh.paste(scene(tm).crop(box), ((0, 520, 1440)[k], y))
for k, i in enumerate((2, 5, 6, 8, 11)):
    g = game.copy()
    put(g, "hit", i, FEET[3])
    sh.paste(g.crop((1018, 350, 1218, 610)).resize((400, 520), Image.NEAREST), (k * 420, y + 450))
sh.convert("RGB").save(PRE / "podglad.png")
