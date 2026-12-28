#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – materiały → rampy tokenów, siatka logiczna ×2, taśmy + podgląd w kadrze gry."""
import json
import sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
SHOT = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/5_pokaz_16_pulapek.png")
SS = 8
TOK = {t["name"]: tuple(int(t["value"][i:i + 2], 16) for i in (1, 3, 5))
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
STEAM, STEEL, RED, VOLT, DARK, HOT, HEAT, HALO = range(1, 9)
RAMP = {
    STEAM: [(.34, "panel"), (.52, "ash-light"), (.72, "steel-dark"), (.93, "steel"), (9, "bone-shade")],
    STEEL: [(.30, "panel"), (.48, "ash-light"), (.70, "steel-dark"), (.92, "steel"), (9, "bone")],
    RED: [(.45, "volt-dark"), (9, "volt")],  # strzałki – niebieskie jak w ikonie (29.12.2026)
    VOLT: [(.45, "volt-dark"), (.85, "volt"), (9, "bone")],
    DARK: [(9, "void-deep")],
    HOT: [(.30, "scab"), (.50, "blood"), (.80, "alarm"), (9, "bone")],
    HEAT: [(.45, "scab"), (.75, "blood"), (9, "alarm")],
    HALO: [(.5, "volt-dark"), (9, "volt")],
}
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
NEED = {STEAM: .5, STEEL: .42, RED: .4, VOLT: .3, DARK: .5, HOT: .24, HEAT: .5, HALO: .5}
PRIO = [HOT, VOLT, RED, STEEL, STEAM, DARK, HEAT, HALO]
TAPES = {"cast": (64, 64, 14, 7), "fly": (72, 48, 8, 8), "hit": (96, 96, 13, 7), "spark": (88, 48, 10, 10)}
FPS = {"cast": 18, "fly": 16, "hit": 16, "spark": 14}


def frame(name, i, w, h):
    a = np.asarray(Image.open(RAW / f"{name}_{i}.png").convert("RGBA")).astype(float) / 255
    c = a.reshape(h, SS, w, SS, 4).swapaxes(1, 2).reshape(h, w, -1, 4)
    ids = np.where(c[..., 3] > .5, np.rint(c[..., 1] * 10), 0).astype(int)
    out, who = np.zeros((h, w, 4), np.uint8), np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            for m in PRIO:
                sel = ids[y, x] == m
                if sel.mean() < NEED[m]:
                    continue
                lum = c[y, x, sel, 0].mean()
                d = BAYER[y % 4, x % 4]
                if m in (HEAT, HALO) and lum < d * 1.05:
                    continue
                if m == STEAM:
                    lum += (d - .5) * .14
                out[y, x] = (*TOK[next(n for t, n in RAMP[m] if lum < t)], 255)
                who[y, x] = m
                break
    solid = np.pad(np.isin(who, (STEEL, RED)), 1)
    ring = (solid[:-2, 1:-1] | solid[2:, 1:-1] | solid[1:-1, :-2] | solid[1:-1, 2:]) & ~np.isin(who, (STEEL, RED, HOT, VOLT))
    out[ring] = (*TOK["void"], 255)
    return Image.fromarray(out).resize((w * 2, h * 2), Image.NEAREST)


FR = {}
for name, (w, h, n, cols) in TAPES.items():
    if name == "cast":  # na panelu bojowym światło jest zielone (autor 29.12.2026), na sali niebieskie
        KEEP, TOK = TOK, {**TOK, "volt": TOK["grace"], "volt-dark": TOK["grace-dark"]}
    FR[name] = [frame(name, i, w, h) for i in range(n)]
    if name == "cast":
        TOK = KEEP
    rows = -(-n // cols)
    sheet = Image.new("RGBA", (w * 2 * cols, h * 2 * rows))
    for i, f in enumerate(FR[name]):
        sheet.paste(f, (w * 2 * (i % cols), h * 2 * (i // cols)))
    sheet.save(OUT / f"spellfx_frenzy_{name}.png")

# ---- podgląd: oś czasu w kadrze gry 1:1 (te same czasy co fx_fragment.json) ------------------------------------------
ANCH = {"cast": (64, 64), "fly": (40, 32), "hit": (96, 156), "spark": (88, 68)}
P = json.loads((PRE / "fx_fragment.json").read_text())["params"]
GAME = Image.open(SHOT).convert("RGBA")
CH = (1622, 900)
FEET = [(507, 556), (710, 556), (912, 556), (1112, 556), (1315, 556)]


def put(g, name, i, at):
    g.alpha_composite(FR[name][i], (int(at[0] - ANCH[name][0]) // 2 * 2, int(at[1] - ANCH[name][1]) // 2 * 2))


def at_time(t):
    g = GAME.copy()
    k = int(t * FPS["cast"])
    if k < TAPES["cast"][2]:
        put(g, "cast", k, CH)
    for n, (fx, fy) in enumerate(FEET[::-1]):
        t0 = P["cast_s"] + n * P["split_s"]
        u = (t - t0) / P["fly_s"]
        if 0 <= u < 1:
            to = (fx, fy - 54)
            mid = ((CH[0] + to[0]) / 2, (CH[1] + to[1]) / 2 - P["arc"])
            q = [(1 - u) ** 2 * CH[j] + 2 * u * (1 - u) * mid[j] + u * u * to[j] for j in (0, 1)]
            put(g, "fly", int((t - t0) * FPS["fly"]) % 8, q)
        s = t - t0 - P["fly_s"]
        if s < 0:
            continue
        if s >= P["spark_delay"] and s < P["spark_delay"] + P["spark_s"]:
            put(g, "spark", int((s - P["spark_delay"]) * FPS["spark"]) % 10, (fx, fy))
        if int(s * FPS["hit"]) < TAPES["hit"][2]:
            put(g, "hit", int(s * FPS["hit"]), (fx, fy))
    return g


BOX = (400, 330, 1910, 1000)
times = [.12, .42, .56, .68, .78, .95, 1.2, 1.6]
kad = [at_time(t).crop(BOX) for t in times]
s = Image.new("RGB", (1510 * 2, 670 * 4))
for i, c in enumerate(kad):
    s.paste(c.convert("RGB"), (1510 * (i % 2), 670 * (i // 2)))
s.save(PRE / "podglad.png")
g = [at_time(i / 15).crop(BOX).convert("RGB") for i in range(32)]
g[0].save(PRE / "podglad.gif", save_all=True, append_images=g[1:], duration=67, loop=0)
# arkusz klatek ×2 na ciemnym
W = 1920
sh = Image.new("RGBA", (W, 2000), (*TOK["void-2"], 255))
y = 0
for name, (w, h, n, cols) in TAPES.items():
    per = min(n, W // (w * 2))
    for i, f in enumerate(FR[name]):
        sh.alpha_composite(f, (w * 2 * (i % per), y + h * 2 * (i // per)))
    y += h * 2 * -(-n // per) + 8
sh.crop((0, 0, W, y)).convert("RGB").save(PRE / "klatki.png")
z = Image.new("RGB", (1960, 4 * 440))
for i, t in enumerate((.72, .85, 1.0, 1.35)):
    z.paste(at_time(t).crop((420, 370, 1400, 590)).convert("RGB").resize((1960, 440), Image.NEAREST), (0, 440 * i))
z.save(PRE / "podglad_x2.png")
