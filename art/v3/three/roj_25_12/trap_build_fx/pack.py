#!/usr/bin/env python3
"""pack.py <rendery> <katalog podglądu> – siatka 120x120, tony z tokenów, obrys void, x2, taśmy 240 px + podgląd png/gif."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
SPR = REPO / "assets/sprites/v3/roj"
FLOOR = Path("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png")
SETS = {"place": 8, "repair": 8, "destroyed": 8, "upgrade": 6, "ghost": 6}
N, SS = 120, 8
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}


def mix(a, b, t=.5):
    return TOK[a] * (1 - t) + TOK[b] * t


T = TOK
IRON = [T["iron-shadow"], T["void-2"], T["wall-seam"], T["panel"], mix("panel", "ash-light"), T["ash-light"], mix("ash-light", "flesh-dark", .6), T["flesh-dark"]]
RAMP = {  # materiał -> tony od cienia do światła
    1: [T["void-deep"], T["iron-shadow"], mix("void-2", "scab-deep"), mix("wall-seam", "scab-dark", .5), mix("panel", "scab-dark", .4), mix("ash-light", "scab-dark", .35), mix("ash-light", "flesh-dark", .5), mix("ash-light", "flesh-dark", .8)],
    2: IRON,
    3: [T["void"], mix("panel", "gold-dark", .5), mix("panel", "gold-dark", .8), T["gold-dark"], mix("gold-dark", "gold"), T["gold"]],
    4: [T["panel"], T["ash-light"], *(mix("ash-light", "bone-shade", k) for k in (.16, .32, .48, .66)), T["bone-shade"]],
    5: [T["void-2"], T["wall-seam"], T["panel"], mix("panel", "ash-light"), T["ash-light"], mix("ash-light", "flesh-dark")],
    6: [T["panel"], T["ash-light"], mix("ash-light", "flesh"), mix("ash-light", "bone-shade", .6), mix("ash-light", "bone-shade", .75), T["bone"]],
    7: [T["gold-dark"], T["gold"], T["bone"]],
    8: [T["gold-dark"], T["gold"], T["bone-shade"]],
    9: [T["flesh-dark"], T["flesh"], T["bone-shade"], T["bone"], T["bone"]],
    10: [T["void-deep"]], 11: [T["bone"]], 12: [T["bone"]], 13: [T["bone"]], 14: [T["flesh-dark"]],
}
ALPHA = {10: 130, 11: 190, 12: 26, 13: 115, 14: 150}
SOLID = (1, 2, 3, 6)
DITHER = {1: .05, 2: .05, 4: .05, 5: .05}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47


def vote(v, on, k):
    cnt = np.stack([((v == j) & on).sum(2) for j in range(k)], -1)
    return cnt.argmax(-1), cnt.max(-1)


def cells(name, i):
    a = np.asarray(Image.open(RAW / f"{name}_{i}.png").convert("RGBA")).astype(float)
    c = a.reshape(N, SS, N, SS, 4).swapaxes(1, 2).reshape(N, N, -1, 4)
    on = c[..., 3] > 127
    code, _ = vote(np.rint(c[..., 1] / 16), on, 16)
    full = on.sum(2) >= SS * SS * (.40 if name != "ghost" else .5)
    code = np.where(full, code, 0)
    m = on & (np.rint(c[..., 1] / 16) == code[..., None])
    lum = (c[..., 0] * m).sum(2) / np.maximum(m.sum(2), 1) / 255
    part, _ = vote(np.rint(c[..., 2] / 8), m, 32)
    y, x = np.mgrid[0:N, 0:N]
    b = BAYER[y % 4, x % 4]
    out = np.zeros((N, N, 4), np.uint8)
    for k in np.unique(code[code > 0]):
        r, q = np.array(RAMP[k]), code == k
        l = lum + b * DITHER.get(k, 0)
        out[q, :3] = np.round(r[np.clip((l[q] * len(r)).astype(int), 0, len(r) - 1)])
        out[q, 3] = ALPHA.get(k, 255)
    solid = np.isin(code, SOLID)
    # linia między częściami bryły: na części o niższym numerze (dalszej / podłożu)
    P = np.pad(np.where(solid & (part > 0), part, 0), 1)
    line = np.zeros((N, N), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        q = P[1 + dy:N + 1 + dy, 1 + dx:N + 1 + dx]
        line |= solid & (part > 0) & (q > part)
    out[line, :3] = T["iron-shadow"]
    # obrys void wokół brył (nie wokół pary, błysków ani cienia)
    S = np.pad(solid, 1)
    ring = (S[:-2, 1:-1] | S[2:, 1:-1] | S[1:-1, :-2] | S[1:-1, 2:]) & ~solid & ~np.isin(code, (4, 5, 7, 8, 9))
    out[ring] = (*T["void-deep"], 255)
    if name not in ("ghost",):  # samotne komórki pary to szum
        op = np.pad(out[..., 3] > 0, 1).astype(int)
        nb = sum(np.roll(op, d, (0, 1)) for d in ((0, 1), (0, -1), (1, 0), (-1, 0)))[1:-1, 1:-1]
        out[(nb == 0) & np.isin(code, (4, 5))] = 0
    return Image.fromarray(out).resize((N * 2, N * 2), Image.NEAREST)


fr = {k: [cells(k, i) for i in range(n)] for k, n in SETS.items()}
fr["place"][7] = Image.new("RGBA", (240, 240))
for k, f in fr.items():
    t = Image.new("RGBA", (240 * len(f), 240))
    for i, im in enumerate(f):
        t.paste(im, (240 * i, 0))
        print(k, i, im.getbbox())
    t.save(SPR / f"trap_build_fx_{k}.png", optimize=True)

# ---- podgląd na pułapce z roju i posadzce ----
tile = Image.open(FLOOR).convert("RGBA").crop((560, 640, 800, 880))
trap = Image.open(SPR / "trap_salt_pump.png").convert("RGBA")
dark = Image.fromarray((np.asarray(trap) * np.array([.45, .45, .5, 1])).astype(np.uint8))
TINT = {"upgrade": (106, 169, 216), "ghost": None}


def tint(im, c):
    return Image.fromarray((np.asarray(im) * np.array([*(v / 243 for v in c), 1])).clip(0, 255).astype(np.uint8)) if c else im


def comp(k, i, bg=True, col=None):
    g = tile.copy() if bg else Image.new("RGBA", (240, 240), "#1b1a1d")
    base = {"place": trap if i >= 5 else None, "repair": dark if i < 6 else trap, "destroyed": trap if i < 1 else dark, "upgrade": trap}.get(k)
    if base:
        g.alpha_composite(base)
    g.alpha_composite(tint(fr[k][i], col))
    return g


sh = Image.new("RGBA", (240 * 8, 480 * 5 + 720), "#1b1a1d")
for r, k in enumerate(fr):
    for i, f in enumerate(fr[k]):
        sh.alpha_composite(f, (240 * i, r * 480))
        sh.paste(comp(k, i, True, TINT.get(k)), (240 * i, r * 480 + 240))
big = [("place", 3), ("repair", 2)]
for c, (k, i) in enumerate(big):
    sh.paste(comp(k, i).resize((720, 720), 0), (c * 730, 2400))
sh.paste(comp("destroyed", 2).resize((460, 460), 0), (1460, 2400))
for c, k in enumerate(fr):  # 120 px, tak małe bywają Maszyny na polu
    sh.paste(comp(k, 2).resize((120, 120), 0), (1460 + c % 3 * 125, 2870 + c // 3 * 122))
sh.convert("RGB").save(PRE / "podglad.png")
gif = []
for i in range(24):
    g = Image.new("RGBA", (1200, 240))
    for c, k in enumerate(fr):
        n, t = len(fr[k]), i % 12
        if k == "ghost":
            im = comp(k, (i // 1) % n)
        elif t < n:
            im = comp(k, t, True, TINT.get(k))
        else:
            im = tile.copy(); im.alpha_composite(dark if k == "destroyed" else trap)
        g.paste(im, (240 * c, 0))
    gif.append(g.convert("RGB").quantize(96, dither=0))
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=90, loop=0)
