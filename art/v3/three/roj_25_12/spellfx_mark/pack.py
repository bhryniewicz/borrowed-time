#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> – dane z render.mjs → taśmy (komórka 2 px), barwy tylko z tokenów."""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[5]
RAW, PRE = Path(sys.argv[1]), Path(sys.argv[2])
OUT = REPO / "assets/sprites/v3/roj"
K = 8
TOK = {t["name"]: np.array([int(t["value"][i:i + 2], 16) for i in (1, 3, 5)], float)
       for t in json.loads((REPO / "assets/palette/tokens.json").read_text())["color"]["tokens"] if t["value"][0] == "#"}
RED, PLATE, MARK, IRON, HOT, ASH = range(1, 7)
T = lambda *n: [TOK[x] for x in n]
RAMP = {  # progi, barwy
    RED: ([-.35, .22, .42, .92, 1.2], T("scab-dark", "scab", "blood", "alarm", "bone-shade", "bone")),
    PLATE: ([.35, .62, .86], T("void-deep", "scab-deep", "scab", "blood")),
    MARK: ([.2, .4], T("flesh-dark", "flesh", "bone")),
    IRON: ([.25, .5, .72, .9], T("iron-shadow", "panel", "steel-dark", "steel", "bone-shade")),
    HOT: ([.2, .4, .74, .9], T("scab", "blood", "alarm", "bone-shade", "bone")),
    ASH: ([.2], T("ash-light", "flesh-dark")),
}
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + .5) / 16
FADE = {"hit": {8: .12, 9: .32, 10: .58, 11: .84}, "over": {11: .22, 12: .55, 13: .82}, "cast": {11: .35}}


def frame(kind, f):
    rd = lambda l: np.asarray(Image.open(RAW / f"{kind}_{f}_{l}.png").convert("RGBA")).astype(float) / 255
    a, g = rd("s"), rd("h")
    h, w = a.shape[0] // K, a.shape[1] // K
    cells = lambda m: m.reshape(h, K, w, K, 4).swapaxes(1, 2).reshape(h, w, K * K, 4)
    c, gl = cells(a), cells(g)[..., 0].mean(-1)
    ids = np.where(c[..., 3] > .5, np.rint(c[..., 1] * 16), 0).astype(int)
    out = np.zeros((h, w, 4)); part = np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            n = np.bincount(ids[y, x], minlength=8)
            if K * K - n[0] < K * K * (.34 if n[HOT] + n[ASH] else .5):
                continue
            n[0] = 0; n[MARK] *= 1.5; p = int(n.argmax()); part[y, x] = p; s = ids[y, x] == p
            v = c[y, x, s, 0].mean() + (.25 if kind == "over" and p == IRON else 0)
            if p == RED: v += (c[y, x, s, 2].mean() * 3 - 2) * .32
            th, cols = RAMP[p]
            out[y, x] = (*cols[int(np.searchsorted(th, v))], 255)
    solid = part > 0
    body = np.pad(np.isin(part, (RED, PLATE, MARK, IRON)), 1)
    ring = (body[:-2, 1:-1] | body[2:, 1:-1] | body[1:-1, :-2] | body[1:-1, 2:]) & ~np.isin(part, (RED, PLATE, MARK, IRON))
    out[ring] = (*TOK["void-deep"], 255); solid |= ring
    cut = FADE.get(kind, {}).get(f, 0)
    if cut:  # rozpad ziarnem 1 komórki, od krawędzi stygnie
        keep = np.random.default_rng(11).random((h, w)) > cut
        out[~keep] = 0; solid &= keep
        dim = solid & np.isin(part, (RED, MARK)) & (np.random.default_rng(5).random((h, w)) < cut)
        out[dim, :3] = TOK["blood"]
    d = np.tile(B4, (h // 4 + 1, w // 4 + 1))[:h, :w]  # poświata: dither, półprzezroczysta
    for lo, col, al in ((0, "scab", 120), (.42, "blood", 135)):
        m = (gl > .06) & ((gl - lo) * 1.25 > d) & ~solid
        out[m] = (*TOK[col], al)
    return Image.fromarray(out.round().astype(np.uint8)).resize((w * 2, h * 2), Image.NEAREST)


META = {  # klatki, kl./s, kotwica, hit_frame, still, warstwa
    "cast": (12, 18, [64, 96], 6, 4, "panel"), "fly": (8, 16, [38, 46], 0, 0, "sky"),
    "hit": (12, 14, [96, 96], 1, 5, "board"), "over": (14, 14, [48, 104], 0, 3, "board")}
S, tapes = {}, {}
for k, (n, fps, anc, hf, st, lay) in META.items():
    S[k] = [frame(k, i) for i in range(n)]; w, h = S[k][0].size
    t = Image.new("RGBA", (w * n, h))
    for i, fr in enumerate(S[k]): t.paste(fr, (w * i, 0))
    t.save(OUT / f"spellfx_mark_{k}.png", optimize=True)
    tapes[k] = {"file": f"res://assets/sprites/v3/roj/spellfx_mark_{k}.png", "frame_w": w, "frame_h": h, "frames": n, "cols": n,
                "fps": fps, "anchor": anc, "hit_frame": hf, "still": st, "scale": 1, "layer": lay, "blend": "mix"}
(PRE / "fx_fragment.json").write_text(json.dumps({"tapes": tapes, "params": {
    "cast_s": round(6 / 18, 3), "fly_from_y": -24, "fly_s": 0.3, "arc": 60, "over_delay_s": 0.45, "over_gap": 4}}, indent=2) + "\n")

# --- podgląd: zrzut gry 1:1, cel = drugi stwór
game = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/sprzatanie_ui/shots/1_walka_deszcz_monet.png").convert("RGBA")
CH, CHEST, HEAD = (1545, 897), (284, 172), (284, 124)
def put(im, k, i, at):
    fr = S[k][i]; x, y = at[0] - META[k][2][0], at[1] - META[k][2][1]
    im.alpha_composite(fr.crop((max(0, -x), max(0, -y), fr.width, fr.height)), (max(0, x), max(0, y)))
def scene(t):  # t w s
    im = game.copy(); T0, T1 = 6 / 18, 6 / 18 + .3
    if t < 12 / 18: put(im, "cast", int(t * 18 + 1e-6), CH)
    if T0 <= t < T1:
        u = (t - T0) / .3; x0, y0 = CH[0], CH[1] - 24; mx, my = (x0 + CHEST[0]) / 2, (y0 + CHEST[1]) / 2 - 60
        b = lambda p, q, r: p * (1 - u) ** 2 + 2 * q * u * (1 - u) + r * u * u
        put(im, "fly", int((t - T0) * 16) % 8, (int(b(x0, mx, CHEST[0])) // 2 * 2, int(b(y0, my, CHEST[1])) // 2 * 2))
    if T1 <= t < T1 + 12 / 14: put(im, "hit", int((t - T1) * 14 + 1e-6), CHEST)
    t2 = T1 + .45
    if t2 <= t < t2 + 1: put(im, "over", int((t - t2) * 14 + 1e-6), HEAD)
    return im
sh = Image.new("RGBA", (1920, 1560), (*TOK["void"].astype(int), 255)); y = 0
for k in S:
    w, h = S[k][0].size; per = 1920 // w
    for i, fr in enumerate(S[k]): sh.alpha_composite(fr, (i % per * w, y + i // per * h))
    y += h * ((len(S[k]) - 1) // per + 1)
y += 6
def tile(base, k, i, at, box, x, yy): im = base.copy(); put(im, k, i, at); sh.paste(im.crop(box), (x, yy))
for j, i in enumerate((0, 2, 4, 5, 6, 7, 9)): tile(game, "cast", i, CH, (1440, 780, 1640, 960), j * 204, y)
fl = game.copy(); put(fl, "fly", 1, (700, 380)); put(fl, "fly", 2, (900, 560)); sh.paste(fl.crop((620, 300, 1000, 660)), (1440, y))
y += 186
for j, i in enumerate((0, 1, 2, 3, 5, 7)): tile(game, "hit", i, CHEST, (180, 60, 400, 290), j * 224, y)
y += 236
im = game.copy()
for j, i in enumerate((1, 3, 4, 12)): tile(game, "over", i, HEAD, (180, 20, 400, 250), j * 224, y)
boss = Image.open(OUT / "mob_boss_idle.png").convert("RGBA").crop((0, 0, 320, 320))
b = game.crop((500, 600, 900, 950)); b.alpha_composite(boss, (40, 20)); b.alpha_composite(S["hit"][3], (200 - 96, 190 - 96)); sh.paste(b, (930, y))
b = game.crop((500, 600, 900, 950)); b.alpha_composite(boss, (40, 20)); b.alpha_composite(S["over"][4], (200 - 48, 0)); sh.paste(b, (1340, y))
sh.convert("RGB").save(PRE / "podglad.png")
gif = [scene(i / 15).resize((960, 540), Image.LANCZOS).convert("RGB").quantize(128) for i in range(32)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=67, loop=0)
