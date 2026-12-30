#!/usr/bin/env python3
"""python3 pack.py <surowe> <katalog podglądu> – dane z render.mjs → taśmy (komórka 2 px), barwy z tokenów, papier z form_credit.png."""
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
mix = lambda a, b, t: TOK[a] * (1 - t) + TOK[b] * t
WAX, PLATE, MARK, IRON, HOT, FLAME, CORD, PAPER, INK, CRACK, EDGE = range(1, 12)

# papier i farba prosto z dzisiejszego druku
doc = np.asarray(Image.open(Path(__file__).with_name("form_credit.png")).convert("RGB")).astype(float)
body = doc[300:900, 60:820]
lum = body.mean(-1); q = lambda p: body[np.abs(lum - np.percentile(lum, p)) < 1.5].mean(0)
SHEET = [q(2) * .74, q(4), q(25), q(60), q(95)]
bar = doc[20:60, 200:700].reshape(-1, 3); BAR = np.median(bar[bar[:, 0] - bar[:, 1] > 60], 0)
grainy = np.asarray(Image.fromarray(lum.astype(np.uint8)).resize((40, 32), Image.BOX)).astype(float)
grainy = (grainy - grainy.mean()) / grainy.std()

FIRE = [TOK["scab-dark"], TOK["scab"], TOK["blood"], TOK["alarm"], mix("alarm", "bone", .5), TOK["bone"]]
WAXR = [TOK["scab-dark"], TOK["scab"], mix("scab", "blood", .5), TOK["blood"], TOK["alarm"], mix("alarm", "bone", .55)]
RAMP = {
    WAX: ([.2, .42, .6, .84, .955], WAXR), PLATE: ([.5, .7], [TOK["scab"], TOK["blood"], TOK["alarm"]]),
    MARK: ([.6, .9], [TOK["blood"], TOK["alarm"], TOK["bone"]]),
    IRON: ([.25, .5, .75], [TOK["void-2"], TOK["panel"], TOK["ash-light"], TOK["flesh-dark"]]),
    HOT: ([.12, .28, .48, .7, .88], FIRE), FLAME: ([.08, .2, .38, .56, .72], FIRE),
    CORD: ([.25, .5, .78], [TOK["scab-dark"], TOK["scab"], TOK["blood"], TOK["alarm"]]),
    CRACK: ([.2, .4, .6, .8], [TOK["void-deep"], TOK["scab-deep"], TOK["scab"], TOK["blood"], TOK["alarm"]]),
    PAPER: ([.2, .45, .7, .9], SHEET), EDGE: ([.3, .5, .7, .9], SHEET), INK: ([.5], [BAR * .45 + SHEET[2] * .55, BAR]),
}
BAYER = (np.array([[0, 2], [3, 1]]) + .5) / 4 - .5


def frame(kind, f):
    a = np.asarray(Image.open(RAW / f"{kind}_{f}.png").convert("RGBA")).astype(float) / 255
    h, w = a.shape[0] // K, a.shape[1] // K
    c = a.reshape(h, K, w, K, 4).swapaxes(1, 2).reshape(h, w, K * K, 4)
    ids = np.where(c[..., 3] > .5, np.rint(c[..., 1] * 16), 0).astype(int)
    out = np.zeros((h, w, 4)); part = np.zeros((h, w), int)
    for y in range(h):
        for x in range(w):
            n = np.bincount(ids[y, x], minlength=12); thin = n[HOT] + n[CRACK] + n[MARK] + n[INK]
            if K * K - n[0] < K * K * (.34 if thin else .5):
                continue
            n[0] = 0; n[MARK] *= 1.4; p = int(n.argmax()); part[y, x] = p
            v = c[y, x, ids[y, x] == p, 0].mean()
            d = BAYER[y % 2, x % 2]
            if p == PAPER: v += .13 * grainy[y, x]
            elif p in (FLAME, WAX): v += d * .07
            th, cols = RAMP[p]
            out[y, x] = (*cols[int(np.searchsorted(th, v))], 255)
    solid = out[..., 3] > 0
    # obrys void: bryły (nie ogień, nie fala, nie rysy)
    body_ = np.pad(np.isin(part, (WAX, PLATE, MARK, IRON, CORD, PAPER, EDGE, INK)), 1)
    ring = (body_[:-2, 1:-1] | body_[2:, 1:-1] | body_[1:-1, :-2] | body_[1:-1, 2:]) & ~solid
    if kind == "share":  # szew: sąsiad z drugiej strony kafla
        ring |= (np.roll(body_[1:-1, 1:-1], 1, 1) | np.roll(body_[1:-1, 1:-1], -1, 1)) & ~solid
    out[ring] = (*TOK["void-deep"], 255)
    if kind == "stack" and f == 5:  # przy tej wielkości krzyż stawiany po komórkach
        m = part == MARK; ys, xs = np.nonzero(m); cy, cx = round(ys.mean()), round(xs.mean())
        out[m] = (*TOK["blood"], 255); out[cy - 3:cy + 4, cx] = (*TOK["bone"], 255); out[cy - 1, cx - 2:cx + 3] = (*TOK["bone"], 255)
    if kind == "stamp" and f >= 6:  # stygnie i kruszy się
        rng = np.random.default_rng(7).random((h // 2, w // 2)).repeat(2, 0).repeat(2, 1); keep = rng > (.12, .55)[f - 6]
        out[~keep] = 0
        for p, col in ((WAX, "scab"), (PLATE, "scab-dark"), (MARK, "blood")):
            if f == 7: out[(part == p) & keep, :3] = TOK[col]
    if kind == "stack" and f >= 3:  # moc: żar wokół stosu od poziomu 4
        occ = out[..., 3] > 0
        for r, (col, al) in enumerate([("alarm", 255), ("blood", 150), ("scab", 90)][: f - 2]):
            g = np.pad(occ, 1); g = (g[:-2, 1:-1] | g[2:, 1:-1] | g[1:-1, :-2] | g[1:-1, 2:]) & ~occ
            out[g] = (*TOK[("blood", "alarm", "alarm")[f - 3] if r == 0 else col], al); occ |= g
    return Image.fromarray(out.round().astype(np.uint8)).resize((w * 2, h * 2), Image.NEAREST)


KINDS = {"stamp": 8, "burn": 6, "share": 6, "share_end": 6, "stack": 6}
S = {}
for k, n in KINDS.items():
    S[k] = [frame(k, i) for i in range(n)]; w, h = S[k][0].size
    t = Image.new("RGBA", (w * n, h))
    for i, fr in enumerate(S[k]): t.paste(fr, (w * i, 0))
    t.save(OUT / f"fx_hits_seal_{k}.png")

# --- podgląd
VOID = (0x1b, 0x1a, 0x1d, 255)
game = Image.open("/tmp/claude-0/s/944135267093/scratchpad/poprawki/walka_v3/maszyny_zycie.png").convert("RGBA")
floor = game.crop((250, 700, 1050, 1000))
cut = lambda f, i, s: Image.open(OUT / f"{f}.png").convert("RGBA").crop((s * i, 0, s * i + s, s))
mob = lambda n, i: cut(f"mob_{n}_idle", i % 6, 160)
trap = cut("trap_sin_archive", 0, 240).resize((120, 120), Image.LANCZOS)


def scene(i):  # 0..23
    g = floor.copy(); L = 285
    g.alpha_composite(mob("brute", i), (10, L - 160))
    if i % 12 < 8: g.alpha_composite(S["stamp"][i % 12], (10, L - 160))
    g.alpha_composite(mob("imp", i), (170, L - 160)); g.alpha_composite(S["burn"][i % 6], (170, L - 160))
    xs = (400, 500, 600)  # trzy cele; segment 160 px przycięty do odległości
    for x in xs: g.alpha_composite(mob("swarmling", i), (x - 80, L - 160))
    for x in xs[:2]: g.alpha_composite(S["share"][i % 6].crop((0, 0, 100, 48)), (x, L - 72))
    for x in xs: g.alpha_composite(S["share_end"][i % 6], (x - 24, L - 72))
    g.alpha_composite(trap, (670, L - 120)); g.alpha_composite(S["stack"][min(i // 4, 5)], (698, L - 182))
    return g


sh = Image.new("RGBA", (1620, 1840), VOID); y = 6
for k in ("stamp", "burn"):
    for i, fr in enumerate(S[k]): sh.alpha_composite(fr, (i * 165, y))
    y += 166
for i in range(6): sh.alpha_composite(S["share"][i], ((i % 3) * 330, y + i // 3 * 52)); sh.alpha_composite(S["share"][i], ((i % 3) * 330 + 160, y + i // 3 * 52))
for i in range(6): sh.alpha_composite(S["share_end"][i], (1000 + i * 52, y)); sh.alpha_composite(S["stack"][i], (1000 + i * 68, y + 50))
y += 122
x3 = lambda im, s=3: im.resize((im.width * s, im.height * s), Image.NEAREST)
sh.paste(scene(3), (0, y)); sh.paste(x3(S["share"][2], 2), (810, y), x3(S["share"][2], 2)); sh.paste(x3(S["share_end"][0]), (1150, y), x3(S["share_end"][0]))
sh.paste(scene(14), (810, y + 150)); y += 460
for j, im in enumerate((S["stamp"][1], S["stamp"][2], S["stamp"][4])): sh.paste(x3(im), (j * 480, y), x3(im))
y += 485
for j, i in enumerate((0, 2, 3, 5)): sh.paste(x3(S["stack"][i], 4), (j * 240, y), x3(S["stack"][i], 4))
sh.paste(x3(S["burn"][1]), (960, y - 20), x3(S["burn"][1]))
sh.convert("RGB").save(PRE / "podglad.png")
gif = [scene(i).convert("RGB").quantize(128) for i in range(24)]
gif[0].save(PRE / "podglad.gif", save_all=True, append_images=gif[1:], duration=100, loop=0)
